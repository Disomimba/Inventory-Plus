-- Inventory Plus Lite: the owner can change a product's price for one sale
-- in the POS cart. Each cart line may carry an optional "unit_price"; the
-- cart pricing uses it instead of the saved product price. Only the owner
-- (admin) may send one: a cashier's checkout with a changed price is
-- rejected, so the price box cannot get around the discount limits.
-- Safe to rerun.

create or replace function private.discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_checkout_token text) RETURNS TABLE(normalized_items jsonb, subtotal_amount numeric, discount_amount numeric, effective_percentage numeric, cart_fingerprint text)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_mode text := lower(trim(coalesce(p_discount_mode, '')));
  v_value numeric := coalesce(p_discount_value, 0);
  v_requested_count integer;
  v_unique_count integer;
  v_matched_count integer;
  v_quantities_valid boolean;
  v_items jsonb;
  v_subtotal numeric;
  v_discount numeric;
  v_effective numeric;
  v_fingerprint text;
begin
  if p_location_id is null then raise exception 'Location is required'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'The cart cannot be empty';
  end if;
  if v_mode not in ('percentage', 'amount') then
    raise exception 'Unsupported discount mode';
  end if;
  if v_value < 0 then raise exception 'Discount cannot be negative'; end if;
  if v_mode = 'percentage' and v_value > 100 then
    raise exception 'Percentage discount cannot exceed 100%%';
  end if;
  if length(trim(coalesce(p_checkout_token, ''))) < 16 then
    raise exception 'Checkout snapshot token is invalid';
  end if;

  with requested as (
    select
      (entry.value ->> 'product_id')::uuid as product_id,
      (entry.value ->> 'quantity')::numeric as quantity,
      nullif(entry.value ->> 'unit_price', '')::numeric as unit_price
    from jsonb_array_elements(p_items) entry
  )
  select count(*), count(distinct product_id),
    bool_and(quantity > 0 and (unit_price is null or unit_price >= 0))
    into v_requested_count, v_unique_count, v_quantities_valid
  from requested;

  if v_requested_count <> jsonb_array_length(p_items)
      or v_unique_count <> v_requested_count
      or not coalesce(v_quantities_valid, false) then
    raise exception 'Cart items or quantities are invalid';
  end if;

  with requested as (
    select
      (entry.value ->> 'product_id')::uuid as product_id,
      (entry.value ->> 'quantity')::numeric as quantity,
      nullif(entry.value ->> 'unit_price', '')::numeric as unit_price
    from jsonb_array_elements(p_items) entry
  ), scoped as (
    select product.id,
      case when nullif(trim(product.color), '') is null
        then product.product_name
        else product.product_name || ' · ' || trim(product.color)
      end as product_name, product.unit,
      coalesce(round(requested.unit_price, 2), product.product_price)
        as product_price,
      requested.quantity
    from requested
    join public.products product on product.id = requested.product_id
    where product.location_id = p_location_id
      and coalesce(product.is_active, true)
      and requested.quantity <= product.product_quantity
  )
  select
    count(*),
    jsonb_agg(
      jsonb_build_object(
        'product_id', scoped.id,
        'product_name', scoped.product_name,
        'quantity', scoped.quantity,
        'unit', coalesce(nullif(trim(scoped.unit), ''), 'pcs'),
        'unit_price', scoped.product_price,
        'line_total', round(scoped.product_price * scoped.quantity, 2)
      ) order by scoped.id
    ),
    round(sum(scoped.product_price * scoped.quantity), 2)
  into v_matched_count, v_items, v_subtotal
  from scoped;

  if v_matched_count <> v_requested_count then
    raise exception 'A cart item is unavailable or exceeds current stock';
  end if;

  v_subtotal := coalesce(v_subtotal, 0);
  v_discount := round(case v_mode
    when 'percentage' then v_subtotal * (v_value / 100)
    else v_value
  end, 2);
  if v_discount > v_subtotal then
    raise exception 'Discount cannot exceed subtotal';
  end if;
  v_effective := case when v_subtotal <= 0 then 0
    else round((v_discount / v_subtotal) * 100, 6) end;
  v_fingerprint := encode(extensions.digest(convert_to(
    jsonb_build_object(
      'items', v_items,
      'subtotal', v_subtotal,
      'discount_mode', v_mode,
      'discount_value', v_value,
      'discount_amount', v_discount,
      'effective_percentage', v_effective,
      'checkout_token', trim(p_checkout_token)
    )::text,
    'UTF8'
  ), 'sha256'), 'hex');

  return query select v_items, v_subtotal, v_discount, v_effective,
    v_fingerprint;
end;
$$;

