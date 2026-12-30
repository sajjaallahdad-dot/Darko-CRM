create table if not exists public.contacts (
 id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
 full_name text not null, role_title text, phone text, email text, is_primary boolean not null default false, created_at timestamptz not null default now()
);
create table if not exists public.activities (
 id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
 user_id uuid not null references public.profiles(id), activity_type text not null check(activity_type in ('call','meeting','message','email','note','stage_change','other')),
 title text not null, body text, occurred_at timestamptz not null default now(), created_at timestamptz not null default now()
);
alter table public.tasks add column if not exists assigned_to uuid references public.profiles(id) on delete set null,
 add column if not exists created_by uuid references public.profiles(id) on delete set null,
 add column if not exists priority text not null default 'normal', add column if not exists completed_at timestamptz;
alter table public.tasks alter column created_by set default auth.uid();
alter table public.tasks drop constraint if exists tasks_priority_check;
alter table public.tasks add constraint tasks_priority_check check(priority in ('low','normal','high','urgent'));

create table if not exists public.products (
 id uuid primary key default gen_random_uuid(), sku text unique, name text not null, category text, unit text not null default 'kg',
 list_price numeric(14,2), is_active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.campaigns (
 id uuid primary key default gen_random_uuid(), name text not null, channel text not null default 'other', objective text,
 budget numeric(14,2), starts_at timestamptz, ends_at timestamptz,
 status text not null default 'draft' check(status in ('draft','active','paused','completed')),
 created_by uuid references public.profiles(id), created_at timestamptz not null default now()
);
create table if not exists public.campaign_members (
 id uuid primary key default gen_random_uuid(), campaign_id uuid not null references public.campaigns(id) on delete cascade,
 customer_id uuid not null references public.customers(id) on delete cascade, outcome text, contacted_at timestamptz,
 unique(campaign_id,customer_id)
);
create table if not exists public.notes (
 id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
 author_id uuid not null references public.profiles(id), content text not null, created_at timestamptz not null default now()
);
create table if not exists public.audit_logs (
 id bigint generated always as identity primary key, actor_id uuid references public.profiles(id), action text not null,
 entity_type text not null, entity_id uuid, details jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);
create index if not exists activities_customer_date_idx on public.activities(customer_id,occurred_at desc);
create index if not exists tasks_assignee_due_idx on public.tasks(assigned_to,due_date);
create index if not exists contacts_customer_idx on public.contacts(customer_id);
create index if not exists notes_customer_idx on public.notes(customer_id);
create index if not exists campaign_members_customer_idx on public.campaign_members(customer_id);

create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = ''
as $$ begin new.updated_at=now(); return new; end $$;
drop trigger if exists customers_set_updated_at on public.customers;
create trigger customers_set_updated_at before update on public.customers for each row execute function public.set_updated_at();
drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles for each row execute function public.set_updated_at();
drop trigger if exists products_set_updated_at on public.products;
create trigger products_set_updated_at before update on public.products for each row execute function public.set_updated_at();

do $$ declare p record; begin
 for p in select schemaname,tablename,policyname from pg_policies where schemaname='public'
 loop execute format('drop policy if exists %I on %I.%I',p.policyname,p.schemaname,p.tablename); end loop;
end $$;
do $$ declare t record; begin
 for t in select tablename from pg_tables where schemaname='public'
 loop execute format('alter table public.%I enable row level security',t.tablename); end loop;
end $$;

create policy profiles_read_self_or_manager on public.profiles for select to authenticated
using(id=auth.uid() or private.current_user_role() in ('super_admin','business_manager','sales_manager'));
create policy profiles_manager_update on public.profiles for update to authenticated
using(private.current_user_role() in ('super_admin','business_manager'))
with check(private.current_user_role() in ('super_admin','business_manager'));

create policy customers_read on public.customers for select to authenticated
using(archived_at is null and (private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing','viewer') or owner_id=auth.uid() or created_by=auth.uid()));
create policy customers_insert on public.customers for insert to authenticated
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing') and (created_by is null or created_by=auth.uid()));
create policy customers_update on public.customers for update to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager') or owner_id=auth.uid() or created_by=auth.uid())
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing'));
create policy customers_delete_manager_only on public.customers for delete to authenticated
using(private.current_user_role() in ('super_admin','business_manager'));

create policy sources_read on public.sources for select to authenticated using(true);
create policy sources_manage on public.sources for all to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing'))
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing'));
create policy contacts_read on public.contacts for select to authenticated using(exists(select 1 from public.customers c where c.id=customer_id));
create policy contacts_manage on public.contacts for all to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing'))
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing'));
create policy activities_read on public.activities for select to authenticated using(exists(select 1 from public.customers c where c.id=customer_id));
create policy activities_insert on public.activities for insert to authenticated
with check(user_id=auth.uid() and exists(select 1 from public.customers c where c.id=customer_id));
create policy activities_manager_update on public.activities for update to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager'))
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
create policy tasks_read on public.tasks for select to authenticated
using(assigned_to=auth.uid() or created_by=auth.uid() or private.current_user_role() in ('super_admin','business_manager','sales_manager','viewer'));
create policy tasks_insert on public.tasks for insert to authenticated with check(created_by is null or created_by=auth.uid());
create policy tasks_update on public.tasks for update to authenticated
using(assigned_to=auth.uid() or created_by=auth.uid() or private.current_user_role() in ('super_admin','business_manager','sales_manager'))
with check(assigned_to=auth.uid() or created_by=auth.uid() or private.current_user_role() in ('super_admin','business_manager','sales_manager'));
create policy products_read on public.products for select to authenticated using(true);
create policy products_manage on public.products for all to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager'))
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
create policy campaigns_read on public.campaigns for select to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing','viewer'));
create policy campaigns_manage on public.campaigns for all to authenticated
using(private.current_user_role() in ('super_admin','business_manager','marketing'))
with check(private.current_user_role() in ('super_admin','business_manager','marketing'));
create policy campaign_members_read on public.campaign_members for select to authenticated
using(exists(select 1 from public.campaigns c where c.id=campaign_id));
create policy campaign_members_manage on public.campaign_members for all to authenticated
using(private.current_user_role() in ('super_admin','business_manager','marketing'))
with check(private.current_user_role() in ('super_admin','business_manager','marketing'));
create policy notes_read on public.notes for select to authenticated
using(exists(select 1 from public.customers c where c.id=customer_id));
create policy notes_insert on public.notes for insert to authenticated
with check(author_id=auth.uid() and exists(select 1 from public.customers c where c.id=customer_id));
create policy notes_delete on public.notes for delete to authenticated
using(author_id=auth.uid() or private.current_user_role() in ('super_admin','business_manager'));
create policy audit_logs_read on public.audit_logs for select to authenticated
using(private.current_user_role() in ('super_admin','business_manager'));
