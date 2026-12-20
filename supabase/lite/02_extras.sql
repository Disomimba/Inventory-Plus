-- Inventory Plus Lite: what pg_dump of the public/private schemas leaves out,
-- plus the starting rows a new store needs. Run after 01_schema.sql.

-- Lite has only an owner (admin) and cashiers (staff).
alter table public.profiles drop constraint profiles_role_check;
alter table public.profiles add constraint profiles_role_check
  check (role = any (array['admin'::text, 'staff'::text]));

-- Storage buckets and policies, as in v3. The approval_evidence bucket is
-- left out because Lite has no approvals.
insert into storage.buckets (id, name, public)
values ('product_images', 'product_images', true),
       ('store_assets', 'store_assets', true)
on conflict (id) do nothing;

create policy "Allow public viewing" on storage.objects
  for select to public using (bucket_id = 'product_images');
create policy "Allow public updates" on storage.objects
  for update to public using (bucket_id = 'product_images');
create policy "Allow public uploads" on storage.objects
  for all to public using (bucket_id = 'store_assets')
  with check (bucket_id = 'store_assets');

-- Realtime: the tables the app listens to.
alter publication supabase_realtime add table
  public.locations,
  public.profiles,
  public.products,
  public.orders,
  public.transaction_history,
  public.measurements,
  public.threshold,
  public.notifications,
  public.notification_reads,
  public.stock_notification_states,
  public.store_access_settings,
  public.staff_presence,
  public.staff_session_logs,
  public.store_settings,
  public.order_history_realtime_signals,
  public.staff_presence_realtime_signals,
  public.notification_realtime_signals,
  public.profile_session_realtime_signals;

-- Daily cleanup at midnight (UTC): delete completed or cancelled orders
-- older than 2 years, as v3 does.
create extension if not exists pg_cron;
select cron.schedule(
  'delete-old-receipts',
  '0 0 * * *',
  $$DELETE FROM public.orders WHERE created_at < NOW() - INTERVAL '2 years' AND status IN ('completed','cancelled');$$
);

-- Starting rows: one store, its settings, stock thresholds and units.
insert into public.locations (location_name, store_key)
values ('My Store', 'lite-main');

insert into public.store_settings (location_id)
select id from public.locations where store_key = 'lite-main';

insert into public.store_access_settings (location_id)
select id::text from public.locations where store_key = 'lite-main';

insert into public.threshold (id, critical, low_stock)
overriding system value values (1, 10, 30);

insert into public.measurements (name, symbol) values
  ('Pieces', 'pcs'),
  ('Kilograms', 'kilo'),
  ('Tins', 'tin'),
  ('Pairs', 'pair'),
  ('Bags', 'bag'),
  ('Bottles', 'btl'),
  ('Liters', 'ltr'),
  ('Meters', 'mtr'),
  ('Gallons', 'gal'),
  ('Packs', 'pack');