create or replace function public.create_customer_order_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_snapshot record;
  v_request public.approval_requests;
  v_order public.orders;
  v_limit numeric;
  v_requires_approval boolean;
  v_expected_total numeric;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Checkout session is invalid or expired'; end if;
  if v_profile.role not in ('admin', 'staff', 'cashier') then
    raise exception 'This account cannot create orders';
  end if;
  if v_profile.role <> 'admin' and exists (
    select 1 from jsonb_array_elements(p_items) entry
    where entry.value ? 'unit_price'
  ) then
    raise exception 'Only the owner can change prices';
  end if;

  select * into v_snapshot
  from private.discount_cart_snapshot_v1(
    v_profile.location_id, p_items, p_discount_mode, p_discount_value,
    p_discount_reason, p_checkout_token
  );
  v_expected_total := v_snapshot.subtotal_amount - v_snapshot.discount_amount;
  if abs(round(coalesce(p_discount_amount, 0), 2)
      - v_snapshot.discount_amount) > 0.01
      or abs(round(coalesce(p_total_amount, 0), 2)
      - v_expected_total) > 0.01 then
    raise exception 'Cart pricing changed. Review the discount and try again';
  end if;

  select coalesce(settings.cashier_auto_approved_discount_limit_pct, 10)
    into v_limit
  from public.store_settings settings
  where settings.location_id = v_profile.location_id;
  v_limit := coalesce(v_limit, 10);
  v_requires_approval := v_profile.role <> 'admin'
    and v_snapshot.effective_percentage > v_limit;

  if v_requires_approval then
    if p_discount_approval_request_id is null then
      raise exception 'Admin approval is required for this discount';
    end if;
    select request.* into v_request
    from public.approval_requests request
    where request.id = p_discount_approval_request_id
    for update;
    if not found
        or v_request.request_type <> 'discount'
        or v_request.status <> 'approved'
        or v_request.location_id <> v_profile.location_id
        or v_request.requested_by_id <> v_profile.profile_id
        or v_request.used_at is not null
        or v_request.checkout_token <> trim(p_checkout_token)
        or v_request.cart_fingerprint <> v_snapshot.cart_fingerprint
        or v_request.discount_mode <> lower(trim(p_discount_mode))
        or v_request.discount_value <> p_discount_value
        or v_request.discount_amount <> v_snapshot.discount_amount
        or v_request.subtotal_amount <> v_snapshot.subtotal_amount
        or coalesce(trim(v_request.reason), '') <>
          coalesce(trim(p_discount_reason), '') then
      raise exception 'Discount approval does not match the current checkout';
    end if;
  end if;

  insert into public.orders (
    location_id, status, total_amount, discount_amount, payment_mode,
    cash_given, change_amount, items, created_by, created_by_id,
    created_by_name, assigned_helper_id, assigned_helper_name, assigned_at,
    assigned_by_admin_id, assigned_by_admin_name,
    discount_approval_request_id
  ) values (
    v_profile.location_id,
    case when coalesce(p_solo_handled, false)
      then 'solo_picking' else 'pending' end,
    v_expected_total, v_snapshot.discount_amount,
    coalesce(nullif(trim(p_payment_mode), ''), 'Cash'),
    p_cash_given, p_change_amount, v_snapshot.normalized_items,
    v_profile.profile_id, v_profile.profile_id::text,
    v_profile.profile_name,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_helper_id end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_helper_name end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_at end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_by_admin_id end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_by_admin_name end,
    case when v_requires_approval then p_discount_approval_request_id
      else null end
  ) returning * into v_order;

  if v_requires_approval then
    update public.approval_requests
    set used_at = now(), used_order_id = v_order.id
    where id = v_request.id;
  end if;

  return to_jsonb(v_order);
end;
$$;

