create table if not exists public.suppliers (
 id uuid primary key default gen_random_uuid(),
 supplier_code text unique,
 name text not null,
 supplier_type text not null default 'other' check (supplier_type in ('coffee','packaging','equipment','maintenance','logistics','other')),
 contact_name text,
 phone text,
 email text,
 city text,
 products_services text,
 payment_terms text,
 notes text,
 status text not null default 'active' check (status in ('active','inactive','pending')),
 created_by uuid references public.profiles(id) default auth.uid(),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists suppliers_name_idx on public.suppliers using gin (to_tsvector('simple', coalesce(name,'') || ' ' || coalesce(contact_name,'') || ' ' || coalesce(products_services,'')));
create index if not exists suppliers_status_idx on public.suppliers(status);
alter table public.suppliers enable row level security;
drop policy if exists suppliers_read on public.suppliers;
create policy suppliers_read on public.suppliers for select to authenticated using (true);
drop policy if exists suppliers_insert on public.suppliers;
create policy suppliers_insert on public.suppliers for insert to authenticated
with check (private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent') and (created_by is null or created_by=auth.uid()));
drop policy if exists suppliers_update on public.suppliers;
create policy suppliers_update on public.suppliers for update to authenticated
using (private.current_user_role() in ('super_admin','business_manager','sales_manager'))
with check (private.current_user_role() in ('super_admin','business_manager','sales_manager'));
drop policy if exists suppliers_delete on public.suppliers;
create policy suppliers_delete on public.suppliers for delete to authenticated
using (private.current_user_role() in ('super_admin','business_manager'));
drop trigger if exists suppliers_set_updated_at on public.suppliers;
create trigger suppliers_set_updated_at before update on public.suppliers for each row execute function public.set_updated_at();
grant select, insert, update, delete on public.suppliers to authenticated;
