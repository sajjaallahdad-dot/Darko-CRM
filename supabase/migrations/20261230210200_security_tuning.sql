revoke all on all tables in schema public from anon;
revoke truncate, trigger, references on all tables in schema public from authenticated;
revoke all on all sequences in schema public from anon;
grant usage, select on all sequences in schema public to authenticated;

drop policy if exists profiles_read_self_or_manager on public.profiles;
create policy profiles_read_self_or_manager on public.profiles for select to authenticated
using(id=(select auth.uid()) or private.current_user_role() in ('super_admin','business_manager','sales_manager'));
drop policy if exists customers_read on public.customers;
create policy customers_read on public.customers for select to authenticated
using(archived_at is null and (private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing','viewer') or owner_id=(select auth.uid()) or created_by=(select auth.uid())));
drop policy if exists customers_insert on public.customers;
create policy customers_insert on public.customers for insert to authenticated
with check (private.current_user_role() in ('super_admin','business_manager','sales_manager') or (private.current_user_role() in ('sales_agent','marketing') and (created_by is null or created_by=(select auth.uid())) and (owner_id is null or owner_id=(select auth.uid()))));
drop policy if exists customers_update on public.customers;
create policy customers_update on public.customers for update to authenticated
using(private.current_user_role() in ('super_admin','business_manager','sales_manager') or owner_id=(select auth.uid()))
with check(private.current_user_role() in ('super_admin','business_manager','sales_manager') or owner_id=(select auth.uid()));
drop policy if exists activities_insert on public.activities;
create policy activities_insert on public.activities for insert to authenticated with check(user_id=(select auth.uid()) and exists(select 1 from public.customers c where c.id=customer_id));
drop policy if exists tasks_insert on public.tasks;
create policy tasks_insert on public.tasks for insert to authenticated with check(created_by is null or created_by=(select auth.uid()));
drop policy if exists tasks_read on public.tasks;
create policy tasks_read on public.tasks for select to authenticated using(assigned_to=(select auth.uid()) or created_by=(select auth.uid()) or private.current_user_role() in ('super_admin','business_manager','sales_manager','viewer'));
drop policy if exists tasks_update on public.tasks;
create policy tasks_update on public.tasks for update to authenticated using(assigned_to=(select auth.uid()) or created_by=(select auth.uid()) or private.current_user_role() in ('super_admin','business_manager','sales_manager')) with check(assigned_to=(select auth.uid()) or created_by=(select auth.uid()) or private.current_user_role() in ('super_admin','business_manager','sales_manager'));
drop policy if exists notes_insert on public.notes;
create policy notes_insert on public.notes for insert to authenticated with check(author_id=(select auth.uid()) and exists(select 1 from public.customers c where c.id=customer_id));
drop policy if exists notes_delete on public.notes;
create policy notes_delete on public.notes for delete to authenticated using(author_id=(select auth.uid()) or private.current_user_role() in ('super_admin','business_manager'));
drop policy if exists sources_manage on public.sources;
create policy sources_insert on public.sources for insert to authenticated with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing'));
create policy sources_update on public.sources for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing')) with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing'));
create policy sources_delete on public.sources for delete to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager','marketing'));
drop policy if exists contacts_manage on public.contacts;
create policy contacts_insert on public.contacts for insert to authenticated with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing'));
create policy contacts_update on public.contacts for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing')) with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent','marketing'));
create policy contacts_delete on public.contacts for delete to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
drop policy if exists products_manage on public.products;
create policy products_insert on public.products for insert to authenticated with check(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
create policy products_update on public.products for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager')) with check(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
create policy products_delete on public.products for delete to authenticated using(private.current_user_role() in ('super_admin','business_manager'));
drop policy if exists campaigns_manage on public.campaigns;
create policy campaigns_insert on public.campaigns for insert to authenticated with check(private.current_user_role() in ('super_admin','business_manager','marketing'));
create policy campaigns_update on public.campaigns for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','marketing')) with check(private.current_user_role() in ('super_admin','business_manager','marketing'));
create policy campaigns_delete on public.campaigns for delete to authenticated using(private.current_user_role() in ('super_admin','business_manager'));
drop policy if exists campaign_members_manage on public.campaign_members;
create policy campaign_members_insert on public.campaign_members for insert to authenticated with check(private.current_user_role() in ('super_admin','business_manager','marketing'));
create policy campaign_members_update on public.campaign_members for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','marketing')) with check(private.current_user_role() in ('super_admin','business_manager','marketing'));
create policy campaign_members_delete on public.campaign_members for delete to authenticated using(private.current_user_role() in ('super_admin','business_manager','marketing'));