create or replace function public.create_customer_order_v2(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_snapshot record;
  v_request public.approval_requests;
  v_order public.orders;
  v_item record;
  v_new_quantity numeric;
  v_limit numeric;
  v_requires_approval boolean;
  v_expected_total numeric;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Checkout session is invalid or expired'; end if;
  if v_profile.role not in ('admin', 'staff', 'cashier') then
    raise exception 'This account cannot create orders';
  end if;
  if v_profile.role <> 'admin' and exists (
    select 1 from jsonb_array_elements(p_items) entry
    where entry.value ? 'unit_price'
  ) then
    raise exception 'Only the owner can change prices';
  end if;
  if lower(trim(coalesce(p_payment_mode, ''))) = 'gcash' and exists (
    select 1 from public.store_settings settings
    where settings.location_id = v_profile.location_id
      and settings.gcash_enabled = false
  ) then
    raise exception 'GCash payments are disabled for this store';
  end if;
  if length(trim(coalesce(p_checkout_token, ''))) < 16 then
    raise exception 'checkout_operation_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'checkout:' || trim(p_checkout_token),
    0
  ));
  select customer_order.* into v_order
  from public.orders customer_order
  where customer_order.checkout_operation_id = trim(p_checkout_token);
  if found then
    if v_order.location_id is distinct from v_profile.location_id
        or v_order.created_by is distinct from v_profile.profile_id then
      raise exception 'checkout_operation_conflict';
    end if;
    return to_jsonb(v_order);
  end if;

  perform product.id
  from public.products product
  join (
    select distinct (entry.value ->> 'product_id')::uuid as product_id
    from jsonb_array_elements(p_items) entry
  ) requested on requested.product_id = product.id
  where product.location_id = v_profile.location_id
  order by product.id
  for update of product;

  begin
    select * into v_snapshot
    from private.discount_cart_snapshot_v1(
      v_profile.location_id, p_items, p_discount_mode, p_discount_value,
      p_discount_reason, p_checkout_token
    );
  exception when others then
    if sqlerrm = 'A cart item is unavailable or exceeds current stock' then
      raise exception 'checkout_inventory_changed';
    end if;
    raise;
  end;

  v_expected_total := v_snapshot.subtotal_amount - v_snapshot.discount_amount;
  if abs(round(coalesce(p_discount_amount, 0), 2)
      - v_snapshot.discount_amount) > 0.01
      or abs(round(coalesce(p_total_amount, 0), 2)
      - v_expected_total) > 0.01 then
    raise exception 'Cart pricing changed. Review the discount and try again';
  end if;

  select coalesce(cashier.cashier_discount_limit_pct,
                  settings.cashier_auto_approved_discount_limit_pct, 10)
    into v_limit
  from public.profiles cashier
  left join public.store_settings settings
    on settings.location_id = cashier.location_id
  where cashier.id = v_profile.profile_id;
  v_limit := coalesce(v_limit, 10);
  v_requires_approval := v_profile.role <> 'admin'
    and v_snapshot.effective_percentage > v_limit;

  if v_requires_approval then
    if p_discount_approval_request_id is null then
      raise exception 'Admin approval is required for this discount';
    end if;
    select request.* into v_request
    from public.approval_requests request
    where request.id = p_discount_approval_request_id
    for update;
    if not found
        or v_request.request_type <> 'discount'
        or v_request.status <> 'approved'
        or v_request.location_id <> v_profile.location_id
        or v_request.requested_by_id <> v_profile.profile_id
        or v_request.used_at is not null
        or v_request.checkout_token <> trim(p_checkout_token)
        or v_request.cart_fingerprint <> v_snapshot.cart_fingerprint
        or v_request.discount_mode <> lower(trim(p_discount_mode))
        or v_request.discount_value <> p_discount_value
        or v_request.discount_amount <> v_snapshot.discount_amount
        or v_request.subtotal_amount <> v_snapshot.subtotal_amount
        or coalesce(trim(v_request.reason), '') <>
          coalesce(trim(p_discount_reason), '') then
      raise exception 'Discount approval does not match the current checkout';
    end if;
  end if;

  insert into public.orders (
    location_id, status, total_amount, discount_amount, payment_mode,
    cash_given, change_amount, items, created_by, created_by_id,
    created_by_name, assigned_helper_id, assigned_helper_name, assigned_at,
    assigned_by_admin_id, assigned_by_admin_name,
    discount_approval_request_id, checkout_operation_id
  ) values (
    v_profile.location_id,
    case when coalesce(p_solo_handled, false)
      then 'solo_picking' else 'pending' end,
    v_expected_total, v_snapshot.discount_amount,
    coalesce(nullif(trim(p_payment_mode), ''), 'Cash'),
    p_cash_given, p_change_amount, v_snapshot.normalized_items,
    v_profile.profile_id, v_profile.profile_id::text,
    v_profile.profile_name,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_helper_id end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_helper_name end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_at end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_by_admin_id end,
    case when coalesce(p_solo_handled, false) then null
      else p_assigned_by_admin_name end,
    case when v_requires_approval then p_discount_approval_request_id
      else null end,
    trim(p_checkout_token)
  ) returning * into v_order;

  for v_item in
    select
      (entry.value ->> 'product_id')::uuid as product_id,
      (entry.value ->> 'quantity')::numeric as quantity
    from jsonb_array_elements(v_snapshot.normalized_items) entry
    order by (entry.value ->> 'product_id')::uuid
  loop
    update public.products product
    set product_quantity = product.product_quantity - v_item.quantity
    where product.id = v_item.product_id
      and product.location_id = v_profile.location_id
    returning product.product_quantity into v_new_quantity;
    if not found then raise exception 'checkout_inventory_changed'; end if;

    insert into public.transaction_history (
      product_id, transaction_type, quantity_change, new_quantity,
      location_id, user_id, user_name, operation_id, operation_scope
    ) values (
      v_item.product_id, 'checkout', -v_item.quantity, v_new_quantity,
      v_profile.location_id, v_profile.profile_id, v_profile.profile_name,
      trim(p_checkout_token), 'checkout'
    );
  end loop;

  if v_requires_approval then
    update public.approval_requests
    set used_at = now(), used_order_id = v_order.id
    where id = v_request.id;
  end if;

  return to_jsonb(v_order);
end;
$$;
