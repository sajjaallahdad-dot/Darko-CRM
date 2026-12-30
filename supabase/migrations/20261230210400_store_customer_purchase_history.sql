alter table public.orders
 add column if not exists payment_status text not null default 'paid',
 add column if not exists payment_method text,
 add column if not exists note text,
 add column if not exists created_by uuid references public.profiles(id) default auth.uid();
alter table public.orders drop constraint if exists orders_payment_status_check;
alter table public.orders add constraint orders_payment_status_check check(payment_status in ('paid','unpaid','partial'));
create index if not exists orders_customer_date_idx on public.orders(customer_id,order_date desc);
create index if not exists order_items_order_idx on public.order_items(order_id);
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
revoke all on public.orders, public.order_items from anon;
grant select,insert,update on public.orders to authenticated;
grant select,insert,update on public.order_items to authenticated;
drop policy if exists orders_read_customer_access on public.orders;
create policy orders_read_customer_access on public.orders for select to authenticated using (exists(select 1 from public.customers c where c.id=orders.customer_id));
drop policy if exists orders_insert_customer_access on public.orders;
create policy orders_insert_customer_access on public.orders for insert to authenticated with check (created_by=auth.uid() and private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent') and exists(select 1 from public.customers c where c.id=orders.customer_id));
drop policy if exists orders_update_managers on public.orders;
create policy orders_update_managers on public.orders for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager')) with check(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
drop policy if exists order_items_read_customer_access on public.order_items;
create policy order_items_read_customer_access on public.order_items for select to authenticated using(exists(select 1 from public.orders o where o.id=order_items.order_id));
drop policy if exists order_items_insert_customer_access on public.order_items;
create policy order_items_insert_customer_access on public.order_items for insert to authenticated with check(private.current_user_role() in ('super_admin','business_manager','sales_manager','sales_agent') and exists(select 1 from public.orders o where o.id=order_items.order_id));
drop policy if exists order_items_update_managers on public.order_items;
create policy order_items_update_managers on public.order_items for update to authenticated using(private.current_user_role() in ('super_admin','business_manager','sales_manager')) with check(private.current_user_role() in ('super_admin','business_manager','sales_manager'));
