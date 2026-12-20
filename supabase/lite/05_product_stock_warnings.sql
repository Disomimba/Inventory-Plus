-- Inventory Plus Lite: a stock warning the owner sets per product, instead
-- of v3's store-wide Low/Critical thresholds based on 7 days of sales.
-- Each product warns when its stock falls to either:
--   * low_stock_quantity: a fixed quantity, or
--   * low_stock_percent:  a percentage of the product's max_quantity.
-- Both empty means no warning (only "out of stock"). Safe to rerun.

alter table public.products
  add column if not exists low_stock_quantity numeric,
  add column if not exists low_stock_percent numeric;

alter table public.products
  drop constraint if exists products_low_stock_quantity_check,
  drop constraint if exists products_low_stock_percent_check;
alter table public.products
  add constraint products_low_stock_quantity_check
    check (low_stock_quantity is null or low_stock_quantity >= 0),
  add constraint products_low_stock_percent_check
    check (low_stock_percent is null
           or (low_stock_percent > 0 and low_stock_percent <= 100));

-- Owner-only: set one product's warning (and, for the percentage mode, its
-- max quantity). Pass null for both warning values to turn the warning off.
create or replace function public.product_stock_warning_update_v1(
  p_session_token text,
  p_product_id uuid,
  p_low_stock_quantity numeric,
  p_low_stock_percent numeric,
  p_max_quantity numeric
) returns boolean
language plpgsql
security definer
set search_path to 'public', 'private', 'extensions', 'pg_temp'
as $$
declare
  v_session record;
begin
  select * into v_session from private.require_app_session_v1(p_session_token);
  if v_session.profile_id is null or v_session.role <> 'admin' then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  if (p_low_stock_quantity is not null and p_low_stock_quantity < 0)
     or (p_low_stock_percent is not null
         and (p_low_stock_percent <= 0 or p_low_stock_percent > 100))
     or (p_max_quantity is not null and p_max_quantity < 0)
     or (p_low_stock_percent is not null
         and coalesce(p_max_quantity, 0) <= 0) then
    raise exception 'invalid_stock_warning' using errcode = '22023';
  end if;

  update public.products
  set low_stock_quantity = p_low_stock_quantity,
      low_stock_percent = p_low_stock_percent,
      max_quantity = coalesce(p_max_quantity, max_quantity),
      updated_at = now()
  where id = p_product_id
    and location_id = v_session.location_id;
  if not found then
    raise exception 'product_not_found' using errcode = 'P0002';
  end if;
  return true;
end;
$$;

revoke all on function public.product_stock_warning_update_v1(
  text, uuid, numeric, numeric, numeric) from public;
grant execute on function public.product_stock_warning_update_v1(
  text, uuid, numeric, numeric, numeric) to anon, service_role;

-- The app loads products through this function: include the warning columns.
create or replace function public.inventory_snapshot_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_session record;
  v_result jsonb;
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;

  select coalesce(
    jsonb_agg(jsonb_build_object(
      'id', product_row.id,
      'sku', product_row.sku,
      'product_name', product_row.product_name,
      'category', product_row.category,
      'manufacturer', product_row.manufacturer,
      'model', product_row.model,
      'product_size', product_row.product_size,
      'color', product_row.color,
      'product_price', product_row.product_price,
      'product_quantity', product_row.product_quantity,
      'created_at', product_row.created_at,
      'updated_at', product_row.updated_at,
      'image_url', product_row.image_url,
      'location_id', product_row.location_id,
      'shelf_level', product_row.shelf_level,
      'bin_number', product_row.bin_number,
      'description', product_row.description,
      'unit', product_row.unit,
      'max_quantity', product_row.max_quantity,
      'is_active', product_row.is_active,
      'map_element_id', product_row.map_element_id,
      'requires_loading', product_row.requires_loading,
      'low_stock_quantity', product_row.low_stock_quantity,
      'low_stock_percent', product_row.low_stock_percent
    ) order by product_row.created_at, product_row.id),
    '[]'::jsonb
  ) into v_result
  from public.products product_row
  where product_row.location_id = v_session.location_id;

  return v_result;
end;
$$;
