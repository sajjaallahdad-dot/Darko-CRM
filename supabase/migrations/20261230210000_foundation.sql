create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text, email text,
  role text not null default 'sales_agent'
    check (role in ('super_admin','business_manager','sales_manager','sales_agent','marketing','viewer')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function private.current_user_role()
returns text language sql stable security definer set search_path = ''
as $$ select p.role from public.profiles p where p.id=auth.uid() and p.is_active=true limit 1 $$;
revoke all on function private.current_user_role() from public;
grant execute on function private.current_user_role() to authenticated;

create or replace function public.handle_new_crm_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles(id,email,full_name,role)
  values(new.id,new.email,coalesce(new.raw_user_meta_data->>'full_name',split_part(coalesce(new.email,''),'@',1)),'sales_agent')
  on conflict(id) do nothing;
  return new;
end;
$$;
revoke all on function public.handle_new_crm_user() from public, anon, authenticated;
drop trigger if exists on_auth_user_created_crm on auth.users;
create trigger on_auth_user_created_crm after insert on auth.users
for each row execute function public.handle_new_crm_user();

create table if not exists public.sources (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 channel text not null default 'other',
 created_at timestamptz not null default now()
);
create sequence if not exists public.customer_code_seq start 1;
alter table public.customers
 add column if not exists customer_code text,
 add column if not exists customer_type text not null default 'cafe',
 add column if not exists status text not null default 'lead',
 add column if not exists source_id uuid references public.sources(id) on delete set null,
 add column if not exists owner_id uuid,
 add column if not exists created_by uuid,
 add column if not exists last_purchase_at timestamptz,
 add column if not exists next_follow_up_at timestamptz,
 add column if not exists email text,
 add column if not exists notes text,
 add column if not exists city text,
 add column if not exists archived_at timestamptz;
alter table public.customers alter column type set default 'cafe';
alter table public.customers drop constraint if exists customers_customer_type_check;
alter table public.customers add constraint customers_customer_type_check check(customer_type in ('home','supermarket','cafe'));
alter table public.customers drop constraint if exists customers_status_check;
alter table public.customers add constraint customers_status_check check(status in ('lead','prospect','active','inactive','lost'));
alter table public.customers alter column customer_code set default ('DAR-'||lpad(nextval('public.customer_code_seq')::text,6,'0'));
alter table public.customers alter column created_by set default auth.uid();
alter table public.customers alter column owner_id set default auth.uid();
create unique index if not exists customers_customer_code_uidx on public.customers(customer_code) where customer_code is not null;
create index if not exists customers_phone_idx on public.customers(phone);
create index if not exists customers_owner_idx on public.customers(owner_id);
create index if not exists customers_followup_idx on public.customers(next_follow_up_at);
create index if not exists customers_status_idx on public.customers(status);
create index if not exists customers_city_idx on public.customers(city);
