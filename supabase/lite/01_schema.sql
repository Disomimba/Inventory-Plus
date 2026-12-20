-- Inventory Plus Lite: database structure (tables, functions, triggers,
-- row-level security, grants). Copied from Inventory Plus v3 with
-- pg_dump --schema-only on 2026-12-20: no store data.
-- Supabase already creates the public schema and the supabase_admin
-- default privileges, so those lines were removed.
--
-- PostgreSQL database dump
--


-- Dumped from database version 17.6
-- Dumped by pg_dump version 17.12

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: private; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA private;


--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--



--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--



--
-- Name: acknowledge_initial_forecast_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.acknowledge_initial_forecast_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
 UPDATE private.forecast_input_revisions SET initial_forecast_pending=false
 WHERE location_id=NEW.location_id AND product_id=NEW.product_id AND initial_forecast_pending;
 RETURN NEW;
END $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: approval_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.approval_requests (
    id uuid DEFAULT extensions.gen_random_uuid() NOT NULL,
    location_id uuid NOT NULL,
    request_type text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    requested_by_id bigint NOT NULL,
    requested_by_name text NOT NULL,
    requested_by_role text NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    reviewed_by_id bigint,
    reviewed_by_name text,
    reviewed_at timestamp with time zone,
    product_id uuid,
    product_name text,
    product_sku text DEFAULT ''::text,
    unit text DEFAULT 'pcs'::text,
    requested_quantity numeric,
    stock_at_request numeric,
    reason text,
    note text,
    review_note text,
    transaction_id uuid,
    proof_storage_path text,
    proof_file_name text,
    proof_mime_type text,
    discount_mode text,
    discount_value numeric,
    discount_amount numeric,
    discount_effective_percentage numeric,
    subtotal_amount numeric,
    cart_fingerprint text,
    checkout_token text,
    used_at timestamp with time zone,
    used_order_id uuid,
    cart_items jsonb,
    submission_operation_id text,
    CONSTRAINT approval_request_discount_fields_check CHECK (((request_type <> 'discount'::text) OR ((discount_mode = ANY (ARRAY['percentage'::text, 'amount'::text])) AND (discount_value IS NOT NULL) AND (discount_value >= (0)::numeric) AND (discount_amount IS NOT NULL) AND (discount_amount >= (0)::numeric) AND (discount_effective_percentage IS NOT NULL) AND (discount_effective_percentage >= (0)::numeric) AND (discount_effective_percentage <= (100)::numeric) AND (subtotal_amount IS NOT NULL) AND (subtotal_amount >= (0)::numeric) AND ((cart_items IS NULL) OR ((jsonb_typeof(cart_items) = 'array'::text) AND (jsonb_array_length(cart_items) > 0))) AND (cart_fingerprint IS NOT NULL) AND (checkout_token IS NOT NULL) AND (NULLIF(TRIM(BOTH FROM reason), ''::text) IS NOT NULL)))),
    CONSTRAINT approval_request_inventory_fields_check CHECK (((request_type = 'discount'::text) OR ((product_id IS NOT NULL) AND (product_name IS NOT NULL) AND (product_sku IS NOT NULL) AND (unit IS NOT NULL) AND (requested_quantity IS NOT NULL) AND (requested_quantity > (0)::numeric) AND (stock_at_request IS NOT NULL) AND (stock_at_request >= (0)::numeric)))),
    CONSTRAINT approval_request_write_off_reason CHECK (((request_type <> 'write_off'::text) OR (NULLIF(TRIM(BOTH FROM reason), ''::text) IS NOT NULL))),
    CONSTRAINT approval_requests_request_type_check CHECK ((request_type = ANY (ARRAY['restock'::text, 'write_off'::text, 'discount'::text]))),
    CONSTRAINT approval_requests_requested_by_role_check CHECK ((requested_by_role = ANY (ARRAY['helper'::text, 'bodegero'::text, 'staff'::text, 'cashier'::text]))),
    CONSTRAINT approval_requests_requested_quantity_check CHECK ((requested_quantity > (0)::numeric)),
    CONSTRAINT approval_requests_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT approval_requests_stock_at_request_check CHECK ((stock_at_request >= (0)::numeric))
);


--
-- Name: approval_request_json_v1(public.approval_requests); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.approval_request_json_v1(p_request public.approval_requests) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
  select jsonb_build_object(
    'id', p_request.id,
    'location_id', p_request.location_id,
    'location_name', (
      select location.location_name
      from public.locations location
      where location.id = p_request.location_id
    ),
    'request_type', p_request.request_type,
    'status', p_request.status,
    'requested_by_id', p_request.requested_by_id,
    'requested_by_name', p_request.requested_by_name,
    'requested_by_role', p_request.requested_by_role,
    'requested_at', p_request.requested_at,
    'reviewed_by_id', p_request.reviewed_by_id,
    'reviewed_by_name', p_request.reviewed_by_name,
    'reviewed_at', p_request.reviewed_at,
    'product_id', p_request.product_id,
    'product_name', p_request.product_name,
    'product_sku', p_request.product_sku,
    'unit', p_request.unit,
    'requested_quantity', p_request.requested_quantity,
    'stock_at_request', p_request.stock_at_request,
    'current_stock', case when p_request.product_id is null then null else (
      select product.product_quantity
      from public.products product
      where product.id = p_request.product_id
        and product.location_id = p_request.location_id
    ) end,
    'reason', p_request.reason,
    'note', p_request.note,
    'review_note', p_request.review_note,
    'transaction_id', p_request.transaction_id,
    'proof_storage_path', to_jsonb(p_request) ->> 'proof_storage_path',
    'proof_file_name', to_jsonb(p_request) ->> 'proof_file_name',
    'proof_mime_type', to_jsonb(p_request) ->> 'proof_mime_type',
    'discount_mode', p_request.discount_mode,
    'discount_value', p_request.discount_value,
    'discount_amount', p_request.discount_amount,
    'discount_effective_percentage',
      p_request.discount_effective_percentage,
    'subtotal_amount', p_request.subtotal_amount,
    'cart_items', p_request.cart_items,
    'cart_fingerprint', p_request.cart_fingerprint,
    'checkout_token', p_request.checkout_token,
    'used_at', p_request.used_at,
    'used_order_id', p_request.used_order_id
  )
$$;


--
-- Name: assert_completed_order_snapshot_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.assert_completed_order_snapshot_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $_$
declare
  v_item jsonb;
  v_product_id text;
  v_quantity text;
begin
  if lower(trim(coalesce(new.status, ''))) <> 'completed' then
    return new;
  end if;
  if new.completed_at is null then
    raise exception 'completed_order_timestamp_required';
  end if;
  if jsonb_typeof(new.items) is distinct from 'array'
      or jsonb_array_length(new.items) = 0 then
    raise exception 'order_item_snapshot_invalid';
  end if;

  for v_item in select value from jsonb_array_elements(new.items)
  loop
    v_product_id := coalesce(
      v_item ->> 'product_id', v_item ->> 'productId', '');
    v_quantity := coalesce(v_item ->> 'quantity', '');
    if v_product_id
        !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
        or v_quantity !~ '^[0-9]+([.][0-9]+)?$' then
      raise exception 'order_item_snapshot_invalid';
    end if;
    if v_quantity::numeric <= 0 then
      raise exception 'order_item_snapshot_invalid';
    end if;
  end loop;
  return new;
end;
$_$;


--
-- Name: assert_successful_forecast_job_has_result_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.assert_successful_forecast_job_has_result_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private'
    AS $$
BEGIN
    IF NEW.status = 'succeeded'
       AND NOT EXISTS (
           SELECT 1
             FROM private.forecast_execution_results r
            WHERE r.job_id = NEW.id
       ) THEN
        RAISE EXCEPTION 'successful forecast job requires a persisted result bundle'
            USING ERRCODE = '23514';
    END IF;

    RETURN NULL;
END;
$$;


--
-- Name: assign_order_loading_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.assign_order_loading_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_has_heavy boolean;
  v_has_light boolean;
  v_bodegero record;
  v_item_count integer;
begin
  v_item_count := jsonb_array_length(new.items);
  select jsonb_agg(
    item.value || jsonb_build_object(
      'requires_loading', coalesce(product.requires_loading, false),
      'heavy_verified', false
    ) order by item.position
  ) into new.items
  from jsonb_array_elements(new.items) with ordinality item(value, position)
  join public.products product
    on product.id = (item.value ->> 'product_id')::uuid
   and product.location_id = new.location_id;
  if new.items is null or jsonb_array_length(new.items) <> v_item_count then
    raise exception 'order_items_invalid';
  end if;

  select coalesce(bool_or((item ->> 'requires_loading')::boolean), false),
         coalesce(bool_or(not (item ->> 'requires_loading')::boolean), false)
    into v_has_heavy, v_has_light
  from jsonb_array_elements(new.items) item;
  if not v_has_light then
    new.assigned_helper_id := null;
    new.assigned_helper_name := null;
    new.assigned_at := null;
  end if;
  if not v_has_heavy then return new; end if;

  perform pg_advisory_xact_lock(
    hashtextextended('bodegero-assign:' || new.location_id::text, 0)
  );

  select profile.id, profile.name into v_bodegero
  from public.profiles profile
  join public.staff_presence presence
    on presence.user_id = profile.id::text
   and presence.location_id = new.location_id::text
   and lower(presence.user_role) = 'bodegero'
   and presence.is_online = true
   and presence.logged_out_at is null
   and presence.last_seen_at >= now() - interval '2 minutes'
  left join lateral (
    select count(*) as active_count
    from public.orders work
    where work.location_id = new.location_id
      and work.assigned_bodegero_id = profile.id::text
      and work.status in ('pending', 'solo_picking')
  ) workload on true
  where profile.location_id = new.location_id
    and profile.role = 'bodegero'
    and profile.is_active
  order by workload.active_count, profile.id
  limit 1;
  if found then
    new.assigned_bodegero_id := v_bodegero.id::text;
    new.assigned_bodegero_name := v_bodegero.name;
  end if;
  return new;
end;
$$;


--
-- Name: auth_rate_limit_is_blocked_v1(text, bytea); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.auth_rate_limit_is_blocked_v1(p_action_type text, p_subject_key_hash bytea) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'pg_temp'
    AS $$
declare
  v_now timestamptz := clock_timestamp();
  v_blocked_until timestamptz;
begin
  if p_action_type not in ('login', 'current_password')
      or p_subject_key_hash is null
      or octet_length(p_subject_key_hash) <> 32 then
    raise exception 'auth_rate_limit_key_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'auth-rate-limit:' || p_action_type || ':' ||
      encode(p_subject_key_hash, 'hex'),
    0
  ));

  select limiter.blocked_until
    into v_blocked_until
  from private.auth_rate_limits limiter
  where limiter.action_type = p_action_type
    and limiter.subject_key_hash = p_subject_key_hash
  for update;

  if not found or v_blocked_until is null then
    return false;
  end if;
  if v_blocked_until > v_now then
    return true;
  end if;

  update private.auth_rate_limits limiter
  set window_started_at = v_now,
      attempt_count = 0,
      blocked_until = null
  where limiter.action_type = p_action_type
    and limiter.subject_key_hash = p_subject_key_hash;
  return false;
end;
$$;


--
-- Name: auth_rate_limit_retry_after_seconds_v1(text, bytea); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.auth_rate_limit_retry_after_seconds_v1(p_action_type text, p_subject_key_hash bytea) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'pg_temp'
    AS $$
declare
  v_now timestamptz := clock_timestamp();
  v_blocked_until timestamptz;
  v_retry_after_seconds integer;
begin
  if p_action_type not in ('login', 'current_password')
      or p_subject_key_hash is null
      or octet_length(p_subject_key_hash) <> 32 then
    raise exception 'auth_rate_limit_key_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'auth-rate-limit:' || p_action_type || ':' ||
      encode(p_subject_key_hash, 'hex'),
    0
  ));

  select limiter.blocked_until
    into v_blocked_until
  from private.auth_rate_limits limiter
  where limiter.action_type = p_action_type
    and limiter.subject_key_hash = p_subject_key_hash
  for update;

  if not found or v_blocked_until is null then
    return 0;
  end if;

  -- An active block is read-only here. Its persisted deadline is never
  -- replaced or extended by another login attempt.
  v_retry_after_seconds := greatest(
    0,
    ceil(extract(epoch from (v_blocked_until - v_now)))::integer
  );

  if v_retry_after_seconds = 0 then
    update private.auth_rate_limits limiter
    set window_started_at = v_now,
        attempt_count = 0,
        blocked_until = null
    where limiter.action_type = p_action_type
      and limiter.subject_key_hash = p_subject_key_hash;
    return 0;
  end if;

  return v_retry_after_seconds;
end;
$$;


--
-- Name: create_order_tracking_link_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.create_order_tracking_link_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
begin
  insert into private.order_tracking_links (order_id)
  values (new.id)
  on conflict (order_id) do nothing;
  return new;
end;
$$;


--
-- Name: discount_cart_snapshot_v1(uuid, jsonb, text, numeric, text); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_checkout_token text) RETURNS TABLE(normalized_items jsonb, subtotal_amount numeric, discount_amount numeric, effective_percentage numeric, cart_fingerprint text)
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
      (entry.value ->> 'quantity')::numeric as quantity
    from jsonb_array_elements(p_items) entry
  )
  select count(*), count(distinct product_id), bool_and(quantity > 0)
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
      (entry.value ->> 'quantity')::numeric as quantity
    from jsonb_array_elements(p_items) entry
  ), scoped as (
    select product.id,
      case when nullif(trim(product.color), '') is null
        then product.product_name
        else product.product_name || ' · ' || trim(product.color)
      end as product_name, product.unit,
      product.product_price, requested.quantity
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


--
-- Name: discount_cart_snapshot_v1(uuid, jsonb, text, numeric, text, text); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text) RETURNS TABLE(normalized_items jsonb, subtotal_amount numeric, discount_amount numeric, effective_percentage numeric, cart_fingerprint text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
  select * from private.discount_cart_snapshot_v1(
    p_location_id, p_items, p_discount_mode, p_discount_value,
    p_checkout_token
  )
$$;


--
-- Name: forecast_defense_certify_actuals_v1(jsonb, text, boolean); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.forecast_defense_certify_actuals_v1(p_expected_counts jsonb, p_source_reference text, p_confirm_complete boolean) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'private'
    AS $_$
DECLARE
 v_loc constant uuid := '11111111-1111-1111-1111-111111111111';
 v_run constant text := 'receipt-backtest-2026-10-27';
 v_hash constant text := 'e0d6373f0e424a310db11c97df5621557dced2bc53e4bd6dbccb4c57d9e050f0';
 v_start constant date := DATE '2026-10-27';
 v_days integer; v_end date; v_cache jsonb; v_actual jsonb; v_coverage jsonb; v_payload jsonb; v_old jsonb; v_day date;
 v_training text;
BEGIN
 IF p_confirm_complete IS DISTINCT FROM true OR coalesce(length(trim(p_source_reference)),0)<12 OR jsonb_typeof(p_expected_counts) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'STOP: independently reconcile source receipts and explicitly confirm complete coverage'; END IF;
 SELECT count(*) INTO v_days FROM jsonb_each(p_expected_counts);
 IF v_days NOT IN (14,28) THEN RAISE EXCEPTION 'STOP: enter all 14 or all 28 independently verified daily receipt counts'; END IF;
 v_end := v_start+v_days-1;
 IF EXISTS(SELECT 1 FROM generate_series(0,v_days-1) g WHERE NOT (p_expected_counts ? (v_start+g)::text) OR coalesce(p_expected_counts->>(v_start+g)::text,'') !~ '^[0-9]+$') THEN RAISE EXCEPTION 'STOP: coverage must be a contiguous prefix with explicit nonnegative counts'; END IF;
 LOCK TABLE public.orders,public.order_history,public.products IN SHARE MODE;
 LOCK TABLE private.forecast_defense_actual_snapshots_v1 IN SHARE ROW EXCLUSIVE MODE;
 SELECT payload INTO STRICT v_cache FROM private.forecast_defense_frozen_payload_v1 WHERE run_key=v_run AND location_id=v_loc AND prediction_sha256=v_hash;
 IF jsonb_array_length(v_cache->'records')<>416 THEN RAISE EXCEPTION 'STOP: frozen scope mismatch'; END IF;
 SELECT encode(sha256(convert_to(jsonb_agg(CASE WHEN d.product_id='e06eb745-168e-4a7a-9731-025e61968d7d'::uuid AND d.product_name='Custom Paint' THEN jsonb_set(to_jsonb(d),'{product_name}',to_jsonb('PAINT TIMPLA'::text)) ELSE to_jsonb(d) END ORDER BY location_id,business_date,product_id,unit)::text,'UTF8')),'hex') INTO v_training FROM private.forecast_defense_daily_demand_v1 d WHERE business_date BETWEEN DATE '2026-10-13' AND DATE '2026-10-26';
 IF v_training IS DISTINCT FROM '43f6c58eff5af6c241d2b3e32103debc6d229c7b9b33e5ec51dcdc1bc87af051' THEN RAISE EXCEPTION 'STOP: training fingerprint changed; investigate before evaluation'; END IF;
 -- Reject invalid/missing order snapshots and incomplete line identifiers. Returned/cancelled orders are not completed sales.
 IF EXISTS (SELECT 1 FROM public.order_history h LEFT JOIN public.orders o ON o.id::text=h.order_id AND o.location_id=h.location_id WHERE h.location_id=v_loc AND (h.completed_at AT TIME ZONE 'Asia/Manila')::date BETWEEN v_start AND v_end AND lower(trim(h.status))='completed' AND (h.returned_at IS NOT NULL OR o.id IS NULL OR lower(trim(o.status)) IS DISTINCT FROM 'completed' OR o.completed_at IS DISTINCT FROM h.completed_at OR o.items::jsonb IS DISTINCT FROM h.items::jsonb OR jsonb_typeof(h.items::jsonb) IS DISTINCT FROM 'array' OR jsonb_array_length(h.items::jsonb)=0)) THEN RAISE EXCEPTION 'STOP: completed receipt/order snapshot mismatch'; END IF;
 IF EXISTS (SELECT 1 FROM public.orders o WHERE o.location_id=v_loc AND (o.completed_at AT TIME ZONE 'Asia/Manila')::date BETWEEN v_start AND v_end AND lower(trim(o.status))='completed' AND NOT EXISTS(SELECT 1 FROM public.order_history h WHERE h.location_id=o.location_id AND h.order_id=o.id::text AND lower(trim(h.status))='completed' AND h.completed_at=o.completed_at)) THEN RAISE EXCEPTION 'STOP: missing completed order history'; END IF;
 IF EXISTS (SELECT 1 FROM public.order_history h CROSS JOIN LATERAL jsonb_array_elements(h.items::jsonb) i LEFT JOIN public.products p ON p.location_id=v_loc AND p.id::text=coalesce(i->>'product_id',i->>'productId') WHERE h.location_id=v_loc AND (h.completed_at AT TIME ZONE 'Asia/Manila')::date BETWEEN v_start AND v_end AND lower(trim(h.status))='completed' AND (p.id IS NULL OR coalesce(i->>'quantity','') !~ '^[0-9]+(\.[0-9]+)?$' OR CASE WHEN coalesce(i->>'quantity','') ~ '^[0-9]+(\.[0-9]+)?$' THEN (i->>'quantity')::numeric<=0 ELSE true END OR nullif(trim(i->>'unit'),'') IS NULL OR lower(trim(i->>'unit')) IS DISTINCT FROM lower(trim(p.unit)))) THEN RAISE EXCEPTION 'STOP: unmapped receipt line, invalid quantity, or unit mismatch'; END IF;
 -- Digest includes receipt ID, completion date/time and item snapshots (not current catalog names).
 WITH days AS (SELECT v_start+g AS business_date FROM generate_series(0,v_days-1) g), receipts AS (
 SELECT h.order_id,h.completed_at,h.items::jsonb items,(h.completed_at AT TIME ZONE 'Asia/Manila')::date AS business_date FROM public.order_history h WHERE h.location_id=v_loc AND lower(trim(h.status))='completed' AND h.returned_at IS NULL AND (h.completed_at AT TIME ZONE 'Asia/Manila')::date BETWEEN v_start AND v_end
 ), counts AS (SELECT days.business_date,count(r.order_id) n,encode(sha256(convert_to(coalesce(jsonb_agg(jsonb_build_object('order_id',r.order_id,'completed_at',r.completed_at,'items',r.items) ORDER BY r.order_id) FILTER(WHERE r.order_id IS NOT NULL),'[]'::jsonb)::text,'UTF8')),'hex') digest FROM days LEFT JOIN receipts r USING(business_date) GROUP BY days.business_date)
 SELECT jsonb_agg(jsonb_build_object('date',business_date,'receipt_count',n,'receipt_sha256',digest) ORDER BY business_date) INTO v_coverage FROM counts;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(v_coverage) x WHERE (x->>'receipt_count')::numeric IS DISTINCT FROM (p_expected_counts->>(x->>'date'))::numeric) THEN RAISE EXCEPTION 'STOP: imported counts do not match independent source counts'; END IF;
 -- Validate frozen inventory unit independently of current catalog. Only the frozen cohort is scored.
 IF EXISTS (SELECT 1 FROM public.order_history h CROSS JOIN LATERAL jsonb_array_elements(h.items::jsonb) i JOIN (SELECT DISTINCT x->>'product_id' id,x->>'unit' unit FROM jsonb_array_elements(v_cache->'records') x) c ON c.id=coalesce(i->>'product_id',i->>'productId') WHERE h.location_id=v_loc AND lower(trim(h.status))='completed' AND (h.completed_at AT TIME ZONE 'Asia/Manila')::date BETWEEN v_start AND v_end AND lower(trim(i->>'unit')) IS DISTINCT FROM lower(trim(c.unit))) THEN RAISE EXCEPTION 'STOP: frozen inventory unit mismatch'; END IF;
 WITH c AS (SELECT DISTINCT x->>'product_id' id,x->>'unit' unit FROM jsonb_array_elements(v_cache->'records') x), days AS (SELECT v_start+g AS business_date FROM generate_series(0,v_days-1) g), sales AS (
 SELECT coalesce(i->>'product_id',i->>'productId') id,(h.completed_at AT TIME ZONE 'Asia/Manila')::date AS business_date,sum((i->>'quantity')::numeric) qty FROM public.order_history h CROSS JOIN LATERAL jsonb_array_elements(h.items::jsonb) i WHERE h.location_id=v_loc AND lower(trim(h.status))='completed' AND h.returned_at IS NULL AND (h.completed_at AT TIME ZONE 'Asia/Manila')::date BETWEEN v_start AND v_end GROUP BY 1,2
 ), series AS (SELECT c.id,c.unit,jsonb_agg(jsonb_build_object('date',days.business_date,'quantity',coalesce(s.qty,0)) ORDER BY days.business_date) points FROM c CROSS JOIN days LEFT JOIN sales s ON s.id=c.id AND s.business_date=days.business_date GROUP BY c.id,c.unit)
 SELECT jsonb_object_agg(id,jsonb_build_object('unit',unit,'points',points)) INTO v_actual FROM series;
 IF (SELECT count(*) FROM jsonb_each(v_actual))<>104 THEN RAISE EXCEPTION 'STOP: invalid product coverage'; END IF;
 v_payload:=jsonb_build_object('run_key',v_run,'prediction_sha256',v_hash,'verified_days',v_days,'coverage',v_coverage,'actual_by_product',v_actual,'source_reference',p_source_reference,'basis','independently attested complete recorded receipt days; stock availability unknown');
 -- An extension may not silently change earlier certified receipts or the earlier actual series.
 FOR v_old IN SELECT payload FROM private.forecast_defense_actual_snapshots_v1 WHERE run_key=v_run LOOP
  IF (v_old->>'verified_days')::int>v_days THEN RAISE EXCEPTION 'STOP: cannot reduce certified coverage'; END IF;
  IF EXISTS(SELECT 1 FROM jsonb_array_elements(v_old->'coverage') WITH ORDINALITY old(x,n) WHERE old.x IS DISTINCT FROM v_coverage->((old.n-1)::int)) THEN RAISE EXCEPTION 'STOP: previously certified receipt snapshot changed'; END IF;
  IF (v_old->>'verified_days')::int=v_days THEN RETURN jsonb_build_object('status','already_certified','verified_days',v_days,'prediction_sha256',v_hash); END IF;
 END LOOP;
 INSERT INTO private.forecast_defense_actual_snapshots_v1(run_key,location_id,prediction_sha256,verified_days,source_reference,payload) VALUES(v_run,v_loc,v_hash,v_days,p_source_reference,v_payload);
 RETURN jsonb_build_object('status','certified','verified_days',v_days,'products',104,'prediction_sha256',v_hash);
END $_$;


--
-- Name: forecast_maintenance_scope_v1(uuid); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.forecast_maintenance_scope_v1(p_location_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
 IF p_location_id IS DISTINCT FROM '11111111-1111-1111-1111-111111111111'::uuid THEN
  RAISE EXCEPTION 'Maintenance location is not allowed' USING ERRCODE = '42501';
 END IF;
END $$;


--
-- Name: forecast_order_demand_contributions_v1(uuid, text, jsonb, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.forecast_order_demand_contributions_v1(p_location_id uuid, p_status text, p_items jsonb, p_completed_at timestamp with time zone, p_returned_at timestamp with time zone) RETURNS TABLE(location_id uuid, product_id uuid, business_date date, unit text, product_name text, total_quantity numeric)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'private'
    AS $$
    SELECT
        p_location_id,
        coalesce(
            item.value ->> 'product_id',
            item.value ->> 'productId'
        )::uuid,
        (p_completed_at AT TIME ZONE 'Asia/Manila')::date,
        coalesce(nullif(btrim(item.value ->> 'unit'), ''), 'pcs'),
        max(coalesce(
            nullif(btrim(item.value ->> 'product_name'), ''),
            nullif(btrim(item.value ->> 'productName'), ''),
            'Unknown product'
        )),
        sum((item.value ->> 'quantity')::numeric)
    FROM jsonb_array_elements(
        CASE
            WHEN lower(btrim(coalesce(p_status, ''))) = 'completed'
             AND p_completed_at IS NOT NULL
             AND p_returned_at IS NULL
             AND jsonb_typeof(p_items) = 'array'
                THEN p_items
            ELSE '[]'::jsonb
        END
    ) AS item(value)
    GROUP BY
        coalesce(
            item.value ->> 'product_id',
            item.value ->> 'productId'
        )::uuid,
        (p_completed_at AT TIME ZONE 'Asia/Manila')::date,
        coalesce(nullif(btrim(item.value ->> 'unit'), ''), 'pcs');
$$;


--
-- Name: guard_forecast_recovery_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.guard_forecast_recovery_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE parent private.forecast_jobs%ROWTYPE;
BEGIN
 IF TG_OP='UPDATE' THEN
  IF ROW(NEW.recovery_generation,NEW.recovery_parent_id,NEW.recovery_approval_id,NEW.recovery_operator_id,NEW.recovery_reason)
   IS DISTINCT FROM ROW(OLD.recovery_generation,OLD.recovery_parent_id,OLD.recovery_approval_id,OLD.recovery_operator_id,OLD.recovery_reason) THEN
   RAISE EXCEPTION 'Recovery audit is immutable' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
 END IF;
 IF NEW.recovery_generation=0 THEN RETURN NEW; END IF;
 SELECT * INTO parent FROM private.forecast_jobs WHERE id=NEW.recovery_parent_id FOR UPDATE;
 IF NOT FOUND OR parent.status<>'failed' OR NEW.recovery_generation<>parent.recovery_generation+1
 OR ROW(NEW.location_id,NEW.product_id,NEW.requested_model_key,NEW.requested_model_version,NEW.requested_model_config_digest,NEW.requested_implementation_digest,NEW.horizon_days,NEW.history_window_days,NEW.as_of_at,NEW.as_of_business_date,NEW.sales_revision,NEW.product_revision,NEW.request_input_digest)
 IS DISTINCT FROM ROW(parent.location_id,parent.product_id,parent.requested_model_key,parent.requested_model_version,parent.requested_model_config_digest,parent.requested_implementation_digest,parent.horizon_days,parent.history_window_days,parent.as_of_at,parent.as_of_business_date,parent.sales_revision,parent.product_revision,parent.request_input_digest) THEN
  RAISE EXCEPTION 'Recovery must preserve failed parent identity' USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END $$;


--
-- Name: historical_preliminary_evidence_v1(jsonb, date, text, numeric); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.historical_preliminary_evidence_v1(p_bundle jsonb, p_day date, p_unit text, p_stock numeric) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE s jsonb; point jsonb; q numeric; demand numeric := 0;
 n integer := 0; provisional boolean := false; suggested numeric;
BEGIN
 IF p_day IS NULL OR p_unit IS NULL OR p_stock IS NULL OR p_stock < 0
    OR p_stock::text IN ('NaN','Infinity','-Infinity')
    OR p_bundle->>'schema_version' IS DISTINCT FROM '1'
    OR p_bundle #>> '{outputs,preliminary_forecasts,status}' IS DISTINCT FROM 'available'
    OR jsonb_typeof(p_bundle #> '{outputs,preliminary_forecasts,series}') IS DISTINCT FROM 'array'
 THEN RETURN NULL; END IF;
 IF jsonb_array_length(p_bundle #> '{outputs,preliminary_forecasts,series}') <> 1 THEN RETURN NULL; END IF;
 s := p_bundle #> '{outputs,preliminary_forecasts,series,0}';
 IF (s->>'forecast_start_date')::date IS DISTINCT FROM p_day
    OR (s->>'forecast_end_date')::date IS DISTINCT FROM p_day+27
    OR jsonb_typeof(s->'points') IS DISTINCT FROM 'array'
    OR nullif(s #>> '{producer,key}','') IS NULL
    OR nullif(s #>> '{producer,model_name}','') IS NULL
    OR nullif(s #>> '{producer,version}','') IS NULL
    OR (s #>> '{input,history_window_days}')::integer <= 0
    OR (s #>> '{input,history_window_days}') IS NULL
 THEN RETURN NULL; END IF;
 IF jsonb_array_length(s->'points') <> 28 THEN RETURN NULL; END IF;
 FOR point IN SELECT value FROM jsonb_array_elements(s->'points') LOOP
  IF (point->>'date')::date IS DISTINCT FROM p_day+n
     OR lower(btrim(point->>'unit')) IS DISTINCT FROM lower(btrim(p_unit))
     OR jsonb_typeof(point->'quantity') NOT IN ('number','string')
     OR point->>'quantity' IS NULL
     OR jsonb_typeof(point->'metadata') IS DISTINCT FROM 'object'
     OR point #>> '{metadata,cold_start_reason}' = 'no_history'
     OR jsonb_typeof(point #> '{metadata,is_cold_start}') IS DISTINCT FROM 'boolean'
  THEN RETURN NULL; END IF;
  q := (point->>'quantity')::numeric;
  IF q < 0 OR q::text IN ('NaN','Infinity','-Infinity') THEN RETURN NULL; END IF;
  demand := demand+q;
  provisional := provisional OR (point #>> '{metadata,is_cold_start}')::boolean
                 OR point #>> '{metadata,cold_start_reason}' IS NOT NULL;
  n := n+1;
 END LOOP;
 suggested := greatest(0,ceil(demand-p_stock));
 RETURN jsonb_build_object(
  'forecast_period_start',p_day,'forecast_period_end',p_day+27,
  'predicted_demand',demand,'available_inventory',p_stock,'suggested_quantity',suggested,
  'forecast_model',s #>> '{producer,model_name}',
  'forecast_version',s #>> '{producer,version}',
  'training_history_days',(s #>> '{input,history_window_days}')::integer,
  'evidence_source','historical_preliminary_match',
  'reliability',CASE WHEN provisional THEN 'provisional' ELSE 'normal' END,
  'assumptions',jsonb_build_array(
   'Reconstructed from a saved preliminary forecast available before this stock-in; not an approval-linked suggestion.',
   'Stock before = recorded resulting stock minus the applied stock-in quantity.',
   CASE WHEN provisional THEN 'Limited-history supporting estimate; administrator review was required.'
   ELSE 'Supporting forecast had no recorded cold-start condition.' END));
EXCEPTION WHEN data_exception THEN RETURN NULL;
END; $$;


--
-- Name: issue_app_session_v1(bigint); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.issue_app_session_v1(p_profile_id bigint) RETURNS TABLE(session_token text, expires_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'public', 'extensions', 'pg_temp'
    AS $$
declare
  v_token text := encode(extensions.gen_random_bytes(32), 'hex');
  v_expires_at timestamptz := now() + interval '24 hours';
begin
  insert into private.app_sessions (token_hash, profile_id, expires_at)
  values (
    extensions.digest(convert_to(v_token, 'UTF8'), 'sha256'),
    p_profile_id,
    v_expires_at
  );
  return query select v_token, v_expires_at;
end;
$$;


--
-- Name: order_complexity_v1(jsonb, uuid, boolean, text, numeric, boolean); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.order_complexity_v1(p_items jsonb, p_location_id uuid, p_include_location boolean, p_payment_mode text DEFAULT NULL::text, p_discount_amount numeric DEFAULT 0, p_has_discount_approval boolean DEFAULT false) RETURNS numeric
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $_$
  -- V1 constants live together here for straightforward formula tuning.
  with constants as (
    select 1.0::numeric as base_points,
           1.0::numeric as line_points,
           0.50::numeric as location_step,
           0.50::numeric as gcash_points,
           0.50::numeric as discount_points,
           1.00::numeric as approval_points
  ), raw_lines as (
    select
      coalesce(
        nullif(trim(item.value ->> 'product_id'), ''),
        nullif(trim(item.value ->> 'productId'), ''),
        'name:' || coalesce(
          nullif(trim(item.value ->> 'product_name'), ''),
          nullif(trim(item.value ->> 'productName'), ''),
          item.ordinality::text
        )
      ) as line_key,
      coalesce(
        nullif(trim(item.value ->> 'product_id'), ''),
        nullif(trim(item.value ->> 'productId'), '')
      ) as product_id,
      case
        when trim(coalesce(item.value ->> 'quantity', '')) ~
             '^[+]?[0-9]+([.][0-9]+)?$'
          then greatest((item.value ->> 'quantity')::numeric, 0)
        else 0
      end as quantity
    from jsonb_array_elements(
      case when jsonb_typeof(p_items) = 'array' then p_items else '[]'::jsonb end
    ) with ordinality as item(value, ordinality)
  ), lines as (
    select line_key, max(product_id) as product_id, sum(quantity) as quantity
    from raw_lines
    group by line_key
  ), item_factors as (
    select
      count(*)::numeric as line_count,
      coalesce(sum(case
        when quantity <= 1 then 0
        when quantity <= 5 then 0.25
        when quantity <= 10 then 0.50
        when quantity <= 20 then 0.75
        else 1.00
      end), 0)::numeric as quantity_burden
    from lines
  ), location_factor as (
    select case when p_include_location then
      greatest(count(distinct nullif(trim(product.map_element_id), '')) - 1, 0)
        * (select location_step from constants)
    else 0 end::numeric as burden
    from lines
    left join public.products product
      on product.id::text = lines.product_id
     and product.location_id = p_location_id
  )
  select round(
    constants.base_points
    + item_factors.line_count * constants.line_points
    + item_factors.quantity_burden
    + location_factor.burden
    + case when lower(trim(coalesce(p_payment_mode, ''))) = 'gcash'
           then constants.gcash_points else 0 end
    + case when coalesce(p_discount_amount, 0) > 0
           then constants.discount_points else 0 end
    + case when p_has_discount_approval
           then constants.approval_points else 0 end,
    2
  )
  from constants cross join item_factors cross join location_factor
$_$;


--
-- Name: pending_stock_request_json_v1(public.approval_requests); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.pending_stock_request_json_v1(p_request public.approval_requests) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
  select jsonb_build_object(
    'id', p_request.id,
    'request_type', p_request.request_type,
    'product_id', p_request.product_id,
    'product_name', p_request.product_name,
    'requested_by_name', p_request.requested_by_name,
    'requested_by_role', p_request.requested_by_role,
    'requested_at', p_request.requested_at,
    'quantity', p_request.requested_quantity,
    'unit', p_request.unit,
    'reason', p_request.reason
  )
$$;


--
-- Name: protect_forecast_execution_result_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.protect_forecast_execution_result_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'private'
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'forecast execution results are immutable'
            USING ERRCODE = '55000';
    END IF;

    -- The only permitted update is FK-driven job detachment on job cleanup.
    IF OLD.job_id IS NOT NULL
       AND NEW.job_id IS NULL
       AND (to_jsonb(NEW) - 'job_id') = (to_jsonb(OLD) - 'job_id') THEN
        RETURN NEW;
    END IF;

    RAISE EXCEPTION 'forecast execution results are immutable'
        USING ERRCODE = '55000';
END;
$$;


--
-- Name: record_auth_rate_limit_failure_v1(text, bytea, integer, interval, interval); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.record_auth_rate_limit_failure_v1(p_action_type text, p_subject_key_hash bytea, p_max_attempts integer, p_window interval, p_block_duration interval) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'pg_temp'
    AS $$
declare
  v_now timestamptz := clock_timestamp();
  v_limiter private.auth_rate_limits;
  v_attempt_count integer;
  v_window_started_at timestamptz;
  v_blocked_until timestamptz;
begin
  if p_action_type not in ('login', 'current_password')
      or p_subject_key_hash is null
      or octet_length(p_subject_key_hash) <> 32
      or p_max_attempts < 1
      or p_window <= interval '0 seconds'
      or p_block_duration <= interval '0 seconds' then
    raise exception 'auth_rate_limit_policy_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'auth-rate-limit:' || p_action_type || ':' ||
      encode(p_subject_key_hash, 'hex'),
    0
  ));

  select limiter.*
    into v_limiter
  from private.auth_rate_limits limiter
  where limiter.action_type = p_action_type
    and limiter.subject_key_hash = p_subject_key_hash
  for update;

  if found and v_limiter.blocked_until > v_now then
    return true;
  end if;

  if not found or v_limiter.window_started_at <= v_now - p_window then
    v_attempt_count := 1;
    v_window_started_at := v_now;
  else
    v_attempt_count := v_limiter.attempt_count + 1;
    v_window_started_at := v_limiter.window_started_at;
  end if;

  v_blocked_until := case
    when v_attempt_count >= p_max_attempts then v_now + p_block_duration
    else null
  end;

  insert into private.auth_rate_limits (
    action_type,
    subject_key_hash,
    window_started_at,
    attempt_count,
    blocked_until,
    last_attempt_at
  ) values (
    p_action_type,
    p_subject_key_hash,
    v_window_started_at,
    v_attempt_count,
    v_blocked_until,
    v_now
  )
  on conflict (action_type, subject_key_hash) do update
  set window_started_at = excluded.window_started_at,
      attempt_count = excluded.attempt_count,
      blocked_until = excluded.blocked_until,
      last_attempt_at = excluded.last_attempt_at;

  delete from private.auth_rate_limits limiter
  where limiter.ctid in (
    select stale.ctid
    from private.auth_rate_limits stale
    where stale.last_attempt_at < v_now - interval '30 days'
      and (stale.blocked_until is null or stale.blocked_until <= v_now)
    order by stale.last_attempt_at
    limit 25
  );

  return v_blocked_until is not null;
end;
$$;


--
-- Name: reject_forecast_recommendation_mutation_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.reject_forecast_recommendation_mutation_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
begin
  raise exception 'forecast_recommendation_records_are_immutable';
end;
$$;


--
-- Name: FUNCTION reject_forecast_recommendation_mutation_v1(); Type: COMMENT; Schema: private; Owner: -
--

COMMENT ON FUNCTION private.reject_forecast_recommendation_mutation_v1() IS 'Inventory Plus Stage 2.9C recommendation tracking.';


--
-- Name: reject_heavy_only_helper_assignment_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.reject_heavy_only_helper_assignment_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
begin
  if new.assigned_helper_id is not null and not exists (
    select 1 from jsonb_array_elements(new.items) item
    where item ->> 'requires_loading' is distinct from 'true'
  ) then raise exception 'heavy_only_order_requires_bodegero'; end if;
  return new;
end;
$$;


--
-- Name: reject_restock_evidence_mutation_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.reject_restock_evidence_mutation_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog'
    AS $$
BEGIN
 RAISE EXCEPTION 'Historical restock evidence is immutable' USING ERRCODE='55000';
END; $$;


--
-- Name: require_app_session_v1(text); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.require_app_session_v1(p_session_token text) RETURNS TABLE(profile_id bigint, role text, location_id uuid, profile_name text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'private', 'public', 'extensions', 'pg_temp'
    AS $$
  select profile.id, lower(profile.role), profile.location_id, profile.name
  from private.app_sessions session
  join public.profiles profile on profile.id = session.profile_id
  where session.token_hash = extensions.digest(
      convert_to(coalesce(p_session_token, ''), 'UTF8'), 'sha256')
    and session.revoked_at is null
    and session.expires_at > now()
    and profile.location_id is not null
    and profile.is_active
  limit 1
$$;


--
-- Name: require_order_work_verified_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.require_order_work_verified_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
begin
  if new.status = 'prepared' and old.status in ('pending', 'solo_picking') then
    if old.status = 'pending' and exists (
      select 1 from jsonb_array_elements(new.items) item
      where item ->> 'requires_loading' is distinct from 'true'
        and item ->> 'picked' is distinct from 'true'
    ) then raise exception 'light_items_not_verified'; end if;
    if exists (
      select 1 from jsonb_array_elements(new.items) item
      where item ->> 'requires_loading' = 'true'
    ) and (new.loading_verified_at is null or not exists (
      select 1 from public.order_loading_proofs proof
      where proof.order_id = new.id
    )) then
      raise exception 'heavy_loading_not_verified';
    end if;
  end if;
  return new;
end;
$$;


--
-- Name: reset_auth_rate_limit_v1(text, bytea); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.reset_auth_rate_limit_v1(p_action_type text, p_subject_key_hash bytea) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'pg_temp'
    AS $$
begin
  if p_action_type not in ('login', 'current_password')
      or p_subject_key_hash is null
      or octet_length(p_subject_key_hash) <> 32 then
    raise exception 'auth_rate_limit_key_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'auth-rate-limit:' || p_action_type || ':' ||
      encode(p_subject_key_hash, 'hex'),
    0
  ));

  delete from private.auth_rate_limits limiter
  where limiter.action_type = p_action_type
    and limiter.subject_key_hash = p_subject_key_hash;
end;
$$;


--
-- Name: revoke_sessions_on_password_change_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.revoke_sessions_on_password_change_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'public', 'pg_temp'
    AS $$
begin
  update private.app_sessions
  set revoked_at = coalesce(revoked_at, now())
  where profile_id = new.id and revoked_at is null;
  return new;
end;
$$;


--
-- Name: signal_initial_forecast_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.signal_initial_forecast_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
 IF NEW.location_id IS NOT NULL THEN
  INSERT INTO private.forecast_input_revisions(location_id,product_id)
  VALUES (NEW.location_id,NEW.id) ON CONFLICT(location_id,product_id) DO NOTHING;
  -- Serialize with enqueue/recovery before reading job existence. Computing
  -- NOT EXISTS in an upsert's VALUES could retain a pre-wait snapshot and
  -- restore pending=true after a concurrent enqueue already acknowledged it.
  PERFORM 1 FROM private.forecast_input_revisions r
   WHERE r.location_id=NEW.location_id AND r.product_id=NEW.id FOR UPDATE;
  UPDATE private.forecast_input_revisions r SET initial_forecast_pending=
   (NEW.is_active IS TRUE AND NOT EXISTS(
    SELECT 1 FROM private.forecast_jobs j WHERE j.location_id=NEW.location_id AND j.product_id=NEW.id))
   WHERE r.location_id=NEW.location_id AND r.product_id=NEW.id;
 END IF;
 RETURN NEW;
END $$;


--
-- Name: sync_bodegero_loading_clock_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.sync_bodegero_loading_clock_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_clock public.bodegero_loading_clocks%rowtype;
  v_assignment_changed boolean;
begin
  if new.assigned_bodegero_id is not null then
    if tg_op = 'INSERT' then
      v_assignment_changed := true;
    else
      v_assignment_changed := old.assigned_bodegero_id is distinct from new.assigned_bodegero_id;
    end if;
    if v_assignment_changed then
      insert into public.bodegero_loading_clocks
        (order_id, location_id, bodegero_id, assigned_at)
      values (new.id, new.location_id, new.assigned_bodegero_id::bigint, now())
      on conflict (order_id) do update set
        bodegero_id = excluded.bodegero_id,
        assigned_at = excluded.assigned_at,
        started_at = null, paused_at = null,
        paused_seconds = 0, finished_at = null;
    end if;
    if new.loading_verified_at is not null then
      update public.bodegero_loading_clocks set
        finished_at = coalesce(finished_at, new.loading_verified_at),
        paused_seconds = paused_seconds + case when paused_at is null then 0
          else extract(epoch from (new.loading_verified_at - paused_at)) end,
        paused_at = null
      where order_id = new.id and finished_at is null;
    end if;
    select * into v_clock from public.bodegero_loading_clocks where order_id = new.id;
  end if;
  update public.order_history set
    assigned_bodegero_id = new.assigned_bodegero_id,
    assigned_bodegero_name = new.assigned_bodegero_name,
    bodegero_assigned_at = v_clock.assigned_at,
    loading_started_at = v_clock.started_at,
    loading_verified_at = new.loading_verified_at,
    loading_paused_seconds = v_clock.paused_seconds
  where order_id = new.id::text;
  return new;
end;
$$;


--
-- Name: track_order_history_demand_revision_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.track_order_history_demand_revision_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'public'
    AS $$
DECLARE
 old_location uuid; new_location uuid; old_status text; new_status text;
 old_items jsonb; new_items jsonb; old_completed timestamptz; new_completed timestamptz;
 old_returned timestamptz; new_returned timestamptz; changed record;
 business_today date := (clock_timestamp() AT TIME ZONE 'Asia/Manila')::date;
 v_sales bigint; v_product bigint;
BEGIN
 IF TG_OP<>'INSERT' THEN
  old_location:=OLD.location_id; old_status:=OLD.status; old_items:=OLD.items;
  old_completed:=OLD.completed_at; old_returned:=OLD.returned_at;
 END IF;
 IF TG_OP<>'DELETE' THEN
  new_location:=NEW.location_id; new_status:=NEW.status; new_items:=NEW.items;
  new_completed:=NEW.completed_at; new_returned:=NEW.returned_at;
 END IF;
 IF TG_OP='UPDATE' AND ROW(old_location,old_status,old_items,old_completed,old_returned)
  IS NOT DISTINCT FROM ROW(new_location,new_status,new_items,new_completed,new_returned)
 THEN RETURN NEW; END IF;
 FOR changed IN
  WITH old_rows AS (
   SELECT * FROM private.forecast_order_demand_contributions_v1(old_location,old_status,old_items,old_completed,old_returned)
  ), new_rows AS (
   SELECT * FROM private.forecast_order_demand_contributions_v1(new_location,new_status,new_items,new_completed,new_returned)
  ), differences AS (
   SELECT coalesce(o.location_id,n.location_id) location_id,coalesce(o.product_id,n.product_id) product_id,
    coalesce(o.business_date < business_today,false) OR coalesce(n.business_date < business_today,false) affects_frozen_history
   FROM old_rows o FULL OUTER JOIN new_rows n ON n.location_id=o.location_id AND n.product_id=o.product_id
    AND n.business_date=o.business_date AND n.unit=o.unit
   WHERE o.total_quantity IS DISTINCT FROM n.total_quantity OR o.product_name IS DISTINCT FROM n.product_name
  )
  SELECT location_id,product_id,bool_or(affects_frozen_history) affects_frozen_history
  FROM differences WHERE location_id IS NOT NULL GROUP BY location_id,product_id
 LOOP
  INSERT INTO private.forecast_input_revisions AS target
   (location_id,product_id,sales_revision,product_revision,inventory_revision,configuration_revision,sales_event_revision,updated_at)
  SELECT p.location_id,p.id,CASE WHEN changed.affects_frozen_history THEN 1 ELSE 0 END,0,0,0,1,clock_timestamp()
  FROM public.products p WHERE p.id=changed.product_id AND p.location_id=changed.location_id
  ON CONFLICT (location_id,product_id) DO UPDATE SET
   sales_revision=target.sales_revision+EXCLUDED.sales_revision,
   sales_event_revision=target.sales_event_revision+1,updated_at=clock_timestamp()
  RETURNING sales_revision,product_revision INTO v_sales,v_product;
  IF FOUND AND changed.affects_frozen_history THEN
   UPDATE private.forecast_jobs j SET status='superseded',completed_at=clock_timestamp(),
    safe_error_code='demand_inputs_superseded',updated_at=clock_timestamp()
   WHERE j.location_id=changed.location_id AND j.product_id=changed.product_id AND j.status='queued'
    AND (j.sales_revision IS DISTINCT FROM v_sales OR j.product_revision IS DISTINCT FROM v_product);
  END IF;
 END LOOP;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END $$;


--
-- Name: track_product_forecast_revision_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.track_product_forecast_revision_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'public'
    AS $$
DECLARE
    v_sales_revision bigint;
    v_product_revision bigint;
BEGIN
    IF ROW(OLD.product_name, OLD.sku, OLD.unit)
       IS NOT DISTINCT FROM
       ROW(NEW.product_name, NEW.sku, NEW.unit) THEN
        RETURN NEW;
    END IF;

    INSERT INTO private.forecast_input_revisions (
        location_id, product_id, sales_revision, product_revision,
        inventory_revision, configuration_revision, updated_at
    )
    SELECT
        NEW.location_id, NEW.id, 0, 1, 0, 0, clock_timestamp()
    WHERE NEW.location_id IS NOT NULL
    ON CONFLICT (location_id, product_id) DO UPDATE
    SET product_revision =
            private.forecast_input_revisions.product_revision + 1,
        updated_at = clock_timestamp()
    RETURNING sales_revision, product_revision
         INTO v_sales_revision, v_product_revision;

    IF FOUND THEN
        UPDATE private.forecast_jobs j
           SET status = 'superseded',
               completed_at = clock_timestamp(),
               safe_error_code = 'demand_inputs_superseded',
               updated_at = clock_timestamp()
         WHERE j.location_id = NEW.location_id
           AND j.product_id = NEW.id
           AND j.status = 'queued'
           AND (
                j.sales_revision IS DISTINCT FROM v_sales_revision
             OR j.product_revision IS DISTINCT FROM v_product_revision
           );
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: upsert_inventory_approval_notification_v1(public.approval_requests); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.upsert_inventory_approval_notification_v1(p_request public.approval_requests) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_notification_id public.notifications.id%type;
  v_action text := case p_request.request_type
    when 'restock' then 'Restock'
    when 'write_off' then 'Write-off'
    else 'Discount' end;
  v_title text;
  v_body text;
  v_target_roles text[];
  v_priority text;
  v_payload jsonb;
begin
  if p_request.status = 'pending' then
    v_title := v_action || ' approval requested';
    v_body := case when p_request.request_type = 'discount' then
      p_request.requested_by_name || ' requested a ' ||
      round(p_request.discount_effective_percentage, 2) ||
      '% discount (PHP ' || round(p_request.discount_amount, 2) || ').'
    else
      p_request.requested_by_name || ' requested ' || v_action || ' of ' ||
      p_request.requested_quantity || ' ' || p_request.unit || ' for ' ||
      p_request.product_name || '.' end;
    v_target_roles := array['admin']::text[];
    v_priority := 'high';
  else
    v_title := v_action || ' request ' || p_request.status;
    v_body := case when p_request.request_type = 'discount' then
      'Your ' || round(p_request.discount_effective_percentage, 2) ||
      '% discount request was ' || p_request.status || '.'
    else
      'Your ' || v_action || ' request for ' ||
      p_request.requested_quantity || ' ' || p_request.unit || ' of ' ||
      p_request.product_name || ' was ' || p_request.status || '.' end;
    v_target_roles := array[p_request.requested_by_role]::text[];
    v_priority := 'medium';
  end if;

  v_payload := jsonb_build_object(
    'category', 'inventoryApproval',
    'approvalRequestId', p_request.id,
    'requestType', p_request.request_type,
    'status', p_request.status,
    'stage', p_request.status,
    'productId', p_request.product_id,
    'productName', p_request.product_name,
    'quantity', p_request.requested_quantity,
    'unit', p_request.unit,
    'discountMode', p_request.discount_mode,
    'discountValue', p_request.discount_value,
    'discountAmount', p_request.discount_amount,
    'effectivePercentage', p_request.discount_effective_percentage,
    'subtotalAmount', p_request.subtotal_amount,
    'requestedById', p_request.requested_by_id,
    'requestedByName', p_request.requested_by_name,
    'recipientId', case when p_request.status = 'pending'
      then null else to_jsonb(p_request.requested_by_id) end
  );

  v_notification_id := private.upsert_notification_lifecycle_v1(
    p_request.location_id::text,
    'inventory-approval:' || p_request.id::text,
    v_target_roles,
    v_title,
    v_body,
    'system',
    v_priority,
    v_payload,
    now()
  );
end;
$$;


--
-- Name: upsert_notification_lifecycle_v1(text, text, text[], text, text, text, text, jsonb, timestamp with time zone); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.upsert_notification_lifecycle_v1(p_location_id text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone DEFAULT now()) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_notification public.notifications;
  v_old_stage text;
  v_new_stage text;
begin
  if nullif(trim(coalesce(p_location_id, '')), '') is null
      or nullif(trim(coalesce(p_lifecycle_key, '')), '') is null then
    raise exception 'notification_lifecycle_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'notification:' || p_location_id || ':' || p_lifecycle_key,
    0
  ));

  select notification.* into v_notification
  from public.notifications notification
  where notification.location_id = p_location_id
    and notification.lifecycle_key = p_lifecycle_key
    and notification.is_resolved = false
  for update;

  if found then
    v_old_stage := v_notification.type || ':' || coalesce(
      v_notification.payload ->> 'stage',
      v_notification.payload ->> 'status',
      ''
    );
    v_new_stage := p_type || ':' || coalesce(
      p_payload ->> 'stage',
      p_payload ->> 'status',
      ''
    );
    update public.notifications notification
    set target_roles = p_target_roles,
        title = p_title,
        body = p_body,
        type = p_type,
        priority = p_priority,
        payload = coalesce(p_payload, '{}'::jsonb),
        is_resolved = false,
        resolved_at = null
    where notification.id = v_notification.id;

    if v_old_stage is distinct from v_new_stage then
      update public.notification_reads
      set is_read = false,
          read_at = null,
          is_deleted = false,
          deleted_at = null
      where notification_id = v_notification.id;
    end if;
    return v_notification.id;
  end if;

  insert into public.notifications (
    location_id, target_roles, title, body, type, priority, payload,
    created_at, is_resolved, resolved_at, lifecycle_key
  ) values (
    p_location_id, p_target_roles, p_title, p_body, p_type, p_priority,
    coalesce(p_payload, '{}'::jsonb), coalesce(p_created_at, now()),
    false, null, p_lifecycle_key
  ) returning * into v_notification;
  return v_notification.id;
end;
$$;


--
-- Name: validate_forecast_execution_result_v1(); Type: FUNCTION; Schema: private; Owner: -
--

CREATE FUNCTION private.validate_forecast_execution_result_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'private'
    AS $$
DECLARE
    j private.forecast_jobs%ROWTYPE;
    r private.forecast_input_revisions%ROWTYPE;
    v_role text;
    v_output jsonb;
    v_series jsonb;
    v_point jsonb;
    v_point_date date;
    v_point_quantity numeric;
    v_ordinal bigint;
    v_expected_horizon integer;
    v_start date;
    v_end date;
BEGIN
    SELECT *
      INTO j
      FROM private.forecast_jobs
     WHERE id = NEW.job_id
     FOR UPDATE;

    IF NOT FOUND
       OR j.status <> 'running'
       OR j.lease_token IS NULL
       OR j.lease_expires_at <= clock_timestamp() THEN
        RAISE EXCEPTION 'forecast job is not held under a valid lease'
            USING ERRCODE = '23514';
    END IF;

    SELECT *
      INTO r
      FROM private.forecast_input_revisions
     WHERE location_id = NEW.location_id
       AND product_id = NEW.product_id
     FOR SHARE;

    IF NOT FOUND
       OR r.sales_revision <> NEW.sales_revision
       OR r.product_revision <> NEW.product_revision THEN
        RAISE EXCEPTION 'forecast demand input revisions are stale'
            USING ERRCODE = '23514';
    END IF;

    IF NEW.location_id IS DISTINCT FROM j.location_id
       OR NEW.product_id IS DISTINCT FROM j.product_id
       OR NEW.requested_model_key IS DISTINCT FROM j.requested_model_key
       OR NEW.requested_model_version IS DISTINCT FROM j.requested_model_version
       OR NEW.requested_model_config_digest
            IS DISTINCT FROM j.requested_model_config_digest
       OR NEW.requested_implementation_digest
            IS DISTINCT FROM j.requested_implementation_digest
       OR NEW.horizon_days IS DISTINCT FROM j.horizon_days
       OR NEW.history_window_days IS DISTINCT FROM j.history_window_days
       OR NEW.as_of_business_date IS DISTINCT FROM j.as_of_business_date
       OR NEW.as_of_at IS DISTINCT FROM j.as_of_at
       OR NEW.sales_revision IS DISTINCT FROM j.sales_revision
       OR NEW.product_revision IS DISTINCT FROM j.product_revision
       OR NEW.request_input_digest IS DISTINCT FROM j.request_input_digest THEN
        RAISE EXCEPTION 'execution result identity does not match its job'
            USING ERRCODE = '23514';
    END IF;

    -- Required envelope fields are checked before any casts/comparisons.
    IF jsonb_typeof(NEW.output_bundle->'schema_version')
            IS DISTINCT FROM 'number'
       OR (NEW.output_bundle->>'schema_version')::integer
            IS DISTINCT FROM NEW.bundle_schema_version
       OR jsonb_typeof(NEW.output_bundle->'execution')
            IS DISTINCT FROM 'object'
       OR jsonb_typeof(NEW.output_bundle->'outputs')
            IS DISTINCT FROM 'object'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,requested_model}')
            IS DISTINCT FROM 'object' THEN
        RAISE EXCEPTION 'forecast bundle is missing required envelope fields'
            USING ERRCODE = '23514';
    END IF;

    IF jsonb_typeof(NEW.output_bundle #> '{execution,requested_model,key}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,requested_model,version}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,requested_model,config_digest}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,requested_model,implementation_digest}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,horizon_days}')
            IS DISTINCT FROM 'number'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,as_of_business_date}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,as_of_at}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,sales_revision}')
            IS DISTINCT FROM 'number'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,product_revision}')
            IS DISTINCT FROM 'number'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,request_input_digest}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,inventory_unit}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,forecast_start_date}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,forecast_end_date}')
            IS DISTINCT FROM 'string'
       OR jsonb_typeof(NEW.output_bundle #> '{execution,source_data_as_of}')
            IS DISTINCT FROM 'string' THEN
        RAISE EXCEPTION 'forecast bundle is missing required execution identity fields'
            USING ERRCODE = '23514';
    END IF;

    IF NEW.output_bundle #>> '{execution,requested_model,key}'
            IS DISTINCT FROM NEW.requested_model_key
       OR NEW.output_bundle #>> '{execution,requested_model,version}'
            IS DISTINCT FROM NEW.requested_model_version
       OR NEW.output_bundle #>> '{execution,requested_model,config_digest}'
            IS DISTINCT FROM NEW.requested_model_config_digest
       OR NEW.output_bundle #>> '{execution,requested_model,implementation_digest}'
            IS DISTINCT FROM NEW.requested_implementation_digest
       OR (NEW.output_bundle #>> '{execution,horizon_days}')::integer
            IS DISTINCT FROM NEW.horizon_days
       OR (NEW.output_bundle #>> '{execution,as_of_business_date}')::date
            IS DISTINCT FROM NEW.as_of_business_date
       OR (NEW.output_bundle #>> '{execution,as_of_at}')::timestamptz
            IS DISTINCT FROM NEW.as_of_at
       OR (NEW.output_bundle #>> '{execution,sales_revision}')::bigint
            IS DISTINCT FROM NEW.sales_revision
       OR (NEW.output_bundle #>> '{execution,product_revision}')::bigint
            IS DISTINCT FROM NEW.product_revision
       OR NEW.output_bundle #>> '{execution,request_input_digest}'
            IS DISTINCT FROM NEW.request_input_digest
       OR NEW.output_bundle #>> '{execution,inventory_unit}'
            IS DISTINCT FROM NEW.inventory_unit
       OR (NEW.output_bundle #>> '{execution,forecast_start_date}')::date
            IS DISTINCT FROM NEW.forecast_start_date
       OR (NEW.output_bundle #>> '{execution,forecast_end_date}')::date
            IS DISTINCT FROM NEW.forecast_end_date
       OR (NEW.output_bundle #>> '{execution,source_data_as_of}')::timestamptz
            IS DISTINCT FROM NEW.source_data_as_of THEN
        RAISE EXCEPTION 'forecast bundle identity does not match result columns'
            USING ERRCODE = '23514';
    END IF;

    -- A successful executor run requires all three outputs. The current
    -- executor returns one daily series per output role.
    FOREACH v_role IN ARRAY ARRAY[
        'requested_forecasts',
        'recommendation_forecasts',
        'preliminary_forecasts'
    ] LOOP
        v_output := NEW.output_bundle #> ARRAY['outputs', v_role];

        IF jsonb_typeof(v_output) IS DISTINCT FROM 'object'
           OR v_output->>'status' IS DISTINCT FROM 'available'
           OR jsonb_typeof(v_output->'series') IS DISTINCT FROM 'array'
           OR jsonb_array_length(v_output->'series') IS DISTINCT FROM 1 THEN
            RAISE EXCEPTION 'required forecast output is missing or unavailable: %', v_role
                USING ERRCODE = '23514';
        END IF;

        v_series := v_output->'series'->0;

        IF jsonb_typeof(v_series) IS DISTINCT FROM 'object'
           OR jsonb_typeof(v_series->'producer') IS DISTINCT FROM 'object'
           OR jsonb_typeof(v_series->'input') IS DISTINCT FROM 'object'
           OR jsonb_typeof(v_series->'points') IS DISTINCT FROM 'array'
           OR jsonb_typeof(v_series #> '{producer,key}') IS DISTINCT FROM 'string'
           OR jsonb_typeof(v_series #> '{producer,version}') IS DISTINCT FROM 'string'
           OR jsonb_typeof(v_series #> '{producer,config_digest}') IS DISTINCT FROM 'string'
           OR jsonb_typeof(v_series #> '{producer,implementation_digest}') IS DISTINCT FROM 'string'
           OR jsonb_typeof(v_series #> '{input,input_digest}') IS DISTINCT FROM 'string'
           OR jsonb_typeof(v_series #> '{input,history_window_days}') IS DISTINCT FROM 'number'
           OR jsonb_typeof(v_series->'forecast_start_date') IS DISTINCT FROM 'string'
           OR jsonb_typeof(v_series->'forecast_end_date') IS DISTINCT FROM 'string' THEN
            RAISE EXCEPTION 'forecast series is missing producer/input/date fields: %', v_role
                USING ERRCODE = '23514';
        END IF;

        IF v_role = 'preliminary_forecasts' THEN
            v_expected_horizon := 28;
        ELSE
            v_expected_horizon := NEW.horizon_days;
        END IF;

        IF jsonb_array_length(v_series->'points') IS DISTINCT FROM v_expected_horizon THEN
            RAISE EXCEPTION 'forecast point count does not match role horizon: %', v_role
                USING ERRCODE = '23514';
        END IF;

        v_start := (v_series->>'forecast_start_date')::date;
        v_end := (v_series->>'forecast_end_date')::date;

        IF v_end IS DISTINCT FROM v_start + (v_expected_horizon - 1) THEN
            RAISE EXCEPTION 'forecast date range does not match role horizon: %', v_role
                USING ERRCODE = '23514';
        END IF;

        IF v_role = 'requested_forecasts'
           AND (
               v_start IS DISTINCT FROM NEW.forecast_start_date
               OR v_end IS DISTINCT FROM NEW.forecast_end_date
           ) THEN
            RAISE EXCEPTION 'requested forecast dates do not match result header'
                USING ERRCODE = '23514';
        END IF;

        IF v_role = 'requested_forecasts'
           AND v_series #>> '{producer,key}' IS DISTINCT FROM NEW.requested_model_key
           AND length(btrim(coalesce(v_output->>'fallback_reason', ''))) = 0 THEN
            RAISE EXCEPTION 'requested-model fallback requires an explicit reason'
                USING ERRCODE = '23514';
        END IF;

        FOR v_point, v_ordinal IN
            SELECT value, ordinality
              FROM jsonb_array_elements(v_series->'points')
                   WITH ORDINALITY AS p(value, ordinality)
        LOOP
            IF jsonb_typeof(v_point) IS DISTINCT FROM 'object'
               OR jsonb_typeof(v_point->'date') IS DISTINCT FROM 'string'
               OR jsonb_typeof(v_point->'quantity') IS DISTINCT FROM 'number'
               OR jsonb_typeof(v_point->'unit') IS DISTINCT FROM 'string'
               OR jsonb_typeof(v_point->'metadata') IS DISTINCT FROM 'object' THEN
                RAISE EXCEPTION 'invalid forecast point in role: %', v_role
                    USING ERRCODE = '23514';
            END IF;

            v_point_date := (v_point->>'date')::date;
            v_point_quantity := (v_point->>'quantity')::numeric;

            IF v_point_date IS DISTINCT FROM v_start + (v_ordinal - 1)::integer
               OR v_point->>'unit' IS DISTINCT FROM NEW.inventory_unit
               OR v_point_quantity < 0
               OR v_point_quantity >= 'Infinity'::numeric THEN
                RAISE EXCEPTION 'forecast point date, unit, or quantity is invalid: %', v_role
                    USING ERRCODE = '23514';
            END IF;
        END LOOP;
    END LOOP;

    RETURN NEW;
END;
$$;


--
-- Name: adjust_inventory_quantity_v1(text, text, uuid, numeric, numeric, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.adjust_inventory_quantity_v1(p_session_token text, p_operation_id text, p_product_id uuid, p_expected_quantity numeric, p_new_quantity numeric, p_transaction_type text, p_note text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product public.products;
  v_existing public.transaction_history;
  v_transaction public.transaction_history;
  v_quantity_change numeric;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Inventory session is invalid or expired'; end if;
  if length(trim(coalesce(p_operation_id, ''))) < 16
      or trim(p_operation_id) not like 'inventory-adjustment:%' then
    raise exception 'inventory_operation_invalid';
  end if;
  if p_transaction_type not in ('stock_in', 'checkout', 'write_off') then
    raise exception 'inventory_operation_invalid';
  end if;
  if p_expected_quantity is null or p_new_quantity is null
      or p_new_quantity < 0 then
    raise exception 'inventory_operation_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'inventory-adjustment:' || trim(p_operation_id),
    0
  ));
  select history.* into v_existing
  from public.transaction_history history
  where history.operation_scope = 'inventory_adjustment'
    and history.operation_id = trim(p_operation_id);
  if found then
    if v_existing.location_id is distinct from v_profile.location_id
        or v_existing.user_id is distinct from v_profile.profile_id
        or v_existing.product_id is distinct from p_product_id
        or v_existing.transaction_type is distinct from p_transaction_type
        or v_existing.new_quantity is distinct from p_new_quantity
        or v_existing.quantity_change is distinct from
          (p_new_quantity - p_expected_quantity)
        or (v_existing.new_quantity - v_existing.quantity_change)
          is distinct from
          p_expected_quantity then
      raise exception 'inventory_operation_conflict';
    end if;
    return jsonb_build_object(
      'transaction_id', v_existing.id,
      'product_id', v_existing.product_id,
      'new_quantity', v_existing.new_quantity,
      'quantity_change', v_existing.quantity_change,
      'reused', true
    );
  end if;

  select product.* into v_product
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id
    and coalesce(product.is_active, true)
  for update;
  if not found or v_product.product_quantity <> p_expected_quantity then
    raise exception 'inventory_changed';
  end if;

  v_quantity_change := p_new_quantity - p_expected_quantity;
  if v_quantity_change = 0 then raise exception 'inventory_operation_invalid'; end if;

  update public.products product
  set product_quantity = p_new_quantity
  where product.id = v_product.id
    and product.location_id = v_profile.location_id;

  insert into public.transaction_history (
    product_id, transaction_type, quantity_change, new_quantity,
    location_id, user_id, user_name, note, operation_id, operation_scope
  ) values (
    v_product.id, p_transaction_type, v_quantity_change, p_new_quantity,
    v_profile.location_id, v_profile.profile_id, v_profile.profile_name,
    nullif(trim(coalesce(p_note, '')), ''), trim(p_operation_id),
    'inventory_adjustment'
  ) returning * into v_transaction;

  return jsonb_build_object(
    'transaction_id', v_transaction.id,
    'product_id', v_transaction.product_id,
    'new_quantity', v_transaction.new_quantity,
    'quantity_change', v_transaction.quantity_change,
    'reused', false
  );
end;
$$;


--
-- Name: analytics_summary_v1(text, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.analytics_summary_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_previous_start timestamp with time zone, p_month_start timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_profile record;
  v_result jsonb;
BEGIN
  SELECT * INTO v_profile FROM private.require_app_session_v1(p_session_token);
  IF NOT FOUND OR v_profile.role <> 'admin' THEN
    RAISE EXCEPTION 'Analytics session is invalid or unauthorized';
  END IF;
  IF p_period_start IS NULL OR p_period_end <= p_period_start
     OR p_previous_start IS NULL OR p_previous_start >= p_period_start
     OR p_month_start IS NULL OR p_month_start > p_period_end THEN
    RAISE EXCEPTION 'Invalid analytics period';
  END IF;

  WITH scoped_orders AS (
    SELECT o.id, o.created_at, o.total_amount, o.items
    FROM public.orders o
    WHERE o.location_id = v_profile.location_id
      AND o.status IN ('completed', 'prepared', 'pending', 'solo_picking')
      AND o.created_at >= LEAST(p_previous_start, p_month_start)
      AND o.created_at < GREATEST(p_period_end, now() + interval '1 microsecond')
  ),
  order_totals AS (
    SELECT
      COALESCE(SUM(total_amount) FILTER (
        WHERE created_at >= p_period_start AND created_at < p_period_end), 0) AS revenue,
      COUNT(*) FILTER (WHERE created_at >= p_period_start
        AND created_at < p_period_end) AS order_count,
      COALESCE(SUM(total_amount) FILTER (
        WHERE created_at >= p_previous_start AND created_at < p_period_start), 0) AS previous_revenue
    FROM scoped_orders
  ),
  order_items AS (
    SELECT o.id AS order_id, o.created_at, o.total_amount, item.value AS item,
      NULLIF(COALESCE(item.value ->> 'product_id', item.value ->> 'productId'), '') AS product_id,
      COALESCE(NULLIF(item.value ->> 'quantity', '')::numeric, 0) AS quantity,
      COALESCE(
        NULLIF(item.value ->> 'line_total', '')::numeric,
        COALESCE(NULLIF(item.value ->> 'quantity', '')::numeric, 0) *
        COALESCE(NULLIF(item.value ->> 'unit_price', '')::numeric,
          NULLIF(item.value ->> 'price', '')::numeric, p.product_price, 0)
      ) AS line_amount
    FROM scoped_orders o
    CROSS JOIN LATERAL jsonb_array_elements(COALESCE(o.items, '[]'::jsonb)) item(value)
    LEFT JOIN public.products p
      ON p.id::text = COALESCE(item.value ->> 'product_id', item.value ->> 'productId')
      AND p.location_id = v_profile.location_id
    WHERE o.created_at >= p_period_start AND o.created_at < p_period_end
  ),
  priced_items AS (
    SELECT i.*, SUM(i.line_amount) OVER
      (PARTITION BY i.order_id) AS raw_amount,
      COUNT(*) OVER (PARTITION BY i.order_id) AS item_count
    FROM order_items i
  ),
  category_totals AS (
    SELECT COALESCE(NULLIF(TRIM(p.category), ''), 'Other') AS category,
      SUM(CASE WHEN i.raw_amount > 0
        THEN i.total_amount * i.line_amount / i.raw_amount
        ELSE i.total_amount / GREATEST(i.item_count, 1) END) AS amount
    FROM priced_items i
    LEFT JOIN public.products p ON p.id::text = i.product_id
      AND p.location_id = v_profile.location_id
    WHERE i.created_at >= p_period_start AND i.created_at < p_period_end
    GROUP BY 1
  ),
  monthly AS (
    SELECT date_trunc('month', created_at AT TIME ZONE 'Asia/Manila') AS month,
      SUM(total_amount) AS revenue
    FROM scoped_orders
    WHERE created_at >= p_month_start
    GROUP BY 1
  ),
  movement AS (
    SELECT t.product_id, MAX(t.created_at) AS last_sale,
      COALESCE(SUM(ABS(t.quantity_change)) FILTER (
        WHERE t.created_at >= now() - interval '28 days'), 0) AS sold_28_days
    FROM public.transaction_history t
    WHERE t.location_id = v_profile.location_id
      AND t.transaction_type = 'checkout'
    GROUP BY t.product_id
  )
  SELECT jsonb_build_object(
    'revenue', totals.revenue,
    'order_count', totals.order_count,
    'previous_revenue', totals.previous_revenue,
    'units_sold', COALESCE((SELECT SUM(quantity) FROM order_items
      WHERE created_at >= p_period_start AND created_at < p_period_end), 0),
    'categories', COALESCE((SELECT jsonb_object_agg(category, amount)
      FROM category_totals), '{}'::jsonb),
    'monthly', COALESCE((SELECT jsonb_object_agg(to_char(month, 'YYYY-MM'), revenue)
      FROM monthly), '{}'::jsonb),
    'stock', COALESCE((SELECT jsonb_object_agg(product_id::text,
      jsonb_build_object('sold_28_days', sold_28_days, 'last_sale', last_sale))
      FROM movement WHERE product_id IS NOT NULL), '{}'::jsonb)
  ) INTO v_result
  FROM order_totals totals;

  RETURN v_result;
END;
$$;


--
-- Name: approval_requests_page_v1(text, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.approval_requests_page_v1(p_session_token text, p_status text DEFAULT 'pending'::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 20) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_status text := lower(trim(coalesce(p_status, 'pending')));
  v_page integer := least(greatest(coalesce(p_page, 1), 1), 10000);
  v_page_size integer := least(greatest(coalesce(p_page_size, 20), 1), 100);
  v_total integer;
  v_records jsonb;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Approval session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may review approval requests';
  end if;
  if v_status not in ('pending', 'approved', 'rejected') then
    raise exception 'Unsupported approval status';
  end if;

  select count(*)::integer into v_total
  from public.approval_requests request
  where request.location_id = v_profile.location_id
    and request.status = v_status;

  select coalesce(jsonb_agg(private.approval_request_json_v1(scoped.row_value)
      order by scoped.requested_at desc, scoped.id desc), '[]'::jsonb)
    into v_records
  from (
    select request as row_value, request.requested_at, request.id
    from public.approval_requests request
    where request.location_id = v_profile.location_id
      and request.status = v_status
    order by request.requested_at desc, request.id desc
    limit v_page_size
    offset ((v_page - 1)::bigint * v_page_size::bigint)
  ) scoped;

  return jsonb_build_object(
    'records', v_records,
    'total_count', v_total,
    'page', v_page,
    'page_size', v_page_size
  );
end;
$$;


--
-- Name: approval_requests_page_v2(text, text, integer, integer, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.approval_requests_page_v2(p_session_token text, p_status text DEFAULT 'pending'::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 10, p_requested_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_requested_before timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_status text := lower(trim(coalesce(p_status, 'pending')));
  v_page integer := least(greatest(coalesce(p_page, 1), 1), 10000);
  v_page_size integer := least(greatest(coalesce(p_page_size, 10), 1), 100);
  v_total integer;
  v_records jsonb;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Approval session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may review approval requests';
  end if;
  if v_status not in ('pending', 'approved', 'rejected') then
    raise exception 'Unsupported approval status';
  end if;

  select count(*)::integer into v_total
  from public.approval_requests request
  where request.location_id = v_profile.location_id
    and request.status = v_status
    and (p_requested_from is null or request.requested_at >= p_requested_from)
    and (p_requested_before is null or request.requested_at < p_requested_before);

  select coalesce(jsonb_agg(private.approval_request_json_v1(scoped.row_value)
      order by scoped.requested_at desc, scoped.id desc), '[]'::jsonb)
    into v_records
  from (
    select request as row_value, request.requested_at, request.id
    from public.approval_requests request
    where request.location_id = v_profile.location_id
      and request.status = v_status
      and (p_requested_from is null or request.requested_at >= p_requested_from)
      and (p_requested_before is null or request.requested_at < p_requested_before)
    order by request.requested_at desc, request.id desc
    limit v_page_size
    offset ((v_page - 1)::bigint * v_page_size::bigint)
  ) scoped;

  return jsonb_build_object(
    'records', v_records,
    'total_count', v_total,
    'page', v_page,
    'page_size', v_page_size
  );
end;
$$;


--
-- Name: approve_inventory_approval_request_v1(text, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.approve_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_request public.approval_requests;
  v_product record;
  v_new_quantity numeric;
  v_transaction_id uuid;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may approve requests';
  end if;

  select request.* into v_request
  from public.approval_requests request
  where request.id = p_request_id
  for update;
  if not found then raise exception 'Approval request not found'; end if;
  if v_request.location_id <> v_profile.location_id then
    raise exception 'Approval request is outside the active location';
  end if;
  if v_request.status <> 'pending' then
    raise exception 'Approval request is already %', v_request.status;
  end if;

  if v_request.request_type <> 'discount' then
    select product.id, product.product_quantity,
        coalesce(product.is_active, true) as is_active
      into v_product
    from public.products product
    where product.id = v_request.product_id
      and product.location_id = v_profile.location_id
    for update;

    if not found or not v_product.is_active then
      raise exception 'Item not found, disabled, or outside the active location';
    end if;
    if v_request.requested_quantity <= 0 then
      raise exception 'Requested quantity is invalid';
    end if;
    if v_request.request_type = 'write_off'
        and v_request.requested_quantity > v_product.product_quantity then
      raise exception 'Write-off conflict: only % remains in stock',
        v_product.product_quantity;
    end if;

    v_new_quantity := case v_request.request_type
      when 'restock' then v_product.product_quantity
        + v_request.requested_quantity
      else v_product.product_quantity - v_request.requested_quantity
    end;

    update public.products set product_quantity = v_new_quantity
    where id = v_request.product_id
      and location_id = v_profile.location_id;

    insert into public.transaction_history (
      product_id, transaction_type, quantity_change, new_quantity,
      location_id, user_id, user_name, note
    ) values (
      v_request.product_id,
      case v_request.request_type when 'restock' then 'stock_in'
        else 'write_off' end,
      case v_request.request_type when 'restock'
        then v_request.requested_quantity
        else -v_request.requested_quantity end,
      v_new_quantity, v_profile.location_id, v_request.requested_by_id,
      v_request.requested_by_name,
      concat_ws(': ',
        case when v_request.request_type = 'write_off'
          then v_request.reason else null end,
        nullif(v_request.note, ''),
        'Approved by ' || v_profile.profile_name
      )
    ) returning id into v_transaction_id;
  end if;

  update public.approval_requests
  set status = 'approved',
      reviewed_by_id = v_profile.profile_id,
      reviewed_by_name = v_profile.profile_name,
      reviewed_at = now(),
      review_note = nullif(trim(coalesce(p_review_note, '')), ''),
      transaction_id = v_transaction_id
  where id = v_request.id
  returning * into v_request;

  perform private.upsert_inventory_approval_notification_v1(v_request);
  return private.approval_request_json_v1(v_request);
end;
$$;


--
-- Name: assign_order_helper_v1(text, uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.assign_order_helper_v1(p_session_token text, p_order_id uuid, p_helper_id text, p_expected_helper_id text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_helper public.profiles;
  v_order public.orders;
  v_helper_id text := nullif(trim(coalesce(p_helper_id, '')), '');
  v_expected_helper_id text := nullif(trim(coalesce(p_expected_helper_id, '')), '');
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Assignment session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then raise exception 'assignment_not_allowed'; end if;

  select helper.* into v_helper
  from public.profiles helper
  where helper.id::text = v_helper_id
    and helper.location_id = v_profile.location_id
    and lower(helper.role) = 'helper';
  if not found then raise exception 'assignment_helper_unavailable'; end if;

  update public.orders customer_order
  set assigned_helper_id = v_helper.id::text,
      assigned_helper_name = v_helper.name,
      assigned_at = now(),
      assigned_by_admin_id = v_profile.profile_id::text,
      assigned_by_admin_name = v_profile.profile_name,
      updated_at = now()
  where customer_order.id = p_order_id
    and customer_order.location_id = v_profile.location_id
    and customer_order.status = 'pending'
    and customer_order.assigned_helper_id is not distinct from v_expected_helper_id
  returning customer_order.* into v_order;

  if found then
    return jsonb_build_object('order', to_jsonb(v_order), 'reused', false);
  end if;
  raise exception 'order_assignment_conflict';
end;
$$;


--
-- Name: auto_assign_pending_orders_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.auto_assign_pending_orders_v1(p_session_token text) RETURNS TABLE(order_id text, helper_id text, helper_name text, assigned_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_role text;
  v_location_id uuid;
  v_order_id public.orders.id%type;
  v_helper_id public.profiles.id%type;
  v_helper_name public.profiles.name%type;
  v_assigned_at timestamptz;
  v_auto_assign boolean := true;
begin
  select session_profile.role,
         session_profile.location_id
    into v_role, v_location_id
    from private.require_app_session_v1(p_session_token) session_profile;

  if not found or v_role not in ('admin', 'staff', 'cashier', 'helper', 'bodegero') then
    raise exception 'Application session is invalid or expired';
  end if;

  -- No per-Helper cap: every online Helper is eligible; workload only orders
  -- the candidates (fewest active orders first).
  select coalesce(settings.auto_assign_orders, true)
    into v_auto_assign
    from public.store_settings settings
   where settings.location_id = v_location_id;
  if not found then
    v_auto_assign := true;
  end if;
  if not v_auto_assign then return; end if;

  -- All clients reconciling the same store serialize behind one transaction
  -- lock. The conditional UPDATE remains the final ownership guard.
  perform pg_advisory_xact_lock(
    hashtextextended('auto-assign:' || v_location_id::text, 0)
  );

  for v_order_id in
    select pending.id
      from public.orders pending
     where pending.location_id = v_location_id
       and lower(pending.status) = 'pending'
       and pending.assigned_helper_id is null
       -- Orders that are only heavy items go to the Bodegero loading queue.
       and exists (
         select 1 from jsonb_array_elements(pending.items) item
         where item ->> 'requires_loading' is distinct from 'true'
       )
     order by pending.created_at asc, pending.id asc
     for update skip locked
  loop
    select profile.id, profile.name
      into v_helper_id, v_helper_name
      from public.staff_presence presence
      join public.profiles profile
        -- Presence identity is written by the custom-auth client. Compare its
        -- textual representation to the numeric profile key so this migration
        -- remains compatible with the repository's existing presence schema.
        on profile.id::text = presence.user_id::text
       and profile.location_id = v_location_id
      left join lateral (
        select count(*) filter (
                 where lower(work.status) in ('pending', 'prepared')
               )::integer as active_count
          from public.orders work
         where work.location_id = v_location_id
           -- orders.assigned_helper_id is text while profiles.id is bigint.
           -- Cast the profile key once; do not cast the order column so an
           -- assignment lookup index can remain usable.
           and work.assigned_helper_id = profile.id::text
      ) workload on true
     where presence.location_id = v_location_id::text
       and presence.is_online = true
       and presence.last_seen_at >= clock_timestamp() - interval '2 minutes'
       and lower(presence.user_role) = 'helper'
       and lower(profile.role) = 'helper'
     -- 1. fewest active orders, 2. first online (earliest sign-in),
     -- 3. stable id tie-break.
     order by coalesce(workload.active_count, 0) asc,
              presence.logged_in_at asc nulls last,
              profile.id asc
     limit 1;

    if v_helper_id is null then
      exit;
    end if;

    v_assigned_at := clock_timestamp();

    update public.orders assigned
       set assigned_helper_id = v_helper_id::text,
           assigned_helper_name = v_helper_name,
           assigned_at = v_assigned_at,
           assigned_by_admin_id = null,
           assigned_by_admin_name = null
     where assigned.id = v_order_id
       and assigned.location_id = v_location_id
       and lower(assigned.status) = 'pending'
       and assigned.assigned_helper_id is null;

    if found then
      order_id := v_order_id::text;
      helper_id := v_helper_id::text;
      helper_name := v_helper_name;
      assigned_at := v_assigned_at;
      return next;
    end if;
  end loop;
end;
$$;


--
-- Name: bodegero_loading_history_v1(text, integer, text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.bodegero_loading_history_v1(p_session_token text, p_page integer DEFAULT 1, p_search text DEFAULT ''::text, p_page_size integer DEFAULT 20) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_actor record;
  v_page integer := least(greatest(coalesce(p_page, 1), 1), 10000);
  v_page_size integer := least(greatest(coalesce(p_page_size, 20), 1), 100);
  v_search text := lower(trim(coalesce(p_search, '')));
  v_total integer;
  v_records jsonb;
BEGIN
  SELECT * INTO v_actor
  FROM private.require_app_session_v1(p_session_token);
  IF NOT FOUND OR v_actor.role <> 'bodegero' THEN
    RAISE EXCEPTION 'Bodegero session required' USING errcode = '42501';
  END IF;

  WITH scoped AS (
    SELECT proof.order_id, proof.truck_plate, proof.captured_at,
      orders.status, orders.items
    FROM public.order_loading_proofs proof
    JOIN public.orders orders ON orders.id = proof.order_id
    WHERE proof.location_id = v_actor.location_id
      AND orders.location_id = v_actor.location_id
      AND proof.bodegero_id = v_actor.profile_id
      AND (
        v_search = ''
        OR strpos(lower(proof.order_id::text), v_search) > 0
        OR strpos(lower(proof.truck_plate), v_search) > 0
        OR EXISTS (
          SELECT 1
          FROM jsonb_array_elements(coalesce(orders.items::jsonb, '[]'::jsonb)) item
          WHERE coalesce(item ->> 'requires_loading', 'false') = 'true'
            AND strpos(lower(coalesce(item ->> 'product_name', '')), v_search) > 0
        )
      )
  ), page_rows AS (
    SELECT * FROM scoped
    ORDER BY captured_at DESC, order_id DESC
    OFFSET (v_page::bigint - 1) * v_page_size LIMIT v_page_size
  )
  SELECT
    (SELECT count(*) FROM scoped),
    coalesce((
      SELECT jsonb_agg(jsonb_build_object(
        'order_id', row.order_id,
        'truck_plate', row.truck_plate,
        'captured_at', row.captured_at,
        'status', row.status,
        'items', coalesce((
          SELECT jsonb_agg(jsonb_build_object(
            'product_name', coalesce(item ->> 'product_name', 'Unknown product'),
            'quantity', item -> 'quantity'
          ))
          FROM jsonb_array_elements(coalesce(row.items::jsonb, '[]'::jsonb)) item
          WHERE coalesce(item ->> 'requires_loading', 'false') = 'true'
        ), '[]'::jsonb)
      ) ORDER BY row.captured_at DESC, row.order_id DESC)
      FROM page_rows row
    ), '[]'::jsonb)
  INTO v_total, v_records;

  RETURN jsonb_build_object(
    'records', v_records,
    'total_count', v_total,
    'page', v_page,
    'page_size', v_page_size
  );
END;
$$;


--
-- Name: bodegero_loading_history_v2(text, integer, text, integer, timestamp with time zone, timestamp with time zone, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.bodegero_loading_history_v2(p_session_token text, p_page integer DEFAULT 1, p_search text DEFAULT ''::text, p_page_size integer DEFAULT 20, p_start timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end timestamp with time zone DEFAULT NULL::timestamp with time zone, p_status text DEFAULT 'all'::text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_page integer := least(greatest(coalesce(p_page, 1), 1), 10000);
  v_page_size integer := least(greatest(coalesce(p_page_size, 20), 1), 100);
  v_search text := lower(trim(coalesce(p_search, '')));
  v_status text := lower(trim(coalesce(p_status, 'all')));
  v_total integer;
  v_records jsonb;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'bodegero' then
    raise exception 'Bodegero session required' using errcode = '42501';
  end if;
  if v_status not in ('all', 'waiting', 'ready', 'completed', 'cancelled')
     or (p_start is not null and p_end is not null and p_start >= p_end) then
    raise exception 'Invalid loading history filters';
  end if;

  with scoped as (
    select proof.order_id, proof.truck_plate, proof.captured_at,
      orders.status, orders.items
    from public.order_loading_proofs proof
    join public.orders orders on orders.id = proof.order_id
    where proof.location_id = v_actor.location_id
      and orders.location_id = v_actor.location_id
      and proof.bodegero_id = v_actor.profile_id
      and (p_start is null or proof.captured_at >= p_start)
      and (p_end is null or proof.captured_at < p_end)
      and (
        v_status = 'all'
        or (v_status = 'waiting' and orders.status in ('pending', 'solo_picking'))
        or (v_status = 'ready' and orders.status = 'prepared')
        or (v_status = 'completed' and orders.status = 'completed')
        or (v_status = 'cancelled' and orders.status in ('cancelled', 'returned'))
      )
      and (
        v_search = ''
        or strpos(lower(proof.order_id::text), v_search) > 0
        or strpos(lower(proof.truck_plate), v_search) > 0
        or exists (
          select 1
          from jsonb_array_elements(coalesce(orders.items::jsonb, '[]'::jsonb)) item
          where coalesce(item ->> 'requires_loading', 'false') = 'true'
            and strpos(lower(coalesce(item ->> 'product_name', '')), v_search) > 0
        )
      )
  ), page_rows as (
    select * from scoped
    order by captured_at desc, order_id desc
    offset (v_page::bigint - 1) * v_page_size limit v_page_size
  )
  select
    (select count(*) from scoped),
    coalesce((
      select jsonb_agg(jsonb_build_object(
        'order_id', row.order_id,
        'truck_plate', row.truck_plate,
        'captured_at', row.captured_at,
        'status', row.status,
        'items', coalesce((
          select jsonb_agg(jsonb_build_object(
            'product_name', coalesce(item ->> 'product_name', 'Unknown product'),
            'quantity', item -> 'quantity'
          ))
          from jsonb_array_elements(coalesce(row.items::jsonb, '[]'::jsonb)) item
          where coalesce(item ->> 'requires_loading', 'false') = 'true'
        ), '[]'::jsonb)
      ) order by row.captured_at desc, row.order_id desc)
      from page_rows row
    ), '[]'::jsonb)
  into v_total, v_records;

  return jsonb_build_object(
    'records', v_records,
    'total_count', v_total,
    'page', v_page,
    'page_size', v_page_size
  );
end;
$$;


--
-- Name: bodegero_performance_v1(text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.bodegero_performance_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare v_actor record; v_result jsonb;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'admin' then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if p_period_start is null or p_period_end <= p_period_start then
    raise exception 'performance_period_invalid';
  end if;
  with heavy_orders as (
    select h.order_id, h.assigned_bodegero_id as employee_id,
      h.loading_verified_at,
      h.loading_started_at,
      h.loading_paused_seconds,
      h.bodegero_assigned_at,
      h.status,
      coalesce((select sum(1 + case
        when coalesce((item ->> 'quantity')::numeric, 0) <= 1 then 0
        when (item ->> 'quantity')::numeric <= 5 then .25
        when (item ->> 'quantity')::numeric <= 10 then .5
        when (item ->> 'quantity')::numeric <= 20 then .75
        else 1 end)
        from jsonb_array_elements(h.items) item
        where item ->> 'requires_loading' = 'true'), 0)::numeric as points
    from public.order_history h
    where h.location_id = v_actor.location_id
      and h.bodegero_assigned_at >= p_period_start
      and h.bodegero_assigned_at < p_period_end
      and h.assigned_bodegero_id is not null
      and exists (select 1 from jsonb_array_elements(h.items) item
        where item ->> 'requires_loading' = 'true')
  ), measured as (
    select *, case when loading_started_at is not null
        and bodegero_assigned_at <= loading_started_at
        and loading_verified_at >= loading_started_at
        and extract(epoch from (loading_verified_at - loading_started_at))
            > coalesce(loading_paused_seconds, 0)
      then (extract(epoch from (loading_verified_at - loading_started_at))
        - coalesce(loading_paused_seconds, 0)) / 60 end as active_minutes,
      case when loading_started_at is not null
          and bodegero_assigned_at <= loading_started_at
          and loading_verified_at >= loading_started_at
          and extract(epoch from (loading_verified_at - bodegero_assigned_at))
              > coalesce(loading_paused_seconds, 0)
        then (extract(epoch from (loading_verified_at - bodegero_assigned_at))
          - coalesce(loading_paused_seconds, 0)) / 60 end as service_minutes,
      case when loading_started_at >= bodegero_assigned_at then
          extract(epoch from (loading_started_at - bodegero_assigned_at)) / 60
        end as start_delay_minutes
    from heavy_orders
  ), grouped as (
    select employee_id,
      count(*)::integer as assigned_count,
      count(*) filter (where loading_verified_at is not null)::integer as completed_count,
      count(*) filter (where loading_verified_at is null and status not in ('cancelled', 'returned')
        and bodegero_assigned_at < now() - interval '24 hours')::integer as overdue_count,
      count(active_minutes)::integer as valid_timing_count,
      count(*) filter (where loading_verified_at is not null and active_minutes is null)::integer as excluded_timing_count,
      coalesce(sum(points) filter (where loading_verified_at is not null), 0) as workload_points,
      coalesce(sum(points) filter (where active_minutes is not null), 0) as timed_points,
      coalesce(sum(active_minutes), 0) as total_active_minutes,
      coalesce(sum(loading_paused_seconds) filter (where loading_verified_at is not null), 0) / 60
        as total_paused_minutes,
      avg(start_delay_minutes) filter (where active_minutes is not null)
        as average_start_delay_minutes,
      percentile_cont(.5) within group (order by active_minutes) as median_minutes,
      count(*) filter (where active_minutes is not null
        and service_minutes <= 20 + 5 * points)::integer as on_time_count
    from measured group by employee_id
  ), scored as (
    select g.*,
      case when valid_timing_count > 0 then
        round(on_time_count * 100.0 / valid_timing_count, 1) end as on_time_rate,
      case when valid_timing_count > 0 and total_active_minutes > 0 then
        round(timed_points * 60.0 / total_active_minutes, 2) end as points_per_hour,
      case when completed_count + overdue_count > 0 then
        round(completed_count * 100.0 / (completed_count + overdue_count), 1) end as completion_rate
    from grouped g
  ), ranked as (
    select s.*,
      case when valid_timing_count >= 5 then
        case when max(workload_points) filter (where valid_timing_count >= 5) over ()
               = min(workload_points) filter (where valid_timing_count >= 5) over () then 50
        else (workload_points - min(workload_points) filter (where valid_timing_count >= 5) over ())
          * 100 / nullif(max(workload_points) filter (where valid_timing_count >= 5) over ()
          - min(workload_points) filter (where valid_timing_count >= 5) over (), 0) end end as throughput_peer,
      case when valid_timing_count >= 5 then
        case when max(points_per_hour) filter (where valid_timing_count >= 5) over ()
               = min(points_per_hour) filter (where valid_timing_count >= 5) over () then 50
        else (points_per_hour - min(points_per_hour) filter (where valid_timing_count >= 5) over ())
          * 100 / nullif(max(points_per_hour) filter (where valid_timing_count >= 5) over ()
          - min(points_per_hour) filter (where valid_timing_count >= 5) over (), 0) end end as pace_peer
    from scored s
  )
  select jsonb_build_object(
    'total_completed', coalesce(sum(completed_count), 0),
    'total_workload_points', coalesce(sum(workload_points), 0),
    'total_valid_timing', coalesce(sum(valid_timing_count), 0),
    'records', coalesce(jsonb_agg(jsonb_build_object(
      'employee_id', profile.id::text,
      'employee_name', profile.name,
      'is_active', profile.is_active,
      'assigned_count', coalesce(r.assigned_count, 0),
      'completed_count', coalesce(r.completed_count, 0),
      'overdue_count', coalesce(r.overdue_count, 0),
      'valid_timing_count', coalesce(r.valid_timing_count, 0),
      'excluded_timing_count', coalesce(r.excluded_timing_count, 0),
      'workload_points', coalesce(r.workload_points, 0),
      'median_minutes', r.median_minutes,
      'total_paused_minutes', r.total_paused_minutes,
      'average_start_delay_minutes', r.average_start_delay_minutes,
      'on_time_rate', r.on_time_rate,
      'points_per_hour', r.points_per_hour,
      'completion_rate', r.completion_rate,
      'score', case when r.valid_timing_count >= 5 then round(
        r.on_time_rate * .40 + r.throughput_peer * .30
        + r.pace_peer * .20 + r.completion_rate * .10, 1) end
      ) order by profile.name), '[]'::jsonb)
  ) into v_result
  from public.profiles profile left join ranked r on r.employee_id = profile.id::text
  where profile.location_id = v_actor.location_id and profile.role = 'bodegero';
  return coalesce(v_result, '{"records":[]}'::jsonb);
end;
$$;


--
-- Name: cancel_customer_order_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.cancel_customer_order_v1(p_session_token text, p_order_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_order public.orders;
  v_item record;
  v_new_quantity numeric;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Cancellation session is invalid or expired'; end if;
  if v_profile.role not in ('admin', 'staff', 'cashier') then
    raise exception 'This account cannot cancel orders';
  end if;

  select customer_order.* into v_order
  from public.orders customer_order
  where customer_order.id = p_order_id
    and customer_order.location_id = v_profile.location_id
  for update;
  if not found then raise exception 'order_cannot_be_cancelled'; end if;

  if v_order.status = 'cancelled' then
    return jsonb_build_object('order', to_jsonb(v_order), 'reused', true);
  end if;
  if v_order.status = 'completed' then
    raise exception 'order_cannot_be_cancelled';
  end if;
  if v_order.status not in ('pending', 'prepared', 'solo_picking') then
    raise exception 'order_cannot_be_cancelled';
  end if;

  perform product.id
  from public.products product
  join (
    select (entry.value ->> 'product_id')::uuid as product_id
    from jsonb_array_elements(v_order.items) entry
    group by (entry.value ->> 'product_id')::uuid
  ) requested on requested.product_id = product.id
  where product.location_id = v_profile.location_id
  order by product.id
  for update of product;

  for v_item in
    select
      (entry.value ->> 'product_id')::uuid as product_id,
      sum((entry.value ->> 'quantity')::numeric) as quantity
    from jsonb_array_elements(v_order.items) entry
    group by (entry.value ->> 'product_id')::uuid
    order by (entry.value ->> 'product_id')::uuid
  loop
    update public.products product
    set product_quantity = product.product_quantity + v_item.quantity
    where product.id = v_item.product_id
      and product.location_id = v_profile.location_id
    returning product.product_quantity into v_new_quantity;
    if not found then raise exception 'inventory_changed'; end if;

    insert into public.transaction_history (
      product_id, transaction_type, quantity_change, new_quantity,
      location_id, user_id, user_name, operation_id
    ) values (
      v_item.product_id, 'order_cancelled', v_item.quantity, v_new_quantity,
      v_profile.location_id, v_profile.profile_id, v_profile.profile_name,
      'cancel:' || v_order.id::text
    );
  end loop;

  update public.orders customer_order
  set status = 'cancelled',
      cancelled_by_id = v_profile.profile_id::text,
      cancelled_by_name = v_profile.profile_name,
      cancelled_at = now()
  where customer_order.id = v_order.id
  returning customer_order.* into v_order;

  return jsonb_build_object('order', to_jsonb(v_order), 'reused', false);
end;
$$;


--
-- Name: capture_restock_forecast_evidence_v1(uuid, uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.capture_restock_forecast_evidence_v1(p_location_id uuid, p_after uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 25) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE v_ids uuid[]; v_count integer; v_inserted integer;
BEGIN
 PERFORM private.forecast_maintenance_scope_v1(p_location_id);
 IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 THEN
  RAISE EXCEPTION 'Invalid capture batch size' USING ERRCODE='22023';
 END IF;
 -- Visit bounded transaction IDs, including unmatched records, so missing evidence
 -- cannot starve later transactions. Wrap the durable cursor after each full sweep.
 SELECT array_agg(q.id ORDER BY q.id) INTO v_ids FROM (
  SELECT t.id FROM public.transaction_history t
  WHERE t.location_id=p_location_id AND t.transaction_type='stock_in'
   AND t.quantity_change>0 AND (p_after IS NULL OR t.id>p_after)
  ORDER BY t.id LIMIT p_limit
 ) q;
 v_count := coalesce(cardinality(v_ids),0);
 -- Snapshot only valid evidence. A PK conflict keeps the first captured match unchanged.
 INSERT INTO private.restock_forecast_evidence (
  transaction_id,location_id,product_id,approval_id,result_id,transaction_at,
  result_created_at,stock_before,actual_stock_in,payload,supporting_series)
 SELECT t.id,t.location_id,t.product_id,a.id,r.id,t.created_at,r.created_at,
        t.new_quantity-t.quantity_change,t.quantity_change,
        r.evidence || jsonb_build_object('matched_result_id',r.id,
         'requested_model_key',r.requested_model_key,
         'matched_result_created_at',r.created_at,
         'publication_completed_at',r.publication_completed_at,
         'matched_received_quantity',t.quantity_change,
         'signed_quantity_difference',t.quantity_change-(r.evidence->>'suggested_quantity')::numeric,
         'absolute_difference',abs(t.quantity_change-(r.evidence->>'suggested_quantity')::numeric)),
        r.output_bundle #> '{outputs,preliminary_forecasts,series,0}'
 FROM public.transaction_history t
 JOIN LATERAL (
  SELECT a.* FROM public.approval_requests a
  WHERE a.transaction_id=t.id AND a.location_id=t.location_id AND a.product_id=t.product_id
   AND a.status='approved' AND a.request_type='restock' AND a.requested_quantity=t.quantity_change
  ORDER BY a.reviewed_at,a.id LIMIT 1
 ) a ON true
 JOIN LATERAL (
  SELECT er.*,published.completed_at AS publication_completed_at,ev.evidence
  FROM private.forecast_execution_results er
  JOIN private.forecast_jobs published ON published.id=er.job_id
   AND published.status='succeeded' AND published.completed_at<t.created_at
   AND published.location_id=er.location_id AND published.product_id=er.product_id
  CROSS JOIN LATERAL (SELECT private.historical_preliminary_evidence_v1(
    er.output_bundle,(t.created_at AT TIME ZONE 'Asia/Manila')::date,
    a.unit,t.new_quantity-t.quantity_change) AS evidence) ev
  WHERE er.product_id=t.product_id AND er.location_id=t.location_id
   AND er.created_at<t.created_at
   AND er.as_of_business_date=(t.created_at AT TIME ZONE 'Asia/Manila')::date
   AND er.requested_model_key='blend' AND er.horizon_days=28
   AND lower(btrim(er.inventory_unit))=lower(btrim(a.unit))
   AND ev.evidence IS NOT NULL
  ORDER BY er.created_at DESC,er.id DESC LIMIT 1
 ) r ON true
 WHERE t.location_id=p_location_id AND t.id=ANY(v_ids)
  AND t.transaction_type='stock_in' AND t.quantity_change>0
  AND t.new_quantity IS NOT NULL AND t.new_quantity-t.quantity_change>=0
  AND NOT EXISTS (SELECT 1 FROM private.restock_forecast_evidence e WHERE e.transaction_id=t.id)
  AND NOT EXISTS (SELECT 1 FROM public.forecast_recommendation_snapshots h
   WHERE h.request_id=a.id AND h.location_id_snapshot=t.location_id
    AND h.product_id_snapshot=t.product_id AND h.inventory_unit_snapshot=a.unit
    AND h.created_at<=t.created_at)
 ON CONFLICT (transaction_id) DO NOTHING;

 GET DIAGNOSTICS v_inserted = ROW_COUNT;
 RETURN jsonb_build_object('visited',v_count,'captured',v_inserted,
  'done',v_count<p_limit,'next_after',CASE WHEN v_count<p_limit THEN NULL ELSE v_ids[v_count] END);
END; $$;


--
-- Name: claim_expired_approval_evidence_v1(text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.claim_expired_approval_evidence_v1(p_session_token text, p_limit integer DEFAULT 25) RETURNS TABLE(storage_path text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_limit integer := greatest(1, least(coalesce(p_limit, 25), 100));
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;

  return query
  with candidates as (
    select upload.id
    from private.approval_evidence_uploads upload
    where upload.location_id = v_profile.location_id
      and (upload.cleanup_claimed_at is not null
        or upload.expires_at <= now() - interval '1 hour')
      and not exists (
        select 1 from public.approval_requests request
        where request.proof_storage_path = upload.storage_path
      )
    order by coalesce(upload.cleanup_claimed_at, upload.expires_at), upload.id
    limit v_limit
    for update skip locked
  ), claimed as (
    update private.approval_evidence_uploads upload
    set cleanup_claimed_at = coalesce(upload.cleanup_claimed_at, now())
    where upload.id in (select candidate.id from candidates candidate)
    returning upload.storage_path
  )
  select claimed.storage_path from claimed;
end;
$$;


--
-- Name: claim_forecast_job_v1(text, integer, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.claim_forecast_job_v1(p_worker_id text, p_lease_seconds integer, p_job_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $$
DECLARE
    v_job private.forecast_jobs%ROWTYPE;
    v_now timestamptz := clock_timestamp();
    v_vector jsonb;
BEGIN
    IF p_worker_id IS NULL OR length(btrim(p_worker_id)) NOT BETWEEN 1 AND 96
       OR p_lease_seconds IS NULL OR p_lease_seconds NOT BETWEEN 30 AND 900 THEN
        RAISE EXCEPTION 'Invalid worker claim parameters' USING ERRCODE = '22023';
    END IF;

    LOOP
        SELECT j.* INTO v_job
          FROM private.forecast_jobs AS j
         WHERE (p_job_id IS NULL OR j.id = p_job_id)
           AND (
                (j.status = 'queued' AND j.available_at <= v_now)
                OR (j.status = 'running' AND j.lease_expires_at <= v_now)
           )
         ORDER BY (j.priority + floor(extract(epoch FROM (v_now-j.created_at))/60)) DESC, j.available_at, j.created_at, j.id
         LIMIT 1
         FOR UPDATE SKIP LOCKED;
        IF NOT FOUND THEN
            RETURN NULL;
        END IF;

        IF v_job.attempt_count >= v_job.max_attempts THEN
            UPDATE private.forecast_jobs
               SET status = 'failed', completed_at = v_now,
                   safe_error_code = 'attempt_limit_reached',
                   lease_owner = NULL, lease_token = NULL,
                   lease_expires_at = NULL, updated_at = v_now
             WHERE id = v_job.id;
            IF p_job_id IS NOT NULL THEN RETURN NULL; END IF;
            CONTINUE;
        END IF;

        IF NOT EXISTS (
            SELECT 1 FROM private.forecast_input_revisions AS r
             WHERE r.location_id = v_job.location_id
               AND r.product_id = v_job.product_id
               AND r.sales_revision = v_job.sales_revision
               AND r.product_revision = v_job.product_revision
        ) THEN
            UPDATE private.forecast_jobs
               SET status = 'superseded', completed_at = v_now,
                   safe_error_code = 'forecast_inputs_superseded',
                   lease_owner = NULL, lease_token = NULL,
                   lease_expires_at = NULL, updated_at = v_now
             WHERE id = v_job.id;
            IF p_job_id IS NOT NULL THEN RETURN NULL; END IF;
            CONTINUE;
        END IF;
        IF NOT EXISTS (
            SELECT 1 FROM public.products AS p
             WHERE p.id = v_job.product_id
               AND p.location_id = v_job.location_id
               AND p.is_active IS TRUE
        ) THEN
            UPDATE private.forecast_jobs
               SET status = 'superseded', completed_at = v_now,
                   safe_error_code = 'forecast_product_inactive',
                   lease_owner = NULL, lease_token = NULL,
                   lease_expires_at = NULL, updated_at = v_now
             WHERE id = v_job.id;
            IF p_job_id IS NOT NULL THEN RETURN NULL; END IF;
            CONTINUE;
        END IF;

        UPDATE private.forecast_jobs AS j
           SET status = 'running', attempt_count = j.attempt_count + 1,
               lease_owner = p_worker_id, lease_token = gen_random_uuid(),
               lease_expires_at = v_now + make_interval(secs => p_lease_seconds),
               started_at = coalesce(j.started_at, v_now),
               completed_at = NULL, safe_error_code = NULL, updated_at = v_now
         WHERE j.id = v_job.id
         RETURNING j.* INTO v_job;

        SELECT coalesce(
                   jsonb_agg(
                       jsonb_build_array(r.product_id::text, r.sales_revision, r.product_revision)
                       ORDER BY r.product_id
                   ), '[]'::jsonb
               ) INTO v_vector
          FROM private.forecast_input_revisions AS r
         WHERE r.location_id = v_job.location_id;
        RETURN to_jsonb(v_job) || jsonb_build_object('scope_revision_vector', v_vector);
    END LOOP;
END;
$$;


--
-- Name: claim_order_loading_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.claim_order_loading_v1(p_session_token text, p_order_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_order public.orders%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'bodegero' then
    raise exception 'bodegero_required' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.staff_presence presence
    where presence.user_id = v_actor.profile_id::text
      and presence.location_id = v_actor.location_id::text
      and lower(presence.user_role) = 'bodegero'
      and presence.is_online = true
      and presence.logged_out_at is null
      and presence.last_seen_at >= now() - interval '2 minutes'
  ) then
    raise exception 'bodegero_unavailable' using errcode = '42501';
  end if;
  update public.orders set
    assigned_bodegero_id = v_actor.profile_id::text,
    assigned_bodegero_name = v_actor.profile_name,
    updated_at = now()
  where id = p_order_id and location_id = v_actor.location_id
    and assigned_bodegero_id is null
    and loading_verified_at is null
    and status in ('pending', 'solo_picking')
    and exists (
      select 1 from jsonb_array_elements(items) item
      where item ->> 'requires_loading' = 'true'
    )
  returning * into v_order;
  if not found then raise exception 'loading_claim_conflict'; end if;
  return to_jsonb(v_order);
end;
$$;


--
-- Name: complete_customer_order_v1(text, uuid, text, double precision, double precision, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.complete_customer_order_v1(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_profile record;
  v_order public.orders;
  v_payment_mode text;
  v_payment_reference text;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Payment session is invalid or expired'; end if;
  if v_profile.role not in ('admin', 'staff', 'cashier') then
    raise exception 'This account cannot complete payments';
  end if;

  select customer_order.* into v_order
  from public.orders customer_order
  where customer_order.id = p_order_id
    and customer_order.location_id = v_profile.location_id
  for update;
  if not found then raise exception 'order_not_prepared'; end if;

  if v_order.status = 'completed' then
    raise exception 'order_already_completed';
  end if;
  if v_order.status <> 'prepared' then
    raise exception 'order_not_prepared';
  end if;

  v_payment_mode := coalesce(
    nullif(trim(p_payment_mode), ''),
    nullif(trim(v_order.payment_mode), ''),
    'Cash'
  );
  v_payment_reference := case
    when lower(v_payment_mode) = 'gcash'
      then nullif(trim(p_payment_reference), '')
    else null
  end;
  if lower(v_payment_mode) = 'gcash'
      and (v_payment_reference is null
        or v_payment_reference !~ '^[0-9]{10,13}$') then
    raise exception 'payment_reference_invalid';
  end if;

  if v_payment_reference is not null and exists (
    select 1
    from public.orders other_order
    where other_order.location_id = v_profile.location_id
      and other_order.status = 'completed'
      and lower(trim(other_order.payment_mode)) = 'gcash'
      and lower(trim(other_order.payment_reference)) =
        lower(v_payment_reference)
      and other_order.id <> v_order.id
  ) then
    raise exception 'payment_reference_already_used';
  end if;

  begin
    update public.orders customer_order
    set status = 'completed',
        completed_at = now(),
        completed_by_id = v_profile.profile_id::text,
        completed_by_name = v_profile.profile_name,
        payment_mode = v_payment_mode,
        cash_given = coalesce(p_cash_given, customer_order.cash_given),
        change_amount = coalesce(
          p_change_amount, customer_order.change_amount),
        payment_reference = v_payment_reference
    where customer_order.id = v_order.id
      and customer_order.status = 'prepared'
    returning customer_order.* into v_order;
  exception when unique_violation then
    raise exception 'payment_reference_already_used';
  end;

  if not found then raise exception 'order_not_prepared'; end if;
  return jsonb_build_object('order', to_jsonb(v_order), 'reused', false);
end;
$_$;


--
-- Name: complete_customer_order_v2(text, uuid, text, double precision, double precision, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.complete_customer_order_v2(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text, p_gcash_account_slot text, p_gcash_destination_name text, p_gcash_destination_number text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_result jsonb;
  v_order public.orders%rowtype;
  v_slot text;
begin
  select * into v_profile from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Payment session is invalid or expired'; end if;
  if p_payment_mode is null or trim(p_payment_mode) = '' then
    raise exception 'Payment mode is required';
  end if;
  if lower(trim(p_payment_mode)) = 'gcash' then
    v_slot := lower(trim(coalesce(p_gcash_account_slot, '')));
    if v_slot not in ('primary', 'alternate') then
      raise exception 'Choose a GCash destination';
    end if;
    if length(trim(coalesce(p_gcash_destination_name, ''))) > 120 or
       length(trim(coalesce(p_gcash_destination_number, ''))) > 32 then
      raise exception 'GCash destination details are too long';
    end if;
  else
    v_slot := null;
  end if;

  -- The original completion function locks and validates the order, then
  -- records the payment and reference. This wrapper runs in one transaction.
  v_result := public.complete_customer_order_v1(
    p_session_token, p_order_id, p_payment_mode, p_cash_given,
    p_change_amount, p_payment_reference
  );
  if v_result ->> 'reused' = 'true' then return v_result; end if;

  update public.orders customer_order set
    gcash_destination_slot = v_slot,
    gcash_destination_name = case when v_slot is null then null
      else nullif(trim(p_gcash_destination_name), '') end,
    gcash_destination_number = case when v_slot is null then null
      else nullif(trim(p_gcash_destination_number), '') end
  where customer_order.id = p_order_id
    and customer_order.location_id = v_profile.location_id
    and customer_order.status = 'completed'
  returning * into v_order;
  if not found then raise exception 'order_not_prepared'; end if;
  return jsonb_build_object('order', to_jsonb(v_order), 'reused', false);
end;
$$;


--
-- Name: create_customer_order_v1(text, jsonb, numeric, numeric, text, numeric, text, text, uuid, boolean, text, text, timestamp with time zone, text, text, text, double precision, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_customer_order_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) RETURNS jsonb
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


--
-- Name: create_customer_order_v2(text, jsonb, numeric, numeric, text, numeric, text, text, uuid, boolean, text, text, timestamp with time zone, text, text, text, double precision, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_customer_order_v2(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) RETURNS jsonb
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


--
-- Name: create_customer_order_with_bodegero_v1(text, jsonb, numeric, numeric, text, numeric, text, text, uuid, boolean, text, text, timestamp with time zone, text, text, text, double precision, double precision, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_customer_order_with_bodegero_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_selected_bodegero_id text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_actor record;
  v_existing_order_id uuid;
  v_selected_name text;
  v_result jsonb;
  v_updated jsonb;
BEGIN
  IF p_selected_bodegero_id IS NULL OR
     length(trim(p_selected_bodegero_id)) = 0 THEN
    RAISE EXCEPTION 'bodegero_selection_required';
  END IF;
  IF length(trim(coalesce(p_checkout_token, ''))) < 16 THEN
    RAISE EXCEPTION 'checkout_operation_invalid';
  END IF;

  SELECT * INTO v_actor
  FROM private.require_app_session_v1(p_session_token);
  IF NOT FOUND OR v_actor.role NOT IN ('admin', 'staff', 'cashier') THEN
    RAISE EXCEPTION 'checkout_role_required' USING ERRCODE = '42501';
  END IF;

  -- Same transaction advisory key as v2. Two retries cannot create or
  -- reassign the same checkout out of order.
  PERFORM pg_advisory_xact_lock(
    hashtextextended('checkout:' || trim(p_checkout_token), 0));

  SELECT id INTO v_existing_order_id
  FROM public.orders
  WHERE checkout_operation_id = trim(p_checkout_token);

  -- IMPORTANT: reuse all existing pricing, stock locking, discount approval,
  -- idempotency, stock deduction and transaction-history safeguards.
  v_result := public.create_customer_order_v2(
    p_session_token, p_items, p_total_amount, p_discount_amount,
    p_discount_mode, p_discount_value, p_discount_reason, p_checkout_token,
    p_discount_approval_request_id, p_solo_handled,
    p_assigned_helper_id, p_assigned_helper_name, p_assigned_at,
    p_assigned_by_admin_id, p_assigned_by_admin_name, p_payment_mode,
    p_cash_given, p_change_amount
  );

  -- A duplicate retry must NEVER silently change an existing assignment.
  -- v2 already validated that this actor owns the checkout operation.
  IF v_existing_order_id IS NOT NULL THEN
    RETURN v_result;
  END IF;

  -- Validate availability at checkout. Only active, fresh, in-store,
  -- available Bodegeros are allowed, matching the auto-assignment trigger.
  SELECT worker.name INTO v_selected_name
  FROM public.profiles AS worker
  JOIN public.staff_presence AS presence
    ON presence.user_id = worker.id::text
   AND presence.location_id = v_actor.location_id::text
   AND lower(presence.user_role) = 'bodegero'
   AND presence.is_online = true
   AND presence.logged_out_at IS NULL
   AND presence.last_seen_at >= now() - interval '2 minutes'
  WHERE worker.id::text = trim(p_selected_bodegero_id)
    AND worker.location_id = v_actor.location_id
    AND worker.role = 'bodegero'
    AND worker.is_active = true
  FOR SHARE OF presence;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'selected_bodegero_unavailable';
  END IF;

  UPDATE public.orders AS work
  SET assigned_bodegero_id = trim(p_selected_bodegero_id),
      assigned_bodegero_name = v_selected_name,
      updated_at = now()
  WHERE work.id = (v_result ->> 'id')::uuid
    AND work.location_id = v_actor.location_id
    AND work.created_by = v_actor.profile_id
    AND work.checkout_operation_id = trim(p_checkout_token)
    AND work.status IN ('pending', 'solo_picking')
    AND work.loading_verified_at IS NULL
    AND EXISTS (
      SELECT 1 FROM jsonb_array_elements(work.items) AS item
      WHERE item ->> 'requires_loading' = 'true'
    )
  RETURNING to_jsonb(work) INTO v_updated;

  IF v_updated IS NULL THEN
    -- Roll back EVERYTHING including the v2 checkout if heavy requirement,
    -- session scope or order state is no longer valid.
    RAISE EXCEPTION 'bodegero_assignment_checkout_conflict';
  END IF;

  RETURN v_updated;
END;
$$;


--
-- Name: create_discount_approval_request_v1(text, jsonb, text, numeric, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_discount_approval_request_v1(p_session_token text, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_snapshot record;
  v_request public.approval_requests;
  v_limit numeric;
  v_max numeric;
  v_reason text := nullif(trim(coalesce(p_reason, '')), '');
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;
  if v_profile.role not in ('staff', 'cashier') then
    raise exception 'Only Cashier accounts may request discount approval';
  end if;
  if v_reason is null then
    raise exception 'A reason is required for discount approval';
  end if;

  select * into v_snapshot
  from private.discount_cart_snapshot_v1(
    v_profile.location_id, p_items, p_discount_mode, p_discount_value,
    p_checkout_token
  );

  select coalesce(cashier.cashier_discount_limit_pct,
                  settings.cashier_auto_approved_discount_limit_pct, 10)
    into v_limit
  from public.profiles cashier
  left join public.store_settings settings
    on settings.location_id = cashier.location_id
  where cashier.id = v_profile.profile_id;
  v_limit := coalesce(v_limit, 10);
  select coalesce(settings.max_approved_discount_pct, 25)
    into v_max from public.store_settings settings
   where settings.location_id = v_profile.location_id;
  if v_snapshot.effective_percentage > coalesce(v_max, 25) then
    raise exception 'Discount exceeds the store maximum';
  end if;
  if v_snapshot.effective_percentage <= v_limit then
    raise exception 'This discount is within the Cashier auto-approved limit';
  end if;

  select request.* into v_request
  from public.approval_requests request
  where request.location_id = v_profile.location_id
    and request.requested_by_id = v_profile.profile_id
    and request.request_type = 'discount'
    and request.checkout_token = trim(p_checkout_token)
    and request.cart_fingerprint = v_snapshot.cart_fingerprint
    and request.status in ('pending', 'approved')
    and request.used_at is null
  order by request.requested_at desc
  limit 1;

  if found then return private.approval_request_json_v1(v_request); end if;

  insert into public.approval_requests (
    location_id, request_type, requested_by_id, requested_by_name,
    requested_by_role, reason, discount_mode, discount_value,
    discount_amount, discount_effective_percentage, subtotal_amount,
    cart_items, cart_fingerprint, checkout_token
  ) values (
    v_profile.location_id, 'discount', v_profile.profile_id,
    v_profile.profile_name, v_profile.role, v_reason,
    lower(trim(p_discount_mode)), p_discount_value,
    v_snapshot.discount_amount, v_snapshot.effective_percentage,
    v_snapshot.subtotal_amount, v_snapshot.normalized_items,
    v_snapshot.cart_fingerprint, trim(p_checkout_token)
  )
  on conflict (location_id, requested_by_id, checkout_token, cart_fingerprint)
    where request_type = 'discount'
      and status in ('pending', 'approved')
      and used_at is null
  do nothing
  returning * into v_request;

  if not found then
    select request.* into v_request
    from public.approval_requests request
    where request.location_id = v_profile.location_id
      and request.requested_by_id = v_profile.profile_id
      and request.request_type = 'discount'
      and request.checkout_token = trim(p_checkout_token)
      and request.cart_fingerprint = v_snapshot.cart_fingerprint
      and request.status in ('pending', 'approved')
      and request.used_at is null
    order by request.requested_at desc
    limit 1;
  end if;
  if not found then raise exception 'discount_approval_conflict'; end if;

  perform private.upsert_inventory_approval_notification_v1(v_request);
  return private.approval_request_json_v1(v_request);
end;
$$;


--
-- Name: create_inventory_approval_request_v1(text, text, uuid, numeric, text, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_inventory_approval_request_v1(p_session_token text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product record;
  v_upload private.approval_evidence_uploads;
  v_request public.approval_requests;
  v_type text := lower(trim(coalesce(p_request_type, '')));
  v_reason text := nullif(trim(coalesce(p_reason, '')), '');
  v_note text := nullif(trim(coalesce(p_note, '')), '');
  v_proof_path text := nullif(trim(coalesce(p_proof_storage_path, '')), '');
  v_proof_name text := nullif(trim(coalesce(p_proof_file_name, '')), '');
  v_proof_mime text := lower(nullif(trim(coalesce(p_proof_mime_type, '')), ''));
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Approval session is invalid or expired';
  end if;
  if v_profile.role not in ('helper', 'staff', 'cashier') then
    raise exception 'Only Cashier or Helper accounts may request stock changes';
  end if;
  if v_type not in ('restock', 'write_off') then
    raise exception 'Unsupported approval request type';
  end if;
  if p_quantity is null or p_quantity <= 0 then
    raise exception 'Quantity must be greater than 0';
  end if;

  select upload.* into v_upload
  from private.approval_evidence_uploads upload
  where upload.storage_path = v_proof_path
    and upload.location_id = v_profile.location_id
    and upload.requested_by_id = v_profile.profile_id
    and upload.file_name = v_proof_name
    and upload.mime_type = v_proof_mime
    and upload.expires_at > now()
    and upload.cleanup_claimed_at is null
  for update;
  if not found then
    raise exception 'Valid uploaded photo evidence is required';
  end if;
  if not exists (
    select 1
    from storage.objects evidence
    where evidence.bucket_id = 'approval_evidence'
      and evidence.name = v_upload.storage_path
  ) then
    raise exception 'Uploaded proof image was not found';
  end if;

  select product.id, product.location_id, product.product_name, product.sku,
      coalesce(product.unit, 'pcs') as unit,
      product.product_quantity, coalesce(product.is_active, true) as is_active
    into v_product
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id;
  if not found or not v_product.is_active then
    raise exception 'Item not found, disabled, or outside the active location';
  end if;
  if v_type = 'write_off' and v_reason is null then
    raise exception 'A write-off reason is required';
  end if;
  if v_type = 'write_off' and p_quantity > v_product.product_quantity then
    raise exception 'Cannot request more than the current stock';
  end if;

  insert into public.approval_requests (
    location_id, request_type, requested_by_id, requested_by_name,
    requested_by_role, product_id, product_name, product_sku, unit,
    requested_quantity, stock_at_request, reason, note,
    proof_storage_path, proof_file_name, proof_mime_type
  ) values (
    v_profile.location_id, v_type, v_profile.profile_id,
    v_profile.profile_name, v_profile.role, v_product.id,
    v_product.product_name, coalesce(v_product.sku, ''), v_product.unit,
    p_quantity, v_product.product_quantity, v_reason, v_note,
    v_upload.storage_path, v_upload.file_name, v_upload.mime_type
  ) returning * into v_request;

  delete from private.approval_evidence_uploads
  where id = v_upload.id;

  perform private.upsert_inventory_approval_notification_v1(v_request);
  return private.approval_request_json_v1(v_request);
end;
$$;


--
-- Name: create_inventory_approval_request_v2(text, text, text, uuid, numeric, text, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_inventory_approval_request_v2(p_session_token text, p_operation_id text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product record;
  v_upload private.approval_evidence_uploads;
  v_request public.approval_requests;
  v_existing public.approval_requests;
  v_operation_id text := nullif(trim(coalesce(p_operation_id, '')), '');
  v_type text := lower(trim(coalesce(p_request_type, '')));
  v_reason text := nullif(trim(coalesce(p_reason, '')), '');
  v_note text := nullif(trim(coalesce(p_note, '')), '');
  v_proof_path text := nullif(trim(coalesce(p_proof_storage_path, '')), '');
  v_proof_name text := nullif(trim(coalesce(p_proof_file_name, '')), '');
  v_proof_mime text := lower(nullif(trim(coalesce(p_proof_mime_type, '')), ''));
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;
  if v_profile.role not in ('helper', 'bodegero', 'staff', 'cashier') then
    raise exception 'Only Cashier, Helper, or Bodegero accounts may request stock changes';
  end if;
  if v_operation_id is null or length(v_operation_id) < 16 then
    raise exception 'approval_submission_invalid';
  end if;
  if v_type not in ('restock', 'write_off') then
    raise exception 'Unsupported approval request type';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'inventory-approval:' || v_operation_id,
    0
  ));
  select request.* into v_request
  from public.approval_requests request
  where request.submission_operation_id = v_operation_id;
  if found then
    if v_request.location_id is distinct from v_profile.location_id
        or v_request.requested_by_id is distinct from v_profile.profile_id
        or v_request.request_type is distinct from v_type
        or v_request.product_id is distinct from p_product_id then
      raise exception 'approval_submission_conflict';
    end if;
    return private.approval_request_json_v1(v_request);
  end if;

  if p_quantity is null or p_quantity <= 0 then
    raise exception 'Quantity must be greater than 0';
  end if;
  if v_proof_path is null then
    raise exception 'A supporting photo is required for stock requests';
  end if;
  if v_proof_path is not null or v_proof_name is not null or v_proof_mime is not null then
    if v_proof_path is null or v_proof_name is null or v_proof_mime is null then
      raise exception 'Photo evidence details are incomplete';
    end if;
    select upload.* into v_upload
    from private.approval_evidence_uploads upload
    where upload.storage_path = v_proof_path
      and upload.location_id = v_profile.location_id
      and upload.requested_by_id = v_profile.profile_id
      and upload.file_name = v_proof_name
      and upload.mime_type = v_proof_mime
      and upload.expires_at > now()
      and upload.cleanup_claimed_at is null
    for update;
    if not found then raise exception 'Valid uploaded photo evidence is required'; end if;
    if not exists (
      select 1 from storage.objects evidence
      where evidence.bucket_id = 'approval_evidence'
        and evidence.name = v_upload.storage_path
    ) then
      raise exception 'Uploaded proof image was not found';
    end if;
  end if;

  select product.id, product.location_id, product.product_name, product.sku,
      coalesce(product.unit, 'pcs') as unit,
      product.product_quantity, coalesce(product.is_active, true) as is_active
    into v_product
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id;
  if not found or not v_product.is_active then
    raise exception 'Item not found, disabled, or outside the active location';
  end if;
  if v_type = 'write_off' and v_reason is null then
    raise exception 'A write-off reason is required';
  end if;
  if v_type = 'write_off' and p_quantity > v_product.product_quantity then
    raise exception 'Cannot request more than the current stock';
  end if;
  -- One pending request of each kind (restock / write-off) per item: when a
  -- second staff member asks for the same thing, tell them who already did
  -- instead of creating a duplicate.
  perform pg_advisory_xact_lock(hashtextextended(
    'inventory-stock-request-pending:' || v_profile.location_id::text
      || ':' || v_product.id::text || ':' || v_type,
    0
  ));
  select request.* into v_existing
  from public.approval_requests request
  where request.location_id = v_profile.location_id
    and request.product_id = v_product.id
    and request.request_type = v_type
    and request.status = 'pending'
  order by request.requested_at
  limit 1;
  if found then
    raise exception using
      message = 'stock_request_already_pending',
      detail = private.pending_stock_request_json_v1(v_existing)::text;
  end if;

  insert into public.approval_requests (
    location_id, request_type, requested_by_id, requested_by_name,
    requested_by_role, product_id, product_name, product_sku, unit,
    requested_quantity, stock_at_request, reason, note,
    proof_storage_path, proof_file_name, proof_mime_type,
    submission_operation_id
  ) values (
    v_profile.location_id, v_type, v_profile.profile_id,
    v_profile.profile_name, v_profile.role, v_product.id,
    v_product.product_name, coalesce(v_product.sku, ''), v_product.unit,
    p_quantity, v_product.product_quantity, v_reason, v_note,
    v_proof_path, v_proof_name, v_proof_mime,
    v_operation_id
  ) returning * into v_request;

  if v_proof_path is not null then
    delete from private.approval_evidence_uploads where id = v_upload.id;
  end if;
  perform private.upsert_inventory_approval_notification_v1(v_request);
  return private.approval_request_json_v1(v_request);
end;
$$;


--
-- Name: create_product_v1(text, text, text, text, text, numeric, numeric, text, text, text, text, text, text, text, text, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_product_v1(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product public.products;
  v_operation_id text := nullif(trim(coalesce(p_operation_id, '')), '');
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Product session is invalid or expired'; end if;
  if v_operation_id is null or length(v_operation_id) < 16 then
    raise exception 'product_submission_invalid';
  end if;
  if nullif(trim(coalesce(p_sku, '')), '') is null
      or nullif(trim(coalesce(p_product_name, '')), '') is null
      or p_product_price is null or p_product_price < 0
      or p_product_quantity is null or p_product_quantity < 0
      or p_max_quantity is null or p_max_quantity < 0 then
    raise exception 'product_data_invalid';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'product-create:' || v_operation_id,
    0
  ));
  select product.* into v_product
  from public.products product
  where product.create_operation_id = v_operation_id;
  if found then
    if v_product.location_id is distinct from v_profile.location_id
        or v_product.sku is distinct from trim(p_sku)
        or v_product.product_name is distinct from trim(p_product_name) then
      raise exception 'product_submission_conflict';
    end if;
    return to_jsonb(v_product);
  end if;

  begin
    insert into public.products (
      sku, product_name, category, product_price, product_quantity,
      description, image_url, location_id, manufacturer, model,
      product_size, shelf_level, bin_number, unit, max_quantity,
      create_operation_id
    ) values (
      trim(p_sku), trim(p_product_name), p_category, p_product_price,
      p_product_quantity, p_description, p_image_url, v_profile.location_id,
      p_manufacturer, p_model, p_product_size, p_shelf_level, p_bin_number,
      coalesce(nullif(trim(p_unit), ''), 'pcs'), p_max_quantity,
      v_operation_id
    ) returning * into v_product;
  exception when unique_violation then
    raise exception 'product_sku_already_exists';
  end;

  insert into public.transaction_history (
    product_id, transaction_type, quantity_change, new_quantity,
    location_id, user_id, user_name, operation_id, operation_scope
  ) values (
    v_product.id, 'add', v_product.product_quantity,
    v_product.product_quantity, v_profile.location_id, v_profile.profile_id,
    v_profile.profile_name, v_operation_id, 'product_create'
  );
  return to_jsonb(v_product);
end;
$$;


--
-- Name: create_product_v2(text, text, text, text, text, numeric, numeric, text, text, text, text, text, text, text, text, numeric, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_product_v2(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_product public.products%rowtype;
  v_actor record;
  v_result jsonb;
begin
  if p_requires_loading is null then raise exception 'handling_required'; end if;
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'invalid_or_expired_session' using errcode = '28000'; end if;
  if nullif(trim(coalesce(p_operation_id, '')), '') is null then
    raise exception 'product_submission_invalid';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(
    'product-create:' || trim(p_operation_id), 0));
  select * into v_product from public.products
  where create_operation_id = trim(p_operation_id);
  if found then
    if v_product.location_id is distinct from v_actor.location_id
        or v_product.sku is distinct from trim(p_sku)
        or v_product.product_name is distinct from trim(p_product_name) then
      raise exception 'product_submission_conflict';
    end if;
    if v_product.requires_loading is distinct from p_requires_loading then
      raise exception 'product_submission_conflict';
    end if;
    return to_jsonb(v_product);
  end if;
  v_result := public.create_product_v1(
    p_session_token, p_operation_id, p_sku, p_product_name, p_category,
    p_product_price, p_product_quantity, p_description, p_image_url,
    p_manufacturer, p_model, p_product_size, p_shelf_level, p_bin_number,
    p_unit, p_max_quantity);
  update public.products set requires_loading = p_requires_loading
  where id = (v_result ->> 'id')::uuid returning * into v_product;
  return to_jsonb(v_product);
end;
$$;


--
-- Name: create_product_v3(text, text, text, text, text, numeric, numeric, text, text, text, text, text, text, text, text, numeric, boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_product_v3(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_result jsonb;
  v_product public.products%rowtype;
begin
  v_result := public.create_product_v2(
    p_session_token, p_operation_id, p_sku, p_product_name, p_category,
    p_product_price, p_product_quantity, p_description, p_image_url,
    p_manufacturer, p_model, p_product_size, p_shelf_level, p_bin_number,
    p_unit, p_max_quantity, p_requires_loading
  );
  update public.products
  set color = nullif(btrim(p_color), '')
  where id = (v_result ->> 'id')::uuid
  returning * into v_product;
  return to_jsonb(v_product);
end;
$$;


--
-- Name: current_profile_update_v1(text, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.current_profile_update_v1(p_session_token text, p_name text, p_email text, p_address text, p_phone text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_session record;
  v_profile public.profiles%rowtype;
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;
  if nullif(trim(coalesce(p_name, '')), '') is null then
    raise exception 'profile_name_required' using errcode = '22023';
  end if;
  if length(p_name) > 200
     or length(coalesce(p_email, '')) > 320
     or length(coalesce(p_phone, '')) > 50
     or length(coalesce(p_address, '')) > 1000 then
    raise exception 'invalid_profile_input' using errcode = '22023';
  end if;

  update public.profiles profile_row
  set name = trim(p_name),
      email = nullif(trim(coalesce(p_email, '')), ''),
      address = nullif(trim(coalesce(p_address, '')), ''),
      phone = nullif(trim(coalesce(p_phone, '')), '')
  where profile_row.id = v_session.profile_id
    and profile_row.location_id = v_session.location_id
  returning * into v_profile;

  if not found then
    raise exception 'current_profile_not_found' using errcode = 'P0002';
  end if;

  return jsonb_build_object(
    'id', v_profile.id,
    'location_id', v_profile.location_id,
    'name', v_profile.name,
    'role', v_profile.role,
    'email', v_profile.email,
    'address', v_profile.address,
    'phone', v_profile.phone,
    'must_change_password', v_profile.must_change_password
  );
end;
$$;


--
-- Name: customer_order_status_v1(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.customer_order_status_v1(p_token uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_order public.orders%rowtype;
  v_items jsonb;
begin
  select customer_order.* into v_order
  from private.order_tracking_links link
  join public.orders customer_order on customer_order.id = link.order_id
  where link.token = p_token;
  if not found then return null; end if;

  select coalesce(jsonb_agg(
    jsonb_build_object(
      'name', coalesce(item.value->>'product_name', item.value->>'productName', 'Item'),
      'quantity', coalesce((item.value->>'quantity')::numeric, 0),
      'requiresLoading', coalesce((item.value->>'requires_loading')::boolean, false),
      'picked', coalesce((item.value->>'picked')::boolean, false),
      'heavyVerified', coalesce((item.value->>'heavy_verified')::boolean, false)
    ) order by item.ordinality
  ), '[]'::jsonb) into v_items
  from jsonb_array_elements(v_order.items) with ordinality as item(value, ordinality);

  return jsonb_build_object(
    'orderNumber', upper(left(v_order.id::text, 8)),
    'status', v_order.status,
    'createdAt', v_order.created_at,
    'updatedAt', v_order.updated_at,
    'preparedAt', v_order.prepared_at,
    'completedAt', v_order.completed_at,
    'receiptOrderId', case when v_order.status = 'completed'
      then v_order.id::text else null end,
    'assigned', v_order.assigned_helper_id is not null
      or v_order.assigned_bodegero_id is not null,
    'items', v_items
  );
end;
$$;


--
-- Name: customer_order_tracking_token_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.customer_order_tracking_token_v1(p_session_token text, p_order_id uuid) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_token uuid;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found or v_profile.role not in ('admin', 'staff', 'cashier') then
    raise exception 'order_tracking_not_allowed';
  end if;

  select link.token into v_token
  from private.order_tracking_links link
  join public.orders customer_order on customer_order.id = link.order_id
  where customer_order.id = p_order_id
    and customer_order.location_id = v_profile.location_id
    and (v_profile.role = 'admin'
      or customer_order.created_by = v_profile.profile_id);
  if not found then
    raise exception 'order_tracking_not_found';
  end if;
  return v_token;
end;
$$;


--
-- Name: discount_approval_request_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.discount_approval_request_v1(p_session_token text, p_request_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_request public.approval_requests;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;

  select request.* into v_request
  from public.approval_requests request
  where request.id = p_request_id
    and request.request_type = 'discount'
    and request.location_id = v_profile.location_id
    and (v_profile.role = 'admin'
      or request.requested_by_id = v_profile.profile_id);
  if not found then raise exception 'Discount approval request not found'; end if;
  return private.approval_request_json_v1(v_request);
end;
$$;


--
-- Name: enforce_order_discount_max_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.enforce_order_discount_max_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public', 'pg_temp'
    AS $$
declare
  v_max numeric;
  v_subtotal numeric;
begin
  select max_approved_discount_pct into v_max
    from public.store_settings where location_id = new.location_id;
  v_max := coalesce(v_max, 25);
  v_subtotal := coalesce(new.total_amount, 0) + coalesce(new.discount_amount, 0);
  if v_subtotal > 0 and
     (coalesce(new.discount_amount, 0) / v_subtotal * 100) > v_max + 0.0001 then
    raise exception 'Discount exceeds the store maximum';
  end if;
  return new;
end;
$$;


--
-- Name: fail_forecast_job_v1(uuid, uuid, text, boolean, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fail_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text, p_retryable boolean, p_retry_delay_seconds integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $$
DECLARE
    v_job private.forecast_jobs%ROWTYPE;
    v_retry boolean;
BEGIN
    IF p_safe_error_code IS NULL OR p_safe_error_code NOT IN (
        'transient_network_failure', 'transient_rpc_failure',
        'upstream_rpc_rejected', 'transient_io_failure',
        'forecast_input_unavailable', 'forecast_execution_invalid',
        'forecast_execution_failed', 'worker_shutdown'
    ) OR p_retryable IS NULL OR p_retry_delay_seconds IS NULL
       OR p_retry_delay_seconds NOT BETWEEN 1 AND 600 THEN
        RAISE EXCEPTION 'Invalid forecast failure metadata' USING ERRCODE = '22023';
    END IF;
    SELECT * INTO v_job FROM private.forecast_jobs WHERE id = p_job_id FOR UPDATE;
    IF NOT FOUND OR v_job.status <> 'running'
       OR v_job.lease_token IS DISTINCT FROM p_lease_token
       OR v_job.lease_expires_at <= clock_timestamp() THEN
        RETURN 'lease_lost';
    END IF;
    v_retry := p_retryable AND v_job.attempt_count < v_job.max_attempts;
    UPDATE private.forecast_jobs
       SET status = CASE WHEN v_retry THEN 'queued' ELSE 'failed' END,
           available_at = CASE WHEN v_retry
               THEN clock_timestamp() + make_interval(secs => p_retry_delay_seconds)
               ELSE available_at END,
           completed_at = CASE WHEN v_retry THEN NULL ELSE clock_timestamp() END,
           safe_error_code = p_safe_error_code,
           lease_owner = NULL, lease_token = NULL, lease_expires_at = NULL,
           updated_at = clock_timestamp()
     WHERE id = p_job_id;
    RETURN CASE WHEN v_retry THEN 'retry_queued' ELSE 'failed' END;
END;
$$;


--
-- Name: finalize_approval_evidence_cleanup_v1(text, text[]); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.finalize_approval_evidence_cleanup_v1(p_session_token text, p_storage_paths text[]) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_deleted integer;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;

  delete from private.approval_evidence_uploads upload
  where upload.location_id = v_profile.location_id
    and upload.cleanup_claimed_at is not null
    and upload.storage_path = any(coalesce(p_storage_paths, '{}'::text[]))
    and not exists (
      select 1 from public.approval_requests request
      where request.proof_storage_path = upload.storage_path
    );
  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;


--
-- Name: finish_order_loading_v1(text, uuid, text, jsonb, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.finish_order_loading_v1(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_photo_base64 text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_actor record;
  v_order public.orders%rowtype;
  v_photo bytea;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'bodegero' then
    raise exception 'bodegero_required' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_truck_plate, '')), '') is null
      or length(trim(p_truck_plate)) > 32
      or jsonb_typeof(p_loaded_quantities) <> 'object' then
    raise exception 'loading_details_invalid';
  end if;
  if p_photo_base64 is null then raise exception 'loading_photo_invalid'; end if;
  v_photo := decode(p_photo_base64, 'base64');
  if octet_length(v_photo) < 100 or octet_length(v_photo) > 1048576
      or substring(v_photo from 1 for 3) <> decode('ffd8ff', 'hex') then
    raise exception 'loading_photo_invalid';
  end if;
  select * into v_order from public.orders
  where id = p_order_id and location_id = v_actor.location_id
    and assigned_bodegero_id = v_actor.profile_id::text
    and status in ('pending', 'solo_picking') for update;
  if not found then raise exception 'loading_assignment_conflict'; end if;
  if v_order.loading_verified_at is not null then
    raise exception 'loading_already_verified';
  end if;
  if not exists (
    select 1 from jsonb_array_elements(v_order.items) item
    where item ->> 'requires_loading' = 'true'
  ) then raise exception 'heavy_item_not_on_order'; end if;
  if exists (
    select 1 from jsonb_array_elements(v_order.items) item
    where item ->> 'requires_loading' = 'true'
      and (item ->> 'heavy_verified' is distinct from 'true'
        or not exists (
          select 1 from public.order_heavy_scans scan
          where scan.order_id = p_order_id
            and scan.product_id = (item ->> 'product_id')::uuid
            and scan.bodegero_id = v_actor.profile_id
        )
        or not (p_loaded_quantities ? (item ->> 'product_id'))
        or jsonb_typeof(p_loaded_quantities -> (item ->> 'product_id'))
           is distinct from 'number'
        or (p_loaded_quantities ->> (item ->> 'product_id')) !~ '^[0-9]+([.][0-9]+)?$'
        or (p_loaded_quantities ->> (item ->> 'product_id'))::numeric
           <> (item ->> 'quantity')::numeric)
  ) or (select count(*) from jsonb_object_keys(p_loaded_quantities)) <>
      (select count(*) from jsonb_array_elements(v_order.items) item
       where item ->> 'requires_loading' = 'true') then
    raise exception 'loaded_quantity_mismatch';
  end if;

  insert into public.order_loading_proofs (
    order_id, location_id, bodegero_id, truck_plate,
    loaded_quantities, photo_jpeg
  ) values (
    p_order_id, v_actor.location_id, v_actor.profile_id,
    trim(p_truck_plate), p_loaded_quantities, v_photo
  );
  update public.orders set loading_verified_at = now(),
    status = case when not exists (
      select 1 from jsonb_array_elements(v_order.items) item
      where item ->> 'requires_loading' <> 'true'
        and item ->> 'picked' is distinct from 'true'
    ) then 'prepared' else status end,
    prepared_at = case when not exists (
      select 1 from jsonb_array_elements(v_order.items) item
      where item ->> 'requires_loading' <> 'true'
        and item ->> 'picked' is distinct from 'true'
    ) then now() else prepared_at end,
    prepared_by_id = case when not exists (
      select 1 from jsonb_array_elements(v_order.items) item
      where item ->> 'requires_loading' <> 'true'
        and item ->> 'picked' is distinct from 'true'
    ) then v_actor.profile_id::text else prepared_by_id end,
    prepared_by = case when not exists (
      select 1 from jsonb_array_elements(v_order.items) item
      where item ->> 'requires_loading' <> 'true'
        and item ->> 'picked' is distinct from 'true'
    ) then v_actor.profile_id else prepared_by end,
    prepared_by_name = case when not exists (
      select 1 from jsonb_array_elements(v_order.items) item
      where item ->> 'requires_loading' <> 'true'
        and item ->> 'picked' is distinct from 'true'
    ) then v_actor.profile_name else prepared_by_name end,
    updated_at = now()
  where id = p_order_id returning * into v_order;
  return to_jsonb(v_order);
end;
$_$;


--
-- Name: finish_order_loading_v2(text, uuid, text, jsonb, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.finish_order_loading_v2(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_truck_photo_base64 text, p_goods_photo_base64 text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_truck_photo bytea;
  v_order jsonb;
  v_expected_truck text;
begin
  if p_truck_photo_base64 is null then
    raise exception 'truck_photo_invalid';
  end if;
  v_truck_photo := decode(p_truck_photo_base64, 'base64');
  if octet_length(v_truck_photo) < 100
      or octet_length(v_truck_photo) > 1048576
      or substring(v_truck_photo from 1 for 3) <> decode('ffd8ff', 'hex') then
    raise exception 'truck_photo_invalid';
  end if;

  -- V1 validates the Bodegero assignment, scanned items, quantities, and
  -- loaded-goods JPEG. A failure rolls back the whole V2 transaction.
  v_order := public.finish_order_loading_v1(
    p_session_token, p_order_id, p_truck_plate,
    p_loaded_quantities, p_goods_photo_base64
  );
  select item ->> 'truck_identifier' into v_expected_truck
  from public.orders order_row,
    jsonb_array_elements(order_row.items) item
  where order_row.id = p_order_id
    and item ->> 'requires_loading' = 'true'
  limit 1;
  if v_expected_truck is null or trim(v_expected_truck) <> trim(p_truck_plate) then
    raise exception 'truck_identifier_mismatch';
  end if;
  update public.order_loading_proofs
  set truck_photo_jpeg = v_truck_photo
  where order_id = p_order_id;
  return v_order;
end;
$$;


--
-- Name: forecast_active_products_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_active_products_v1(p_session_token text) RETURNS TABLE(product_id uuid, location_id uuid)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
    v_profile record;
BEGIN
    SELECT * INTO v_profile
      FROM private.require_app_session_v1(p_session_token);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Forecasting session is invalid or expired';
    END IF;
    IF v_profile.role <> 'admin' THEN
        RAISE EXCEPTION 'Forecast job preparation is restricted to Admin profiles';
    END IF;

    RETURN QUERY
    SELECT p.id, p.location_id
      FROM public.products p
     WHERE p.location_id = v_profile.location_id
       AND p.is_active IS TRUE
     ORDER BY p.id;
END;
$$;


--
-- Name: forecast_applied_restocks_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_applied_restocks_v1(p_session_token text, p_product_id uuid) RETURNS SETOF jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE actor record;
BEGIN
 SELECT * INTO actor FROM private.require_app_session_v1(p_session_token);
 IF NOT FOUND OR actor.role IS DISTINCT FROM 'admin' OR actor.location_id IS NULL THEN
  RAISE EXCEPTION 'Admin session required' USING ERRCODE='42501';
 END IF;
 RETURN QUERY
 SELECT pg_catalog.jsonb_build_object(
  'transaction_id', t.id, 'recommendation_id', h.id,
  'product_id_snapshot', t.product_id, 'product_name_snapshot', a.product_name,
  'product_sku_snapshot', coalesce(a.product_sku,''), 'inventory_unit', a.unit,
  'recommendation_date', t.created_at,
  'forecast_period_start', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.forecast_period_start) ELSE e.payload->'forecast_period_start' END,
  'forecast_period_end', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.forecast_period_end) ELSE e.payload->'forecast_period_end' END,
  'predicted_demand', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.predicted_demand) ELSE e.payload->'predicted_demand' END,
  'available_inventory', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.available_inventory) ELSE e.payload->'available_inventory' END,
  'suggested_quantity', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.recommended_restock_quantity) ELSE e.payload->'suggested_quantity' END,
  'forecast_model', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.forecast_model) ELSE e.payload->'forecast_model' END,
  'forecast_version', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.forecast_version) ELSE e.payload->'forecast_version' END,
  'training_history_days', CASE WHEN h.id IS NOT NULL THEN to_jsonb(h.training_history_days) ELSE e.payload->'training_history_days' END,
  'signed_quantity_difference', CASE WHEN h.id IS NOT NULL THEN to_jsonb(t.quantity_change-h.recommended_restock_quantity) ELSE e.payload->'signed_quantity_difference' END,
  'absolute_difference', CASE WHEN h.id IS NOT NULL THEN to_jsonb(abs(t.quantity_change-h.recommended_restock_quantity)) ELSE e.payload->'absolute_difference' END,
  'reliability', CASE WHEN h.id IS NULL THEN e.payload->'reliability' ELSE NULL END,
  'evidence_source', CASE WHEN h.id IS NOT NULL THEN 'approval_snapshot'
                         WHEN e.transaction_id IS NOT NULL THEN 'historical_preliminary_match' ELSE NULL END,
  'matched_result_id', CASE WHEN h.id IS NULL THEN e.result_id ELSE NULL END,
  'evaluation_status', 'applied', 'matched_received_quantity', t.quantity_change,
  'first_receipt_date', t.created_at, 'last_receipt_date', t.created_at, 'receipt_count', 1,
  -- Keep the array separate from the object. Never concatenate payload into assumptions.
  'assumptions', CASE
   WHEN h.id IS NOT NULL THEN jsonb_build_array('Suggestion from the original saved approval snapshot.')
   WHEN e.transaction_id IS NOT NULL THEN jsonb_build_array(
    'Reconstructed historical estimate from a saved preliminary forecast published before stock-in; not an approval-linked suggestion.',
    'Stock before = recorded resulting stock minus the applied stock-in quantity.',
    CASE WHEN e.payload->>'reliability'='provisional'
      THEN 'Limited-history supporting estimate; needs administrator review.'
      ELSE 'Historical supporting forecast and inventory evidence; not a procurement approval.' END)
   ELSE jsonb_build_array('Approved and applied inventory transaction; historical suggestion not recorded.')
  END)

 FROM public.transaction_history t
 JOIN LATERAL (
  SELECT r.* FROM public.approval_requests r
  WHERE r.transaction_id=t.id AND r.location_id=t.location_id
   AND r.product_id=t.product_id AND r.status='approved' AND r.request_type='restock'
   AND r.requested_quantity=t.quantity_change
  ORDER BY r.reviewed_at,r.id LIMIT 1
 ) a ON true
 LEFT JOIN private.restock_forecast_evidence e
  ON e.transaction_id=t.id AND e.location_id=t.location_id AND e.product_id=t.product_id
 LEFT JOIN public.forecast_recommendation_snapshots h
  ON h.request_id=a.id AND h.location_id_snapshot=t.location_id
  AND h.product_id_snapshot=t.product_id AND h.inventory_unit_snapshot=a.unit
  AND h.created_at<=t.created_at
 WHERE t.location_id=actor.location_id AND t.product_id=p_product_id
  AND t.transaction_type='stock_in' AND t.quantity_change>0 AND t.new_quantity IS NOT NULL
 ORDER BY t.created_at DESC,t.id DESC;
END; $$;


--
-- Name: forecast_daily_demand_v1(text, timestamp with time zone, timestamp with time zone, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_daily_demand_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_business_timezone text DEFAULT 'Asia/Manila'::text) RETURNS TABLE(business_date date, location_id uuid, product_id uuid, sku text, product_name text, unit text, quantity numeric, completed_order_count bigint)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_profile record;
  v_timezone text := nullif(trim(coalesce(p_business_timezone, '')), '');
  v_order record;
  v_item jsonb;
  v_product_id_text text;
  v_quantity_text text;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Forecasting session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Demand history is not allowed for this profile';
  end if;
  if p_period_start is null or p_period_end is null
      or p_period_end <= p_period_start then
    raise exception 'Invalid demand-history period';
  end if;
  if p_period_end - p_period_start > interval '5 years' then
    raise exception 'Demand-history period exceeds five years';
  end if;
  if v_timezone is null or not exists (
    select 1 from pg_catalog.pg_timezone_names zone
    where zone.name = v_timezone
  ) then
    raise exception 'Invalid business timezone';
  end if;

  -- Fail closed on corrupt completed-sale snapshots. Silently skipping an
  -- invalid line would understate demand and make later forecasts unauditable.
  for v_order in
    select history.order_id, history.items
    from public.order_history history
    where history.location_id = v_profile.location_id
      and lower(trim(history.status)) = 'completed'
      and history.completed_at is not null
      and history.completed_at >= p_period_start
      and history.completed_at < p_period_end
      and history.returned_at is null
  loop
    if jsonb_typeof(v_order.items) is distinct from 'array' then
      raise exception 'Completed order % has invalid item data',
        v_order.order_id;
    end if;
    if jsonb_array_length(v_order.items) = 0 then
      raise exception 'Completed order % has no item lines', v_order.order_id;
    end if;
    for v_item in select value from jsonb_array_elements(v_order.items)
    loop
      v_product_id_text := coalesce(
        v_item ->> 'product_id', v_item ->> 'productId');
      v_quantity_text := v_item ->> 'quantity';
      if v_product_id_text is null or v_quantity_text is null
          or v_quantity_text !~ '^[0-9]+([.][0-9]+)?$' then
        raise exception 'Completed order % has an invalid item line',
          v_order.order_id;
      end if;
      if v_quantity_text::numeric <= 0 then
        raise exception 'Completed order % has an invalid item quantity',
          v_order.order_id;
      end if;
      begin
        perform v_product_id_text::uuid;
      exception when invalid_text_representation then
        raise exception 'Completed order % has an invalid product identifier',
          v_order.order_id;
      end;
    end loop;
  end loop;

  return query
  with completed_orders as (
    select
      history.order_id,
      history.location_id,
      history.completed_at,
      history.items
    from public.order_history history
    where history.location_id = v_profile.location_id
      and lower(trim(history.status)) = 'completed'
      and history.completed_at is not null
      and history.completed_at >= p_period_start
      and history.completed_at < p_period_end
      -- No line-level refund quantity exists in the verified schema. A whole
      -- order marked returned is therefore excluded rather than estimated.
      and history.returned_at is null
  ), expanded as (
    select
      orders.order_id,
      orders.location_id,
      (orders.completed_at at time zone v_timezone)::date as business_date,
      coalesce(item.value ->> 'product_id', item.value ->> 'productId') as product_id_text,
      coalesce(
        nullif(trim(item.value ->> 'product_name'), ''),
        nullif(trim(item.value ->> 'productName'), ''),
        'Unknown product'
      ) as product_name,
      coalesce(nullif(trim(item.value ->> 'unit'), ''), 'pcs') as unit,
      item.value ->> 'quantity' as quantity_text
    from completed_orders orders
    cross join lateral jsonb_array_elements(
      case when jsonb_typeof(orders.items) = 'array'
        then orders.items else '[]'::jsonb end
    ) item
  ), validated as (
    select
      expanded.order_id,
      expanded.location_id,
      expanded.business_date,
      expanded.product_id_text::uuid as product_id,
      expanded.product_name,
      expanded.unit,
      expanded.quantity_text::numeric as quantity
    from expanded
  )
  select
    validated.business_date,
    validated.location_id,
    validated.product_id,
    product.sku,
    max(validated.product_name) as product_name,
    validated.unit,
    sum(validated.quantity) as quantity,
    count(distinct validated.order_id) as completed_order_count
  from validated
  left join public.products product
    on product.id = validated.product_id
   and product.location_id = validated.location_id
  group by validated.business_date, validated.location_id,
    validated.product_id, product.sku, validated.unit
  order by validated.business_date, validated.product_id;
end;
$_$;


--
-- Name: forecast_defense_read_frozen_v1(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_defense_read_frozen_v1(p_location_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
 SELECT c.payload || jsonb_build_object('historical_preliminary_v1',s.payload || jsonb_build_object('calculated_at',s.calculated_at),
 'historical_actuals_v1',coalesce(a.payload || jsonb_build_object('certified_at',a.certified_at),jsonb_build_object('run_key',c.run_key,'prediction_sha256',c.prediction_sha256,'verified_days',0,'coverage','[]'::jsonb,'actual_by_product','{}'::jsonb)))
 FROM private.forecast_defense_frozen_payload_v1 c
 JOIN private.forecast_defense_evaluation_manifest_v1 m ON m.run_key=c.run_key AND m.prediction_sha256=c.prediction_sha256
 JOIN private.forecast_defense_preliminary_payload_v1 s ON s.run_key=c.run_key AND s.location_id=c.location_id AND s.prediction_sha256=c.prediction_sha256
 LEFT JOIN LATERAL (SELECT x.payload,x.certified_at FROM private.forecast_defense_actual_snapshots_v1 x WHERE x.run_key=c.run_key AND x.location_id=c.location_id AND x.prediction_sha256=c.prediction_sha256 ORDER BY verified_days DESC LIMIT 1) a ON true
 WHERE c.run_key='receipt-backtest-2026-10-27' AND c.location_id=p_location_id AND m.training_sha256='43f6c58eff5af6c241d2b3e32103debc6d229c7b9b33e5ec51dcdc1bc87af051'
$$;


--
-- Name: forecast_enqueue_jobs_v1(uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_enqueue_jobs_v1(p_location_id uuid, p_jobs jsonb) RETURNS TABLE(product_id uuid, job_id uuid, outcome text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE
    v_item record;
    v_sales_revision bigint;
    v_product_revision bigint;
    v_inserted_id uuid;
    v_existing_id uuid;
BEGIN
    IF p_location_id IS NULL THEN
        RAISE EXCEPTION 'Location is required';
    END IF;
    IF jsonb_typeof(p_jobs) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Location and a JSON array of jobs are required';
    END IF;
    IF jsonb_array_length(p_jobs) > 1000 THEN
        RAISE EXCEPTION 'Forecast job insertion is limited to 1000 products';
    END IF;

    FOR v_item IN
        SELECT *
          FROM jsonb_to_recordset(p_jobs) AS item(
              product_id uuid,
              requested_model_key text,
              requested_model_version text,
              requested_model_config_digest text,
              requested_implementation_digest text,
              horizon_days integer,
              history_window_days integer,
              as_of_business_date date,
              as_of_at timestamptz,
              sales_revision bigint,
              product_revision bigint,
              request_input_digest text,
              idempotency_key uuid
          )
         ORDER BY item.product_id
    LOOP
        product_id := v_item.product_id;
        job_id := NULL;
        outcome := 'invalid_product';

        IF v_item.product_id IS NULL
           OR v_item.requested_model_key IS NULL
           OR v_item.requested_model_key NOT IN ('mean28','lightgbm','blend','seasonal_experimental')
           OR v_item.requested_model_version IS DISTINCT FROM '1'
           OR v_item.horizon_days IS DISTINCT FROM 28
           OR v_item.history_window_days IS DISTINCT FROM
   (CASE
      WHEN v_item.requested_model_key = 'seasonal_experimental'
      THEN 1095
      ELSE 365
    END)
           OR v_item.as_of_business_date IS NULL
           OR v_item.as_of_at IS DISTINCT FROM
              (v_item.as_of_business_date::timestamp AT TIME ZONE 'Asia/Manila')
           OR v_item.sales_revision IS NULL OR v_item.sales_revision < 0
           OR v_item.product_revision IS NULL OR v_item.product_revision < 0
           OR v_item.idempotency_key IS NULL
           OR v_item.requested_model_config_digest IS NULL
           OR v_item.requested_implementation_digest IS NULL
           OR v_item.request_input_digest IS NULL
           OR v_item.requested_model_config_digest !~ '^[0-9a-f]{64}$'
           OR v_item.requested_implementation_digest !~ '^[0-9a-f]{64}$'
           OR v_item.request_input_digest !~ '^[0-9a-f]{64}$' THEN
            RAISE EXCEPTION 'Forecast job identity is invalid';
        END IF;

        IF NOT EXISTS (
            SELECT 1 FROM public.products p
             WHERE p.id = v_item.product_id
               AND p.location_id = p_location_id
               AND p.is_active IS TRUE
        ) THEN
            outcome := 'invalid_product';
            RETURN NEXT;
            CONTINUE;
        END IF;

        SELECT r.sales_revision, r.product_revision
          INTO v_sales_revision, v_product_revision
          FROM private.forecast_input_revisions r
         WHERE r.location_id = p_location_id
           AND r.product_id = v_item.product_id
         FOR UPDATE;
        IF NOT FOUND
           OR v_sales_revision IS DISTINCT FROM v_item.sales_revision
           OR v_product_revision IS DISTINCT FROM v_item.product_revision THEN
            outcome := 'stale_revision';
            RETURN NEXT;
            CONTINUE;
        END IF;

        UPDATE private.forecast_jobs j
           SET status = 'superseded',
               completed_at = clock_timestamp(),
               safe_error_code = 'forecast_inputs_superseded',
               updated_at = clock_timestamp()
         WHERE j.location_id = p_location_id
           AND j.product_id = v_item.product_id
           AND j.requested_model_key = v_item.requested_model_key
           AND j.horizon_days = v_item.horizon_days
           AND j.history_window_days = v_item.history_window_days
           AND j.status = 'queued'
           AND ROW(
                j.requested_model_version,
                j.requested_model_config_digest,
                j.requested_implementation_digest,
                j.as_of_business_date,
                j.sales_revision,
                j.product_revision,
                j.request_input_digest
           ) IS DISTINCT FROM ROW(
                v_item.requested_model_version,
                v_item.requested_model_config_digest,
                v_item.requested_implementation_digest,
                v_item.as_of_business_date,
                v_item.sales_revision,
                v_item.product_revision,
                v_item.request_input_digest
           );

        v_inserted_id := NULL;
        v_existing_id := NULL;
        INSERT INTO private.forecast_jobs (
            idempotency_key, location_id, product_id,
            requested_model_key, requested_model_version,
            requested_model_config_digest, requested_implementation_digest,
            horizon_days, history_window_days, as_of_business_date, as_of_at,
            sales_revision, product_revision, request_input_digest
        ) VALUES (
            v_item.idempotency_key, p_location_id, v_item.product_id,
            v_item.requested_model_key, v_item.requested_model_version,
            v_item.requested_model_config_digest,
            v_item.requested_implementation_digest,
            v_item.horizon_days, v_item.history_window_days,
            v_item.as_of_business_date, v_item.as_of_at,
            v_item.sales_revision, v_item.product_revision,
            v_item.request_input_digest
        )
        ON CONFLICT ON CONSTRAINT forecast_jobs_logical_identity_uq DO NOTHING
        RETURNING id INTO v_inserted_id;

        IF v_inserted_id IS NOT NULL THEN
            job_id := v_inserted_id;
            outcome := 'queued';
        ELSE
            SELECT j.id INTO v_existing_id
              FROM private.forecast_jobs j
             WHERE j.location_id = p_location_id
               AND j.product_id = v_item.product_id
               AND j.requested_model_key = v_item.requested_model_key
               AND j.requested_model_version = v_item.requested_model_version
               AND j.requested_model_config_digest = v_item.requested_model_config_digest
               AND j.requested_implementation_digest = v_item.requested_implementation_digest
               AND j.horizon_days = v_item.horizon_days
               AND j.history_window_days = v_item.history_window_days
               AND j.as_of_at = v_item.as_of_at
               AND j.as_of_business_date = v_item.as_of_business_date
               AND j.sales_revision = v_item.sales_revision
               AND j.product_revision = v_item.product_revision
               AND j.request_input_digest = v_item.request_input_digest
             ORDER BY j.recovery_generation DESC LIMIT 1;
            job_id := v_existing_id;
            outcome := 'duplicate';
        END IF;
        RETURN NEXT;
    END LOOP;
END;
$_$;


--
-- Name: forecast_history_breakdown_page_v1(uuid, text, text, text, text, uuid, text, integer, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_history_breakdown_page_v1(p_location_id uuid, p_model_key text DEFAULT 'blend'::text, p_unit text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_category text DEFAULT NULL::text, p_product_id uuid DEFAULT NULL::uuid, p_state text DEFAULT 'no_sales'::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 25, p_scope_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE
  v_result jsonb;
  v_end timestamptz := ((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date::timestamp AT TIME ZONE 'Asia/Manila');
  v_start timestamptz;
BEGIN
  -- Only the approved BINAN-001 location may be queried.
  IF p_location_id IS DISTINCT FROM
     '11111111-1111-1111-1111-111111111111'::uuid THEN
    RAISE EXCEPTION 'Unauthorized history breakdown scope'
      USING ERRCODE='42501';
  END IF;
  IF p_location_id IS NULL OR p_model_key IS NULL OR
     p_model_key NOT IN ('mean28','lightgbm','blend','seasonal_experimental') OR
     p_state IS NULL OR p_state NOT IN ('no_sales','limited','sufficient','not_evaluated') OR
     p_page IS NULL OR p_page NOT BETWEEN 1 AND 10000 OR
     p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 50 OR
     length(p_unit)>50 OR length(p_search)>120 OR
     length(p_scope_search)>120 OR length(p_category)>120 THEN
    RAISE EXCEPTION 'Invalid history breakdown scope' USING ERRCODE='22023';
  END IF;
  v_start := (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date -
    CASE WHEN p_model_key='seasonal_experimental' THEN 1095 ELSE 365 END)::timestamp AT TIME ZONE 'Asia/Manila');
  WITH filtered AS MATERIALIZED (
    SELECT p.id,p.location_id,p.product_name,p.sku,p.unit,p.category
    FROM public.products p WHERE p.location_id=p_location_id AND p.is_active IS TRUE
      AND (p_product_id IS NULL OR p.id=p_product_id)
      AND (p_category IS NULL OR coalesce(nullif(btrim(p.category),''),'Uncategorized')=p_category)
      AND (p_unit IS NULL OR lower(btrim(p.unit))=lower(btrim(p_unit)))
      AND (p_scope_search IS NULL OR btrim(p_scope_search)='' OR
           p.product_name ILIKE ('%'||btrim(p_scope_search)||'%') OR
           p.sku ILIKE ('%'||btrim(p_scope_search)||'%'))
      AND (p_search IS NULL OR btrim(p_search)='' OR
           p.product_name ILIKE ('%'||btrim(p_search)||'%') OR
           p.sku ILIKE ('%'||btrim(p_search)||'%'))
  ), enriched AS (
    SELECT p.*,
      r.id AS result_id,r.as_of_business_date,r.history_window_days,r.inventory_unit,
      r.requested_model_version,r.requested_model_config_digest,
      r.requested_implementation_digest,r.request_input_digest,r.output_bundle,
      r.sales_revision AS result_sales_revision,r.product_revision AS result_product_revision,
      rev.sales_revision AS current_sales_revision,rev.product_revision AS current_product_revision,
      j.id AS latest_job_id,j.status AS latest_job_status,
      j.safe_error_code AS latest_job_safe_error_code,
      j.requested_model_version AS latest_job_model_version,
      j.requested_model_config_digest AS latest_job_config_digest,
      j.requested_implementation_digest AS latest_job_implementation_digest,
      j.request_input_digest AS latest_job_input_digest,
      j.sales_revision AS latest_job_sales_revision,j.product_revision AS latest_job_product_revision
    FROM filtered p
    LEFT JOIN LATERAL (
      SELECT er.* FROM private.forecast_execution_results er
      WHERE er.location_id=p_location_id AND er.product_id=p.id
        AND er.requested_model_key=p_model_key AND er.horizon_days=28
      ORDER BY er.as_of_business_date DESC,er.created_at DESC,er.id DESC LIMIT 1
    ) r ON true
    LEFT JOIN private.forecast_input_revisions rev ON rev.location_id=p_location_id AND rev.product_id=p.id
    LEFT JOIN LATERAL (
      SELECT fj.* FROM private.forecast_jobs fj
      WHERE fj.location_id=p_location_id AND fj.product_id=p.id
        AND fj.requested_model_key=p_model_key AND fj.horizon_days=28
      ORDER BY fj.created_at DESC,fj.id DESC LIMIT 1
    ) j ON true
  ), order_candidates AS MATERIALIZED (
    SELECT h.order_id,h.items,h.completed_at FROM public.order_history h
    WHERE h.location_id=p_location_id AND lower(btrim(h.status))='completed'
      AND EXISTS (SELECT 1 FROM filtered) AND h.returned_at IS NULL
      AND h.completed_at>=v_start AND h.completed_at<v_end
      AND coalesce(h.completed_at,h.prepared_at,h.created_at)>=v_start
      AND coalesce(h.completed_at,h.prepared_at,h.created_at)<v_end
    ORDER BY h.completed_at DESC,h.order_id LIMIT 5001
  ), bounded_orders AS MATERIALIZED (
    SELECT * FROM order_candidates ORDER BY completed_at DESC,order_id LIMIT 5000
  ), sales_lines AS MATERIALIZED (
    SELECT (jsonb_typeof(i.value->'unit') IS NULL OR
            jsonb_typeof(i.value->'unit') IN ('string','null')) AS unit_valid,
      coalesce(i.value->>'product_id',i.value->>'productId') AS product_text,
      i.value->>'quantity' AS quantity_text,
      coalesce(nullif(btrim(i.value->>'unit'),''),'pcs') AS unit
    FROM bounded_orders h CROSS JOIN LATERAL jsonb_array_elements(
      CASE WHEN jsonb_typeof(h.items)='array' THEN
        CASE WHEN jsonb_array_length(h.items)<=100 THEN h.items ELSE '[]'::jsonb END
      ELSE '[]'::jsonb END) i(value)
  ), checked_lines AS MATERIALIZED (
    SELECT unit_valid,
      CASE WHEN pg_input_is_valid(product_text,'uuid') THEN product_text::uuid END AS product_id,
      unit,
      CASE WHEN length(quantity_text)<=64 AND quantity_text ~ '^[0-9]+([.][0-9]+)?$'
           THEN quantity_text::numeric>0 ELSE false END AS quantity_valid
    FROM sales_lines
  ), quality AS (
    SELECT (SELECT count(*)<=5000 FROM order_candidates)
      AND NOT EXISTS(SELECT 1 FROM bounded_orders h WHERE CASE WHEN jsonb_typeof(h.items)='array'
        THEN jsonb_array_length(h.items) NOT BETWEEN 1 AND 100 ELSE true END)
      AND NOT EXISTS(SELECT 1 FROM checked_lines WHERE product_id IS NULL OR quantity_valid IS NOT TRUE OR unit_valid IS NOT TRUE)
      AND NOT EXISTS(SELECT 1 FROM public.order_history h
        WHERE h.location_id=p_location_id AND lower(btrim(h.status))='completed'
          AND h.returned_at IS NULL AND h.completed_at IS NULL) AS complete
  ), positive_sales AS (
    SELECT DISTINCT c.product_id FROM checked_lines c
    WHERE c.product_id IS NOT NULL AND c.quantity_valid
  ), evidence AS (
    SELECT e.*,q.complete,ps.product_id IS NOT NULL AS has_sales,
      ((e.result_id IS NOT NULL AND e.requested_model_version='1'
        AND e.history_window_days=CASE WHEN p_model_key='seasonal_experimental' THEN 1095 ELSE 365 END
        AND e.result_sales_revision=e.current_sales_revision
        AND e.result_product_revision=e.current_product_revision
        AND lower(btrim(e.inventory_unit))=lower(btrim(e.unit))
        AND e.as_of_business_date=(now() AT TIME ZONE 'Asia/Manila')::date
        AND (e.latest_job_id IS NULL OR
          (e.latest_job_model_version=e.requested_model_version
           AND e.latest_job_config_digest=e.requested_model_config_digest
           AND e.latest_job_implementation_digest=e.requested_implementation_digest
           AND e.latest_job_input_digest=e.request_input_digest
           AND e.latest_job_sales_revision=e.result_sales_revision
           AND e.latest_job_product_revision=e.result_product_revision))) IS TRUE
        AND e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,data_provenance}' IS NOT DISTINCT FROM 'real') AS eligible
    FROM enriched e CROSS JOIN quality q
    LEFT JOIN positive_sales ps ON ps.product_id=e.id
  ), classified AS (
    SELECT e.id,e.product_name,e.sku,e.unit,
      CASE WHEN NOT e.complete THEN 'not_evaluated'
        WHEN NOT e.has_sales THEN 'no_sales'
        WHEN NOT e.eligible THEN 'not_evaluated'
        WHEN e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,cold_start_reason}'='insufficient_history'
          OR e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IN
            ('insufficient_training_history','insufficient_uncensored_training_rows',
             'blend_unavailable:insufficient_training_history',
             'blend_unavailable:insufficient_uncensored_training_rows') THEN 'limited'
        WHEN e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,is_cold_start}'='false'
          AND e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,cold_start_reason}' IS NULL
          AND e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IS NULL THEN 'sufficient'
        ELSE 'not_evaluated' END AS state,
      CASE WHEN NOT e.complete THEN 'sales_evidence_incomplete'
        WHEN NOT e.has_sales THEN 'no_recorded_sales'
        WHEN NOT e.eligible AND e.latest_job_status='failed'
          AND e.latest_job_safe_error_code ~ '^[a-z0-9_:-]{1,80}$'
          THEN 'latest_job_failed:'||e.latest_job_safe_error_code
        WHEN NOT e.eligible THEN 'current_model_evidence_unavailable'
        WHEN e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IN
            ('insufficient_uncensored_training_rows',
             'blend_unavailable:insufficient_uncensored_training_rows')
          THEN 'limited_uncensored_training_rows'
        WHEN e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,cold_start_reason}'='insufficient_history'
          OR e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IN
            ('insufficient_training_history','insufficient_uncensored_training_rows',
             'blend_unavailable:insufficient_training_history',
             'blend_unavailable:insufficient_uncensored_training_rows') THEN 'limited_model_history'
        WHEN e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,is_cold_start}'='false'
          AND e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,cold_start_reason}' IS NULL
          AND e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IS NULL THEN 'sufficient_model_history'
        ELSE 'model_eligibility_unresolved' END AS reason_code
    FROM evidence e
  ), matching AS MATERIALIZED (
    SELECT * FROM classified WHERE state=p_state
  ), page_rows AS (
    SELECT * FROM matching ORDER BY lower(product_name),id
    LIMIT p_page_size OFFSET (p_page-1)*p_page_size
  )
  SELECT jsonb_build_object(
    'available',true,'source','completed_sales_and_saved_model_eligibility',
    'business_date',(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date,
    'state',p_state,'page',p_page,'page_size',p_page_size,
    'total_count',(SELECT count(*) FROM matching),
    'page_count',(SELECT ceil(count(*)::numeric/p_page_size)::integer FROM matching),
    'items',coalesce((SELECT jsonb_agg(jsonb_build_object(
      'product_id',id,'product_name',product_name,'sku',sku,'unit',unit,
      'state',state,'reason_code',reason_code,
      'reason',CASE
        WHEN reason_code='sales_evidence_incomplete' THEN 'Completed-sales records could not be verified for this scope.'
        WHEN reason_code='no_recorded_sales' THEN 'No completed sales were recorded in the historical window; demand remains unknown.'
        WHEN reason_code LIKE 'latest_job_failed:%' THEN
          'Current saved model evidence is unavailable. Latest job failed ('||split_part(reason_code,':',2)||').'
        WHEN reason_code='current_model_evidence_unavailable' THEN 'Current saved model evidence is unavailable or not verified as real data.'
        WHEN reason_code='limited_uncensored_training_rows' THEN 'There are too few usable uncensored sales rows for a fully supported model forecast.'
        WHEN reason_code='limited_model_history' THEN 'Sales history is insufficient for a fully supported model forecast.'
        WHEN reason_code='sufficient_model_history' THEN 'Completed sales and current saved model evidence support this classification.'
        ELSE 'Historical model eligibility could not be established.' END
      ) ORDER BY lower(product_name),id)
      FROM page_rows),'[]'::jsonb)
  ) INTO v_result;
  RETURN v_result;
END;
$_$;


--
-- Name: forecast_history_coverage_v2(uuid, text, text, text, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_history_coverage_v2(p_location_id uuid, p_model_key text DEFAULT 'blend'::text, p_unit text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_category text DEFAULT NULL::text, p_product_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE v_result jsonb;
 v_end timestamptz := ((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date::timestamp AT TIME ZONE 'Asia/Manila');
 v_start timestamptz;
BEGIN
 IF p_location_id IS NULL OR p_model_key IS NULL OR
    p_model_key NOT IN ('mean28','lightgbm','blend','seasonal_experimental')
    OR length(p_unit)>50 OR length(p_search)>120 OR length(p_category)>120 THEN
  RAISE EXCEPTION 'Invalid coverage scope' USING ERRCODE='22023';
 END IF;
 v_start := (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date -
   CASE WHEN p_model_key='seasonal_experimental' THEN 1095 ELSE 365 END)::timestamp AT TIME ZONE 'Asia/Manila');
    WITH filtered AS MATERIALIZED (
        SELECT p.id, p.location_id, p.product_name, p.sku, p.unit,
               p.category, p.product_quantity, p.is_active
          FROM public.products p
         WHERE p.location_id = p_location_id
           AND p.is_active IS TRUE
           AND (p_product_id IS NULL OR p.id=p_product_id)
           AND (p_category IS NULL OR coalesce(nullif(btrim(p.category),''),'Uncategorized')=p_category)
           AND (p_unit IS NULL OR lower(btrim(p.unit)) = lower(btrim(p_unit)))
           AND (p_search IS NULL OR btrim(p_search) = ''
                OR p.product_name ILIKE ('%' || btrim(p_search) || '%')
                OR p.sku ILIKE ('%' || btrim(p_search) || '%'))
    ),
    total AS (
        SELECT count(*)::integer AS total_count FROM filtered
    ),
    page_rows AS (
        SELECT f.*
          FROM filtered f
    ),
    enriched AS (
        SELECT p.*,
               r.id AS result_id,
               r.created_at AS result_created_at,
               r.forecast_start_date,
               r.forecast_end_date,
               r.as_of_business_date,
               r.as_of_at,
               r.horizon_days,
               r.history_window_days,
               r.inventory_unit,
               r.requested_model_key,
               r.requested_model_version,
               r.requested_model_config_digest,
               r.requested_implementation_digest,
               r.request_input_digest,
               r.source_data_as_of,
               r.sales_revision AS result_sales_revision,
               r.product_revision AS result_product_revision,
               r.output_bundle,
               rev.sales_revision AS current_sales_revision,
               rev.product_revision AS current_product_revision,
               j.status AS latest_job_status,
               j.id AS latest_job_id,
               j.safe_error_code,
               j.requested_model_version AS latest_job_model_version,
               j.requested_model_config_digest AS latest_job_config_digest,
               j.requested_implementation_digest AS latest_job_implementation_digest,
               j.request_input_digest AS latest_job_input_digest,
               j.sales_revision AS latest_job_sales_revision,
               j.product_revision AS latest_job_product_revision
          FROM page_rows p
          LEFT JOIN LATERAL (
              SELECT er.*
                FROM private.forecast_execution_results er
               WHERE er.location_id = p_location_id
                 AND er.product_id = p.id
                 AND er.requested_model_key = p_model_key
                 AND er.horizon_days = 28
               ORDER BY er.as_of_business_date DESC, er.created_at DESC, er.id DESC
               LIMIT 1
          ) r ON true
          LEFT JOIN private.forecast_input_revisions rev
            ON rev.location_id = p_location_id AND rev.product_id = p.id
          LEFT JOIN LATERAL (
              SELECT fj.id, fj.status, fj.safe_error_code,
                     fj.requested_model_version,
                     fj.requested_model_config_digest,
                     fj.requested_implementation_digest,
                     fj.request_input_digest,
                     fj.sales_revision,
                     fj.product_revision
                FROM private.forecast_jobs fj
               WHERE fj.location_id = p_location_id
                 AND fj.product_id = p.id
                 AND fj.requested_model_key = p_model_key
                 AND fj.horizon_days = 28
               ORDER BY fj.created_at DESC, fj.id DESC
               LIMIT 1
          ) j ON true
    ), order_candidates AS MATERIALIZED (
 SELECT h.order_id,h.items,h.completed_at
 FROM public.order_history h
 WHERE h.location_id=p_location_id AND lower(btrim(h.status))='completed'
   AND EXISTS (SELECT 1 FROM filtered)
   AND h.returned_at IS NULL
   AND h.completed_at>=v_start AND h.completed_at<v_end
   -- Redundant for nonnull completed_at; matches the deployed event-time index.
   AND coalesce(h.completed_at,h.prepared_at,h.created_at)>=v_start
   AND coalesce(h.completed_at,h.prepared_at,h.created_at)<v_end
 ORDER BY h.completed_at DESC,h.order_id
 LIMIT 5001
), bounded_orders AS MATERIALIZED (
 SELECT * FROM order_candidates ORDER BY completed_at DESC,order_id LIMIT 5000
), sales_lines AS MATERIALIZED (
 SELECT (jsonb_typeof(i.value->'unit') IS NULL OR jsonb_typeof(i.value->'unit') IN ('string','null')) AS unit_valid,
        coalesce(i.value->>'product_id',i.value->>'productId') AS product_text,
        i.value->>'quantity' AS quantity_text,
        coalesce(nullif(btrim(i.value->>'unit'),''),'pcs') AS unit
 FROM bounded_orders h
 CROSS JOIN LATERAL jsonb_array_elements(
   CASE WHEN jsonb_typeof(h.items)='array' THEN
     CASE WHEN jsonb_array_length(h.items)<=100 THEN h.items ELSE '[]'::jsonb END
   ELSE '[]'::jsonb END) i(value)
), checked_lines AS MATERIALIZED (
 SELECT unit_valid, CASE WHEN pg_input_is_valid(product_text,'uuid') THEN product_text::uuid END AS product_id,
        unit,
        CASE WHEN length(quantity_text)<=64 AND quantity_text ~ '^[0-9]+([.][0-9]+)?$'
             THEN quantity_text::numeric>0 ELSE false END AS quantity_valid
 FROM sales_lines
), quality AS (
 SELECT (SELECT count(*)<=5000 FROM order_candidates)
   AND NOT EXISTS(SELECT 1 FROM bounded_orders h
     WHERE CASE WHEN jsonb_typeof(h.items)='array'
       THEN jsonb_array_length(h.items) NOT BETWEEN 1 AND 100 ELSE true END)
   AND NOT EXISTS(SELECT 1 FROM checked_lines WHERE product_id IS NULL OR quantity_valid IS NOT TRUE OR unit_valid IS NOT TRUE)
   AND NOT EXISTS(SELECT 1 FROM public.order_history h
      WHERE h.location_id=p_location_id AND lower(btrim(h.status))='completed'
        AND h.returned_at IS NULL AND h.completed_at IS NULL) AS complete
), positive_sales AS (
 SELECT DISTINCT c.product_id
 FROM checked_lines c WHERE c.product_id IS NOT NULL AND c.quantity_valid
), classified AS (
 SELECT CASE
   -- Only a complete authoritative scan establishes absence of completed sales.
   WHEN NOT q.complete THEN 'not_evaluated'
   WHEN ps.product_id IS NULL THEN 'no_sales'
   -- Positive sales do not establish eligibility; use current model metadata.
   WHEN (e.result_id IS NOT NULL AND
                             e.requested_model_version = '1' AND
                             e.history_window_days = CASE WHEN p_model_key='seasonal_experimental' THEN 1095 ELSE 365 END AND
                             e.result_sales_revision = e.current_sales_revision AND
                             e.result_product_revision = e.current_product_revision AND
                             lower(btrim(e.inventory_unit)) = lower(btrim(e.unit)) AND
                             e.as_of_business_date =
                               (now() AT TIME ZONE 'Asia/Manila')::date AND
                             (e.latest_job_id IS NULL OR
                              (e.latest_job_model_version = e.requested_model_version AND
                               e.latest_job_config_digest = e.requested_model_config_digest AND
                               e.latest_job_implementation_digest = e.requested_implementation_digest AND
                               e.latest_job_input_digest = e.request_input_digest AND
                               e.latest_job_sales_revision = e.result_sales_revision AND
                               e.latest_job_product_revision = e.result_product_revision))) IS NOT TRUE OR
     e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,data_provenance}' IS DISTINCT FROM 'real'
     THEN 'not_evaluated'
   WHEN e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,cold_start_reason}'='insufficient_history'
    OR e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IN
      ('insufficient_training_history','insufficient_uncensored_training_rows',
       'blend_unavailable:insufficient_training_history',
       'blend_unavailable:insufficient_uncensored_training_rows') THEN 'limited'
   WHEN e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,is_cold_start}'='false'
    AND e.output_bundle #>> '{outputs,requested_forecasts,series,0,points,0,metadata,cold_start_reason}' IS NULL
    AND e.output_bundle #>> '{outputs,requested_forecasts,fallback_reason}' IS NULL THEN 'sufficient'
   ELSE 'not_evaluated' END AS state
 FROM enriched e CROSS JOIN quality q
 LEFT JOIN positive_sales ps ON ps.product_id=e.id
)
SELECT jsonb_build_object('available',true,'source','completed_sales_and_saved_model_eligibility',
 'business_date',(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date,
 'history_start',v_start,'history_end_exclusive',v_end,
 'sales_evidence_complete',(SELECT complete FROM quality),
 'orders_scanned',(SELECT count(*) FROM bounded_orders),
 'order_limit',5000,'item_limit_per_order',100,
 'total',count(*),'no_sales',count(*) FILTER(WHERE state='no_sales'),
 'limited',count(*) FILTER(WHERE state='limited'),
 'sufficient',count(*) FILTER(WHERE state='sufficient'),
 'not_evaluated',count(*) FILTER(WHERE state='not_evaluated')) INTO v_result FROM classified;
 RETURN v_result;
END;
$_$;


--
-- Name: forecast_initial_pending_page_v1(uuid, date, uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_initial_pending_page_v1(p_location_id uuid, p_business_date date, p_after uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE result jsonb;
BEGIN
 PERFORM private.forecast_maintenance_scope_v1(p_location_id);
 IF p_business_date IS DISTINCT FROM (clock_timestamp() AT TIME ZONE 'Asia/Manila')::date
  OR p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 25 THEN
  RAISE EXCEPTION 'Invalid initial forecast page' USING ERRCODE='22023';
 END IF;
 WITH pending AS MATERIALIZED (
  SELECT p.id,p.location_id,p.product_name,p.sku,p.unit,p.created_at,r.sales_revision,r.product_revision,
   'missing'::text state,NULL::text safe_error_code
  FROM private.forecast_input_revisions r JOIN public.products p ON p.id=r.product_id AND p.location_id=r.location_id
  WHERE r.location_id=p_location_id AND r.initial_forecast_pending AND p.is_active IS TRUE
   AND nullif(btrim(p.unit),'') IS NOT NULL
 ), page AS (SELECT * FROM pending WHERE p_after IS NULL OR id>p_after ORDER BY id LIMIT p_limit)
 SELECT jsonb_build_object('items',coalesce((SELECT jsonb_agg(to_jsonb(page) ORDER BY id) FROM page),'[]'::jsonb),
  'coverage',jsonb_build_object('missing',(SELECT count(*) FROM pending)),
  'active_products',(SELECT count(*) FROM pending),
  'revision_fingerprint',clock_timestamp()::text) INTO result;
 -- Fingerprint is a cache invalidation token, not a fabricated forecast digest.
 -- Frozen-input SHA-256 still comes from the real historical dataset in Python.
 RETURN result;
END $$;


--
-- Name: forecast_initialize_revisions_v1(uuid, uuid[]); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_initialize_revisions_v1(p_location_id uuid, p_product_ids uuid[]) RETURNS TABLE(product_id uuid, sales_revision bigint, product_revision bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
    v_product_id uuid;
BEGIN
    IF p_location_id IS NULL OR p_product_ids IS NULL THEN
        RAISE EXCEPTION 'Location and product identifiers are required';
    END IF;

    IF cardinality(p_product_ids) > 1000 THEN
        RAISE EXCEPTION 'Forecast revision initialization is limited to 1000 products';
    END IF;

    FOR v_product_id IN
        SELECT DISTINCT item.product_id
          FROM unnest(p_product_ids) AS item(product_id)
         WHERE item.product_id IS NOT NULL
         ORDER BY item.product_id
    LOOP
        INSERT INTO private.forecast_input_revisions (
            location_id, product_id, sales_revision, product_revision,
            inventory_revision, configuration_revision, updated_at
        )
        SELECT p.location_id, p.id, 0, 0, 0, 0, clock_timestamp()
          FROM public.products p
         WHERE p.id = v_product_id
           AND p.location_id = p_location_id
           AND p.is_active IS TRUE
        ON CONFLICT ON CONSTRAINT forecast_input_revisions_pkey DO NOTHING;
    END LOOP;

    RETURN QUERY
    SELECT r.product_id, r.sales_revision, r.product_revision
      FROM private.forecast_input_revisions r
      JOIN public.products p
        ON p.id = r.product_id AND p.location_id = r.location_id
     WHERE r.location_id = p_location_id
       AND r.product_id = ANY(p_product_ids)
       AND p.is_active IS TRUE
     ORDER BY r.product_id;
END;
$$;


--
-- Name: forecast_jobs_page_v1(uuid, integer, integer, boolean, text, text, text, date, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_jobs_page_v1(p_location_id uuid, p_page integer DEFAULT 1, p_page_size integer DEFAULT 25, p_latest_only boolean DEFAULT true, p_search text DEFAULT NULL::text, p_model_key text DEFAULT NULL::text, p_status text DEFAULT NULL::text, p_from_business_date date DEFAULT NULL::date, p_to_business_date date DEFAULT NULL::date) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE
    v_result jsonb;
BEGIN
    IF p_location_id IS NULL
       OR p_page IS NULL OR p_page < 1 OR p_page > 10000
       OR p_page_size IS NULL OR p_page_size < 1 OR p_page_size > 50
       OR p_latest_only IS NULL
       OR length(p_search) > 120
       OR (p_model_key IS NOT NULL AND p_model_key NOT IN
           ('blend', 'lightgbm', 'mean28', 'seasonal_experimental'))
       OR (p_status IS NOT NULL AND p_status NOT IN
           ('queued', 'retry_pending', 'running', 'succeeded', 'failed',
            'cancelled', 'superseded'))
       OR (p_from_business_date IS NOT NULL AND p_to_business_date IS NOT NULL
           AND p_from_business_date > p_to_business_date) THEN
        RAISE EXCEPTION 'Forecast jobs query is invalid'
            USING ERRCODE = '22023';
    END IF;

    WITH scoped AS MATERIALIZED (
        SELECT j.id AS job_id,
               j.product_id,
               p.product_name,
               p.sku,
               j.requested_model_key AS model_key,
               j.requested_model_version AS model_version,
               j.as_of_business_date,
               j.horizon_days,
               j.status,
               CASE
                   WHEN j.status = 'queued' AND j.attempt_count > 0
                   THEN 'retry_pending'
                   ELSE j.status
               END AS display_status,
               j.created_at,
               j.started_at,
               j.completed_at,
               j.updated_at,
               j.attempt_count,
               j.max_attempts,
               CASE
                   WHEN j.safe_error_code ~ '^[a-z][a-z0-9_]{0,63}$'
                   THEN j.safe_error_code
                   ELSE NULL
               END AS safe_error_code,
               r.id AS result_id,
               r.created_at AS result_created_at,
               row_number() OVER (
                   PARTITION BY j.product_id, j.requested_model_key
                   ORDER BY j.created_at DESC, j.id DESC
               ) AS latest_rank
        FROM private.forecast_jobs AS j
        LEFT JOIN public.products AS p
            ON p.id = j.product_id
           AND p.location_id = j.location_id
        LEFT JOIN LATERAL (
            SELECT er.id, er.created_at
            FROM private.forecast_execution_results AS er
            WHERE er.job_id = j.id
              AND er.location_id = j.location_id
            ORDER BY er.created_at DESC, er.id DESC
            LIMIT 1
        ) AS r ON true
        WHERE j.location_id = p_location_id
          AND (
              p_model_key IS NULL
              OR j.requested_model_key = p_model_key
          )
    ),
    filtered AS MATERIALIZED (
        SELECT s.*
        FROM scoped AS s
        WHERE (NOT p_latest_only OR s.latest_rank = 1)
          AND (
              p_search IS NULL
              OR btrim(p_search) = ''
              OR s.product_name ILIKE ('%' || btrim(p_search) || '%')
              OR s.sku ILIKE ('%' || btrim(p_search) || '%')
          )
          AND (
              p_status IS NULL
              OR s.display_status = p_status
          )
          -- Corrected: filter forecast business dates,
          -- not job creation timestamps.
          AND (
              p_from_business_date IS NULL
              OR s.as_of_business_date >= p_from_business_date
          )
          AND (
              p_to_business_date IS NULL
              OR s.as_of_business_date <= p_to_business_date
          )
    )
    SELECT jsonb_build_object(
        'page', p_page,
        'generated_at', clock_timestamp(),
        'page_size', p_page_size,
        'latest_only', p_latest_only,

        'total_count',
            (SELECT count(*)::integer FROM filtered),

        'page_count',
            (SELECT CASE
                WHEN count(*) = 0 THEN 0
                ELSE ceil(
                    count(*)::numeric / p_page_size
                )::integer
            END FROM filtered),

        'counts',
            (SELECT jsonb_build_object(
                'total_jobs', count(*)::integer,
                'queued', count(*) FILTER (
                    WHERE display_status = 'queued'
                ),
                'retry_pending', count(*) FILTER (
                    WHERE display_status = 'retry_pending'
                ),
                'running', count(*) FILTER (
                    WHERE display_status = 'running'
                ),
                'succeeded', count(*) FILTER (
                    WHERE display_status = 'succeeded'
                ),
                'failed', count(*) FILTER (
                    WHERE display_status = 'failed'
                ),
                'cancelled', count(*) FILTER (
                    WHERE display_status = 'cancelled'
                ),
                'superseded', count(*) FILTER (
                    WHERE display_status = 'superseded'
                )
            ) FROM filtered),

        'items',
            (SELECT coalesce(
                jsonb_agg(
                    jsonb_build_object(
                        'job_id', page.job_id,
                        'product_id', page.product_id,
                        'product_name', page.product_name,
                        'sku', page.sku,
                        'model_key', page.model_key,
                        'model_version', page.model_version,
                        'as_of_business_date', page.as_of_business_date,
                        'horizon_days', page.horizon_days,
                        'status', page.status,
                        'display_status', page.display_status,
                        'created_at', page.created_at,
                        'started_at', page.started_at,
                        'completed_at', page.completed_at,
                        'updated_at', page.updated_at,

                        'duration_seconds',
                            CASE
                                WHEN page.attempt_count = 1
                                 AND page.started_at IS NOT NULL
                                 AND page.completed_at >= page.started_at
                                THEN round(
                                    extract(epoch FROM (
                                        page.completed_at - page.started_at
                                    ))::numeric,
                                    3
                                )
                                ELSE NULL
                            END,

                        'attempt_count', page.attempt_count,
                        'max_attempts', page.max_attempts,
                        'safe_error_code', page.safe_error_code,
                        'result_id', page.result_id,
                        'result_created_at', page.result_created_at
                    )
                    ORDER BY page.created_at DESC, page.job_id DESC
                ),
                '[]'::jsonb
            )
            FROM (
                SELECT *
                FROM filtered
                ORDER BY created_at DESC, job_id DESC
                LIMIT p_page_size
                OFFSET ((p_page - 1) * p_page_size)
            ) AS page)
    )
    INTO v_result;

    RETURN v_result;
END;
$_$;


--
-- Name: forecast_maintenance_demand_v1(uuid, date, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_maintenance_demand_v1(p_location_id uuid, p_business_date date, p_offset integer DEFAULT 0, p_limit integer DEFAULT 1000) RETURNS TABLE(business_date date, location_id uuid, product_id uuid, sku text, product_name text, unit text, quantity numeric, completed_order_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $_$
DECLARE
    v_tz constant text := 'Asia/Manila';
    v_start timestamptz;
    v_end timestamptz;
    v_order record;
    v_item jsonb;
    v_product_id_text text;
    v_quantity_text text;
BEGIN
    IF p_offset IS NULL OR p_offset < 0 OR p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 1000 THEN
        RAISE EXCEPTION 'Invalid demand page bounds' USING ERRCODE = '22023';
    END IF;
    PERFORM private.forecast_maintenance_scope_v1(p_location_id);
    IF p_business_date IS DISTINCT FROM (clock_timestamp() AT TIME ZONE 'Asia/Manila')::date THEN
        RAISE EXCEPTION 'Maintenance requires the current business date' USING ERRCODE = '22023';
    END IF;
    v_start := ((p_business_date - 365)::timestamp AT TIME ZONE v_tz);
    v_end := (p_business_date::timestamp AT TIME ZONE v_tz);

    -- Keep the existing demand extractor's fail-closed validation semantics.
    IF p_offset = 0 THEN
        FOR v_order IN
            SELECT h.order_id, h.items
              FROM public.order_history AS h
             WHERE h.location_id = p_location_id
               AND lower(trim(h.status)) = 'completed'
               AND h.completed_at >= v_start AND h.completed_at < v_end
               AND h.returned_at IS NULL
        LOOP
            IF jsonb_typeof(v_order.items) IS DISTINCT FROM 'array' THEN
                RAISE EXCEPTION 'Completed demand order has invalid item data' USING ERRCODE = '22000';
            END IF;
            IF jsonb_array_length(v_order.items) = 0 THEN
                RAISE EXCEPTION 'Completed demand order has invalid item data' USING ERRCODE = '22000';
            END IF;
            FOR v_item IN SELECT value FROM jsonb_array_elements(v_order.items)
            LOOP
                v_product_id_text := coalesce(v_item->>'product_id', v_item->>'productId');
                v_quantity_text := v_item->>'quantity';
                IF v_product_id_text IS NULL OR v_quantity_text IS NULL
                   OR v_quantity_text !~ '^[0-9]+([.][0-9]+)?$'
                   OR v_quantity_text::numeric <= 0 THEN
                    RAISE EXCEPTION 'Completed demand order has an invalid item line' USING ERRCODE = '22000';
                END IF;
                BEGIN
                    PERFORM v_product_id_text::uuid;
                EXCEPTION WHEN invalid_text_representation THEN
                    RAISE EXCEPTION 'Completed demand order has an invalid product identifier' USING ERRCODE = '22000';
                END;
            END LOOP;
        END LOOP;
    END IF;

    RETURN QUERY
    WITH completed_orders AS (
        SELECT h.order_id, h.location_id, h.completed_at, h.items
          FROM public.order_history AS h
         WHERE h.location_id = p_location_id
           AND lower(trim(h.status)) = 'completed'
           AND h.completed_at >= v_start AND h.completed_at < v_end
           AND h.returned_at IS NULL
    ), expanded AS (
        SELECT o.order_id, o.location_id,
               (o.completed_at AT TIME ZONE v_tz)::date AS business_date,
               coalesce(i.value->>'product_id', i.value->>'productId')::uuid AS product_id,
               coalesce(nullif(trim(i.value->>'product_name'), ''),
                        nullif(trim(i.value->>'productName'), ''), 'Unknown product') AS product_name,
               coalesce(nullif(trim(i.value->>'unit'), ''), 'pcs') AS unit,
               (i.value->>'quantity')::numeric AS quantity
          FROM completed_orders AS o
          CROSS JOIN LATERAL jsonb_array_elements(o.items) AS i(value)
    )
    SELECT e.business_date, e.location_id, e.product_id, p.sku,
           max(e.product_name)::text, e.unit, sum(e.quantity),
           count(DISTINCT e.order_id)
      FROM expanded AS e
      LEFT JOIN public.products AS p
        ON p.id = e.product_id AND p.location_id = e.location_id
     GROUP BY e.business_date, e.location_id, e.product_id, p.sku, e.unit
     ORDER BY e.business_date, e.product_id
     LIMIT p_limit OFFSET p_offset;
END;
$_$;


--
-- Name: forecast_maintenance_enqueue_v1(uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_maintenance_enqueue_v1(p_location_id uuid, p_jobs jsonb) RETURNS TABLE(product_id uuid, job_id uuid, outcome text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
 PERFORM private.forecast_maintenance_scope_v1(p_location_id);
 IF jsonb_typeof(p_jobs) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Invalid job batch'; END IF;
 IF jsonb_array_length(p_jobs)>25 THEN RAISE EXCEPTION 'Job batch exceeds limit'; END IF;
 RETURN QUERY SELECT * FROM public.forecast_enqueue_jobs_v1(p_location_id,p_jobs);
END $$;


--
-- Name: forecast_maintenance_lightgbm_page_v1(uuid, date, text, text, uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_maintenance_lightgbm_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE v_result jsonb;
BEGIN
  PERFORM private.forecast_maintenance_scope_v1(p_location_id);
  IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 25
     OR p_business_date IS DISTINCT FROM (clock_timestamp() AT TIME ZONE 'Asia/Manila')::date
     OR p_config_digest IS NULL OR p_config_digest !~ '^[0-9a-f]{64}$'
     OR p_implementation_digest IS NULL OR p_implementation_digest !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION 'Invalid LightGBM maintenance page' USING ERRCODE='22023';
  END IF;
  WITH scoped AS MATERIALIZED (
    SELECT p.id, p.location_id, p.product_name, p.sku, p.unit, p.created_at,
           coalesce(r.sales_revision,0) sales_revision,
           coalesce(r.product_revision,0) product_revision,
           CASE WHEN nullif(btrim(p.unit),'') IS NULL THEN 'excluded'
                WHEN j.id IS NULL THEN CASE WHEN EXISTS (
                  SELECT 1 FROM private.forecast_jobs old
                  WHERE old.location_id=p.location_id AND old.product_id=p.id
                    AND old.requested_model_key='lightgbm'
                ) THEN 'stale' ELSE 'missing' END
                WHEN j.status='succeeded' THEN 'current'
                WHEN j.status='queued' AND j.attempt_count>0 THEN 'retry_pending'
                ELSE j.status END state,
           j.safe_error_code
    FROM public.products p
    LEFT JOIN private.forecast_input_revisions r
      ON r.location_id=p.location_id AND r.product_id=p.id
    LEFT JOIN LATERAL (
      SELECT q.* FROM private.forecast_jobs q
      WHERE q.location_id=p.location_id AND q.product_id=p.id
        AND q.requested_model_key='lightgbm' AND q.requested_model_version='1'
        AND q.requested_model_config_digest=p_config_digest
        AND q.requested_implementation_digest=p_implementation_digest
        AND q.horizon_days=28 AND q.history_window_days=365
        AND q.as_of_business_date=p_business_date
        AND q.sales_revision=coalesce(r.sales_revision,0)
        AND q.product_revision=coalesce(r.product_revision,0)
      ORDER BY q.created_at DESC,q.id DESC LIMIT 1
    ) j ON true
    WHERE p.location_id=p_location_id AND p.is_active IS TRUE
  ), page AS (
    SELECT * FROM scoped WHERE p_after IS NULL OR id>p_after
    ORDER BY id LIMIT p_limit
  ), counts AS (
    SELECT state,count(*) n FROM scoped GROUP BY state
  )
  SELECT jsonb_build_object(
    'items',coalesce((SELECT jsonb_agg(to_jsonb(page) ORDER BY id) FROM page),'[]'::jsonb),
    'coverage',coalesce((SELECT jsonb_object_agg(state,n) FROM counts),'{}'::jsonb),
    'revision_fingerprint',(SELECT md5(coalesce(string_agg(
      id::text||':'||sales_revision::text||':'||product_revision::text,
      ',' ORDER BY id),'')) FROM scoped),
    'active_products',(SELECT count(*) FROM scoped)
  ) INTO v_result;
  RETURN v_result;
END $_$;


--
-- Name: forecast_maintenance_page_v1(uuid, date, text, text, uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_maintenance_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE v_result jsonb;
BEGIN
 PERFORM private.forecast_maintenance_scope_v1(p_location_id);
 IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 25
 OR p_business_date IS DISTINCT FROM (clock_timestamp() AT TIME ZONE 'Asia/Manila')::date
 OR p_config_digest IS NULL OR p_config_digest !~ '^[0-9a-f]{64}$'
 OR p_implementation_digest IS NULL OR p_implementation_digest !~ '^[0-9a-f]{64}$' THEN
  RAISE EXCEPTION 'Invalid maintenance page' USING ERRCODE='22023';
 END IF;
 WITH scoped AS MATERIALIZED (
 SELECT p.id, p.location_id, p.product_name, p.sku, p.unit, p.created_at,
 coalesce(r.sales_revision,0) sales_revision, coalesce(r.product_revision,0) product_revision,
 CASE WHEN nullif(btrim(p.unit),'') IS NULL THEN 'excluded'
 WHEN j.id IS NULL THEN CASE WHEN EXISTS (
  SELECT 1 FROM private.forecast_jobs old WHERE old.location_id=p.location_id AND old.product_id=p.id
   AND old.requested_model_key='blend') THEN 'stale' ELSE 'missing' END
 WHEN j.status='succeeded' THEN 'current'
 WHEN j.status='queued' AND j.attempt_count>0 THEN 'retry_pending'
 ELSE j.status END state, j.safe_error_code
 FROM public.products p
 LEFT JOIN private.forecast_input_revisions r ON r.location_id=p.location_id AND r.product_id=p.id
 LEFT JOIN LATERAL (
 SELECT q.* FROM private.forecast_jobs q WHERE q.location_id=p.location_id AND q.product_id=p.id
 AND q.requested_model_key='blend' AND q.requested_model_version='1'
 AND q.requested_model_config_digest=p_config_digest AND q.requested_implementation_digest=p_implementation_digest
 AND q.horizon_days=28 AND q.history_window_days=365 AND q.as_of_business_date=p_business_date
 AND q.sales_revision=coalesce(r.sales_revision,0) AND q.product_revision=coalesce(r.product_revision,0)
 ORDER BY q.created_at DESC,q.id DESC LIMIT 1
 ) j ON true
 WHERE p.location_id=p_location_id AND p.is_active IS TRUE
 ), page AS (SELECT * FROM scoped WHERE p_after IS NULL OR id>p_after ORDER BY id LIMIT p_limit),
 counts AS (SELECT state,count(*) n FROM scoped GROUP BY state)
 SELECT jsonb_build_object('items',coalesce((SELECT jsonb_agg(to_jsonb(page) ORDER BY id) FROM page),'[]'::jsonb),
 'coverage',coalesce((SELECT jsonb_object_agg(state,n) FROM counts),'{}'::jsonb),
 'revision_fingerprint',(SELECT md5(coalesce(string_agg(id::text||':'||sales_revision::text||':'||product_revision::text,',' ORDER BY id),'')) FROM scoped),
 'active_products',(SELECT count(*) FROM scoped)) INTO v_result;
 RETURN v_result;
END $_$;


--
-- Name: forecast_monitoring_cycle_page_v1(uuid, uuid[], text, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_monitoring_cycle_page_v1(p_location_id uuid, p_product_ids uuid[], p_model_key text, p_as_of_business_date date DEFAULT NULL::date) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  v_today date := coalesce(
    p_as_of_business_date,
    (current_timestamp AT TIME ZONE 'Asia/Manila')::date
  );
  v_items jsonb;
  v_limit_exceeded boolean;
BEGIN
  IF p_location_id IS NULL
     OR p_product_ids IS NULL
     OR cardinality(p_product_ids) NOT BETWEEN 1 AND 50
     OR array_position(p_product_ids, NULL) IS NOT NULL
     OR p_model_key IS NULL
     OR p_model_key NOT IN ('mean28', 'lightgbm', 'blend', 'seasonal_experimental')
  THEN
    RAISE EXCEPTION 'Invalid monitoring forecast scope' USING ERRCODE = '22023';
  END IF;

  WITH RECURSIVE
  requested_products AS (
    SELECT DISTINCT unnest(p_product_ids) AS product_id
  ),
  cycles AS (
    -- Earliest successfully saved and structurally complete 28-day run for each
    -- product. Ties are broken by save time and immutable result UUID.
    (
      SELECT DISTINCT ON (r.product_id)
        r.product_id,
        r.id AS result_id,
        r.forecast_start_date,
        r.forecast_end_date,
        r.created_at,
        1::integer AS cycle_number
      FROM private.forecast_execution_results AS r
      JOIN requested_products AS p ON p.product_id = r.product_id
      WHERE r.location_id = p_location_id
        AND r.requested_model_key = p_model_key
        AND r.horizon_days = 28
        AND r.forecast_start_date <= v_today
        AND r.output_bundle #>> '{outputs,requested_forecasts,status}' = 'available'
        AND jsonb_typeof(r.output_bundle #> '{outputs,requested_forecasts,series,0,points}') = 'array'
        AND jsonb_array_length(CASE
              WHEN jsonb_typeof(r.output_bundle #> '{outputs,requested_forecasts,series,0,points}') = 'array'
              THEN r.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
              ELSE '[]'::jsonb END) = 28
      ORDER BY r.product_id, r.forecast_start_date ASC,
               r.created_at ASC, r.id ASC
    )
    UNION ALL
    -- Select the first eligible run strictly after the previous cycle's end.
    -- All overlapping daily forecasts remain saved but cannot reset the cycle.
    SELECT c.product_id, nxt.result_id, nxt.forecast_start_date,
           nxt.forecast_end_date, nxt.created_at, c.cycle_number + 1
    FROM cycles AS c
    JOIN LATERAL (
      SELECT r.id AS result_id, r.forecast_start_date,
             r.forecast_end_date, r.created_at
      FROM private.forecast_execution_results AS r
      WHERE r.location_id = p_location_id
        AND r.product_id = c.product_id
        AND r.requested_model_key = p_model_key
        AND r.horizon_days = 28
        AND r.forecast_start_date > c.forecast_end_date
        AND r.forecast_start_date <= v_today
        AND r.output_bundle #>> '{outputs,requested_forecasts,status}' = 'available'
        AND jsonb_typeof(r.output_bundle #> '{outputs,requested_forecasts,series,0,points}') = 'array'
        AND jsonb_array_length(CASE
              WHEN jsonb_typeof(r.output_bundle #> '{outputs,requested_forecasts,series,0,points}') = 'array'
              THEN r.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
              ELSE '[]'::jsonb END) = 28
      ORDER BY r.forecast_start_date ASC, r.created_at ASC, r.id ASC
      LIMIT 1
    ) AS nxt ON true
    WHERE c.cycle_number < 2000
  ),
  selected AS (
    SELECT DISTINCT ON (product_id) *
    FROM cycles
    ORDER BY product_id, cycle_number DESC
  ),
  final AS (
    SELECT s.*, r.job_id, r.requested_model_key, r.requested_model_version,
           r.inventory_unit, r.source_data_as_of,
           r.requested_implementation_digest, r.output_bundle,
           EXISTS (
             SELECT 1
             FROM private.forecast_execution_results AS later
             WHERE s.cycle_number >= 2000
               AND later.location_id = p_location_id
               AND later.product_id = s.product_id
               AND later.requested_model_key = p_model_key
               AND later.horizon_days = 28
               AND later.forecast_start_date > s.forecast_end_date
               AND later.forecast_start_date <= v_today
               AND later.output_bundle #>> '{outputs,requested_forecasts,status}' = 'available'
               AND jsonb_typeof(later.output_bundle #> '{outputs,requested_forecasts,series,0,points}') = 'array'
               AND jsonb_array_length(CASE
                 WHEN jsonb_typeof(later.output_bundle #> '{outputs,requested_forecasts,series,0,points}') = 'array'
                 THEN later.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
                 ELSE '[]'::jsonb END) = 28
           ) AS has_later_cycle
    FROM selected AS s
    JOIN private.forecast_execution_results AS r ON r.id = s.result_id
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object(
           'product_id', f.product_id,
           'result_id', f.result_id,
           'job_id', f.job_id,
           'model_key', f.requested_model_key,
           'model_version', f.requested_model_version,
           'forecast_start_date', f.forecast_start_date,
           'forecast_end_date', f.forecast_end_date,
           'inventory_unit', f.inventory_unit,
           'saved_at', f.created_at,
           'source_data_as_of', f.source_data_as_of,
           'implementation_digest', f.requested_implementation_digest,
           'cycle_number', f.cycle_number,
           'cycle_status', CASE WHEN v_today > f.forecast_end_date
                               THEN 'completed' ELSE 'in_progress' END,
           'day_of_cycle', least(greatest(v_today - f.forecast_start_date + 1, 0), 28),
           'days_remaining', greatest(f.forecast_end_date - v_today, 0),
           'points', coalesce((
             SELECT jsonb_agg(jsonb_build_object(
               'date', point.value->>'date',
               'quantity', point.value->>'quantity',
               'unit', point.value->>'unit'
             ) ORDER BY point.ordinality)
             FROM jsonb_array_elements(
               f.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
             ) WITH ORDINALITY AS point(value, ordinality)
           ), '[]'::jsonb),
           'data_quality_warnings', coalesce(
             f.output_bundle #> '{outputs,requested_forecasts,series,0,points,0,metadata,data_quality,warnings}',
             '[]'::jsonb)
         ) ORDER BY f.product_id), '[]'::jsonb),
         coalesce(bool_or(f.cycle_number >= 2000 AND f.has_later_cycle), false)
  INTO v_items, v_limit_exceeded
  FROM final AS f;

  -- Never silently choose the wrong baseline if a hypothetical huge history
  -- exceeds the recursion safety cap.
  IF v_limit_exceeded THEN
    RAISE EXCEPTION 'Monitoring cycle history limit exceeded' USING ERRCODE = '54000';
  END IF;

  RETURN jsonb_build_object(
    'as_of_business_date', v_today,
    'model_key', p_model_key,
    'items', v_items
  );
END;
$$;


--
-- Name: forecast_product_context_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_product_context_v1(p_session_token text, p_product_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_result jsonb;
begin
  if p_product_id is null then
    raise exception 'Forecast product identifier is required';
  end if;

  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Forecasting session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Forecasting product context is not allowed for this profile';
  end if;

  select jsonb_build_object(
    'id', product.id,
    'location_id', product.location_id,
    'sku', product.sku,
    'product_name', product.product_name,
    'unit', product.unit,
    'product_quantity', product.product_quantity,
    'max_quantity', product.max_quantity,
    'created_at', product.created_at,
    'updated_at', product.updated_at,
    'is_active', product.is_active
  ) into v_result
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id
    and product.is_active;

  return v_result;
end;
$$;


--
-- Name: forecast_recommendation_snapshot_by_request_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_recommendation_snapshot_by_request_v1(p_session_token text, p_request_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_snapshot public.forecast_recommendation_snapshots%rowtype;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Recommendation session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may view recommendation snapshots';
  end if;
  if p_request_id is null then
    raise exception 'recommendation_request_id_invalid';
  end if;

  select snapshot.* into v_snapshot
  from public.forecast_recommendation_snapshots snapshot
  where snapshot.location_id_snapshot = v_profile.location_id
    and snapshot.request_id = p_request_id;
  if not found then
    return null;
  end if;

  return jsonb_build_object(
    'recommendation_id', v_snapshot.id,
    'request_id', v_snapshot.request_id,
    'location_id_snapshot', v_snapshot.location_id_snapshot,
    'product_id_snapshot', v_snapshot.product_id_snapshot,
    'product_name_snapshot', v_snapshot.product_name_snapshot,
    'product_sku_snapshot', v_snapshot.product_sku_snapshot,
    'inventory_unit_snapshot', v_snapshot.inventory_unit_snapshot,
    'forecast_model', v_snapshot.forecast_model,
    'forecast_version', v_snapshot.forecast_version,
    'training_history_days', v_snapshot.training_history_days,
    'experimental_model', v_snapshot.experimental_model,
    'forecast_generated_at', v_snapshot.forecast_generated_at,
    'forecast_source_data_as_of', v_snapshot.forecast_source_data_as_of,
    'planning_horizon_days', v_snapshot.planning_horizon_days,
    'forecast_period_start', v_snapshot.forecast_period_start,
    'forecast_period_end', v_snapshot.forecast_period_end,
    'predicted_demand', v_snapshot.predicted_demand,
    'available_inventory', v_snapshot.available_inventory,
    'recommended_restock_quantity', v_snapshot.recommended_restock_quantity,
    'created_at', v_snapshot.created_at
  );
end;
$$;


--
-- Name: FUNCTION forecast_recommendation_snapshot_by_request_v1(p_session_token text, p_request_id uuid); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.forecast_recommendation_snapshot_by_request_v1(p_session_token text, p_request_id uuid) IS 'Inventory Plus Stage 2.9C recommendation tracking.';


--
-- Name: forecast_recommendation_tracking_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_recommendation_tracking_v1(p_session_token text, p_product_id uuid DEFAULT NULL::uuid) RETURNS TABLE(recommendation_id bigint, product_id_snapshot uuid, product_name_snapshot text, product_sku_snapshot text, inventory_unit text, recommendation_date timestamp with time zone, forecast_period_start date, forecast_period_end date, predicted_demand numeric, available_inventory numeric, suggested_quantity numeric, evaluation_status text, matched_received_quantity numeric, signed_quantity_difference numeric, absolute_difference numeric, percentage_variance numeric, first_receipt_date timestamp with time zone, last_receipt_date timestamp with time zone, receipt_count bigint, reconciled_at timestamp with time zone)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Recommendation session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may view recommendation tracking';
  end if;

  return query
  select
    snapshot.id,
    snapshot.product_id_snapshot,
    snapshot.product_name_snapshot,
    snapshot.product_sku_snapshot,
    snapshot.inventory_unit_snapshot,
    snapshot.created_at,
    snapshot.forecast_period_start,
    snapshot.forecast_period_end,
    snapshot.predicted_demand,
    snapshot.available_inventory,
    snapshot.recommended_restock_quantity,
    case
      when reconciliation.id is not null then 'reconciled'
      when allocation.receipt_count > 0 then 'partially_received'
      else 'pending'
    end,
    case
      when reconciliation.id is not null then
        reconciliation.matched_received_quantity_at_confirmation
      when allocation.receipt_count > 0 then allocation.matched_quantity
      else null
    end,
    case
      when reconciliation.id is not null then
        reconciliation.matched_received_quantity_at_confirmation -
          snapshot.recommended_restock_quantity
      when allocation.receipt_count > 0 then
        allocation.matched_quantity - snapshot.recommended_restock_quantity
      else null
    end,
    case
      when reconciliation.id is not null then abs(
        reconciliation.matched_received_quantity_at_confirmation -
          snapshot.recommended_restock_quantity
      )
      when allocation.receipt_count > 0 then abs(
        allocation.matched_quantity - snapshot.recommended_restock_quantity
      )
      else null
    end,
    case
      when snapshot.recommended_restock_quantity > 0
          and reconciliation.id is not null then
        (
          reconciliation.matched_received_quantity_at_confirmation -
            snapshot.recommended_restock_quantity
        ) / snapshot.recommended_restock_quantity * 100
      when snapshot.recommended_restock_quantity > 0
          and allocation.receipt_count > 0 then
        (
          allocation.matched_quantity -
            snapshot.recommended_restock_quantity
        ) / snapshot.recommended_restock_quantity * 100
      else null
    end,
    case
      when reconciliation.id is not null then
        reconciliation.first_receipt_date_at_confirmation
      else allocation.first_receipt_date
    end,
    case
      when reconciliation.id is not null then
        reconciliation.last_receipt_date_at_confirmation
      else allocation.last_receipt_date
    end,
    case
      when reconciliation.id is not null then
        reconciliation.receipt_count_at_confirmation
      else coalesce(allocation.receipt_count, 0)
    end,
    reconciliation.confirmed_at
  from public.forecast_recommendation_snapshots snapshot
  left join lateral (
    select
      sum(receipt.allocated_inventory_quantity) as matched_quantity,
      count(*) as receipt_count,
      min(receipt.receipt_created_at_snapshot) as first_receipt_date,
      max(receipt.receipt_created_at_snapshot) as last_receipt_date
    from public.forecast_recommendation_receipt_allocations receipt
    where receipt.recommendation_id = snapshot.id
  ) allocation on true
  left join public.forecast_recommendation_reconciliations reconciliation
    on reconciliation.recommendation_id = snapshot.id
  where snapshot.location_id_snapshot = v_profile.location_id
    and (p_product_id is null or snapshot.product_id_snapshot = p_product_id)
  order by snapshot.created_at desc, snapshot.id desc;
end;
$$;


--
-- Name: FUNCTION forecast_recommendation_tracking_v1(p_session_token text, p_product_id uuid); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.forecast_recommendation_tracking_v1(p_session_token text, p_product_id uuid) IS 'Inventory Plus Stage 2.9C recommendation tracking.';


--
-- Name: forecast_replenishment_config_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_replenishment_config_v1(p_session_token text, p_product_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product record;
  v_config record;
  v_configured boolean;
begin
  if p_product_id is null then
    raise exception 'Forecast product identifier is required';
  end if;
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Forecasting session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Forecast replenishment configuration is not allowed for this profile';
  end if;

  select product.id, product.location_id, product.unit
  into v_product
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id
    and product.is_active;
  if not found then return null; end if;
  if nullif(pg_catalog.btrim(v_product.unit), '') is null then
    raise exception 'Forecast product inventory unit is invalid';
  end if;

  select config.* into v_config
  from public.forecast_replenishment_configs config
  where config.product_id = v_product.id
    and config.location_id = v_profile.location_id;
  v_configured := found;

  return pg_catalog.jsonb_build_object(
    'configured', v_configured,
    'product_id', v_product.id,
    'location_id', v_profile.location_id,
    'inventory_unit', v_product.unit,
    'supplier_lead_time_days', case when v_configured then v_config.supplier_lead_time_days else null end,
    'review_period_days', case when v_configured then v_config.review_period_days else null end,
    'safety_stock', case when v_configured then v_config.safety_stock else null end,
    'minimum_order_quantity', case when v_configured then v_config.minimum_order_quantity else null end,
    'supplier_pack_size', case when v_configured then v_config.supplier_pack_size else null end,
    'supplier_order_unit', case when v_configured then v_config.supplier_order_unit else null end,
    'unit_conversion_factor', case when v_configured then v_config.unit_conversion_factor else null end,
    'confirmed_incoming_quantity', case when v_configured then v_config.confirmed_incoming_quantity else null end,
    'incoming_quantity_verified', case when v_configured then v_config.incoming_quantity_verified else false end,
    'backorder_quantity', case when v_configured then v_config.backorder_quantity else null end,
    'backorder_quantity_verified', case when v_configured then v_config.backorder_quantity_verified else false end,
    'supplier_availability', case when v_configured then v_config.supplier_availability else null end,
    'data_source', case when v_configured then v_config.data_source else null end,
    'source_captured_at', case when v_configured then v_config.source_captured_at else null end,
    'rationale', case when v_configured then v_config.rationale else null end,
    'updated_at', case when v_configured then v_config.updated_at else null end,
    'updated_by_profile_id', case when v_configured then v_config.updated_by_profile_id else null end
  );
end;
$$;


--
-- Name: forecast_request_jobs_v1(uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_request_jobs_v1(p_location_id uuid, p_jobs jsonb) RETURNS TABLE(product_id uuid, job_id uuid, outcome text, status text, safe_error_code text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE v_row record;
BEGIN
 IF jsonb_typeof(p_jobs) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Invalid request'; END IF;
 IF jsonb_array_length(p_jobs)<>1 THEN RAISE EXCEPTION 'Exactly one product is required'; END IF;
 FOR v_row IN SELECT * FROM public.forecast_enqueue_jobs_v1(p_location_id,p_jobs) LOOP
  UPDATE private.forecast_jobs q SET priority=greatest(q.priority,10),updated_at=clock_timestamp()
   WHERE q.id=v_row.job_id AND q.location_id=p_location_id AND q.status='queued';
  product_id:=v_row.product_id; job_id:=v_row.job_id; outcome:=v_row.outcome;
  SELECT q.status,q.safe_error_code INTO status,safe_error_code FROM private.forecast_jobs q WHERE q.id=v_row.job_id AND q.location_id=p_location_id;
  RETURN NEXT;
 END LOOP;
END $$;


--
-- Name: forecast_restock_cycles_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_restock_cycles_v1(p_session_token text) RETURNS TABLE(product_id uuid, restock_dates timestamp with time zone[])
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE actor record;
BEGIN
 SELECT * INTO actor FROM private.require_app_session_v1(p_session_token);
 IF NOT FOUND OR actor.role IS DISTINCT FROM 'admin' OR actor.location_id IS NULL THEN
  RAISE EXCEPTION 'Admin session required' USING ERRCODE='42501';
 END IF;
 RETURN QUERY
 SELECT r.product_id::uuid,
        pg_catalog.array_agg(r.created_at::timestamptz ORDER BY r.created_at DESC, r.id DESC)
 FROM (
  SELECT t.product_id, t.created_at, t.id,
         pg_catalog.row_number() OVER (
          PARTITION BY t.product_id ORDER BY t.created_at DESC, t.id DESC
         ) AS rn
  FROM public.transaction_history t
  WHERE t.location_id = actor.location_id
   AND t.product_id IS NOT NULL
   AND t.transaction_type = 'stock_in'
   AND t.quantity_change > 0
   AND t.created_at >= pg_catalog.now() - interval '180 days'
 ) r
 WHERE r.rn <= 3
 GROUP BY r.product_id
 ORDER BY r.product_id;
END; $$;


--
-- Name: forecast_saved_result_page_v1(uuid, uuid, text, integer, integer, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_saved_result_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text DEFAULT NULL::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 20, p_result_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  v_page integer := greatest(coalesce(p_page, 1), 1);
  v_size integer := least(greatest(coalesce(p_page_size, 20), 1), 20);
  v_count integer;
  v_items jsonb;
BEGIN
  IF p_location_id IS NULL OR p_product_id IS NULL OR
     (p_model_key IS NOT NULL AND p_model_key NOT IN
       ('blend', 'lightgbm', 'mean28', 'seasonal_experimental')) THEN
    RAISE EXCEPTION 'Invalid saved forecast scope' USING ERRCODE = '22023';
  END IF;
  SELECT count(*)::integer INTO v_count
    FROM private.forecast_execution_results r
   WHERE r.location_id = p_location_id AND r.product_id = p_product_id
     AND (p_model_key IS NULL OR r.requested_model_key = p_model_key)
     AND (p_result_id IS NULL OR r.id = p_result_id);
  SELECT coalesce(jsonb_agg(row_value ORDER BY created_at DESC, result_id DESC), '[]'::jsonb)
    INTO v_items
    FROM (
      SELECT r.created_at, r.id AS result_id,
             jsonb_build_object(
               'result_id', r.id, 'job_id', r.job_id,
               'product_id', r.product_id, 'location_id', r.location_id,
               'model_key', r.requested_model_key,
               'model_version', r.requested_model_version,
               'forecast_start_date', r.forecast_start_date,
               'forecast_end_date', r.forecast_end_date,
               'inventory_unit', r.inventory_unit,
               'saved_at', r.created_at,
               'source_data_as_of', r.source_data_as_of,
               'as_of_business_date', r.as_of_business_date,
               'implementation_digest', r.requested_implementation_digest,
               'points', coalesce((
                 SELECT jsonb_agg(jsonb_build_object(
                   'date', point.value->>'date',
                   'quantity', point.value->>'quantity',
                   'unit', point.value->>'unit'
                 ) ORDER BY point.ordinality)
                 FROM jsonb_array_elements(coalesce(
                   r.output_bundle #> '{outputs,requested_forecasts,series,0,points}',
                   '[]'::jsonb
                 )) WITH ORDINALITY AS point(value, ordinality)
               ), '[]'::jsonb),
               'data_quality_warnings', coalesce(
                 r.output_bundle #> '{outputs,requested_forecasts,series,0,points,0,metadata,data_quality,warnings}',
                 '[]'::jsonb)
             ) AS row_value
        FROM private.forecast_execution_results r
       WHERE r.location_id = p_location_id AND r.product_id = p_product_id
         AND (p_model_key IS NULL OR r.requested_model_key = p_model_key)
         AND (p_result_id IS NULL OR r.id = p_result_id)
       ORDER BY r.created_at DESC, r.id DESC
       LIMIT v_size OFFSET ((v_page - 1)::bigint * v_size)
    ) scoped;
  RETURN jsonb_build_object('page', v_page, 'page_size', v_size,
    'total_count', v_count, 'page_count',
    CASE WHEN v_count = 0 THEN 0 ELSE ceil(v_count::numeric / v_size)::integer END,
    'items', v_items);
END;
$$;


--
-- Name: forecast_snapshot_page_v1(uuid, uuid, text, integer, integer, text, text, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_snapshot_page_v1(p_location_id uuid, p_product_id uuid DEFAULT NULL::uuid, p_model_key text DEFAULT 'blend'::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 25, p_unit text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_include_bundle boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
    v_result jsonb;
BEGIN
    IF p_location_id IS NULL
       OR p_model_key IS NULL
       OR p_model_key NOT IN ('mean28', 'lightgbm', 'blend', 'seasonal_experimental')
       OR p_page IS NULL OR p_page < 1 OR p_page > 10000
       OR p_page_size IS NULL OR p_page_size < 1 OR p_page_size > 50
       OR (p_include_bundle IS TRUE AND p_product_id IS NULL) THEN
        RAISE EXCEPTION 'Forecast snapshot query is invalid' USING ERRCODE = '22023';
    END IF;

    IF p_product_id IS NOT NULL THEN
        p_page := 1;
        p_page_size := 1;
    END IF;

    WITH filtered AS MATERIALIZED (
        SELECT p.id, p.location_id, p.product_name, p.sku, p.unit,
               p.category, p.product_quantity, p.is_active
          FROM public.products p
         WHERE p.location_id = p_location_id
           AND p.is_active IS TRUE
           AND (p_product_id IS NULL OR p.id = p_product_id)
           AND (p_unit IS NULL OR lower(btrim(p.unit)) = lower(btrim(p_unit)))
           AND (p_search IS NULL OR btrim(p_search) = ''
                OR p.product_name ILIKE ('%' || btrim(p_search) || '%')
                OR p.sku ILIKE ('%' || btrim(p_search) || '%'))
    ),
    total AS (
        SELECT count(*)::integer AS total_count FROM filtered
    ),
    page_rows AS (
        SELECT f.*
          FROM filtered f
         ORDER BY lower(f.product_name), f.id
         OFFSET ((p_page - 1) * p_page_size)
         LIMIT p_page_size
    ),
    enriched AS (
        SELECT p.*,
               r.id AS result_id,
               r.created_at AS result_created_at,
               r.forecast_start_date,
               r.forecast_end_date,
               r.as_of_business_date,
               r.as_of_at,
               r.horizon_days,
               r.history_window_days,
               r.inventory_unit,
               r.requested_model_key,
               r.requested_model_version,
               r.requested_model_config_digest,
               r.requested_implementation_digest,
               r.request_input_digest,
               r.source_data_as_of,
               r.sales_revision AS result_sales_revision,
               r.product_revision AS result_product_revision,
               r.output_bundle,
               rev.sales_revision AS current_sales_revision,
               rev.product_revision AS current_product_revision,
               j.status AS latest_job_status,
               j.id AS latest_job_id,
               j.safe_error_code,
               j.requested_model_version AS latest_job_model_version,
               j.requested_model_config_digest AS latest_job_config_digest,
               j.requested_implementation_digest AS latest_job_implementation_digest,
               j.request_input_digest AS latest_job_input_digest,
               j.sales_revision AS latest_job_sales_revision,
               j.product_revision AS latest_job_product_revision,
               rs.id AS saved_recommendation_id,
               rs.created_at AS saved_recommendation_created_at,
               rs.forecast_model AS saved_recommendation_model,
               rs.predicted_demand AS saved_recommendation_demand,
               rs.recommended_restock_quantity AS saved_restock_quantity,
               rs.inventory_unit_snapshot AS saved_recommendation_unit
          FROM page_rows p
          LEFT JOIN LATERAL (
              SELECT er.*
                FROM private.forecast_execution_results er
               WHERE er.location_id = p_location_id
                 AND er.product_id = p.id
                 AND er.requested_model_key = p_model_key
                 AND er.horizon_days = 28
               ORDER BY er.as_of_business_date DESC, er.created_at DESC, er.id DESC
               LIMIT 1
          ) r ON true
          LEFT JOIN private.forecast_input_revisions rev
            ON rev.location_id = p_location_id AND rev.product_id = p.id
          LEFT JOIN LATERAL (
              SELECT fj.id, fj.status, fj.safe_error_code,
                     fj.requested_model_version,
                     fj.requested_model_config_digest,
                     fj.requested_implementation_digest,
                     fj.request_input_digest,
                     fj.sales_revision,
                     fj.product_revision
                FROM private.forecast_jobs fj
               WHERE fj.location_id = p_location_id
                 AND fj.product_id = p.id
                 AND fj.requested_model_key = p_model_key
                 AND fj.horizon_days = 28
               ORDER BY fj.created_at DESC, fj.id DESC
               LIMIT 1
          ) j ON true
          LEFT JOIN LATERAL (
              SELECT s.id, s.created_at, s.forecast_model, s.predicted_demand,
                     s.recommended_restock_quantity, s.inventory_unit_snapshot
                FROM public.forecast_recommendation_snapshots s
               WHERE s.location_id_snapshot = p_location_id
                 AND s.product_id_snapshot = p.id
               ORDER BY s.created_at DESC, s.id DESC
               LIMIT 1
          ) rs ON true
    )
    SELECT jsonb_build_object(
        'page', p_page,
        'page_size', p_page_size,
        'total_count', total.total_count,
        'page_count', CASE WHEN total.total_count = 0 THEN 0
                           ELSE ceil(total.total_count::numeric / p_page_size)::integer END,
        'items', COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'product', jsonb_build_object(
                        'product_id', e.id,
                        'location_id', e.location_id,
                        'name', e.product_name,
                        'sku', e.sku,
                        'unit', e.unit,
                        'category', e.category,
                        'on_hand', e.product_quantity
                    ),
                    'status', CASE
                        WHEN e.result_id IS NOT NULL AND
                             e.result_sales_revision = e.current_sales_revision AND
                             e.result_product_revision = e.current_product_revision AND
                             lower(btrim(e.inventory_unit)) = lower(btrim(e.unit)) AND
                             e.as_of_business_date =
                               (now() AT TIME ZONE 'Asia/Manila')::date AND
                             (e.latest_job_id IS NULL OR
                              (e.latest_job_model_version = e.requested_model_version AND
                               e.latest_job_config_digest = e.requested_model_config_digest AND
                               e.latest_job_implementation_digest = e.requested_implementation_digest AND
                               e.latest_job_input_digest = e.request_input_digest AND
                               e.latest_job_sales_revision = e.result_sales_revision AND
                               e.latest_job_product_revision = e.result_product_revision))
                            THEN 'completed'
                        WHEN e.result_id IS NOT NULL THEN 'stale'
                        WHEN e.latest_job_status IN ('queued', 'running', 'failed', 'superseded', 'cancelled')
                            THEN e.latest_job_status
                        ELSE 'no_forecast'
                    END,
                    'job', jsonb_build_object(
                        'job_id', e.latest_job_id,
                        'status', e.latest_job_status,
                        'safe_error_code', e.safe_error_code
                    ),
                    'last_saved_recommendation', CASE
                        WHEN e.saved_recommendation_id IS NULL THEN NULL
                        ELSE jsonb_build_object(
                            'recommendation_id', e.saved_recommendation_id,
                            'saved_at', e.saved_recommendation_created_at,
                            'model', e.saved_recommendation_model,
                            'predicted_demand', e.saved_recommendation_demand,
                            'suggested_restock', e.saved_restock_quantity,
                            'unit', e.saved_recommendation_unit
                        ) END,
                    'snapshot', CASE WHEN e.result_id IS NULL THEN NULL ELSE
                        jsonb_build_object(
                            'result_id', e.result_id,
                            'created_at', e.result_created_at,
                            'forecast_start_date', e.forecast_start_date,
                            'forecast_end_date', e.forecast_end_date,
                            'as_of_business_date', e.as_of_business_date,
                            'as_of_at', e.as_of_at,
                            'horizon_days', e.horizon_days,
                            'history_window_days', e.history_window_days,
                            'inventory_unit', e.inventory_unit,
                            'source_data_as_of', e.source_data_as_of,
                            'requested_model', e.output_bundle #> '{execution,requested_model}',
                            'request_input_digest', e.request_input_digest,
                            'source_revisions', jsonb_build_object(
                                'sales_revision', e.result_sales_revision,
                                'product_revision', e.result_product_revision
                            ),
                            'requested_forecast', jsonb_build_object(
                                'producer', e.output_bundle #> '{outputs,requested_forecasts,series,0,producer}',
                                'fallback_reason', e.output_bundle #> '{outputs,requested_forecasts,fallback_reason}',
                                'points', CASE WHEN p_include_bundle
                                    THEN e.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
                                    ELSE NULL END
                            ),
                            'recommendation_forecast', jsonb_build_object(
                                'producer', e.output_bundle #> '{outputs,recommendation_forecasts,series,0,producer}',
                                'points', CASE WHEN p_include_bundle
                                    THEN e.output_bundle #> '{outputs,recommendation_forecasts,series,0,points}'
                                    ELSE NULL END
                            ),
                            'preliminary_forecast', jsonb_build_object(
                                'producer', e.output_bundle #> '{outputs,preliminary_forecasts,series,0,producer}',
                                'points', CASE WHEN p_include_bundle
                                    THEN e.output_bundle #> '{outputs,preliminary_forecasts,series,0,points}'
                                    ELSE NULL END
                            ),
                            'summary', CASE
                                WHEN p_include_bundle OR
                                     jsonb_typeof(e.output_bundle #> '{outputs,requested_forecasts,series,0,points}') IS DISTINCT FROM 'array'
                                    THEN NULL
                                ELSE (
                                    SELECT jsonb_build_object(
                                        'first_day_demand', SUM((point.value->>'quantity')::numeric)
                                            FILTER (WHERE point.ordinality = 1),
                                        'next_7_day_demand', SUM((point.value->>'quantity')::numeric)
                                            FILTER (WHERE point.ordinality <= 7),
                                        'next_28_day_demand', SUM((point.value->>'quantity')::numeric)
                                            FILTER (WHERE point.ordinality <= 28),
                                        'unit', e.inventory_unit,
                                        'daily', jsonb_agg(
                                            jsonb_build_object(
                                                'date', point.value->>'date',
                                                'quantity', (point.value->>'quantity')::numeric
                                            ) ORDER BY point.ordinality
                                        )
                                    )
                                    FROM jsonb_array_elements(
                                        e.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
                                    ) WITH ORDINALITY AS point(value, ordinality)
                                ) END,
                            'bundle', CASE WHEN p_include_bundle THEN e.output_bundle ELSE NULL END
                        ) END
                ) ORDER BY lower(e.product_name), e.id
            ) FILTER (WHERE e.id IS NOT NULL), '[]'::jsonb
        )
    )
      INTO v_result
      FROM total
      LEFT JOIN enriched e ON true
     GROUP BY total.total_count;

    RETURN v_result;
END;
$$;


--
-- Name: forecast_snapshot_page_v2(uuid, uuid, text, integer, integer, text, text, boolean, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_snapshot_page_v2(p_location_id uuid, p_product_id uuid DEFAULT NULL::uuid, p_model_key text DEFAULT 'blend'::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 25, p_unit text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_include_bundle boolean DEFAULT false, p_scope_category text DEFAULT NULL::text, p_scope_product_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
    v_result jsonb;
BEGIN
    IF p_location_id IS NULL
       OR p_model_key IS NULL
       OR p_model_key NOT IN ('mean28', 'lightgbm', 'blend', 'seasonal_experimental')
       OR length(p_unit)>50 OR length(p_search)>120 OR length(p_scope_category)>120
       OR p_page IS NULL OR p_page < 1 OR p_page > 10000
       OR p_page_size IS NULL OR p_page_size < 1 OR p_page_size > 50
       OR (p_include_bundle IS TRUE AND p_product_id IS NULL) THEN
        RAISE EXCEPTION 'Forecast snapshot query is invalid' USING ERRCODE = '22023';
    END IF;

    IF p_product_id IS NOT NULL THEN
        p_page := 1;
        p_page_size := 1;
    END IF;

    WITH filtered AS MATERIALIZED (
        SELECT p.id, p.location_id, p.product_name, p.sku, p.unit,
               p.category, p.product_quantity, p.is_active
          FROM public.products p
         WHERE p.location_id = p_location_id
           AND p.is_active IS TRUE
           AND (p_scope_product_id IS NULL OR p.id=p_scope_product_id)
           AND (p_scope_category IS NULL OR coalesce(nullif(btrim(p.category),''),'Uncategorized')=p_scope_category)
           AND (p_product_id IS NULL OR p.id = p_product_id)
           AND (p_unit IS NULL OR lower(btrim(p.unit)) = lower(btrim(p_unit)))
           AND (p_search IS NULL OR btrim(p_search) = ''
                OR p.product_name ILIKE ('%' || btrim(p_search) || '%')
                OR p.sku ILIKE ('%' || btrim(p_search) || '%'))
    ),
    total AS (
        SELECT count(*)::integer AS total_count FROM filtered
    ),
    page_rows AS (
        SELECT f.*
          FROM filtered f
         ORDER BY lower(f.product_name), f.id
         OFFSET ((p_page - 1) * p_page_size)
         LIMIT p_page_size
    ),
    enriched AS (
        SELECT p.*,
               r.id AS result_id,
               r.created_at AS result_created_at,
               r.forecast_start_date,
               r.forecast_end_date,
               r.as_of_business_date,
               r.as_of_at,
               r.horizon_days,
               r.history_window_days,
               r.inventory_unit,
               r.requested_model_key,
               r.requested_model_version,
               r.requested_model_config_digest,
               r.requested_implementation_digest,
               r.request_input_digest,
               r.source_data_as_of,
               r.sales_revision AS result_sales_revision,
               r.product_revision AS result_product_revision,
               r.output_bundle,
               rev.sales_revision AS current_sales_revision,
               rev.product_revision AS current_product_revision,
               j.status AS latest_job_status,
               j.id AS latest_job_id,
               j.safe_error_code,
               j.requested_model_version AS latest_job_model_version,
               j.requested_model_config_digest AS latest_job_config_digest,
               j.requested_implementation_digest AS latest_job_implementation_digest,
               j.request_input_digest AS latest_job_input_digest,
               j.sales_revision AS latest_job_sales_revision,
               j.product_revision AS latest_job_product_revision,
               rs.id AS saved_recommendation_id,
               rs.created_at AS saved_recommendation_created_at,
               rs.forecast_model AS saved_recommendation_model,
               rs.predicted_demand AS saved_recommendation_demand,
               rs.recommended_restock_quantity AS saved_restock_quantity,
               rs.inventory_unit_snapshot AS saved_recommendation_unit
          FROM page_rows p
          LEFT JOIN LATERAL (
              SELECT er.*
                FROM private.forecast_execution_results er
               WHERE er.location_id = p_location_id
                 AND er.product_id = p.id
                 AND er.requested_model_key = p_model_key
                 AND er.horizon_days = 28
               ORDER BY er.as_of_business_date DESC, er.created_at DESC, er.id DESC
               LIMIT 1
          ) r ON true
          LEFT JOIN private.forecast_input_revisions rev
            ON rev.location_id = p_location_id AND rev.product_id = p.id
          LEFT JOIN LATERAL (
              SELECT fj.id, fj.status, fj.safe_error_code,
                     fj.requested_model_version,
                     fj.requested_model_config_digest,
                     fj.requested_implementation_digest,
                     fj.request_input_digest,
                     fj.sales_revision,
                     fj.product_revision
                FROM private.forecast_jobs fj
               WHERE fj.location_id = p_location_id
                 AND fj.product_id = p.id
                 AND fj.requested_model_key = p_model_key
                 AND fj.horizon_days = 28
               ORDER BY fj.created_at DESC, fj.id DESC
               LIMIT 1
          ) j ON true
          LEFT JOIN LATERAL (
              SELECT s.id, s.created_at, s.forecast_model, s.predicted_demand,
                     s.recommended_restock_quantity, s.inventory_unit_snapshot
                FROM public.forecast_recommendation_snapshots s
               WHERE s.location_id_snapshot = p_location_id
                 AND s.product_id_snapshot = p.id
               ORDER BY s.created_at DESC, s.id DESC
               LIMIT 1
          ) rs ON true
    )
    SELECT jsonb_build_object(
        'page', p_page,
        'page_size', p_page_size,
        'total_count', total.total_count,
        'page_count', CASE WHEN total.total_count = 0 THEN 0
                           ELSE ceil(total.total_count::numeric / p_page_size)::integer END,
        'items', COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'product', jsonb_build_object(
                        'product_id', e.id,
                        'location_id', e.location_id,
                        'name', e.product_name,
                        'sku', e.sku,
                        'unit', e.unit,
                        'category', e.category,
                        'on_hand', e.product_quantity
                    ),
                    'status', CASE
                        WHEN e.result_id IS NOT NULL AND
                             e.requested_model_version = '1' AND
                             e.history_window_days = CASE WHEN p_model_key='seasonal_experimental' THEN 1095 ELSE 365 END AND
                             e.result_sales_revision = e.current_sales_revision AND
                             e.result_product_revision = e.current_product_revision AND
                             lower(btrim(e.inventory_unit)) = lower(btrim(e.unit)) AND
                             e.as_of_business_date =
                               (now() AT TIME ZONE 'Asia/Manila')::date AND
                             (e.latest_job_id IS NULL OR
                              (e.latest_job_model_version = e.requested_model_version AND
                               e.latest_job_config_digest = e.requested_model_config_digest AND
                               e.latest_job_implementation_digest = e.requested_implementation_digest AND
                               e.latest_job_input_digest = e.request_input_digest AND
                               e.latest_job_sales_revision = e.result_sales_revision AND
                               e.latest_job_product_revision = e.result_product_revision))
                            THEN 'completed'
                        WHEN e.result_id IS NOT NULL THEN 'stale'
                        WHEN e.latest_job_status IN ('queued', 'running', 'failed', 'superseded', 'cancelled')
                            THEN e.latest_job_status
                        ELSE 'no_forecast'
                    END,
                    'job', jsonb_build_object(
                        'job_id', e.latest_job_id,
                        'status', e.latest_job_status,
                        'safe_error_code', e.safe_error_code
                    ),
                    'last_saved_recommendation', CASE
                        WHEN e.saved_recommendation_id IS NULL THEN NULL
                        ELSE jsonb_build_object(
                            'recommendation_id', e.saved_recommendation_id,
                            'saved_at', e.saved_recommendation_created_at,
                            'model', e.saved_recommendation_model,
                            'predicted_demand', e.saved_recommendation_demand,
                            'suggested_restock', e.saved_restock_quantity,
                            'unit', e.saved_recommendation_unit
                        ) END,
                    'snapshot', CASE WHEN e.result_id IS NULL THEN NULL ELSE
                        jsonb_build_object(
                            'result_id', e.result_id,
                            'created_at', e.result_created_at,
                            'forecast_start_date', e.forecast_start_date,
                            'forecast_end_date', e.forecast_end_date,
                            'as_of_business_date', e.as_of_business_date,
                            'as_of_at', e.as_of_at,
                            'horizon_days', e.horizon_days,
                            'history_window_days', e.history_window_days,
                            'inventory_unit', e.inventory_unit,
                            'source_data_as_of', e.source_data_as_of,
                            'requested_model', e.output_bundle #> '{execution,requested_model}',
                            'request_input_digest', e.request_input_digest,
                            'source_revisions', jsonb_build_object(
                                'sales_revision', e.result_sales_revision,
                                'product_revision', e.result_product_revision
                            ),
                            'requested_forecast', jsonb_build_object(
                                'producer', e.output_bundle #> '{outputs,requested_forecasts,series,0,producer}',
                                'fallback_reason', e.output_bundle #> '{outputs,requested_forecasts,fallback_reason}',
                                'points', CASE WHEN p_include_bundle
                                    THEN e.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
                                    ELSE NULL END
                            ),
                            'recommendation_forecast', jsonb_build_object(
                                'producer', e.output_bundle #> '{outputs,recommendation_forecasts,series,0,producer}',
                                'points', CASE WHEN p_include_bundle
                                    THEN e.output_bundle #> '{outputs,recommendation_forecasts,series,0,points}'
                                    ELSE NULL END
                            ),
                            'preliminary_forecast', jsonb_build_object(
                                'producer', e.output_bundle #> '{outputs,preliminary_forecasts,series,0,producer}',
                                'points', CASE WHEN p_include_bundle
                                    THEN e.output_bundle #> '{outputs,preliminary_forecasts,series,0,points}'
                                    ELSE NULL END
                            ),
                            'summary', CASE
                                WHEN p_include_bundle OR
                                     jsonb_typeof(e.output_bundle #> '{outputs,requested_forecasts,series,0,points}') IS DISTINCT FROM 'array'
                                    THEN NULL
                                ELSE (
                                    SELECT jsonb_build_object(
                                        'first_day_demand', SUM((point.value->>'quantity')::numeric)
                                            FILTER (WHERE point.ordinality = 1),
                                        'next_7_day_demand', SUM((point.value->>'quantity')::numeric)
                                            FILTER (WHERE point.ordinality <= 7),
                                        'next_28_day_demand', SUM((point.value->>'quantity')::numeric)
                                            FILTER (WHERE point.ordinality <= 28),
                                        'unit', e.inventory_unit,
                                        'daily', jsonb_agg(
                                            jsonb_build_object(
                                                'date', point.value->>'date',
                                                'quantity', (point.value->>'quantity')::numeric
                                            ) ORDER BY point.ordinality
                                        )
                                    )
                                    FROM jsonb_array_elements(
                                        e.output_bundle #> '{outputs,requested_forecasts,series,0,points}'
                                    ) WITH ORDINALITY AS point(value, ordinality)
                                ) END,
                            'bundle', CASE WHEN p_include_bundle THEN e.output_bundle ELSE NULL END
                        ) END
                ) ORDER BY lower(e.product_name), e.id
            ) FILTER (WHERE e.id IS NOT NULL), '[]'::jsonb
        )
    )
      INTO v_result
      FROM total
      LEFT JOIN enriched e ON true
     GROUP BY total.total_count;

    RETURN v_result;
END;
$$;


--
-- Name: forecast_worker_daily_demand_v1(uuid, uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forecast_worker_daily_demand_v1(p_job_id uuid, p_lease_token uuid, p_offset integer DEFAULT 0, p_limit integer DEFAULT 1000) RETURNS TABLE(business_date date, location_id uuid, product_id uuid, sku text, product_name text, unit text, quantity numeric, completed_order_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $_$
DECLARE
    v_job private.forecast_jobs%ROWTYPE;
    v_tz constant text := 'Asia/Manila';
    v_start timestamptz;
    v_end timestamptz;
    v_order record;
    v_item jsonb;
    v_product_id_text text;
    v_quantity_text text;
BEGIN
    IF p_offset IS NULL OR p_offset < 0 OR p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 1000 THEN
        RAISE EXCEPTION 'Invalid demand page bounds' USING ERRCODE = '22023';
    END IF;
    SELECT * INTO v_job FROM private.forecast_jobs WHERE id = p_job_id;
    IF NOT FOUND OR v_job.status <> 'running'
       OR v_job.lease_token IS DISTINCT FROM p_lease_token
       OR v_job.lease_expires_at <= clock_timestamp() THEN
        RAISE EXCEPTION 'Forecast worker lease is no longer valid' USING ERRCODE = '55000';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM private.forecast_input_revisions AS r
         WHERE r.location_id = v_job.location_id AND r.product_id = v_job.product_id
           AND r.sales_revision = v_job.sales_revision
           AND r.product_revision = v_job.product_revision
    ) THEN
        RAISE EXCEPTION 'Forecast demand revisions are stale' USING ERRCODE = '40001';
    END IF;
    v_start := ((v_job.as_of_business_date - v_job.history_window_days)::timestamp AT TIME ZONE v_tz);
    v_end := v_job.as_of_at;

    -- Keep the existing demand extractor's fail-closed validation semantics.
    IF p_offset = 0 THEN
        FOR v_order IN
            SELECT h.order_id, h.items
              FROM public.order_history AS h
             WHERE h.location_id = v_job.location_id
               AND lower(trim(h.status)) = 'completed'
               AND h.completed_at >= v_start AND h.completed_at < v_end
               AND h.returned_at IS NULL
        LOOP
            IF jsonb_typeof(v_order.items) IS DISTINCT FROM 'array' THEN
                RAISE EXCEPTION 'Completed demand order has invalid item data' USING ERRCODE = '22000';
            END IF;
            IF jsonb_array_length(v_order.items) = 0 THEN
                RAISE EXCEPTION 'Completed demand order has invalid item data' USING ERRCODE = '22000';
            END IF;
            FOR v_item IN SELECT value FROM jsonb_array_elements(v_order.items)
            LOOP
                v_product_id_text := coalesce(v_item->>'product_id', v_item->>'productId');
                v_quantity_text := v_item->>'quantity';
                IF v_product_id_text IS NULL OR v_quantity_text IS NULL
                   OR v_quantity_text !~ '^[0-9]+([.][0-9]+)?$'
                   OR v_quantity_text::numeric <= 0 THEN
                    RAISE EXCEPTION 'Completed demand order has an invalid item line' USING ERRCODE = '22000';
                END IF;
                BEGIN
                    PERFORM v_product_id_text::uuid;
                EXCEPTION WHEN invalid_text_representation THEN
                    RAISE EXCEPTION 'Completed demand order has an invalid product identifier' USING ERRCODE = '22000';
                END;
            END LOOP;
        END LOOP;
    END IF;

    RETURN QUERY
    WITH completed_orders AS (
        SELECT h.order_id, h.location_id, h.completed_at, h.items
          FROM public.order_history AS h
         WHERE h.location_id = v_job.location_id
           AND lower(trim(h.status)) = 'completed'
           AND h.completed_at >= v_start AND h.completed_at < v_end
           AND h.returned_at IS NULL
    ), expanded AS (
        SELECT o.order_id, o.location_id,
               (o.completed_at AT TIME ZONE v_tz)::date AS business_date,
               coalesce(i.value->>'product_id', i.value->>'productId')::uuid AS product_id,
               coalesce(nullif(trim(i.value->>'product_name'), ''),
                        nullif(trim(i.value->>'productName'), ''), 'Unknown product') AS product_name,
               coalesce(nullif(trim(i.value->>'unit'), ''), 'pcs') AS unit,
               (i.value->>'quantity')::numeric AS quantity
          FROM completed_orders AS o
          CROSS JOIN LATERAL jsonb_array_elements(o.items) AS i(value)
    )
    SELECT e.business_date, e.location_id, e.product_id, p.sku,
           max(e.product_name)::text, e.unit, sum(e.quantity),
           count(DISTINCT e.order_id)
      FROM expanded AS e
      LEFT JOIN public.products AS p
        ON p.id = e.product_id AND p.location_id = e.location_id
     GROUP BY e.business_date, e.location_id, e.product_id, p.sku, e.unit
     ORDER BY e.business_date, e.product_id
     LIMIT p_limit OFFSET p_offset;
END;
$_$;


--
-- Name: gcash_destination_feature_ready_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.gcash_destination_feature_ready_v1() RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'public', 'pg_temp'
    AS $$ select true $$;


--
-- Name: get_order_loading_proof_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_order_loading_proof_v1(p_session_token text, p_order_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_proof public.order_loading_proofs%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role not in ('admin', 'staff', 'bodegero') then
    raise exception 'loading_proof_forbidden' using errcode = '42501';
  end if;
  select * into v_proof from public.order_loading_proofs
  where order_id = p_order_id and location_id = v_actor.location_id
    and (v_actor.role <> 'bodegero' or bodegero_id = v_actor.profile_id);
  if not found then return null; end if;
  return jsonb_build_object(
    'truck_plate', v_proof.truck_plate,
    'loaded_quantities', v_proof.loaded_quantities,
    'captured_at', v_proof.captured_at,
    'bodegero_id', v_proof.bodegero_id,
    'photo_base64', encode(v_proof.photo_jpeg, 'base64')
  );
end;
$$;


--
-- Name: get_order_loading_proof_v2(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_order_loading_proof_v2(p_session_token text, p_order_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_proof public.order_loading_proofs%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role not in ('admin', 'staff', 'cashier', 'bodegero') then
    raise exception 'loading_proof_forbidden' using errcode = '42501';
  end if;
  select * into v_proof from public.order_loading_proofs
  where order_id = p_order_id and location_id = v_actor.location_id
    and (v_actor.role <> 'bodegero' or bodegero_id = v_actor.profile_id);
  if not found then return null; end if;
  return jsonb_build_object(
    'truck_plate', v_proof.truck_plate,
    'loaded_quantities', v_proof.loaded_quantities,
    'captured_at', v_proof.captured_at,
    'bodegero_id', v_proof.bodegero_id,
    'photo_base64', encode(v_proof.photo_jpeg, 'base64'),
    'truck_photo_base64',
    case when v_proof.truck_photo_jpeg is null then null
      else encode(v_proof.truck_photo_jpeg, 'base64') end
  );
end;
$$;


--
-- Name: history_export_sales_v1(text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.history_export_sales_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) RETURNS SETOF jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_role text;
  v_location_id uuid;
begin
  if p_period_start is null or p_period_end is null
    or p_period_end <= p_period_start then
    raise exception 'Invalid export period';
  end if;
  select session_profile.role, session_profile.location_id
    into v_role, v_location_id
  from private.require_app_session_v1(p_session_token) session_profile;
  if not found then raise exception 'History session is invalid or expired'; end if;
  if v_role <> 'admin' then
    raise exception 'Sales export is not allowed for this profile';
  end if;

  return query
    select jsonb_build_object(
      'id', o.order_id, 'status', o.status, 'created_at', o.created_at,
      'total_amount', o.total_amount, 'discount_amount', o.discount_amount,
      'cash_given', o.cash_given, 'change_amount', o.change_amount,
      'payment_mode', o.payment_mode,
      'payment_reference', o.payment_reference,
      'created_by_name', o.created_by_name,
      'prepared_by_name', o.prepared_by_name,
      'completed_by_name', o.completed_by_name,
      'cancelled_by_name', o.cancelled_by_name,
      'prepared_at', o.prepared_at, 'completed_at', o.completed_at,
      'cancelled_at', o.cancelled_at,
      'items', coalesce((
        select jsonb_agg(jsonb_build_object(
          'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
          'product_name', coalesce(
            item ->> 'product_name', item ->> 'productName', 'Unknown'),
          'quantity', item -> 'quantity',
          'price', coalesce(item -> 'price', item -> 'unit_price')
        ))
        from jsonb_array_elements(coalesce(o.items::jsonb, '[]'::jsonb)) item
      ), '[]'::jsonb)
    )
    from public.order_history o
    where o.location_id = v_location_id and lower(o.status) = 'completed'
      and coalesce(o.completed_at, o.prepared_at, o.created_at) >= p_period_start
      and coalesce(o.completed_at, o.prepared_at, o.created_at) < p_period_end
    order by coalesce(o.completed_at, o.prepared_at, o.created_at) desc,
      o.order_id desc;
end;
$$;


--
-- Name: history_order_detail_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.history_order_detail_v1(p_session_token text, p_order_id text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_account_id text;
  v_role text;
  v_location_id uuid;
  v_order jsonb;
begin
  select session_profile.profile_id::text, session_profile.role,
      session_profile.location_id
    into v_account_id, v_role, v_location_id
  from private.require_app_session_v1(p_session_token) session_profile;
  if not found then raise exception 'History session is invalid or expired'; end if;

  select case
    when v_role = 'helper' then jsonb_build_object(
      'id', o.order_id, 'status', o.status, 'created_at', o.created_at,
      'assigned_helper_id', o.assigned_helper_id, 'assigned_at', o.assigned_at,
      'prepared_by_id', o.prepared_by_id, 'prepared_at', o.prepared_at,
      'items', coalesce((
        select jsonb_agg(jsonb_build_object(
          'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
          'product_name', coalesce(
            item ->> 'product_name', item ->> 'productName', 'Unknown'),
          'quantity', item -> 'quantity'
        ))
        from jsonb_array_elements(coalesce(o.items::jsonb, '[]'::jsonb)) item
      ), '[]'::jsonb)
    )
    when v_role in ('staff', 'cashier') then jsonb_build_object(
      'id', o.order_id, 'status', o.status, 'created_at', o.created_at,
      'total_amount', o.total_amount, 'created_by_id', o.created_by_id,
      'assigned_helper_id', o.assigned_helper_id, 'assigned_at', o.assigned_at,
      'prepared_by_id', o.prepared_by_id, 'prepared_at', o.prepared_at,
      'completed_by_id', o.completed_by_id, 'completed_at', o.completed_at,
      'cancelled_by_id', o.cancelled_by_id, 'cancelled_at', o.cancelled_at,
      'returned_by_id', o.returned_by_id, 'returned_at', o.returned_at,
      'payment_mode', o.payment_mode,
      'payment_reference', o.payment_reference,
      'items', coalesce((
        select jsonb_agg(jsonb_build_object(
          'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
          'product_name', coalesce(
            item ->> 'product_name', item ->> 'productName', 'Unknown'),
          'quantity', item -> 'quantity'
        ))
        from jsonb_array_elements(coalesce(o.items::jsonb, '[]'::jsonb)) item
      ), '[]'::jsonb)
    )
    else jsonb_build_object(
      'id', o.order_id, 'status', o.status, 'created_at', o.created_at,
      'total_amount', o.total_amount, 'discount_amount', o.discount_amount,
      'cash_given', o.cash_given, 'change_amount', o.change_amount,
      'payment_mode', o.payment_mode,
      'payment_reference', o.payment_reference,
      'created_by_name', coalesce(o.created_by_name, (
        select name from public.profiles
        where id::text = o.created_by_id::text
      )),
      'prepared_by_name', coalesce(o.prepared_by_name, (
        select name from public.profiles
        where id::text = o.prepared_by_id::text
      )),
      'completed_by_name', coalesce(o.completed_by_name, (
        select name from public.profiles
        where id::text = o.completed_by_id::text
      )),
      'cancelled_by_name', coalesce(o.cancelled_by_name, (
        select name from public.profiles
        where id::text = o.cancelled_by_id::text
      )),
      'prepared_at', o.prepared_at, 'completed_at', o.completed_at,
      'cancelled_at', o.cancelled_at,
      'items', coalesce((
        select jsonb_agg(jsonb_build_object(
          'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
          'product_name', coalesce(
            item ->> 'product_name', item ->> 'productName', 'Unknown'),
          'quantity', item -> 'quantity',
          'price', coalesce(item -> 'price', item -> 'unit_price')
        ))
        from jsonb_array_elements(coalesce(o.items::jsonb, '[]'::jsonb)) item
      ), '[]'::jsonb)
    )
  end into v_order
  from public.order_history o
  where o.location_id = v_location_id and o.order_id = p_order_id and (
    v_role = 'admin'
    or (v_role = 'helper' and (
      o.assigned_helper_id = v_account_id
      or o.prepared_by_id = v_account_id))
    or (v_role in ('staff', 'cashier') and (
      o.created_by_id = v_account_id
      or o.completed_by_id = v_account_id
      or o.cancelled_by_id = v_account_id
      or o.returned_by_id = v_account_id))
  );
  return v_order;
end;
$$;


--
-- Name: history_page_v1(text, text, timestamp with time zone, timestamp with time zone, text, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.history_page_v1(p_session_token text, p_domain text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_filter text DEFAULT 'all'::text, p_search text DEFAULT ''::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 20) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  -- 10,000 pages is well beyond expected interactive history use while
  -- preventing abusive ultra-deep offsets. Keep bigint offset arithmetic.
  v_page bigint := least(greatest(coalesce(p_page, 1), 1), 10000)::bigint;
  v_page_size integer := least(greatest(coalesce(p_page_size, 20), 1), 100);
  v_offset bigint;
  v_search text := lower(trim(coalesce(p_search, '')));
  v_filter text := lower(trim(coalesce(p_filter, 'all')));
  v_account_id text;
  v_role text;
  v_location_id uuid;
  v_result jsonb;
begin
  -- Both operands are bounded before bigint offset arithmetic.
  v_offset := (v_page - 1) * v_page_size::bigint;

  if p_period_start is null or p_period_end is null
    or p_period_end <= p_period_start then
    raise exception 'Invalid history period';
  end if;

  select session_profile.profile_id::text, session_profile.role,
      session_profile.location_id
    into v_account_id, v_role, v_location_id
  from private.require_app_session_v1(p_session_token) session_profile;
  if not found then raise exception 'History session is invalid or expired'; end if;

  if (p_domain in ('adminSales', 'adminActivity') and v_role <> 'admin')
    or (p_domain = 'helperWork' and v_role <> 'helper')
    or (p_domain in ('cashierOrders', 'cashierRestocks')
      and v_role not in ('staff', 'cashier'))
  then raise exception 'History domain is not allowed for this role'; end if;

  if p_domain in ('adminSales', 'cashierOrders', 'helperWork') then
    with scoped as (
      select
        o.order_id as id,
        o.status,
        o.items,
        o.created_at,
        o.created_by_id,
        o.created_by_name,
        o.assigned_helper_id,
        o.assigned_at,
        o.prepared_by_id,
        o.prepared_by_name,
        o.prepared_at,
        o.completed_by_id,
        o.completed_by_name,
        o.completed_at,
        o.cancelled_by_id,
        o.cancelled_by_name,
        o.cancelled_at,
        o.returned_by_id,
        o.returned_at,
        o.total_amount,
        o.discount_amount,
        o.cash_given,
        o.change_amount,
        o.payment_mode,
        o.payment_reference,
        case
          when p_domain = 'helperWork' then coalesce(greatest(
            case when o.assigned_helper_id = v_account_id then o.assigned_at end,
            case when o.prepared_by_id = v_account_id then o.prepared_at end
          ), o.created_at)
          when p_domain = 'cashierOrders' then coalesce(greatest(
            case when o.created_by_id = v_account_id then o.created_at end,
            case when o.completed_by_id = v_account_id then o.completed_at end,
            case when o.cancelled_by_id = v_account_id then o.cancelled_at end,
            case when o.returned_by_id = v_account_id then o.returned_at end
          ), o.created_at)
          else coalesce(o.completed_at, o.prepared_at, o.created_at)
        end as event_at,
        coalesce(o.created_by_name, (
          select name from public.profiles
          where id::text = o.created_by_id::text
        )) as history_created_by_name,
        coalesce(o.prepared_by_name, (
          select name from public.profiles
          where id::text = o.prepared_by_id::text
        )) as history_prepared_by_name,
        coalesce(o.completed_by_name, (
          select name from public.profiles
          where id::text = o.completed_by_id::text
        )) as history_completed_by_name,
        coalesce(o.cancelled_by_name, (
          select name from public.profiles
          where id::text = o.cancelled_by_id::text
        )) as history_cancelled_by_name
      from public.order_history o
      where o.location_id = v_location_id and (
        p_domain = 'adminSales'
        or (p_domain = 'helperWork' and (
          o.assigned_helper_id = v_account_id
          or o.prepared_by_id = v_account_id))
        or (p_domain = 'cashierOrders' and (
          o.created_by_id = v_account_id
          or o.completed_by_id = v_account_id
          or o.cancelled_by_id = v_account_id
          or o.returned_by_id = v_account_id))
      )
    ), period_base as (
      select * from scoped
      where event_at >= p_period_start and event_at < p_period_end
    ), matched as (
      select * from period_base
      where (
        v_filter = 'all'
        or (p_domain = 'adminSales' and (
          (v_filter = 'pending'
            and lower(status) in ('pending', 'solo_picking'))
          or (v_filter <> 'pending' and lower(status) = v_filter)))
        or (p_domain = 'helperWork' and v_filter = 'pending'
          and assigned_helper_id = v_account_id
          and lower(status) in ('pending', 'solo_picking'))
        or (p_domain = 'helperWork' and v_filter = 'prepared'
          and prepared_by_id = v_account_id)
        -- CASHIER_PENDING_HISTORY_FILTER: UI Pending means status pending or
        -- solo_picking for orders already scoped to this cashier and location.
        or (p_domain = 'cashierOrders' and v_filter = 'pending'
          and lower(status) in ('pending', 'solo_picking'))
        or (p_domain = 'cashierOrders' and v_filter = 'created'
          and created_by_id = v_account_id)
        or (p_domain = 'cashierOrders' and v_filter = 'completed'
          and completed_by_id = v_account_id)
        or (p_domain = 'cashierOrders' and v_filter = 'cancelled' and (
          cancelled_by_id = v_account_id
          or returned_by_id = v_account_id))
      ) and (
        v_search = ''
        -- strpos makes '%' and '_' literal search text rather than wildcards.
        or strpos(lower(id::text), v_search) > 0
        or strpos(lower(status), v_search) > 0
        or exists (
          select 1
          from jsonb_array_elements(coalesce(items::jsonb, '[]'::jsonb)) item
          where strpos(lower(coalesce(
              item ->> 'product_name', item ->> 'productName', '')), v_search) > 0
            or strpos(lower(coalesce(
              item ->> 'sku', item ->> 'product_sku', '')), v_search) > 0
        )
      )
    ), page_rows as (
      select * from matched
      order by event_at desc, id desc
      offset v_offset limit v_page_size
    ), page_json as (
      select coalesce(jsonb_agg(
        case
          -- Helper output is a fail-closed allowlist. No order/item financial
          -- column is selected into either page or detail responses.
          when p_domain = 'helperWork' then jsonb_build_object(
            'id', id, 'status', status, 'created_at', created_at,
            'assigned_helper_id', assigned_helper_id, 'assigned_at', assigned_at,
            'prepared_by_id', prepared_by_id, 'prepared_at', prepared_at,
            'items', coalesce((
              select jsonb_agg(jsonb_build_object(
                'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
                'product_name', coalesce(
                  item ->> 'product_name', item ->> 'productName', 'Unknown'),
                'quantity', item -> 'quantity'
              ))
              from jsonb_array_elements(
                coalesce(page_rows.items::jsonb, '[]'::jsonb)) item
            ), '[]'::jsonb)
          )
          when p_domain = 'cashierOrders' then jsonb_build_object(
            'id', id, 'status', status, 'created_at', created_at,
            'total_amount', total_amount, 'created_by_id', created_by_id,
            'assigned_helper_id', assigned_helper_id, 'assigned_at', assigned_at,
            'prepared_by_id', prepared_by_id, 'prepared_at', prepared_at,
            'completed_by_id', completed_by_id, 'completed_at', completed_at,
            'cancelled_by_id', cancelled_by_id, 'cancelled_at', cancelled_at,
            'returned_by_id', returned_by_id, 'returned_at', returned_at,
            'payment_reference', payment_reference,
            'items', coalesce((
              select jsonb_agg(jsonb_build_object(
                'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
                'product_name', coalesce(
                  item ->> 'product_name', item ->> 'productName', 'Unknown'),
                'quantity', item -> 'quantity'
              ))
              from jsonb_array_elements(
                coalesce(page_rows.items::jsonb, '[]'::jsonb)) item
            ), '[]'::jsonb)
          )
          else jsonb_build_object(
            'id', id, 'status', status, 'created_at', created_at,
            'total_amount', total_amount, 'discount_amount', discount_amount,
            'cash_given', cash_given, 'change_amount', change_amount,
            'payment_mode', payment_mode,
            'payment_reference', payment_reference,
            'created_by_name', history_created_by_name,
            'prepared_by_name', history_prepared_by_name,
            'completed_by_name', history_completed_by_name,
            'cancelled_by_name', history_cancelled_by_name,
            'prepared_at', prepared_at, 'completed_at', completed_at,
            'cancelled_at', cancelled_at,
            'items', coalesce((
              select jsonb_agg(jsonb_build_object(
                'product_id', coalesce(item ->> 'product_id', item ->> 'productId'),
                'product_name', coalesce(
                  item ->> 'product_name', item ->> 'productName', 'Unknown'),
                'quantity', item -> 'quantity',
                'price', coalesce(item -> 'price', item -> 'unit_price')
              ))
              from jsonb_array_elements(
                coalesce(page_rows.items::jsonb, '[]'::jsonb)) item
            ), '[]'::jsonb)
          )
        end order by event_at desc, id desc
      ), '[]'::jsonb) records
      from page_rows
    ), totals as (
      select count(*) total_count from matched
    ), metrics as (
      select case when p_domain = 'adminSales' then jsonb_build_object(
        'orders', count(*) filter (where lower(status) <> 'cancelled'),
        'pending', count(*) filter (
          where lower(status) in ('pending', 'prepared', 'solo_picking')),
        'revenue', coalesce(sum(total_amount) filter (
          where lower(status) = 'completed'), 0),
        'records', count(*)
      ) else jsonb_build_object(
        'records', count(*),
        'active', count(*) filter (where lower(status) in ('pending', 'prepared')),
        'completed', count(*) filter (where case
          when p_domain = 'helperWork'
            then prepared_by_id = v_account_id
          else completed_by_id = v_account_id end),
        'cancelled', count(*) filter (where p_domain <> 'helperWork' and (
          cancelled_by_id = v_account_id
          or returned_by_id = v_account_id))
      ) end value
      from period_base
    )
    select jsonb_build_object(
      'records', page_json.records,
      'total_count', totals.total_count,
      'metrics', metrics.value)
    into v_result
    from page_json cross join totals cross join metrics;

  elsif p_domain in ('adminActivity', 'cashierRestocks') then
    with period_base as (
      select
        t.id, t.product_id, t.transaction_type, t.quantity_change,
        t.new_quantity, t.user_id, t.user_name, t.created_at,
        p.product_name, p.sku, pr.name as profile_name
      from public.transaction_history t
      left join public.products p on p.id = t.product_id
      left join public.profiles pr on pr.id = t.user_id
      where t.location_id = v_location_id
        and t.created_at >= p_period_start and t.created_at < p_period_end
        and (
          p_domain = 'adminActivity'
          or (p_domain = 'cashierRestocks'
            and t.user_id::text = v_account_id
            and t.transaction_type = 'stock_in'
            and t.quantity_change > 0)
        )
    ), matched as (
      select * from period_base
      where (
        p_domain = 'cashierRestocks' or v_filter = 'all'
        or (v_filter = 'stock in' and quantity_change > 0)
        or (v_filter = 'stock out' and quantity_change < 0)
        or (v_filter = 'adjustments'
          and transaction_type = 'manual_adjustment')
      ) and (
        v_search = ''
        or strpos(lower(coalesce(product_name, '')), v_search) > 0
        or strpos(lower(coalesce(sku, '')), v_search) > 0
      )
    ), page_rows as (
      select * from matched
      order by created_at desc, id desc
      offset v_offset limit v_page_size
    ), page_json as (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', id, 'product_id', product_id,
        'transaction_type', transaction_type,
        'quantity_change', quantity_change, 'new_quantity', new_quantity,
        'user_id', user_id, 'user_name', user_name, 'created_at', created_at,
        'products', jsonb_build_object(
          'product_name', product_name, 'sku', sku),
        -- Activity needs only the actor display name. Restocks need no profile.
        'profiles', case when p_domain = 'adminActivity'
          then jsonb_build_object('name', profile_name) else null end
      ) order by created_at desc, id desc), '[]'::jsonb) records
      from page_rows
    ), totals as (
      select count(*) total_count from matched
    ), metrics as (
      select case when p_domain = 'adminActivity' then (
        select jsonb_build_object(
          'changes', count(*),
          'stock_in', coalesce(sum(quantity_change) filter (
            where quantity_change > 0), 0),
          'stock_out', coalesce(sum(abs(quantity_change)) filter (
            where quantity_change < 0), 0),
          'records', count(*), 'active', 0, 'completed', 0, 'cancelled', 0)
        from period_base
      ) else (
        -- Accepted Staff History retains order-work cards on the Restocks tab.
        -- This branch is not evaluated for Admin Activity.
        select jsonb_build_object(
          'records', count(*),
          'active', count(*) filter (
            where lower(status) in ('pending', 'prepared')),
          'completed', count(*) filter (
            where completed_by_id = v_account_id),
          'cancelled', count(*) filter (
            where cancelled_by_id = v_account_id
              or returned_by_id = v_account_id)
        )
        from (
          select
            o.status,
            o.created_by_id,
            o.completed_by_id,
            o.cancelled_by_id,
            o.returned_by_id,
            coalesce(greatest(
              case when o.created_by_id = v_account_id then o.created_at end,
              case when o.completed_by_id = v_account_id then o.completed_at end,
              case when o.cancelled_by_id = v_account_id then o.cancelled_at end,
              case when o.returned_by_id = v_account_id then o.returned_at end
            ), o.created_at) event_at
          from public.order_history o
          where o.location_id = v_location_id and (
            o.created_by_id = v_account_id
            or o.completed_by_id = v_account_id
            or o.cancelled_by_id = v_account_id
            or o.returned_by_id = v_account_id)
        ) cashier_orders
        where event_at >= p_period_start and event_at < p_period_end
      ) end value
    )
    select jsonb_build_object(
      'records', page_json.records,
      'total_count', totals.total_count,
      'metrics', metrics.value)
    into v_result
    from page_json cross join totals cross join metrics;
  else
    raise exception 'Unsupported history domain: %', p_domain;
  end if;

  return coalesce(v_result, jsonb_build_object(
    'records', '[]'::jsonb, 'total_count', 0, 'metrics', '{}'::jsonb));
end;
$$;


--
-- Name: inventory_approval_evidence_access_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.inventory_approval_evidence_access_v1(p_session_token text, p_request_id uuid) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_request public.approval_requests;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Approval session is invalid or expired';
  end if;
  select request.* into v_request
  from public.approval_requests request
  where request.id = p_request_id;
  if not found or v_request.location_id <> v_profile.location_id then
    raise exception 'Approval evidence is unavailable';
  end if;
  if v_profile.role <> 'admin'
      and v_request.requested_by_id <> v_profile.profile_id then
    raise exception 'Approval evidence is unavailable';
  end if;
  return v_request.proof_storage_path;
end;
$$;


--
-- Name: inventory_snapshot_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.inventory_snapshot_v1(p_session_token text) RETURNS jsonb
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
      'requires_loading', product_row.requires_loading
    ) order by product_row.created_at, product_row.id),
    '[]'::jsonb
  ) into v_result
  from public.products product_row
  where product_row.location_id = v_session.location_id;

  return v_result;
end;
$$;


--
-- Name: mark_order_item_picked_v1(text, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.mark_order_item_picked_v1(p_session_token text, p_order_id uuid, p_product_id text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_profile record;
  v_order public.orders%rowtype;
  v_product_id text := nullif(trim(coalesce(p_product_id, '')), '');
  v_item jsonb;
  v_updated_items jsonb;
BEGIN
  SELECT * INTO v_profile
  FROM private.require_app_session_v1(p_session_token);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Picking session is invalid or expired';
  END IF;
  IF v_profile.role <> 'helper' OR v_product_id IS NULL THEN
    RAISE EXCEPTION 'order_picking_not_allowed';
  END IF;

  SELECT * INTO v_order
  FROM public.orders customer_order
  WHERE customer_order.id = p_order_id
    AND customer_order.location_id = v_profile.location_id
    AND customer_order.status = 'pending'
    AND customer_order.assigned_helper_id = v_profile.profile_id::text
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'order_picking_conflict';
  END IF;

  SELECT entry.item INTO v_item
  FROM jsonb_array_elements(v_order.items) AS entry(item)
  WHERE coalesce(entry.item->>'product_id', entry.item->>'productId') = v_product_id
  LIMIT 1;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'order_item_not_found';
  END IF;
  IF v_item->>'requires_loading' = 'true' THEN
    RAISE EXCEPTION 'heavy_item_requires_bodegero';
  END IF;
  IF v_item->>'picked' = 'true' THEN
    RETURN to_jsonb(v_order);
  END IF;

  SELECT jsonb_agg(
    CASE
      WHEN coalesce(entry.item->>'product_id', entry.item->>'productId') = v_product_id
        THEN entry.item || jsonb_build_object('picked', true)
      ELSE entry.item
    END ORDER BY entry.position
  ) INTO v_updated_items
  FROM jsonb_array_elements(v_order.items) WITH ORDINALITY AS entry(item, position);

  UPDATE public.orders customer_order
  SET items = v_updated_items,
      updated_at = now()
  WHERE customer_order.id = p_order_id
  RETURNING customer_order.* INTO v_order;

  RETURN to_jsonb(v_order);
END;
$$;


--
-- Name: match_forecast_recommendation_receipt_v1(text, bigint, uuid, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.match_forecast_recommendation_receipt_v1(p_session_token text, p_recommendation_id bigint, p_transaction_history_id uuid, p_allocated_inventory_quantity numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_recommendation public.forecast_recommendation_snapshots%rowtype;
  v_receipt public.transaction_history%rowtype;
  v_existing public.forecast_recommendation_receipt_allocations%rowtype;
  v_allocation public.forecast_recommendation_receipt_allocations%rowtype;
  v_receipt_unit text;
  v_unit_evidence text;
  v_already_allocated numeric;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Recommendation session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may match restock receipts';
  end if;
  if p_recommendation_id is null
      or p_transaction_history_id is null
      or p_allocated_inventory_quantity is null
      or p_allocated_inventory_quantity <= 0
      or p_allocated_inventory_quantity::text
        in ('NaN', 'Infinity', '-Infinity') then
    raise exception 'receipt_allocation_invalid';
  end if;

  select snapshot.* into v_recommendation
  from public.forecast_recommendation_snapshots snapshot
  where snapshot.id = p_recommendation_id
    and snapshot.location_id_snapshot = v_profile.location_id;
  if not found then
    raise exception 'Recommendation not found or outside the active location';
  end if;

  -- Recommendation-level serialization prevents a receipt allocation from
  -- racing an owner reconciliation for the same recommendation.
  perform pg_advisory_xact_lock(
    hashtextextended(
      'forecast-recommendation:' || p_recommendation_id::text,
      0
    )
  );
  perform pg_advisory_xact_lock(
    hashtextextended(
      'forecast-receipt-allocation:' || p_transaction_history_id::text,
      0
    )
  );

  -- A retry can still succeed after product/receipt retention changes because
  -- the immutable allocation already contains the original receipt snapshot.
  select allocation.* into v_existing
  from public.forecast_recommendation_receipt_allocations allocation
  where allocation.recommendation_id = p_recommendation_id
    and allocation.transaction_history_id_snapshot = p_transaction_history_id;
  if found then
    if v_existing.allocated_inventory_quantity is distinct from
        p_allocated_inventory_quantity then
      raise exception 'receipt_allocation_conflict';
    end if;
    return jsonb_build_object('allocation_id', v_existing.id, 'reused', true);
  end if;

  if exists (
    select 1
    from public.forecast_recommendation_reconciliations reconciliation
    where reconciliation.recommendation_id = p_recommendation_id
  ) then
    raise exception 'recommendation_is_already_reconciled';
  end if;

  select history.* into v_receipt
  from public.transaction_history history
  where history.id = p_transaction_history_id
  for update;
  if not found
      or v_receipt.location_id is distinct from
        v_recommendation.location_id_snapshot
      or v_receipt.product_id is distinct from
        v_recommendation.product_id_snapshot
      or v_receipt.transaction_type is distinct from 'stock_in'
      or v_receipt.quantity_change is null
      or v_receipt.quantity_change <= 0
      or v_receipt.quantity_change::text
        in ('NaN', 'Infinity', '-Infinity')
      or v_receipt.created_at < v_recommendation.created_at then
    raise exception 'receipt_is_not_an_eligible_later_restock';
  end if;

  -- transaction_history has no unit field. Prefer the approved request's
  -- immutable unit snapshot. Otherwise require the current product unit.
  select approval.unit into v_receipt_unit
  from public.approval_requests approval
  where approval.transaction_id = v_receipt.id
    and approval.request_type = 'restock'
    and approval.status = 'approved'
    and length(btrim(coalesce(approval.unit, ''))) > 0
  order by approval.reviewed_at desc nulls last, approval.id
  limit 1;
  if found then
    v_unit_evidence := 'approved_restock_request_snapshot';
  else
    select product.unit into v_receipt_unit
    from public.products product
    where product.id = v_receipt.product_id
      and product.location_id = v_receipt.location_id
      and length(btrim(coalesce(product.unit, ''))) > 0;
    if not found then
      raise exception 'receipt_inventory_unit_cannot_be_verified';
    end if;
    v_unit_evidence := 'current_product_canonical_unit';
  end if;

  if lower(btrim(v_receipt_unit)) <>
      lower(btrim(v_recommendation.inventory_unit_snapshot)) then
    raise exception 'receipt_inventory_unit_mismatch';
  end if;

  -- No pack conversion occurs here: both quantity_change and allocations are
  -- canonical inventory quantities. Supplier/order-unit conversion belongs to
  -- the existing restock input/write path, before the receipt is recorded.
  select coalesce(sum(allocation.allocated_inventory_quantity), 0)
    into v_already_allocated
  from public.forecast_recommendation_receipt_allocations allocation
  where allocation.transaction_history_id_snapshot = p_transaction_history_id;
  if v_already_allocated + p_allocated_inventory_quantity >
      v_receipt.quantity_change then
    raise exception 'receipt_allocation_exceeds_received_quantity';
  end if;

  insert into public.forecast_recommendation_receipt_allocations (
    recommendation_id,
    transaction_history_id_snapshot,
    receipt_created_at_snapshot,
    receipt_quantity_snapshot,
    allocated_inventory_quantity,
    receipt_product_id_snapshot,
    receipt_location_id_snapshot,
    receipt_inventory_unit_snapshot,
    receipt_unit_evidence,
    receipt_operation_id_snapshot,
    receipt_operation_scope_snapshot,
    matched_by_profile_id_snapshot,
    matched_by_name_snapshot
  ) values (
    v_recommendation.id,
    v_receipt.id,
    v_receipt.created_at,
    v_receipt.quantity_change,
    p_allocated_inventory_quantity,
    v_receipt.product_id,
    v_receipt.location_id,
    v_recommendation.inventory_unit_snapshot,
    v_unit_evidence,
    v_receipt.operation_id,
    v_receipt.operation_scope,
    v_profile.profile_id,
    v_profile.profile_name
  ) returning * into v_allocation;

  return jsonb_build_object('allocation_id', v_allocation.id, 'reused', false);
end;
$$;


--
-- Name: FUNCTION match_forecast_recommendation_receipt_v1(p_session_token text, p_recommendation_id bigint, p_transaction_history_id uuid, p_allocated_inventory_quantity numeric); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.match_forecast_recommendation_receipt_v1(p_session_token text, p_recommendation_id bigint, p_transaction_history_id uuid, p_allocated_inventory_quantity numeric) IS 'Inventory Plus Stage 2.9C recommendation tracking.';


--
-- Name: my_inventory_approval_requests_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.my_inventory_approval_requests_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_records jsonb;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Approval session is invalid or expired';
  end if;
  if v_profile.role not in ('helper', 'bodegero', 'staff', 'cashier') then
    raise exception 'Only Cashier, Helper, or Bodegero accounts may view requests';
  end if;

  select coalesce(jsonb_agg(private.approval_request_json_v1(scoped.row_value)
    order by scoped.requested_at desc, scoped.id desc), '[]'::jsonb)
  into v_records
  from (
    select request as row_value, request.requested_at, request.id
    from public.approval_requests request
    where request.location_id = v_profile.location_id
      and request.requested_by_id = v_profile.profile_id
      and request.request_type in ('restock', 'write_off')
    order by request.requested_at desc, request.id desc
    limit 30
  ) scoped;

  return v_records;
end;
$$;


--
-- Name: notification_feed_v1(text, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.notification_feed_v1(p_session_token text, p_archived boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_feed jsonb;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Notification session is invalid or expired'
      using errcode = '42501';
  end if;

  select coalesce(jsonb_agg(
    to_jsonb(notification) || jsonb_build_object(
      'read_state', case when read_state.id is null then null
        else to_jsonb(read_state) end
    ) order by notification.created_at desc, notification.id desc
  ), '[]'::jsonb)
  into v_feed
  from public.notifications notification
  left join public.notification_reads read_state
    on read_state.notification_id = notification.id
    and read_state.user_id = v_actor.profile_id::text
  where notification.location_id = v_actor.location_id::text
    and v_actor.role = any(notification.target_roles)
    and (
      (coalesce(p_archived, false) and read_state.is_deleted = true)
      or (not coalesce(p_archived, false)
        and notification.is_resolved = false
        and coalesce(read_state.is_deleted, false) = false)
    )
    and (v_actor.role <> 'helper'
      or notification.type <> 'orderAssigned'
      or notification.payload ->> 'helperId' is null
      or notification.payload ->> 'helperId' = v_actor.profile_id::text)
    and (v_actor.role <> 'bodegero'
      or notification.type <> 'orderAssigned'
      or notification.payload ->> 'bodegeroId' is null
      or notification.payload ->> 'bodegeroId' = v_actor.profile_id::text)
    and (notification.payload ->> 'category' is distinct from 'inventoryApproval'
      or nullif(notification.payload ->> 'recipientId', '') is null
      or notification.payload ->> 'recipientId' = v_actor.profile_id::text);

  return v_feed;
end;
$$;


--
-- Name: notification_user_action_v1(text, text[], text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.notification_user_action_v1(p_session_token text, p_notification_ids text[], p_action text) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_count integer;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Notification session is invalid or expired'
      using errcode = '42501';
  end if;
  if p_action is null or p_action not in ('read', 'archive')
      or coalesce(array_length(p_notification_ids, 1), 0) > 1000 then
    raise exception 'Invalid notification action' using errcode = '22023';
  end if;

  with eligible as (
    select notification.id
    from public.notifications notification
    where notification.id::text = any(coalesce(p_notification_ids, '{}'::text[]))
      and notification.location_id = v_actor.location_id::text
      and v_actor.role = any(notification.target_roles)
      and (v_actor.role <> 'helper'
        or notification.type <> 'orderAssigned'
        or notification.payload ->> 'helperId' is null
        or notification.payload ->> 'helperId' = v_actor.profile_id::text)
      and (v_actor.role <> 'bodegero'
        or notification.type <> 'orderAssigned'
        or notification.payload ->> 'bodegeroId' is null
        or notification.payload ->> 'bodegeroId' = v_actor.profile_id::text)
      and (notification.payload ->> 'category' is distinct from 'inventoryApproval'
        or nullif(notification.payload ->> 'recipientId', '') is null
        or notification.payload ->> 'recipientId' = v_actor.profile_id::text)
  )
  insert into public.notification_reads as read_state (
    notification_id, user_id, is_read, read_at, is_deleted, deleted_at
  )
  select eligible.id, v_actor.profile_id::text, true, now(),
    p_action = 'archive',
    case when p_action = 'archive' then now() else null end
  from eligible
  on conflict (notification_id, user_id) do update set
    is_read = true,
    read_at = coalesce(read_state.read_at, now()),
    is_deleted = read_state.is_deleted or p_action = 'archive',
    deleted_at = case when p_action = 'archive'
      then coalesce(read_state.deleted_at, now())
      else read_state.deleted_at end;

  get diagnostics v_count = row_count;
  return v_count;
end;
$$;


--
-- Name: operational_orders_snapshot_v1(text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.operational_orders_snapshot_v1(p_session_token text, p_created_since timestamp with time zone, p_event_since timestamp with time zone) RETURNS jsonb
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
  if p_created_since is null or p_event_since is null
     or p_created_since > p_event_since then
    raise exception 'order_snapshot_boundaries_required' using errcode = '22023';
  end if;

  select coalesce(
    jsonb_agg(
      case when v_session.role in ('helper', 'bodegero') then
        jsonb_build_object(
          'id', order_row.id,
          'status', order_row.status,
          'items', order_row.items,
          'location_id', order_row.location_id,
          'created_at', order_row.created_at,
          'updated_at', order_row.updated_at,
          'created_by_id', order_row.created_by_id,
          'created_by_name', order_row.created_by_name,
          'assigned_helper_id', order_row.assigned_helper_id,
          'assigned_helper_name', order_row.assigned_helper_name,
          'assigned_at', order_row.assigned_at,
          'assigned_bodegero_id', order_row.assigned_bodegero_id,
          'assigned_bodegero_name', order_row.assigned_bodegero_name,
          'loading_verified_at', order_row.loading_verified_at,
          'assigned_by_admin_id', order_row.assigned_by_admin_id,
          'assigned_by_admin_name', order_row.assigned_by_admin_name,
          'prepared_by_id', order_row.prepared_by_id,
          'prepared_by_name', order_row.prepared_by_name,
          'prepared_at', order_row.prepared_at
        )
      else
        jsonb_build_object(
          'id', order_row.id,
          'status', order_row.status,
          'items', order_row.items,
          'location_id', order_row.location_id,
          'created_at', order_row.created_at,
          'updated_at', order_row.updated_at,
          'total_amount', order_row.total_amount,
          'discount_amount', order_row.discount_amount,
          'payment_mode', order_row.payment_mode,
          'cash_given', order_row.cash_given,
          'change_amount', order_row.change_amount,
          'payment_reference', order_row.payment_reference,
          'created_by_id', order_row.created_by_id,
          'created_by_name', order_row.created_by_name,
          'assigned_helper_id', order_row.assigned_helper_id,
          'assigned_helper_name', order_row.assigned_helper_name,
          'assigned_at', order_row.assigned_at,
          'assigned_bodegero_id', order_row.assigned_bodegero_id,
          'assigned_bodegero_name', order_row.assigned_bodegero_name,
          'loading_verified_at', order_row.loading_verified_at,
          'assigned_by_admin_id', order_row.assigned_by_admin_id,
          'assigned_by_admin_name', order_row.assigned_by_admin_name,
          'prepared_by_id', order_row.prepared_by_id,
          'prepared_by_name', order_row.prepared_by_name,
          'prepared_at', order_row.prepared_at,
          'completed_by_id', order_row.completed_by_id,
          'completed_by_name', order_row.completed_by_name,
          'completed_at', order_row.completed_at,
          'cancelled_by_id', order_row.cancelled_by_id,
          'cancelled_by_name', order_row.cancelled_by_name,
          'cancelled_at', order_row.cancelled_at,
          'returned_by_id', order_row.returned_by_id,
          'returned_by_name', order_row.returned_by_name,
          'returned_at', order_row.returned_at,
          'return_reason', order_row.return_reason
        )
      end
      order by order_row.created_at desc, order_row.id
    ),
    '[]'::jsonb
  ) into v_result
  from public.orders order_row
  where order_row.location_id = v_session.location_id
    and (
      order_row.status in ('pending', 'prepared', 'solo_picking')
      or order_row.created_at >= p_created_since
      or order_row.prepared_at >= p_event_since
      or order_row.completed_at >= p_event_since
      or order_row.cancelled_at >= p_event_since
      or order_row.returned_at >= p_event_since
    )
    and (
      (v_session.role = 'helper' and order_row.status = 'pending'
        and (order_row.assigned_helper_id is null
          or order_row.assigned_helper_id = v_session.profile_id::text)
        and exists (select 1 from jsonb_array_elements(order_row.items) item
          where item ->> 'requires_loading' is distinct from 'true'))
      or (v_session.role = 'bodegero'
        and order_row.status in ('pending', 'solo_picking')
        and order_row.loading_verified_at is null
        and (order_row.assigned_bodegero_id is null
          or order_row.assigned_bodegero_id = v_session.profile_id::text)
        and exists (select 1 from jsonb_array_elements(order_row.items) item
          where item ->> 'requires_loading' = 'true'))
      or v_session.role not in ('helper', 'bodegero')
    );

  return v_result;
end;
$$;


--
-- Name: password_recovery_begin_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_begin_v1(p_username text, p_channel text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile public.profiles%rowtype;
  v_channel text := lower(trim(coalesce(p_channel, '')));
  v_destination text;
  v_id uuid := extensions.gen_random_uuid();
  v_bytes bytea := extensions.gen_random_bytes(4);
  v_code text;
  v_hour_count bigint;
  v_oldest_attempt timestamptz;
  v_latest_attempt timestamptz;
begin
  if v_channel not in ('sms', 'email') then
    return jsonb_build_object('reason', 'invalid_channel');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('recovery:' || lower(trim(coalesce(p_username, ''))), 0));
  -- 1. Role check first: only an active Admin username can receive a code.
  select * into v_profile from public.profiles
  where lower(username) = lower(trim(coalesce(p_username, ''))) and role = 'admin' and is_active;
  if not found then
    return jsonb_build_object('reason', 'not_admin');
  end if;
  -- 2. The Admin needs a saved destination for the chosen channel.
  v_destination := case when v_channel = 'email' then v_profile.email else v_profile.phone end;
  if nullif(trim(coalesce(v_destination, '')), '') is null then
    return jsonb_build_object('reason', 'no_destination');
  end if;

  select count(*), min(created_at), max(created_at)
  into v_hour_count, v_oldest_attempt, v_latest_attempt
  from private.password_recovery_challenges
  where profile_id = v_profile.id and created_at > now() - interval '1 hour';
  if v_hour_count >= 5 then
    return jsonb_build_object(
      'reason', 'hourly_limit',
      'retry_after_seconds', greatest(1, ceil(extract(epoch from
        (v_oldest_attempt + interval '1 hour' - now())))::integer)
    );
  end if;
  if v_latest_attempt > now() - interval '60 seconds' then
    return jsonb_build_object(
      'reason', 'cooldown',
      'retry_after_seconds', greatest(1, ceil(extract(epoch from
        (v_latest_attempt + interval '60 seconds' - now())))::integer)
    );
  end if;

  v_code := lpad((mod(
    (get_byte(v_bytes, 0)::bigint << 24) +
    (get_byte(v_bytes, 1)::bigint << 16) +
    (get_byte(v_bytes, 2)::bigint << 8) +
    get_byte(v_bytes, 3)::bigint, 1000000
  ))::text, 6, '0');
  insert into private.password_recovery_challenges
    (id, profile_id, channel, code_hash, expires_at)
  values
    (v_id, v_profile.id, v_channel,
     extensions.digest(convert_to(v_id::text || ':' || v_code, 'UTF8'), 'sha256'),
     now() + interval '10 minutes');
  return jsonb_build_object('challenge_id', v_id, 'code', v_code, 'destination', v_destination);
end;
$$;


--
-- Name: password_recovery_cancel_v1(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_cancel_v1(p_challenge_id uuid) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
  update private.password_recovery_challenges
  set consumed_at = now() where id = p_challenge_id and consumed_at is null;
$$;


--
-- Name: password_recovery_complete_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_complete_v1(p_reset_token text, p_new_password text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_challenge private.password_recovery_challenges%rowtype;
  v_username text;
begin
  if length(coalesce(p_reset_token, '')) <> 64 or
     length(coalesce(p_new_password, '')) < 8 or
     p_new_password !~ '[A-Z]' or p_new_password !~ '[a-z]' or
     p_new_password !~ '[0-9]' or
     p_new_password !~ '[!@#$%^&*(),.?":{}|<>]' then return false; end if;
  select * into v_challenge from private.password_recovery_challenges
  where reset_token_hash = extensions.digest(
    convert_to(p_reset_token, 'UTF8'), 'sha256')
    and reset_expires_at > now() and consumed_at is null
  for update;
  if not found then return false; end if;
  if exists (
    select 1 from public.profiles
    where id = v_challenge.profile_id
      and password = encode(extensions.digest(
        convert_to(p_new_password, 'UTF8'), 'sha256'), 'hex')
  ) then
    raise exception 'New password matches current password.';
  end if;
  update public.profiles
  set password = encode(extensions.digest(
    convert_to(p_new_password, 'UTF8'), 'sha256'), 'hex')
  where id = v_challenge.profile_id and role = 'admin' and is_active
    and password <> encode(extensions.digest(
      convert_to(p_new_password, 'UTF8'), 'sha256'), 'hex')
  returning username into v_username;
  if not found then return false; end if;
  perform private.reset_auth_rate_limit_v1(
    'login', extensions.digest(
      convert_to('login:' || trim(v_username), 'UTF8'), 'sha256')
  );
  update private.password_recovery_challenges
  set consumed_at = now() where id = v_challenge.id;
  return true;
end;
$_$;


--
-- Name: password_recovery_questions_begin_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_questions_begin_v1(p_username text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile public.profiles%rowtype;
  v_ids text[];
  v_id uuid;
begin
  if length(btrim(coalesce(p_username, ''))) > 128 then return null; end if;
  perform pg_advisory_xact_lock(hashtextextended('questions:' || btrim(coalesce(p_username, '')), 0));
  select * into v_profile from public.profiles
  where username = btrim(coalesce(p_username, '')) and role = 'admin' and is_active;
  if not found then return null; end if;
  if (select count(*) from private.password_recovery_questions where profile_id = v_profile.id) <> 3 then
    return null;
  end if;
  if exists (
    select 1 from private.password_recovery_question_challenges
    where profile_id = v_profile.id and created_at > now() - interval '60 seconds'
  ) or (
    select count(*) from private.password_recovery_question_challenges
    where profile_id = v_profile.id and created_at > now() - interval '1 hour'
  ) >= 5 then return null; end if;
  select array_agg(question_id) into v_ids from (
    select question_id from private.password_recovery_questions
    where profile_id = v_profile.id order by random()
  ) chosen;
  v_id := extensions.gen_random_uuid();
  insert into private.password_recovery_question_challenges
    (id, profile_id, first_question_id, second_question_id, third_question_id, expires_at)
  values (v_id, v_profile.id, v_ids[1], v_ids[2], v_ids[3], now() + interval '10 minutes');
  return jsonb_build_object(
    'challenge_id', v_id,
    'question_ids', jsonb_build_array(v_ids[1], v_ids[2], v_ids[3])
  );
end;
$$;


--
-- Name: password_recovery_questions_complete_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_questions_complete_v1(p_reset_token text, p_new_password text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_challenge private.password_recovery_question_challenges%rowtype;
  v_username text;
begin
  if length(coalesce(p_reset_token, '')) <> 64 or
     length(coalesce(p_new_password, '')) < 8 or length(p_new_password) > 128 or
     p_new_password !~ '[A-Z]' or p_new_password !~ '[a-z]' or
     p_new_password !~ '[0-9]' or p_new_password !~ '[!@#$%^&*(),.?":{}|<>]' then
    return false;
  end if;
  select * into v_challenge from private.password_recovery_question_challenges
  where reset_token_hash = extensions.digest(convert_to(p_reset_token, 'UTF8'), 'sha256')
    and reset_expires_at > now() and consumed_at is null
  for update;
  if not found then return false; end if;
  if exists (
    select 1 from public.profiles
    where id = v_challenge.profile_id
      and password = encode(extensions.digest(
        convert_to(p_new_password, 'UTF8'), 'sha256'), 'hex')
  ) then
    raise exception 'New password matches current password.';
  end if;
  update public.profiles
  set password = encode(extensions.digest(convert_to(p_new_password, 'UTF8'), 'sha256'), 'hex')
  where id = v_challenge.profile_id and role = 'admin' and is_active
    and password <> encode(extensions.digest(
      convert_to(p_new_password, 'UTF8'), 'sha256'), 'hex')
  returning username into v_username;
  if not found then return false; end if;
  perform private.reset_auth_rate_limit_v1(
    'login', extensions.digest(convert_to('login:' || btrim(v_username), 'UTF8'), 'sha256')
  );
  update private.password_recovery_question_challenges
  set consumed_at = now() where id = v_challenge.id;
  return true;
end;
$_$;


--
-- Name: password_recovery_questions_set_v1(text, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_questions_set_v1(p_session_token text, p_current_password text, p_questions jsonb) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_entry jsonb;
  v_id text;
  v_answer text;
  v_seen text[] := array[]::text[];
  v_answers text[] := array[]::text[];
begin
  select * into v_profile from private.require_app_session_v1(p_session_token);
  if not found or v_profile.role <> 'admin' then return false; end if;
  if not exists (
    select 1 from public.profiles p
    where p.id = v_profile.profile_id and p.is_active
      and p.password = encode(extensions.digest(convert_to(coalesce(p_current_password, ''), 'UTF8'), 'sha256'), 'hex')
  ) then return false; end if;
  if jsonb_typeof(p_questions) is distinct from 'array' then return false; end if;
  if jsonb_array_length(p_questions) <> 3 then return false; end if;
  for v_entry in select value from jsonb_array_elements(p_questions) loop
    v_id := v_entry->>'id';
    v_answer := lower(regexp_replace(btrim(coalesce(v_entry->>'answer', '')), '[[:space:]]+', ' ', 'g'));
    if v_id is null or v_id not in (
      'first_pet', 'birth_city', 'first_school', 'childhood_nickname',
      'mother_maiden_name', 'first_teacher', 'childhood_best_friend',
      'first_job', 'favorite_childhood_food', 'street_grew_up',
      'first_concert', 'childhood_hero'
    ) or v_id = any(v_seen) or v_answer = any(v_answers) or
       length(v_answer) < 2 or octet_length(v_answer) > 72 then
      return false;
    end if;
    v_seen := array_append(v_seen, v_id);
    v_answers := array_append(v_answers, v_answer);
  end loop;
  delete from private.password_recovery_questions where profile_id = v_profile.profile_id;
  for v_entry in select value from jsonb_array_elements(p_questions) loop
    v_answer := lower(regexp_replace(btrim(v_entry->>'answer'), '[[:space:]]+', ' ', 'g'));
    insert into private.password_recovery_questions (profile_id, question_id, answer_hash)
    values (v_profile.profile_id, v_entry->>'id', extensions.crypt(v_answer, extensions.gen_salt('bf', 10)));
  end loop;
  update private.password_recovery_question_challenges
  set consumed_at = now()
  where profile_id = v_profile.profile_id and consumed_at is null;
  return true;
end;
$$;


--
-- Name: password_recovery_questions_status_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_questions_status_v1(p_session_token text) RETURNS text[]
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
  declare
    v_profile record;
    v_ids text[];
  begin
    select * into v_profile from private.require_app_session_v1(p_session_token);
    if not found or v_profile.role <> 'admin' then return array[]::text[]; end if;
    select coalesce(array_agg(question_id order by question_id), array[]::text[])
    into v_ids
    from private.password_recovery_questions
    where profile_id = v_profile.profile_id;
    return v_ids;
  end;
  $$;


--
-- Name: password_recovery_questions_verify_v1(uuid, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_questions_verify_v1(p_challenge_id uuid, p_first_answer text, p_second_answer text, p_third_answer text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_challenge private.password_recovery_question_challenges%rowtype;
  v_first_hash text;
  v_second_hash text;
  v_third_hash text;
  v_first text;
  v_second text;
  v_third text;
  v_token text;
begin
  select * into v_challenge from private.password_recovery_question_challenges
  where id = p_challenge_id for update;
  if not found or v_challenge.consumed_at is not null or
     v_challenge.reset_token_hash is not null or v_challenge.expires_at <= now() or
     v_challenge.attempts >= 3 or v_challenge.third_question_id is null then return null; end if;
  update private.password_recovery_question_challenges
  set attempts = attempts + 1 where id = p_challenge_id;
  v_first := lower(regexp_replace(btrim(coalesce(p_first_answer, '')), '[[:space:]]+', ' ', 'g'));
  v_second := lower(regexp_replace(btrim(coalesce(p_second_answer, '')), '[[:space:]]+', ' ', 'g'));
  v_third := lower(regexp_replace(btrim(coalesce(p_third_answer, '')), '[[:space:]]+', ' ', 'g'));
  if length(v_first) < 2 or octet_length(v_first) > 72 or
     length(v_second) < 2 or octet_length(v_second) > 72 or
     length(v_third) < 2 or octet_length(v_third) > 72 then return null; end if;
  select answer_hash into v_first_hash from private.password_recovery_questions
  where profile_id = v_challenge.profile_id and question_id = v_challenge.first_question_id;
  select answer_hash into v_second_hash from private.password_recovery_questions
  where profile_id = v_challenge.profile_id and question_id = v_challenge.second_question_id;
  select answer_hash into v_third_hash from private.password_recovery_questions
  where profile_id = v_challenge.profile_id and question_id = v_challenge.third_question_id;
  if v_first_hash is null or v_second_hash is null or v_third_hash is null or
     extensions.crypt(v_first, v_first_hash) <> v_first_hash or
     extensions.crypt(v_second, v_second_hash) <> v_second_hash or
     extensions.crypt(v_third, v_third_hash) <> v_third_hash then return null; end if;
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  update private.password_recovery_question_challenges
  set reset_token_hash = extensions.digest(convert_to(v_token, 'UTF8'), 'sha256'),
      reset_expires_at = now() + interval '5 minutes'
  where id = p_challenge_id;
  return v_token;
end;
$$;


--
-- Name: password_recovery_verify_v1(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.password_recovery_verify_v1(p_challenge_id uuid, p_code text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_challenge private.password_recovery_challenges%rowtype;
  v_token text;
begin
  select * into v_challenge from private.password_recovery_challenges
  where id = p_challenge_id for update;
  if not found or v_challenge.consumed_at is not null or
     v_challenge.verified_at is not null or v_challenge.expires_at <= now() or
     v_challenge.attempts >= 5 then return null; end if;
  update private.password_recovery_challenges
  set attempts = attempts + 1 where id = p_challenge_id;
  if length(coalesce(p_code, '')) <> 6 or
     extensions.digest(
       convert_to(p_challenge_id::text || ':' || p_code, 'UTF8'), 'sha256'
     ) <> v_challenge.code_hash then return null; end if;
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  update private.password_recovery_challenges
  set verified_at = now(),
      reset_token_hash = extensions.digest(convert_to(v_token, 'UTF8'), 'sha256'),
      reset_expires_at = now() + interval '5 minutes'
  where id = p_challenge_id;
  return v_token;
end;
$$;


--
-- Name: pending_stock_request_for_product_v1(text, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pending_stock_request_for_product_v1(p_session_token text, p_product_id uuid, p_request_type text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_existing public.approval_requests;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;

  select request.* into v_existing
  from public.approval_requests request
  where request.location_id = v_profile.location_id
    and request.product_id = p_product_id
    and request.request_type = lower(trim(coalesce(p_request_type, '')))
    and request.status = 'pending'
  order by request.requested_at
  limit 1;
  if not found then return null; end if;
  return private.pending_stock_request_json_v1(v_existing);
end;
$$;


--
-- Name: prepare_customer_order_v1(text, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.prepare_customer_order_v1(p_session_token text, p_order_id uuid, p_expected_status text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_order public.orders;
  v_expected_status text := lower(trim(coalesce(p_expected_status, '')));
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Preparation session is invalid or expired'; end if;
  if v_expected_status not in ('pending', 'solo_picking') then
    raise exception 'order_preparation_conflict';
  end if;

  update public.orders customer_order
  set status = 'prepared',
      prepared_by = v_profile.profile_id,
      prepared_by_id = v_profile.profile_id::text,
      prepared_by_name = v_profile.profile_name,
      prepared_at = now(),
      updated_at = now()
  where customer_order.id = p_order_id
    and customer_order.location_id = v_profile.location_id
    and customer_order.status = v_expected_status
    and (v_expected_status <> 'pending'
      or v_profile.role <> 'helper'
      or customer_order.assigned_helper_id = v_profile.profile_id::text)
  returning customer_order.* into v_order;

  if not found then
    select customer_order.* into v_order
    from public.orders customer_order
    where customer_order.id = p_order_id
      and customer_order.location_id = v_profile.location_id;
    if not found
        or v_order.status <> 'prepared'
        or v_order.prepared_by_id is distinct from v_profile.profile_id::text then
      raise exception 'order_preparation_conflict';
    end if;
  end if;
  return to_jsonb(v_order);
end;
$$;


--
-- Name: prepare_inventory_approval_evidence_v1(text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.prepare_inventory_approval_evidence_v1(p_session_token text, p_file_name text, p_mime_type text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_upload private.approval_evidence_uploads;
  v_file_name text := nullif(trim(coalesce(p_file_name, '')), '');
  v_mime_type text := lower(nullif(trim(coalesce(p_mime_type, '')), ''));
  v_extension text;
  v_upload_id uuid := extensions.gen_random_uuid();
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Approval session is invalid or expired';
  end if;
  if v_profile.role not in ('helper', 'bodegero', 'staff', 'cashier') then
    raise exception 'Only Cashier, Helper, or Bodegero accounts may upload proof';
  end if;
  if v_file_name is null or length(v_file_name) > 255 then
    raise exception 'A valid proof file name is required';
  end if;
  v_extension := case v_mime_type
    when 'image/jpeg' then 'jpg'
    when 'image/png' then 'png'
    when 'image/webp' then 'webp'
    when 'image/gif' then 'gif'
    else null
  end;
  if v_extension is null then
    raise exception 'Only JPG, PNG, WebP, or GIF proof images are allowed';
  end if;

  insert into private.approval_evidence_uploads (
    id, location_id, requested_by_id, storage_path, file_name, mime_type
  ) values (
    v_upload_id,
    v_profile.location_id,
    v_profile.profile_id,
    v_profile.location_id::text || '/' || v_profile.profile_id::text || '/' ||
      v_upload_id::text || '.' || v_extension,
    v_file_name,
    v_mime_type
  ) returning * into v_upload;

  return jsonb_build_object(
    'storage_path', v_upload.storage_path,
    'file_name', v_upload.file_name,
    'mime_type', v_upload.mime_type,
    'expires_at', v_upload.expires_at
  );
end;
$$;


--
-- Name: prepare_inventory_approval_evidence_v2(text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.prepare_inventory_approval_evidence_v2(p_session_token text, p_operation_id text, p_file_name text, p_mime_type text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_upload private.approval_evidence_uploads;
  v_request public.approval_requests;
  v_operation_id text := nullif(trim(coalesce(p_operation_id, '')), '');
  v_file_name text := nullif(trim(coalesce(p_file_name, '')), '');
  v_mime_type text := lower(nullif(trim(coalesce(p_mime_type, '')), ''));
  v_extension text;
  v_storage_path text;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;
  if v_profile.role not in ('helper', 'bodegero', 'staff', 'cashier') then
    raise exception 'Only Cashier, Helper, or Bodegero accounts may upload proof';
  end if;
  if v_operation_id is null or length(v_operation_id) < 16 then
    raise exception 'evidence_operation_invalid';
  end if;
  if v_file_name is null or length(v_file_name) > 255 then
    raise exception 'A valid proof file name is required';
  end if;
  v_extension := case v_mime_type
    when 'image/jpeg' then 'jpg'
    when 'image/png' then 'png'
    when 'image/webp' then 'webp'
    when 'image/gif' then 'gif'
    else null
  end;
  if v_extension is null then
    raise exception 'Only JPG, PNG, WebP, or GIF proof images are allowed';
  end if;

  -- Serialize with create_inventory_approval_request_v2. A retry must observe
  -- a committed request before it can recreate or overwrite its evidence.
  perform pg_advisory_xact_lock(hashtextextended(
    'inventory-approval:' || v_operation_id,
    0
  ));
  select request.* into v_request
  from public.approval_requests request
  where request.submission_operation_id = v_operation_id
    and request.location_id = v_profile.location_id
    and request.requested_by_id = v_profile.profile_id;
  if found and v_request.proof_storage_path is not null then
    return jsonb_build_object(
      'storage_path', v_request.proof_storage_path,
      'file_name', v_request.proof_file_name,
      'mime_type', v_request.proof_mime_type,
      'expires_at', null,
      'already_submitted', true
    );
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'approval-evidence:' || v_profile.location_id::text || ':' ||
      v_profile.profile_id::text || ':' || v_operation_id,
    0
  ));
  select upload.* into v_upload
  from private.approval_evidence_uploads upload
  where upload.location_id = v_profile.location_id
    and upload.requested_by_id = v_profile.profile_id
    and upload.operation_id = v_operation_id
  for update;
  if found then
    if v_upload.cleanup_claimed_at is not null then
      raise exception 'evidence_upload_expired';
    end if;
    if v_upload.mime_type <> v_mime_type then
      raise exception 'evidence_operation_conflict';
    end if;
    update private.approval_evidence_uploads upload
    set expires_at = now() + interval '15 minutes',
        file_name = v_file_name
    where upload.id = v_upload.id
    returning * into v_upload;
  else
    v_storage_path := v_profile.location_id::text || '/' ||
      v_profile.profile_id::text || '/' ||
      encode(extensions.digest(convert_to(v_operation_id, 'UTF8'), 'sha256'), 'hex') ||
      '.' || v_extension;
    insert into private.approval_evidence_uploads (
      location_id, requested_by_id, storage_path, file_name, mime_type,
      operation_id
    ) values (
      v_profile.location_id, v_profile.profile_id, v_storage_path,
      v_file_name, v_mime_type, v_operation_id
    ) returning * into v_upload;
  end if;

  return jsonb_build_object(
    'storage_path', v_upload.storage_path,
    'file_name', v_upload.file_name,
    'mime_type', v_upload.mime_type,
    'expires_at', v_upload.expires_at,
    'already_submitted', false
  );
end;
$$;


--
-- Name: product_details_update_v1(text, uuid, text, text, numeric, text, text, text, text, text, text, text, text, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.product_details_update_v1(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_session record;
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;
  if v_session.role <> 'admin' then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if p_product_id is null
     or nullif(trim(coalesce(p_product_name, '')), '') is null
     or nullif(trim(coalesce(p_sku, '')), '') is null
     or nullif(trim(coalesce(p_unit, '')), '') is null
     or p_product_price is null or p_product_price < 0
     or p_max_quantity is null or p_max_quantity < 0
     or length(p_product_name) > 300
     or length(p_sku) > 100
     or length(p_unit) > 50
     or length(coalesce(p_description, '')) > 4000
     or length(coalesce(p_image_url, '')) > 2048 then
    raise exception 'invalid_product_input' using errcode = '22023';
  end if;

  update public.products product_row
  set product_name = trim(p_product_name),
      sku = trim(p_sku),
      product_price = p_product_price,
      description = nullif(trim(coalesce(p_description, '')), ''),
      manufacturer = nullif(trim(coalesce(p_manufacturer, '')), ''),
      model = nullif(trim(coalesce(p_model, '')), ''),
      product_size = nullif(trim(coalesce(p_product_size, '')), ''),
      shelf_level = nullif(trim(coalesce(p_shelf_level, '')), ''),
      bin_number = nullif(trim(coalesce(p_bin_number, '')), ''),
      image_url = nullif(trim(coalesce(p_image_url, '')), ''),
      unit = trim(p_unit),
      max_quantity = p_max_quantity,
      updated_at = clock_timestamp()
  where product_row.id = p_product_id
    and product_row.location_id = v_session.location_id;

  if not found then
    raise exception 'product_not_found' using errcode = 'P0002';
  end if;
  return true;
end;
$$;


--
-- Name: product_details_update_v2(text, uuid, text, text, numeric, text, text, text, text, text, text, text, text, numeric, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.product_details_update_v2(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare v_saved boolean;
begin
  if p_requires_loading is null then raise exception 'handling_required'; end if;
  v_saved := public.product_details_update_v1(
    p_session_token, p_product_id, p_product_name, p_sku,
    p_product_price, p_description, p_manufacturer, p_model,
    p_product_size, p_shelf_level, p_bin_number, p_image_url,
    p_unit, p_max_quantity);
  if not v_saved then return false; end if;
  update public.products set requires_loading = p_requires_loading
  where id = p_product_id;
  return v_saved;
end;
$$;


--
-- Name: product_details_update_v3(text, uuid, text, text, numeric, text, text, text, text, text, text, text, text, numeric, boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.product_details_update_v3(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_saved boolean;
begin
  v_saved := public.product_details_update_v2(
    p_session_token, p_product_id, p_product_name, p_sku,
    p_product_price, p_description, p_manufacturer, p_model,
    p_product_size, p_shelf_level, p_bin_number, p_image_url,
    p_unit, p_max_quantity, p_requires_loading
  );
  if not v_saved then return false; end if;
  update public.products
  set color = nullif(btrim(p_color), '')
  where id = p_product_id;
  return true;
end;
$$;


--
-- Name: product_details_update_v4(text, uuid, text, text, numeric, text, text, text, text, text, text, text, text, numeric, boolean, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.product_details_update_v4(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text, p_category text, p_map_element_id text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_saved boolean;
begin
  if length(coalesce(p_category, '')) > 200
     or length(coalesce(p_map_element_id, '')) > 200 then
    raise exception 'invalid_product_input' using errcode = '22023';
  end if;

  -- v3 checks the app session, Admin role, product location and detail input.
  v_saved := public.product_details_update_v3(
    p_session_token, p_product_id, p_product_name, p_sku,
    p_product_price, p_description, p_manufacturer, p_model,
    p_product_size, p_shelf_level, p_bin_number, p_image_url,
    p_unit, p_max_quantity, p_requires_loading, p_color
  );
  if v_saved is not true then return false; end if;

  update public.products
  set category = nullif(btrim(p_category), ''),
      map_element_id = nullif(btrim(p_map_element_id), '')
  where id = p_product_id;
  if not found then
    raise exception 'product_not_found' using errcode = 'P0002';
  end if;
  return true;
end;
$$;


--
-- Name: product_map_assignment_v1(text, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.product_map_assignment_v1(p_session_token text, p_product_id uuid, p_map_element_id text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Product session is invalid or expired' using errcode = '28000';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'product_map_assignment_not_allowed' using errcode = '42501';
  end if;
  if length(coalesce(p_map_element_id, '')) > 200 then
    raise exception 'invalid_product_input' using errcode = '22023';
  end if;

  update public.products
  set map_element_id = nullif(btrim(p_map_element_id), '')
  where id = p_product_id
    and location_id = v_profile.location_id;
  if not found then
    raise exception 'product_not_found' using errcode = 'P0002';
  end if;
  return true;
end;
$$;


--
-- Name: product_stock_history_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.product_stock_history_v1(p_session_token text, p_product_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_history jsonb;
begin
  select * into v_actor
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Stock history session is invalid or expired'
      using errcode = '42501';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', movement.id,
    'created_at', movement.created_at,
    'product_id', movement.product_id,
    'transaction_type', movement.transaction_type,
    'quantity_change', movement.quantity_change,
    'new_quantity', movement.new_quantity,
    'user_name', movement.user_name,
    'note', movement.note,
    'profiles', case when actor.id is null then null else
      jsonb_build_object('name', actor.name, 'role', actor.role) end
  ) order by movement.created_at desc, movement.id desc), '[]'::jsonb)
  into v_history
  from public.transaction_history movement
  join public.products product on product.id = movement.product_id
    and product.location_id = v_actor.location_id
  left join public.profiles actor on actor.id = movement.user_id
  where movement.product_id = p_product_id
    and movement.location_id = v_actor.location_id;

  return v_history;
end;
$$;


--
-- Name: profile_admin_reset_password_v1(text, bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.profile_admin_reset_password_v1(p_session_token text, p_target_profile_id bigint, p_new_password text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_admin_role text;
  v_admin_location uuid;
  v_target_role text;
  v_target_username text;
  v_login_subject_key_hash bytea;
begin
  select session_profile.role, session_profile.location_id
    into v_admin_role, v_admin_location
  from private.require_app_session_v1(p_session_token) session_profile;

  if not found or v_admin_role <> 'admin' then
    return false;
  end if;

  select lower(profile.role), profile.username
    into v_target_role, v_target_username
  from public.profiles profile
  where profile.id = p_target_profile_id
    and profile.location_id = v_admin_location
  for update;

  if not found then
    return false;
  end if;

  update public.profiles
  set password = encode(
        extensions.digest(
          convert_to(coalesce(p_new_password, ''), 'UTF8'),
          'sha256'
        ),
        'hex'
      ),
      must_change_password = case
        when v_target_role in ('helper', 'bodegero', 'staff', 'cashier') then true
        else must_change_password
      end
  where id = p_target_profile_id;

  if not found then
    return false;
  end if;

  -- The password update and limiter reset share this transaction. Derive the
  -- key from the trusted target profile, never from client-supplied limiter
  -- metadata. Username matching remains case-sensitive and trim-normalized.
  v_login_subject_key_hash := extensions.digest(
    convert_to('login:' || trim(v_target_username), 'UTF8'),
    'sha256'
  );
  perform private.reset_auth_rate_limit_v1(
    'login',
    v_login_subject_key_hash
  );

  return true;
end;
$$;


--
-- Name: profile_change_password_v1(text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.profile_change_password_v1(p_session_token text, p_current_password text, p_new_password text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_profile_id bigint;
  v_role text;
  v_current_hash text;
  v_new_hash text;
  v_session_token text;
  v_expires_at timestamptz;
begin
  select session_profile.profile_id, session_profile.role
    into v_profile_id, v_role
  from private.require_app_session_v1(p_session_token) session_profile;
  if not found then
    return jsonb_build_object('status', 'not_authenticated');
  end if;

  v_current_hash := encode(extensions.digest(
    convert_to(coalesce(p_current_password, ''), 'UTF8'), 'sha256'), 'hex');
  v_new_hash := encode(extensions.digest(
    convert_to(coalesce(p_new_password, ''), 'UTF8'), 'sha256'), 'hex');

  if not exists (
    select 1 from public.profiles profile
    where profile.id = v_profile_id and profile.password = v_current_hash
  ) then return jsonb_build_object('status', 'incorrect_current'); end if;

  if v_new_hash = v_current_hash then
    return jsonb_build_object('status', 'same_password');
  end if;

  if length(coalesce(p_new_password, '')) < 8
    or p_new_password !~ '[A-Z]'
    or p_new_password !~ '[a-z]'
    or p_new_password !~ '[0-9]'
    or p_new_password !~ '[!@#$%^&*(),.?":{}|<>]'
  then return jsonb_build_object('status', 'invalid_new'); end if;

  update public.profiles
  set password = v_new_hash,
      must_change_password = case
        when v_role in ('helper', 'bodegero', 'staff', 'cashier') then false
        else must_change_password
      end
  where id = v_profile_id and password = v_current_hash;

  if not found then
    return jsonb_build_object('status', 'concurrent_change');
  end if;

  -- The password trigger revoked every older session. Issue one replacement
  -- only after the password update has completed.
  select issued.session_token, issued.expires_at
    into v_session_token, v_expires_at
  from private.issue_app_session_v1(v_profile_id) issued;

  return jsonb_build_object(
    'status', 'success',
    'session_token', v_session_token,
    'expires_at', v_expires_at
  );
end;
$_$;


--
-- Name: profile_login_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.profile_login_v1(p_username text, p_password text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_normalized_username text := trim(coalesce(p_username, ''));
  v_subject_key_hash bytea;
  v_rate_limited boolean;
  v_retry_after_seconds integer;
  v_session_token text;
  v_expires_at timestamptz;
begin
  -- Username matching remains intentionally case-sensitive. Trimming here
  -- matches the existing login semantics while preventing whitespace variants
  -- from receiving independent limiter buckets.
  v_subject_key_hash := extensions.digest(
    convert_to('login:' || v_normalized_username, 'UTF8'),
    'sha256'
  );

  v_retry_after_seconds := private.auth_rate_limit_retry_after_seconds_v1(
    'login',
    v_subject_key_hash
  );
  if v_retry_after_seconds > 0 then
    return jsonb_build_object(
      'status', 'rate_limited',
      'rate_limited', true,
      'retry_after_seconds', v_retry_after_seconds
    );
  end if;

  select
    profile.id,
    profile.location_id,
    profile.name,
    profile.role,
    profile.email,
    profile.address,
    profile.phone,
    profile.must_change_password
  into v_profile
  from public.profiles profile
  where profile.username = v_normalized_username
    and profile.password = encode(extensions.digest(
      convert_to(coalesce(p_password, ''), 'UTF8'), 'sha256'), 'hex')
    and profile.location_id is not null
    and profile.is_active
  limit 1;

  if not found then
    v_rate_limited := private.record_auth_rate_limit_failure_v1(
      'login',
      v_subject_key_hash,
      5,
      interval '10 minutes',
      interval '5 minutes'
    );
    if v_rate_limited then
      v_retry_after_seconds := private.auth_rate_limit_retry_after_seconds_v1(
        'login',
        v_subject_key_hash
      );
      return jsonb_build_object(
        'status', 'rate_limited',
        'rate_limited', true,
        'retry_after_seconds', greatest(v_retry_after_seconds, 1)
      );
    end if;
    return null;
  end if;

  perform private.reset_auth_rate_limit_v1('login', v_subject_key_hash);

  select issued.session_token, issued.expires_at
    into v_session_token, v_expires_at
  from private.issue_app_session_v1(v_profile.id) issued;

  return jsonb_build_object(
    'session_token', v_session_token,
    'expires_at', v_expires_at,
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'location_id', v_profile.location_id,
      'name', v_profile.name,
      'role', v_profile.role,
      'email', v_profile.email,
      'address', v_profile.address,
      'phone', v_profile.phone,
      'must_change_password', v_profile.must_change_password
    )
  );
end;
$$;


--
-- Name: profile_logout_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.profile_logout_v1(p_session_token text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'private', 'extensions', 'pg_temp'
    AS $$
begin
  update private.app_sessions
  set revoked_at = coalesce(revoked_at, now())
  where token_hash = extensions.digest(
      convert_to(coalesce(p_session_token, ''), 'UTF8'), 'sha256')
    and revoked_at is null;
end;
$$;


--
-- Name: profile_restore_session_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.profile_restore_session_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
begin
  select
    profile.id,
    profile.location_id,
    profile.name,
    profile.role,
    profile.email,
    profile.address,
    profile.phone,
    profile.must_change_password,
    session.expires_at
  into v_profile
  from private.app_sessions session
  join public.profiles profile on profile.id = session.profile_id
  where session.token_hash = extensions.digest(
      convert_to(coalesce(p_session_token, ''), 'UTF8'), 'sha256')
    and session.revoked_at is null
    and session.expires_at > now()
    and profile.location_id is not null
    and profile.is_active
  limit 1;

  if not found then return null; end if;

  return jsonb_build_object(
    'expires_at', v_profile.expires_at,
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'location_id', v_profile.location_id,
      'name', v_profile.name,
      'role', v_profile.role,
      'email', v_profile.email,
      'address', v_profile.address,
      'phone', v_profile.phone,
      'must_change_password', v_profile.must_change_password
    )
  );
end;
$$;


--
-- Name: profile_verify_password_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.profile_verify_password_v1(p_session_token text, p_password text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile_id bigint;
  v_subject_key_hash bytea;
  v_password_matches boolean;
  v_rate_limited boolean;
begin
  select session_profile.profile_id into v_profile_id
  from private.require_app_session_v1(p_session_token) session_profile;
  if not found then return false; end if;

  v_subject_key_hash := extensions.digest(
    convert_to('profile:' || v_profile_id::text, 'UTF8'),
    'sha256'
  );

  if private.auth_rate_limit_is_blocked_v1(
    'current_password', v_subject_key_hash
  ) then
    return null;
  end if;

  select exists (
    select 1 from public.profiles profile
    where profile.id = v_profile_id
      and profile.password = encode(extensions.digest(
        convert_to(coalesce(p_password, ''), 'UTF8'), 'sha256'), 'hex')
  ) into v_password_matches;

  if v_password_matches then
    perform private.reset_auth_rate_limit_v1(
      'current_password', v_subject_key_hash
    );
    return true;
  end if;

  v_rate_limited := private.record_auth_rate_limit_failure_v1(
    'current_password',
    v_subject_key_hash,
    8,
    interval '10 minutes',
    interval '15 minutes'
  );
  if v_rate_limited then return null; end if;
  return false;
end;
$$;


--
-- Name: publish_forecast_execution_result_v1(uuid, uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.publish_forecast_execution_result_v1(p_job_id uuid, p_lease_token uuid, p_output_bundle jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $$
DECLARE
    v_job private.forecast_jobs%ROWTYPE;
    v_result_id uuid;
    v_now timestamptz := clock_timestamp();
BEGIN
    SELECT * INTO v_job FROM private.forecast_jobs WHERE id = p_job_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Forecast job does not exist' USING ERRCODE = 'P0002'; END IF;

    -- A repeated publish after a lost HTTP response returns the committed result.
    IF v_job.status = 'succeeded' THEN
        SELECT id INTO v_result_id FROM private.forecast_execution_results WHERE job_id = p_job_id;
        IF v_result_id IS NOT NULL THEN
            RETURN jsonb_build_object('status', 'succeeded', 'result_id', v_result_id, 'duplicate', true);
        END IF;
        RAISE EXCEPTION 'Succeeded forecast job is missing its result' USING ERRCODE = '23514';
    END IF;

    IF v_job.status <> 'running' OR v_job.lease_token IS DISTINCT FROM p_lease_token
       OR v_job.lease_expires_at <= v_now THEN
        RAISE EXCEPTION 'Forecast worker lease is no longer valid' USING ERRCODE = '55000';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM private.forecast_input_revisions AS r
         WHERE r.location_id = v_job.location_id AND r.product_id = v_job.product_id
           AND r.sales_revision = v_job.sales_revision
           AND r.product_revision = v_job.product_revision
         FOR SHARE
    ) THEN
        UPDATE private.forecast_jobs
           SET status = 'superseded', completed_at = v_now,
               safe_error_code = 'forecast_inputs_superseded',
               lease_owner = NULL, lease_token = NULL, lease_expires_at = NULL,
               updated_at = v_now
         WHERE id = p_job_id;
        RETURN jsonb_build_object('status', 'superseded');
    END IF;

    IF jsonb_typeof(p_output_bundle) IS DISTINCT FROM 'object'
       OR p_output_bundle #>> '{execution,requested_model,key}' IS DISTINCT FROM v_job.requested_model_key
       OR p_output_bundle #>> '{execution,requested_model,version}' IS DISTINCT FROM v_job.requested_model_version
       OR p_output_bundle #>> '{execution,requested_model,config_digest}' IS DISTINCT FROM v_job.requested_model_config_digest
       OR p_output_bundle #>> '{execution,requested_model,implementation_digest}' IS DISTINCT FROM v_job.requested_implementation_digest THEN
        RAISE EXCEPTION 'Forecast output does not match claimed job identity' USING ERRCODE = '23514';
    END IF;

    INSERT INTO private.forecast_execution_results (
        job_id, location_id, product_id,
        requested_model_key, requested_model_version,
        requested_model_config_digest, requested_implementation_digest,
        horizon_days, history_window_days, as_of_business_date, as_of_at,
        sales_revision, product_revision, request_input_digest,
        forecast_start_date, forecast_end_date, inventory_unit,
        source_data_as_of, bundle_schema_version, output_bundle
    ) VALUES (
        v_job.id, v_job.location_id, v_job.product_id,
        v_job.requested_model_key, v_job.requested_model_version,
        v_job.requested_model_config_digest, v_job.requested_implementation_digest,
        v_job.horizon_days, v_job.history_window_days, v_job.as_of_business_date,
        v_job.as_of_at, v_job.sales_revision, v_job.product_revision,
        v_job.request_input_digest,
        (p_output_bundle #>> '{execution,forecast_start_date}')::date,
        (p_output_bundle #>> '{execution,forecast_end_date}')::date,
        p_output_bundle #>> '{execution,inventory_unit}',
        (p_output_bundle #>> '{execution,source_data_as_of}')::timestamptz,
        (p_output_bundle->>'schema_version')::smallint,
        p_output_bundle
    ) RETURNING id INTO v_result_id;

    -- Result validation sees a running job with its live lease. The deferred
    -- job/result constraint observes succeeded plus result together at commit.
    UPDATE private.forecast_jobs
       SET status = 'succeeded', completed_at = v_now,
           lease_owner = NULL, lease_token = NULL, lease_expires_at = NULL,
           safe_error_code = NULL, updated_at = v_now
     WHERE id = p_job_id;
    RETURN jsonb_build_object('status', 'succeeded', 'result_id', v_result_id, 'duplicate', false);
END;
$$;


--
-- Name: read_store_map_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.read_store_map_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_layout jsonb;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Map session is invalid or expired' using errcode = '28000';
  end if;

  select coalesce(location.layout_data, '[]'::jsonb) into v_layout
  from public.locations location
  where location.id = v_profile.location_id;
  if not found then raise exception 'map_location_not_found'; end if;

  return v_layout;
end;
$$;


--
-- Name: reconcile_forecast_recommendation_v1(text, uuid, bigint, boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reconcile_forecast_recommendation_v1(p_session_token text, p_request_id uuid, p_recommendation_id bigint, p_confirm_no_receipts boolean, p_confirmation_note text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_recommendation public.forecast_recommendation_snapshots%rowtype;
  v_existing public.forecast_recommendation_reconciliations%rowtype;
  v_reconciliation public.forecast_recommendation_reconciliations%rowtype;
  v_quantity numeric;
  v_count bigint;
  v_first timestamptz;
  v_last timestamptz;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Recommendation session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may reconcile recommendations';
  end if;
  if p_request_id is null
      or p_recommendation_id is null
      or p_confirm_no_receipts is null then
    raise exception 'recommendation_reconciliation_invalid';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(
      'forecast-recommendation-reconcile:' || v_profile.location_id::text ||
        ':' || p_request_id::text,
      0
    )
  );

  select reconciliation.* into v_existing
  from public.forecast_recommendation_reconciliations reconciliation
  where reconciliation.location_id_snapshot = v_profile.location_id
    and reconciliation.request_id = p_request_id;
  if found then
    if v_existing.recommendation_id is distinct from p_recommendation_id
        or v_existing.confirmed_no_receipts is distinct from
          p_confirm_no_receipts
        or v_existing.confirmation_note is distinct from
          nullif(btrim(coalesce(p_confirmation_note, '')), '') then
      raise exception 'recommendation_reconciliation_request_conflict';
    end if;
    return jsonb_build_object(
      'reconciliation_id', v_existing.id,
      'reused', true
    );
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(
      'forecast-recommendation:' || p_recommendation_id::text,
      0
    )
  );
  select snapshot.* into v_recommendation
  from public.forecast_recommendation_snapshots snapshot
  where snapshot.id = p_recommendation_id
    and snapshot.location_id_snapshot = v_profile.location_id;
  if not found then
    raise exception 'Recommendation not found or outside the active location';
  end if;
  if exists (
    select 1
    from public.forecast_recommendation_reconciliations reconciliation
    where reconciliation.recommendation_id = p_recommendation_id
  ) then
    raise exception 'recommendation_is_already_reconciled';
  end if;

  select
    coalesce(sum(allocation.allocated_inventory_quantity), 0),
    count(*),
    min(allocation.receipt_created_at_snapshot),
    max(allocation.receipt_created_at_snapshot)
  into v_quantity, v_count, v_first, v_last
  from public.forecast_recommendation_receipt_allocations allocation
  where allocation.recommendation_id = p_recommendation_id;

  if v_count = 0 and not p_confirm_no_receipts then
    raise exception 'no_receipts_require_explicit_zero_receipt_confirmation';
  end if;
  if v_count > 0 and p_confirm_no_receipts then
    raise exception 'confirmed_no_receipts_conflicts_with_allocations';
  end if;

  insert into public.forecast_recommendation_reconciliations (
    recommendation_id,
    request_id,
    location_id_snapshot,
    confirmed_by_profile_id_snapshot,
    confirmed_by_name_snapshot,
    confirmed_no_receipts,
    matched_received_quantity_at_confirmation,
    receipt_count_at_confirmation,
    first_receipt_date_at_confirmation,
    last_receipt_date_at_confirmation,
    confirmation_note
  ) values (
    p_recommendation_id,
    p_request_id,
    v_profile.location_id,
    v_profile.profile_id,
    v_profile.profile_name,
    p_confirm_no_receipts,
    v_quantity,
    v_count,
    v_first,
    v_last,
    nullif(btrim(coalesce(p_confirmation_note, '')), '')
  ) returning * into v_reconciliation;

  return jsonb_build_object(
    'reconciliation_id', v_reconciliation.id,
    'reused', false
  );
end;
$$;


--
-- Name: FUNCTION reconcile_forecast_recommendation_v1(p_session_token text, p_request_id uuid, p_recommendation_id bigint, p_confirm_no_receipts boolean, p_confirmation_note text); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.reconcile_forecast_recommendation_v1(p_session_token text, p_request_id uuid, p_recommendation_id bigint, p_confirm_no_receipts boolean, p_confirmation_note text) IS 'Inventory Plus Stage 2.9C recommendation tracking.';


--
-- Name: record_blocked_staff_login_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.record_blocked_staff_login_v1(p_session_token text, p_reason text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role not in ('staff', 'cashier', 'helper', 'bodegero') then
    raise exception 'Staff session required' using errcode = '42501';
  end if;

  insert into public.staff_session_logs (
    user_id, user_name, user_role, location_id,
    login_at, blocked_by_store_hours, block_reason
  ) values (
    v_actor.profile_id::text, v_actor.profile_name, v_actor.role,
    v_actor.location_id::text, now(), true,
    left(coalesce(p_reason, 'Outside store hours'), 500)
  );
end;
$$;


--
-- Name: recover_forecast_job_v1(uuid, uuid, uuid, bigint, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.recover_forecast_job_v1(p_location_id uuid, p_job_id uuid, p_approval_id uuid, p_operator_id bigint, p_reason text, p_expected_implementation_digest text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE j private.forecast_jobs%ROWTYPE; child private.forecast_jobs%ROWTYPE; v_id uuid;
BEGIN
 PERFORM private.forecast_maintenance_scope_v1(p_location_id);
 IF p_approval_id IS NULL OR p_operator_id IS NULL OR p_reason IS NULL
 OR p_reason NOT IN ('publication_serialization_corrected','dependency_corrected','input_adapter_corrected','execution_environment_corrected') THEN
  RAISE EXCEPTION 'Explicit recovery approval metadata is required' USING ERRCODE='22023';
 END IF;
 -- The service credential authorizes the call; the profile identifies the
 -- approving Admin. Do not accept arbitrary identifiers or another location.
 PERFORM 1 FROM public.profiles p
 WHERE p.id=p_operator_id AND p.is_active IS TRUE AND p.role='admin'
 AND p.location_id=p_location_id FOR SHARE;
 IF NOT FOUND THEN
  RAISE EXCEPTION 'Recovery operator must be an active Admin in the allowed location'
   USING ERRCODE='42501';
 END IF;
 SELECT * INTO j FROM private.forecast_jobs WHERE id=p_job_id AND location_id=p_location_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Forecast job unavailable in scope' USING ERRCODE='22023'; END IF;
 -- Match enqueue lock order: revision before job. No model execution in transaction.
 PERFORM 1 FROM private.forecast_input_revisions r WHERE r.location_id=j.location_id AND r.product_id=j.product_id
 AND r.sales_revision=j.sales_revision AND r.product_revision=j.product_revision FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Forecast revisions changed; prepare current inputs' USING ERRCODE='40001'; END IF;
 SELECT * INTO j FROM private.forecast_jobs WHERE id=p_job_id FOR UPDATE;
 SELECT * INTO child FROM private.forecast_jobs WHERE recovery_parent_id=j.id;
 IF FOUND THEN RETURN jsonb_build_object('job_id',child.id,'status',child.status,'duplicate',true); END IF;
 IF j.status<>'failed' OR j.recovery_generation>=3 OR j.lease_token IS NOT NULL
 OR j.as_of_business_date IS DISTINCT FROM (clock_timestamp() AT TIME ZONE 'Asia/Manila')::date
 OR j.requested_implementation_digest IS DISTINCT FROM p_expected_implementation_digest
 OR NOT EXISTS(SELECT 1 FROM public.products p WHERE p.id=j.product_id AND p.location_id=j.location_id AND p.is_active IS TRUE)
 THEN RAISE EXCEPTION 'Job is not eligible for same-identity recovery' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM private.forecast_execution_results r WHERE
 ROW(r.location_id,r.product_id,r.requested_model_key,r.requested_model_version,r.requested_model_config_digest,r.requested_implementation_digest,r.horizon_days,r.history_window_days,r.as_of_at,r.as_of_business_date,r.sales_revision,r.product_revision,r.request_input_digest)=ROW(j.location_id,j.product_id,j.requested_model_key,j.requested_model_version,j.requested_model_config_digest,j.requested_implementation_digest,j.horizon_days,j.history_window_days,j.as_of_at,j.as_of_business_date,j.sales_revision,j.product_revision,j.request_input_digest)) THEN
  RAISE EXCEPTION 'Forecast already has an immutable successful result' USING ERRCODE='23514';
 END IF;
 INSERT INTO private.forecast_jobs (location_id, product_id, requested_model_key, requested_model_version, requested_model_config_digest, requested_implementation_digest, horizon_days, history_window_days, as_of_at, as_of_business_date, sales_revision, product_revision, request_input_digest,idempotency_key,priority,max_attempts,
 recovery_generation,recovery_parent_id,recovery_approval_id,recovery_operator_id,recovery_reason)
 SELECT j.location_id,j.product_id,j.requested_model_key,j.requested_model_version,j.requested_model_config_digest,j.requested_implementation_digest,j.horizon_days,j.history_window_days,j.as_of_at,j.as_of_business_date,j.sales_revision,j.product_revision,j.request_input_digest,p_approval_id,j.priority,j.max_attempts,
 j.recovery_generation+1,j.id,p_approval_id,p_operator_id,p_reason RETURNING id INTO v_id;
 RETURN jsonb_build_object('job_id',v_id,'status','queued','duplicate',false);
END $$;


--
-- Name: reject_inventory_approval_request_v1(text, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reject_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_request public.approval_requests;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Approval session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may reject requests';
  end if;

  select request.* into v_request
  from public.approval_requests request
  where request.id = p_request_id
  for update;
  if not found then raise exception 'Approval request not found'; end if;
  if v_request.location_id <> v_profile.location_id then
    raise exception 'Approval request is outside the active location';
  end if;
  if v_request.status <> 'pending' then
    raise exception 'Approval request is already %', v_request.status;
  end if;

  update public.approval_requests
  set status = 'rejected',
      reviewed_by_id = v_profile.profile_id,
      reviewed_by_name = v_profile.profile_name,
      reviewed_at = now(),
      review_note = nullif(trim(coalesce(p_review_note, '')), '')
  where id = v_request.id
  returning * into v_request;

  perform private.upsert_inventory_approval_notification_v1(v_request);
  return private.approval_request_json_v1(v_request);
end;
$$;


--
-- Name: renew_forecast_job_lease_v1(uuid, uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.renew_forecast_job_lease_v1(p_job_id uuid, p_lease_token uuid, p_lease_seconds integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $$
DECLARE
    v_job private.forecast_jobs%ROWTYPE;
    v_now timestamptz := clock_timestamp();
BEGIN
    IF p_lease_seconds IS NULL OR p_lease_seconds NOT BETWEEN 30 AND 900 THEN
        RAISE EXCEPTION 'Invalid lease duration' USING ERRCODE = '22023';
    END IF;
    SELECT * INTO v_job FROM private.forecast_jobs WHERE id = p_job_id FOR UPDATE;
    IF NOT FOUND OR v_job.status <> 'running'
       OR v_job.lease_token IS DISTINCT FROM p_lease_token
       OR v_job.lease_expires_at <= v_now THEN
        RETURN 'lease_lost';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM private.forecast_input_revisions AS r
         WHERE r.location_id = v_job.location_id AND r.product_id = v_job.product_id
           AND r.sales_revision = v_job.sales_revision
           AND r.product_revision = v_job.product_revision
    ) THEN
        UPDATE private.forecast_jobs
           SET status = 'superseded', completed_at = v_now,
               safe_error_code = 'forecast_inputs_superseded',
               lease_owner = NULL, lease_token = NULL,
               lease_expires_at = NULL, updated_at = v_now
         WHERE id = p_job_id;
        RETURN 'stale';
    END IF;
    UPDATE private.forecast_jobs
       SET lease_expires_at = v_now + make_interval(secs => p_lease_seconds),
           updated_at = v_now
     WHERE id = p_job_id;
    RETURN 'active';
END;
$$;


--
-- Name: resolve_order_notifications_on_complete_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.resolve_order_notifications_on_complete_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  if new.status = 'completed'
     and old.status is distinct from 'completed' then
    update public.notifications
       set is_resolved = true,
           resolved_at = coalesce(new.completed_at, clock_timestamp())
     where location_id = new.location_id::text
       and type in ('newOrder', 'orderAssigned')
       and payload ->> 'orderId' = new.id::text
       and is_resolved = false;
  end if;
  return new;
end;
$$;


--
-- Name: rolling_checkout_sales_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.rolling_checkout_sales_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_now timestamptz := now();
  v_rows jsonb;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Sales session is invalid or expired' using errcode = '28000';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
      'product_id', th.product_id,
      'quantity_change', th.quantity_change,
      'created_at', th.created_at,
      'operation_scope', th.operation_scope,
      'operation_id', th.operation_id
    ) order by th.created_at, th.id), '[]'::jsonb)
  into v_rows
  from public.transaction_history th
  where th.location_id = v_profile.location_id
    and th.transaction_type = 'checkout'
    and th.created_at > v_now - interval '7 days'
    and th.created_at <= v_now;

  return v_rows;
end;
$$;


--
-- Name: save_forecast_recommendation_snapshot_v1(text, uuid, uuid, text, text, integer, boolean, timestamp with time zone, timestamp with time zone, integer, date, date, numeric, numeric, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.save_forecast_recommendation_snapshot_v1(p_session_token text, p_request_id uuid, p_product_id uuid, p_forecast_model text, p_forecast_version text, p_training_history_days integer, p_experimental_model boolean, p_forecast_generated_at timestamp with time zone, p_forecast_source_data_as_of timestamp with time zone, p_planning_horizon_days integer, p_forecast_period_start date, p_forecast_period_end date, p_predicted_demand numeric, p_available_inventory numeric, p_inventory_unit text, p_assumptions jsonb DEFAULT '[]'::jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product public.products%rowtype;
  v_existing public.forecast_recommendation_snapshots%rowtype;
  v_snapshot public.forecast_recommendation_snapshots%rowtype;
  v_payload jsonb;
  v_payload_hash text;
  v_recommended numeric;
  v_now timestamptz := clock_timestamp();
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'Recommendation session is invalid or expired';
  end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may save recommendation snapshots';
  end if;

  if p_request_id is null
      or p_product_id is null
      or lower(btrim(coalesce(p_forecast_model, ''))) <> 'lightgbm'
      or btrim(coalesce(p_forecast_version, '')) <> '1'
      or p_training_history_days is distinct from 365
      or p_experimental_model is distinct from false
      or p_planning_horizon_days is distinct from 28
      or p_forecast_period_start is null
      or p_forecast_period_end is null
      or p_forecast_period_end < p_forecast_period_start
      or p_forecast_period_end <>
        p_forecast_period_start + (p_planning_horizon_days - 1)
      or p_predicted_demand is null
      or p_predicted_demand < 0
      or p_predicted_demand::text in ('NaN', 'Infinity', '-Infinity')
      or p_available_inventory is null
      or p_available_inventory < 0
      or p_available_inventory::text in ('NaN', 'Infinity', '-Infinity')
      or length(btrim(coalesce(p_inventory_unit, ''))) = 0
      or p_forecast_generated_at is null
      or p_forecast_source_data_as_of is null
      or p_forecast_generated_at < v_now - interval '24 hours'
      or p_forecast_generated_at > v_now + interval '5 minutes'
      or p_forecast_source_data_as_of < v_now - interval '24 hours'
      or p_forecast_source_data_as_of > v_now + interval '5 minutes'
      or p_forecast_source_data_as_of <
        p_forecast_generated_at - interval '24 hours'
      or p_forecast_source_data_as_of >
        p_forecast_generated_at + interval '5 minutes'
      or p_forecast_period_start <>
        (p_forecast_generated_at at time zone 'Asia/Manila')::date
      or jsonb_typeof(coalesce(p_assumptions, '[]'::jsonb)) <> 'array' then
    raise exception 'forecast_recommendation_snapshot_invalid_or_unapproved';
  end if;

  v_payload := jsonb_build_object(
    'product_id', p_product_id,
    'forecast_model', 'lightgbm',
    'forecast_version', '1',
    'training_history_days', 365,
    'experimental_model', false,
    'forecast_generated_at', p_forecast_generated_at,
    'forecast_source_data_as_of', p_forecast_source_data_as_of,
    'planning_horizon_days', 28,
    'forecast_period_start', p_forecast_period_start,
    'forecast_period_end', p_forecast_period_end,
    'predicted_demand', trim_scale(p_predicted_demand),
    'available_inventory', trim_scale(p_available_inventory),
    'inventory_unit', lower(btrim(p_inventory_unit)),
    'assumptions', coalesce(p_assumptions, '[]'::jsonb)
  );
  v_payload_hash := encode(
    extensions.digest(convert_to(v_payload::text, 'UTF8'), 'sha256'),
    'hex'
  );

  -- Serialize the idempotency key before reading or inserting.
  perform pg_advisory_xact_lock(
    hashtextextended(
      'forecast-recommendation:' || v_profile.location_id::text || ':' ||
        p_request_id::text,
      0
    )
  );

  -- Important: the retry check happens before looking at current stock.
  -- Therefore a genuine retry remains idempotent after inventory changes.
  select snapshot.* into v_existing
  from public.forecast_recommendation_snapshots snapshot
  where snapshot.location_id_snapshot = v_profile.location_id
    and snapshot.request_id = p_request_id;
  if found then
    if v_existing.request_payload_sha256 is distinct from v_payload_hash then
      raise exception 'forecast_recommendation_request_conflict';
    end if;
    return jsonb_build_object(
      'recommendation_id', v_existing.id,
      'reused', true
    );
  end if;

  -- First-save freshness is checked against canonical Supabase state. The
  -- trusted FastAPI caller must submit the exact inventory snapshot used by
  -- its approved 365-day LightGBM calculation.
  select product.* into v_product
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id
    and product.is_active = true
  for share;
  if not found then
    raise exception 'Product not found, inactive, or outside the active location';
  end if;
  if v_product.product_quantity is null
      or v_product.product_quantity < 0
      or v_product.product_quantity::text in ('NaN', 'Infinity', '-Infinity') then
    raise exception 'Current saleable inventory is unavailable or invalid';
  end if;
  if v_product.product_quantity is distinct from p_available_inventory then
    raise exception 'forecast_recommendation_inventory_snapshot_is_stale';
  end if;
  if lower(btrim(coalesce(v_product.unit, ''))) <>
      lower(btrim(p_inventory_unit)) then
    raise exception 'forecast_recommendation_inventory_unit_mismatch';
  end if;

  v_recommended := greatest(
    0::numeric,
    ceil(p_predicted_demand - p_available_inventory)
  );

  insert into public.forecast_recommendation_snapshots (
    request_id,
    location_id_snapshot,
    product_id_snapshot,
    product_name_snapshot,
    product_sku_snapshot,
    inventory_unit_snapshot,
    saved_by_profile_id_snapshot,
    saved_by_name_snapshot,
    forecast_model,
    forecast_version,
    training_history_days,
    experimental_model,
    forecast_generated_at,
    forecast_source_data_as_of,
    planning_horizon_days,
    forecast_period_start,
    forecast_period_end,
    predicted_demand,
    available_inventory,
    recommended_restock_quantity,
    assumptions,
    request_payload_sha256
  ) values (
    p_request_id,
    v_profile.location_id,
    v_product.id,
    v_product.product_name,
    v_product.sku,
    v_product.unit,
    v_profile.profile_id,
    v_profile.profile_name,
    'lightgbm',
    '1',
    365,
    false,
    p_forecast_generated_at,
    p_forecast_source_data_as_of,
    28,
    p_forecast_period_start,
    p_forecast_period_end,
    p_predicted_demand,
    p_available_inventory,
    v_recommended,
    coalesce(p_assumptions, '[]'::jsonb),
    v_payload_hash
  ) returning * into v_snapshot;

  return jsonb_build_object(
    'recommendation_id', v_snapshot.id,
    'reused', false
  );
end;
$$;


--
-- Name: FUNCTION save_forecast_recommendation_snapshot_v1(p_session_token text, p_request_id uuid, p_product_id uuid, p_forecast_model text, p_forecast_version text, p_training_history_days integer, p_experimental_model boolean, p_forecast_generated_at timestamp with time zone, p_forecast_source_data_as_of timestamp with time zone, p_planning_horizon_days integer, p_forecast_period_start date, p_forecast_period_end date, p_predicted_demand numeric, p_available_inventory numeric, p_inventory_unit text, p_assumptions jsonb); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.save_forecast_recommendation_snapshot_v1(p_session_token text, p_request_id uuid, p_product_id uuid, p_forecast_model text, p_forecast_version text, p_training_history_days integer, p_experimental_model boolean, p_forecast_generated_at timestamp with time zone, p_forecast_source_data_as_of timestamp with time zone, p_planning_horizon_days integer, p_forecast_period_start date, p_forecast_period_end date, p_predicted_demand numeric, p_available_inventory numeric, p_inventory_unit text, p_assumptions jsonb) IS 'Inventory Plus Stage 2.9C recommendation tracking.';


--
-- Name: save_store_map_v1(text, jsonb, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.save_store_map_v1(p_session_token text, p_expected_layout jsonb, p_new_layout jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_layout jsonb;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Map session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then raise exception 'map_save_not_allowed'; end if;
  if p_expected_layout is not null and jsonb_typeof(p_expected_layout) <> 'array' then
    raise exception 'map_layout_invalid';
  end if;
  if p_new_layout is not null and jsonb_typeof(p_new_layout) <> 'array' then
    raise exception 'map_layout_invalid';
  end if;

  update public.locations location
  set layout_data = p_new_layout
  where location.id = v_profile.location_id
    and coalesce(location.layout_data, '[]'::jsonb)
      = coalesce(p_expected_layout, '[]'::jsonb)
  returning location.layout_data into v_layout;

  if found then
    return jsonb_build_object(
      'status', 'saved',
      'layout_data', coalesce(v_layout, '[]'::jsonb)
    );
  end if;

  select coalesce(location.layout_data, '[]'::jsonb) into v_layout
  from public.locations location
  where location.id = v_profile.location_id;
  if not found then raise exception 'map_location_not_found'; end if;
  return jsonb_build_object('status', 'conflict', 'layout_data', v_layout);
end;
$$;


--
-- Name: set_order_loading_instructions_v1(text, uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_order_loading_instructions_v1(p_session_token text, p_order_id uuid, p_truck_identifier text, p_bodegero_note text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_order public.orders%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role not in ('admin', 'staff', 'cashier') then
    raise exception 'cashier_required' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_truck_identifier, '')), '') is null
      or length(trim(p_truck_identifier)) > 32
      or length(trim(coalesce(p_bodegero_note, ''))) > 240 then
    raise exception 'loading_instructions_invalid';
  end if;
  select * into v_order from public.orders
  where id = p_order_id and location_id = v_actor.location_id
    and created_by_id = v_actor.profile_id::text
    and status in ('pending', 'solo_picking') for update;
  if not found then raise exception 'loading_order_not_editable'; end if;
  if not exists (
    select 1 from jsonb_array_elements(v_order.items) item
    where item ->> 'requires_loading' = 'true'
  ) then raise exception 'heavy_item_not_on_order'; end if;
  update public.orders set items = (
    select jsonb_agg(
      case when item.value ->> 'requires_loading' = 'true' then
        item.value || jsonb_build_object(
          'truck_identifier', trim(p_truck_identifier),
          'bodegero_note', nullif(trim(coalesce(p_bodegero_note, '')), '')
        ) else item.value end order by item.position
    ) from jsonb_array_elements(v_order.items) with ordinality item(value, position)
  ), updated_at = now()
  where id = p_order_id returning * into v_order;
  return to_jsonb(v_order);
end;
$$;


--
-- Name: signal_approval_request_change_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.signal_approval_request_change_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
declare
  v_location_id uuid;
begin
  if tg_op = 'UPDATE'
     and old.location_id is distinct from new.location_id then
    insert into public.approval_request_realtime_signals (
      location_id, revision, changed_at
    ) values (old.location_id, 1, clock_timestamp())
    on conflict (location_id) do update set
      revision = public.approval_request_realtime_signals.revision + 1,
      changed_at = excluded.changed_at;
  end if;

  v_location_id := case when tg_op = 'DELETE'
    then old.location_id else new.location_id end;

  insert into public.approval_request_realtime_signals (
    location_id, revision, changed_at
  ) values (v_location_id, 1, clock_timestamp())
  on conflict (location_id) do update set
    revision = public.approval_request_realtime_signals.revision + 1,
    changed_at = excluded.changed_at;

  return case when tg_op = 'DELETE' then old else new end;
end;
$$;


--
-- Name: signal_notification_change_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.signal_notification_change_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  insert into public.notification_realtime_signals (id, revision, changed_at)
  values (true, 1, clock_timestamp())
  on conflict (id) do update set
    revision = public.notification_realtime_signals.revision + 1,
    changed_at = excluded.changed_at;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;


--
-- Name: signal_order_history_change_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.signal_order_history_change_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
declare
  v_location_id uuid;
begin
  -- If an order is ever moved between locations, invalidate both families.
  if tg_op = 'UPDATE'
     and old.location_id is distinct from new.location_id then
    insert into public.order_history_realtime_signals (
      location_id,
      revision,
      changed_at
    ) values (
      old.location_id,
      1,
      clock_timestamp()
    )
    on conflict (location_id) do update set
      revision = public.order_history_realtime_signals.revision + 1,
      changed_at = excluded.changed_at;
  end if;

  if tg_op = 'DELETE' then
    v_location_id := old.location_id;
  else
    v_location_id := new.location_id;
  end if;

  insert into public.order_history_realtime_signals (
    location_id,
    revision,
    changed_at
  ) values (
    v_location_id,
    1,
    clock_timestamp()
  )
  on conflict (location_id) do update set
    revision = public.order_history_realtime_signals.revision + 1,
    changed_at = excluded.changed_at;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;


--
-- Name: signal_profile_session_change_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.signal_profile_session_change_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  insert into public.profile_session_realtime_signals (id, revision, changed_at)
  values (true, 1, clock_timestamp())
  on conflict (id) do update set
    revision = public.profile_session_realtime_signals.revision + 1,
    changed_at = excluded.changed_at;
  return new;
end;
$$;


--
-- Name: signal_staff_presence_change_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.signal_staff_presence_change_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  insert into public.staff_presence_realtime_signals (id, revision, changed_at)
  values (true, 1, clock_timestamp())
  on conflict (id) do update set
    revision = public.staff_presence_realtime_signals.revision + 1,
    changed_at = excluded.changed_at;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;


--
-- Name: staff_configuration_snapshot_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_configuration_snapshot_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_staff jsonb;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'admin' then
    raise exception 'Admin session required' using errcode = '42501';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', profile.id,
    'name', profile.name,
    'username', profile.username,
    'role', profile.role,
    'created_at', profile.created_at,
    'location_id', profile.location_id,
    'email', profile.email,
    'phone', profile.phone,
    'address', profile.address,
    'must_change_password', profile.must_change_password,
    'is_active', profile.is_active,
    'cashier_discount_limit_pct', profile.cashier_discount_limit_pct
  ) order by profile.id), '[]'::jsonb)
  into v_staff
  from public.profiles profile
  where profile.location_id = v_actor.location_id;

  return v_staff;
end;
$$;


--
-- Name: staff_create_v1(text, text, text, text, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_create_v1(p_session_token text, p_name text, p_username text, p_password text, p_role text, p_email text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_address text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_session record;
  v_profile public.profiles%rowtype;
  v_role text := lower(trim(coalesce(p_role, '')));
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;
  if v_session.role <> 'admin' then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_name, '')), '') is null
     or nullif(trim(coalesce(p_username, '')), '') is null
     or coalesce(p_password, '') = ''
     or length(p_name) > 200
     or length(p_username) > 100
     or length(p_password) > 1024
     or length(coalesce(p_email, '')) > 320
     or length(coalesce(p_phone, '')) > 50
     or length(coalesce(p_address, '')) > 1000
     or v_role not in ('admin', 'staff', 'helper', 'bodegero') then
    raise exception 'invalid_staff_input' using errcode = '22023';
  end if;

  insert into public.profiles (
    name, username, password, role, location_id, email, phone, address,
    must_change_password
  ) values (
    trim(p_name),
    trim(p_username),
    encode(extensions.digest(convert_to(p_password, 'UTF8'), 'sha256'), 'hex'),
    v_role,
    v_session.location_id,
    nullif(trim(coalesce(p_email, '')), ''),
    nullif(trim(coalesce(p_phone, '')), ''),
    nullif(trim(coalesce(p_address, '')), ''),
    v_role in ('staff', 'helper', 'bodegero')
  ) returning * into v_profile;

  return jsonb_build_object(
    'id', v_profile.id,
    'name', v_profile.name,
    'username', v_profile.username,
    'role', v_profile.role,
    'created_at', v_profile.created_at,
    'location_id', v_profile.location_id,
    'email', v_profile.email,
    'phone', v_profile.phone,
    'address', v_profile.address,
    'must_change_password', v_profile.must_change_password
  );
end;
$$;


--
-- Name: staff_performance_v1(text, text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_performance_v1(p_session_token text, p_role text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_session record;
  v_role text := lower(trim(coalesce(p_role, '')));
  v_result jsonb;
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);

  if not found or v_session.role <> 'admin' then
    raise exception 'Staff Performance is available to Admin accounts only';
  end if;
  if v_role not in ('helper', 'cashier') then
    raise exception 'Unsupported performance role';
  end if;
  if p_period_start is null or p_period_end is null
     or p_period_end <= p_period_start then
    raise exception 'A valid performance period is required';
  end if;

  if v_role = 'helper' then
    with constants as (
      select 30.0::numeric as delay_minutes,
             5::integer as minimum_sample,
             0.40::numeric as on_time_weight,
             0.30::numeric as throughput_weight,
             0.20::numeric as efficiency_weight,
             0.10::numeric as reliability_weight
    ), period_orders as (
      select
        history.order_id,
        nullif(trim(history.prepared_by_id), '') as employee_id,
        coalesce(nullif(trim(history.prepared_by_name), ''), 'Former staff member')
          as employee_name,
        private.order_complexity_v1(
          history.items, history.location_id, true, null, 0, false
        ) as complexity_points,
        case when history.assigned_at is not null
                   and history.prepared_at >= history.assigned_at
             then extract(epoch from (history.prepared_at - history.assigned_at)) / 60.0
        end::numeric as duration_minutes
      from public.order_history history
      where history.location_id = v_session.location_id
        and history.prepared_at >= p_period_start
        and history.prepared_at < p_period_end
    ), prepared_orders as (
      select * from period_orders where employee_id is not null
    ), period_totals as (
      select
        count(*)::integer as total_store_orders,
        count(*) filter (where employee_id is not null)::integer
          as total_role_handled_orders,
        coalesce(sum(complexity_points) filter (
          where employee_id is not null
        ), 0)::numeric as total_role_workload_points,
        count(*) filter (where employee_id is null)::integer
          as unattributed_order_count,
        count(duration_minutes) filter (where employee_id is not null)::integer
          as total_valid_timing_count,
        count(*) filter (
          where employee_id is not null and duration_minutes is null
        )::integer as total_excluded_timing_count
      from period_orders
    ), employee_candidates as (
      select profile.id::text as employee_id, profile.name as employee_name,
             2 as source_priority
      from public.profiles profile
      where profile.location_id = v_session.location_id
        and lower(profile.role) = 'helper'
      union all
      select employee_id, max(employee_name), 1
      from prepared_orders
      group by employee_id
    ), employees as (
      select employee_id,
             (array_agg(employee_name order by source_priority desc))[1]
               as employee_name
      from employee_candidates
      group by employee_id
    ), aggregates as (
      select
        employee.employee_id,
        employee.employee_name,
        count(prepared.order_id)::integer as completed_count,
        count(prepared.duration_minutes)::integer as valid_timing_count,
        (count(prepared.order_id) - count(prepared.duration_minutes))::integer
          as excluded_timing_count,
        coalesce(sum(prepared.complexity_points), 0)::numeric as workload_points,
        coalesce(sum(prepared.duration_minutes), 0)::numeric
          as total_service_minutes,
        coalesce(sum(prepared.complexity_points) filter (
          where prepared.duration_minutes is not null
        ), 0)::numeric as timed_workload_points,
        avg(prepared.duration_minutes)::numeric as average_minutes,
        (percentile_cont(0.5) within group
          (order by prepared.duration_minutes))::numeric as median_minutes,
        min(prepared.duration_minutes)::numeric as fastest_minutes,
        count(*) filter (
          where prepared.duration_minutes < constants.delay_minutes
        )::integer as on_time_count,
        count(*) filter (
          where prepared.duration_minutes >= constants.delay_minutes
        )::integer as delayed_count,
        case when count(prepared.duration_minutes) = 0 then 0 else
          100.0 * count(*) filter (
            where prepared.duration_minutes < constants.delay_minutes
          ) / count(prepared.duration_minutes)
        end::numeric as on_time_rate,
        case when count(prepared.duration_minutes) = 0 then 0 else
          100.0 * count(*) filter (
            where prepared.duration_minutes >= constants.delay_minutes
          ) / count(prepared.duration_minutes)
        end::numeric as delay_rate,
        case when coalesce(sum(prepared.duration_minutes), 0) <= 0 then null
             else
               (sum(prepared.complexity_points) filter (
                 where prepared.duration_minutes is not null
               )) / sum(prepared.duration_minutes) end as efficiency
      from employees employee
      cross join constants
      left join prepared_orders prepared
        on prepared.employee_id = employee.employee_id
      group by employee.employee_id, employee.employee_name
    ), eligible_base as (
      select aggregates.*,
        count(*) over ()::integer as peer_count,
        (percent_rank() over (order by workload_points) * 100)::numeric
          as throughput_peer,
        (percent_rank() over (order by coalesce(efficiency, 0)) * 100)::numeric
          as efficiency_peer
      from aggregates, constants
      where valid_timing_count >= constants.minimum_sample
    ), eligible_spread as (
      select count(distinct workload_points)::integer as workload_spread,
             count(distinct coalesce(efficiency, 0))::integer
               as efficiency_spread
      from eligible_base
    ), eligible as (
      select eligible_base.*, eligible_spread.workload_spread,
             eligible_spread.efficiency_spread
      from eligible_base cross join eligible_spread
    ), scored as (
      select aggregates.*,
        coalesce(eligible.peer_count, 0) as peer_count,
         case when aggregates.valid_timing_count < constants.minimum_sample then null
              when eligible.peer_count = 1 or eligible.workload_spread = 1
                then 50::numeric
              else eligible.throughput_peer end as adjusted_throughput,
         case when aggregates.valid_timing_count < constants.minimum_sample then null
              when eligible.peer_count = 1 or eligible.efficiency_spread = 1
                then 50::numeric
              else eligible.efficiency_peer end as adjusted_efficiency
      from aggregates
      cross join constants
      left join eligible using (employee_id)
    ), final_scores as (
      select scored.*,
        case when scored.valid_timing_count < constants.minimum_sample then null
        else
          constants.on_time_weight * scored.on_time_rate
          + constants.throughput_weight * scored.adjusted_throughput
          + constants.efficiency_weight * scored.adjusted_efficiency
          + constants.reliability_weight * (100 - scored.delay_rate)
        end as score
      from scored cross join constants
    ), enriched as (
      select final_scores.*,
        exists (
          select 1 from public.staff_presence presence
          where presence.user_id = final_scores.employee_id
            and presence.location_id = v_session.location_id::text
            and lower(presence.user_role) = 'helper'
            and presence.is_online = true
            and presence.last_seen_at >= now() - interval '2 minutes'
        ) as is_active,
        (select count(*)::integer
         from public.orders active_order
         where active_order.location_id = v_session.location_id
           and lower(active_order.status) = 'pending'
            and active_order.assigned_helper_id = final_scores.employee_id
        ) as current_workload
      from final_scores
    )
    select jsonb_build_object(
      'role', 'helper',
      'total_store_orders', totals.total_store_orders,
      'total_role_handled_orders', totals.total_role_handled_orders,
      'total_role_workload_points', totals.total_role_workload_points,
      'unattributed_order_count', totals.unattributed_order_count,
      'total_valid_timing_count', totals.total_valid_timing_count,
      'total_excluded_timing_count', totals.total_excluded_timing_count,
      'active_hours_available', false,
      'total_role_active_hours', null,
      'location_complexity_coverage',
        'Current product map locations when the product reference still resolves',
      'records', coalesce(jsonb_agg(jsonb_build_object(
        'employee_id', employee_id,
        'employee_name', employee_name,
        'is_active', is_active,
        'completed_count', completed_count,
        'order_share', case when totals.total_store_orders = 0 then 0
          else 100.0 * completed_count / totals.total_store_orders end,
        'valid_timing_count', valid_timing_count,
        'excluded_timing_count', excluded_timing_count,
        'workload_points', workload_points,
        'workload_share', case when totals.total_role_workload_points = 0 then 0
          else 100.0 * workload_points / totals.total_role_workload_points end,
        'on_time_count', on_time_count,
        'total_service_minutes', total_service_minutes,
        'timed_workload_points', timed_workload_points,
        'average_minutes', average_minutes,
        'median_minutes', median_minutes,
        'fastest_minutes', fastest_minutes,
        'on_time_rate', on_time_rate,
        'delayed_count', delayed_count,
        'delay_rate', delay_rate,
        'reliability', 100 - delay_rate,
        'efficiency', efficiency,
        'adjusted_throughput', adjusted_throughput,
        'adjusted_efficiency', adjusted_efficiency,
        'active_hours', null,
        'active_time_share', null,
        'contribution_index', null,
        'current_workload', current_workload,
        'sales_handled', 0,
        'discounted_transactions', 0,
        'discount_usage_rate', 0,
        'discount_approval_requests', 0,
        'discount_approvals_approved', 0,
        'discount_approvals_rejected', 0,
        'discount_approvals_pending', 0,
        'score', score,
        'peer_count', peer_count
      ) order by score desc nulls last, employee_name)
        filter (where employee_id is not null), '[]'::jsonb)
    ) into v_result
    from period_totals totals
    left join enriched on true
    group by totals.total_store_orders, totals.total_role_handled_orders,
      totals.total_role_workload_points, totals.unattributed_order_count,
      totals.total_valid_timing_count, totals.total_excluded_timing_count;
  else
    with constants as (
      select 15.0::numeric as delay_minutes,
             5::integer as minimum_sample,
             0.40::numeric as on_time_weight,
             0.30::numeric as throughput_weight,
             0.20::numeric as efficiency_weight,
             0.10::numeric as reliability_weight
    ), period_orders as (
      select
        history.order_id,
        nullif(trim(history.completed_by_id), '') as employee_id,
        coalesce(nullif(trim(history.completed_by_name), ''), 'Former staff member')
          as employee_name,
        history.total_amount,
        history.discount_amount,
        private.order_complexity_v1(
          history.items,
          history.location_id,
          false,
          history.payment_mode,
          history.discount_amount,
          exists (
            select 1
            from public.approval_requests approval
            where approval.request_type = 'discount'
              and approval.status = 'approved'
               and approval.used_order_id::text = history.order_id
          )
        ) as complexity_points,
        case when history.prepared_at is not null
                   and history.completed_at >= history.prepared_at
             then extract(epoch from (history.completed_at - history.prepared_at)) / 60.0
        end::numeric as duration_minutes
      from public.order_history history
      where history.location_id = v_session.location_id
        and history.completed_at >= p_period_start
        and history.completed_at < p_period_end
    ), completed_orders as (
      select * from period_orders where employee_id is not null
    ), period_totals as (
      select
        count(*)::integer as total_store_orders,
        count(*) filter (where employee_id is not null)::integer
          as total_role_handled_orders,
        coalesce(sum(complexity_points) filter (
          where employee_id is not null
        ), 0)::numeric as total_role_workload_points,
        count(*) filter (where employee_id is null)::integer
          as unattributed_order_count,
        count(duration_minutes) filter (where employee_id is not null)::integer
          as total_valid_timing_count,
        count(*) filter (
          where employee_id is not null and duration_minutes is null
        )::integer as total_excluded_timing_count
      from period_orders
    ), approval_counts as (
      select approval.requested_by_id::text as employee_id,
        count(*)::integer as request_count,
        count(*) filter (where approval.status = 'approved')::integer as approved_count,
        count(*) filter (where approval.status = 'rejected')::integer as rejected_count,
        count(*) filter (where approval.status = 'pending')::integer as pending_count
      from public.approval_requests approval
      where approval.location_id = v_session.location_id
        and approval.request_type = 'discount'
        and approval.requested_at >= p_period_start
        and approval.requested_at < p_period_end
      group by approval.requested_by_id
    ), employee_candidates as (
      select profile.id::text as employee_id, profile.name as employee_name,
             2 as source_priority
      from public.profiles profile
      where profile.location_id = v_session.location_id
        and lower(profile.role) = 'staff'
      union all
      select employee_id, max(employee_name), 1
      from completed_orders
      group by employee_id
    ), employees as (
      select employee_id,
             (array_agg(employee_name order by source_priority desc))[1]
               as employee_name
      from employee_candidates
      group by employee_id
    ), aggregates as (
      select
        employee.employee_id,
        employee.employee_name,
        count(completed.order_id)::integer as completed_count,
        count(completed.duration_minutes)::integer as valid_timing_count,
        (count(completed.order_id) - count(completed.duration_minutes))::integer
          as excluded_timing_count,
        coalesce(sum(completed.complexity_points), 0)::numeric as workload_points,
        coalesce(sum(completed.duration_minutes), 0)::numeric
          as total_service_minutes,
        coalesce(sum(completed.complexity_points) filter (
          where completed.duration_minutes is not null
        ), 0)::numeric as timed_workload_points,
        avg(completed.duration_minutes)::numeric as average_minutes,
        (percentile_cont(0.5) within group
          (order by completed.duration_minutes))::numeric as median_minutes,
        min(completed.duration_minutes)::numeric as fastest_minutes,
        count(*) filter (
          where completed.duration_minutes < constants.delay_minutes
        )::integer as on_time_count,
        count(*) filter (
          where completed.duration_minutes >= constants.delay_minutes
        )::integer as delayed_count,
        case when count(completed.duration_minutes) = 0 then 0 else
          100.0 * count(*) filter (
            where completed.duration_minutes < constants.delay_minutes
          ) / count(completed.duration_minutes)
        end::numeric as on_time_rate,
        case when count(completed.duration_minutes) = 0 then 0 else
          100.0 * count(*) filter (
            where completed.duration_minutes >= constants.delay_minutes
          ) / count(completed.duration_minutes)
        end::numeric as delay_rate,
        case when coalesce(sum(completed.duration_minutes), 0) <= 0 then null
             else
               (sum(completed.complexity_points) filter (
                 where completed.duration_minutes is not null
               )) / sum(completed.duration_minutes) end as efficiency,
        coalesce(sum(completed.total_amount), 0)::numeric as sales_handled,
        count(*) filter (
          where coalesce(completed.discount_amount, 0) > 0
        )::integer as discounted_transactions
      from employees employee
      cross join constants
      left join completed_orders completed
        on completed.employee_id = employee.employee_id
      group by employee.employee_id, employee.employee_name
    ), eligible_base as (
      select aggregates.*,
        count(*) over ()::integer as peer_count,
        (percent_rank() over (order by workload_points) * 100)::numeric
          as throughput_peer,
        (percent_rank() over (order by coalesce(efficiency, 0)) * 100)::numeric
          as efficiency_peer
      from aggregates, constants
      where valid_timing_count >= constants.minimum_sample
    ), eligible_spread as (
      select count(distinct workload_points)::integer as workload_spread,
             count(distinct coalesce(efficiency, 0))::integer
               as efficiency_spread
      from eligible_base
    ), eligible as (
      select eligible_base.*, eligible_spread.workload_spread,
             eligible_spread.efficiency_spread
      from eligible_base cross join eligible_spread
    ), scored as (
      select aggregates.*,
        coalesce(eligible.peer_count, 0) as peer_count,
         case when aggregates.valid_timing_count < constants.minimum_sample then null
              when eligible.peer_count = 1 or eligible.workload_spread = 1
                then 50::numeric
              else eligible.throughput_peer end as adjusted_throughput,
         case when aggregates.valid_timing_count < constants.minimum_sample then null
              when eligible.peer_count = 1 or eligible.efficiency_spread = 1
                then 50::numeric
              else eligible.efficiency_peer end as adjusted_efficiency
      from aggregates
      cross join constants
      left join eligible using (employee_id)
    ), final_scores as (
      select scored.*,
        case when scored.valid_timing_count < constants.minimum_sample then null
        else
          constants.on_time_weight * scored.on_time_rate
          + constants.throughput_weight * scored.adjusted_throughput
          + constants.efficiency_weight * scored.adjusted_efficiency
          + constants.reliability_weight * (100 - scored.delay_rate)
        end as score
      from scored cross join constants
    ), enriched as (
      select final_scores.*,
        exists (
          select 1 from public.staff_presence presence
          where presence.user_id = final_scores.employee_id
            and presence.location_id = v_session.location_id::text
            and lower(presence.user_role) in ('staff', 'cashier')
            and presence.is_online = true
            and presence.last_seen_at >= now() - interval '2 minutes'
        ) as is_active,
        coalesce(approval_counts.request_count, 0) as approval_requests,
        coalesce(approval_counts.approved_count, 0) as approvals_approved,
        coalesce(approval_counts.rejected_count, 0) as approvals_rejected,
        coalesce(approval_counts.pending_count, 0) as approvals_pending
      from final_scores
      left join approval_counts using (employee_id)
    )
    select jsonb_build_object(
      'role', 'cashier',
      'total_store_orders', totals.total_store_orders,
      'total_role_handled_orders', totals.total_role_handled_orders,
      'total_role_workload_points', totals.total_role_workload_points,
      'unattributed_order_count', totals.unattributed_order_count,
      'total_valid_timing_count', totals.total_valid_timing_count,
      'total_excluded_timing_count', totals.total_excluded_timing_count,
      'active_hours_available', false,
      'total_role_active_hours', null,
      'location_complexity_coverage', 'Not used for Cashier scoring',
      'records', coalesce(jsonb_agg(jsonb_build_object(
        'employee_id', employee_id,
        'employee_name', employee_name,
        'is_active', is_active,
        'completed_count', completed_count,
        'order_share', case when totals.total_store_orders = 0 then 0
          else 100.0 * completed_count / totals.total_store_orders end,
        'valid_timing_count', valid_timing_count,
        'excluded_timing_count', excluded_timing_count,
        'workload_points', workload_points,
        'workload_share', case when totals.total_role_workload_points = 0 then 0
          else 100.0 * workload_points / totals.total_role_workload_points end,
        'on_time_count', on_time_count,
        'total_service_minutes', total_service_minutes,
        'timed_workload_points', timed_workload_points,
        'average_minutes', average_minutes,
        'median_minutes', median_minutes,
        'fastest_minutes', fastest_minutes,
        'on_time_rate', on_time_rate,
        'delayed_count', delayed_count,
        'delay_rate', delay_rate,
        'reliability', 100 - delay_rate,
        'efficiency', efficiency,
        'adjusted_throughput', adjusted_throughput,
        'adjusted_efficiency', adjusted_efficiency,
        'active_hours', null,
        'active_time_share', null,
        'contribution_index', null,
        'current_workload', 0,
        'sales_handled', sales_handled,
        'discounted_transactions', discounted_transactions,
        'discount_usage_rate', case when completed_count = 0 then 0
          else 100.0 * discounted_transactions / completed_count end,
        'discount_approval_requests', approval_requests,
        'discount_approvals_approved', approvals_approved,
        'discount_approvals_rejected', approvals_rejected,
        'discount_approvals_pending', approvals_pending,
        'score', score,
        'peer_count', peer_count
      ) order by score desc nulls last, employee_name)
        filter (where employee_id is not null), '[]'::jsonb)
    ) into v_result
    from period_totals totals
    left join enriched on true
    group by totals.total_store_orders, totals.total_role_handled_orders,
      totals.total_role_workload_points, totals.unattributed_order_count,
      totals.total_valid_timing_count, totals.total_excluded_timing_count;
  end if;

  return coalesce(v_result, jsonb_build_object(
    'role', v_role,
    'total_store_orders', 0,
    'total_role_handled_orders', 0,
    'total_role_workload_points', 0,
    'unattributed_order_count', 0,
    'total_valid_timing_count', 0,
    'total_excluded_timing_count', 0,
    'active_hours_available', false,
    'total_role_active_hours', null,
    'records', '[]'::jsonb
  ));
end;
$$;


--
-- Name: staff_presence_list_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_presence_list_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_session record;
  v_rows jsonb;
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;

  select coalesce(jsonb_agg(to_jsonb(p) order by p.last_seen_at desc), '[]'::jsonb)
  into v_rows
  from public.staff_presence p
  where p.location_id = v_session.location_id::text
    and p.logged_out_at is null
    and p.last_seen_at >= now() - interval '2 minutes';
  return v_rows;
end;
$$;


--
-- Name: staff_presence_write_v1(text, text, boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_presence_write_v1(p_session_token text, p_event text, p_is_online boolean, p_current_module text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_session record;
  v_now timestamptz := now();
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;
  if p_event not in ('login', 'heartbeat', 'logout')
     or p_is_online is null
     or length(coalesce(p_current_module, '')) > 200
     or (p_event = 'logout' and p_is_online) then
    raise exception 'invalid_presence_input' using errcode = '22023';
  end if;

  insert into public.staff_presence (
    user_id, user_name, user_role, location_id, is_online,
    current_module, logged_in_at, last_seen_at, logged_out_at
  ) values (
    v_session.profile_id::text, v_session.profile_name, v_session.role,
    v_session.location_id::text, p_is_online,
    case when p_event = 'logout' then null else p_current_module end,
    v_now, v_now,
    case when p_event = 'logout' then v_now else null end
  ) on conflict (user_id) do update set
    user_name = excluded.user_name,
    user_role = excluded.user_role,
    location_id = excluded.location_id,
    is_online = excluded.is_online,
    current_module = excluded.current_module,
    logged_in_at = case when p_event = 'login'
      then v_now else public.staff_presence.logged_in_at end,
    last_seen_at = v_now,
    logged_out_at = case when p_event = 'logout' then v_now else null end;
end;
$$;


--
-- Name: staff_profile_v1(text, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_profile_v1(p_session_token text, p_target_profile_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_profile jsonb;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'admin' then
    raise exception 'Admin session required' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'id', profile.id,
    'name', profile.name,
    'username', profile.username,
    'role', profile.role,
    'created_at', profile.created_at,
    'location_id', profile.location_id,
    'email', profile.email,
    'phone', profile.phone,
    'address', profile.address,
    'must_change_password', profile.must_change_password,
    'is_active', profile.is_active,
    'cashier_discount_limit_pct', profile.cashier_discount_limit_pct
  ) into v_profile
  from public.profiles profile
  where profile.id = p_target_profile_id
    and profile.location_id = v_actor.location_id;

  return v_profile;
end;
$$;


--
-- Name: staff_update_role_v1(text, bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staff_update_role_v1(p_session_token text, p_target_profile_id bigint, p_role text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_session record;
  v_profile public.profiles%rowtype;
  v_role text := lower(trim(coalesce(p_role, '')));
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;
  if v_session.role <> 'admin' then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if v_role not in ('admin', 'staff', 'helper', 'bodegero') then
    raise exception 'invalid_staff_role' using errcode = '22023';
  end if;

  update public.profiles profile_row
  set role = v_role
  where profile_row.id = p_target_profile_id
    and profile_row.location_id = v_session.location_id
  returning * into v_profile;

  if not found then
    raise exception 'staff_not_found' using errcode = 'P0002';
  end if;

  return jsonb_build_object(
    'id', v_profile.id,
    'name', v_profile.name,
    'username', v_profile.username,
    'role', v_profile.role,
    'created_at', v_profile.created_at,
    'location_id', v_profile.location_id,
    'email', v_profile.email,
    'phone', v_profile.phone,
    'address', v_profile.address,
    'must_change_password', v_profile.must_change_password
  );
end;
$$;


--
-- Name: start_order_loading_clock_v1(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.start_order_loading_clock_v1(p_session_token text, p_order_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare v_actor record; v_clock public.bodegero_loading_clocks%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'bodegero' then
    raise exception 'bodegero_required' using errcode = '42501';
  end if;
  select c.* into v_clock from public.bodegero_loading_clocks c
  join public.orders o on o.id = c.order_id
  where c.order_id = p_order_id and c.location_id = v_actor.location_id
    and c.bodegero_id = v_actor.profile_id
    and o.loading_verified_at is null
    and o.status in ('pending', 'solo_picking') for update of c;
  if not found then raise exception 'loading_assignment_conflict'; end if;
  update public.bodegero_loading_clocks
  set started_at = coalesce(started_at, now())
  where order_id = p_order_id returning * into v_clock;
  return jsonb_build_object('started_at', v_clock.started_at,
    'paused', v_clock.paused_at is not null);
end;
$$;


--
-- Name: stock_movements_page_v1(text, integer, integer, text, text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.stock_movements_page_v1(p_session_token text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 10, p_filter text DEFAULT 'all'::text, p_search text DEFAULT ''::text, p_period_start timestamp with time zone DEFAULT NULL::timestamp with time zone, p_period_end timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_page integer := greatest(coalesce(p_page, 1), 1);
  v_size integer := least(greatest(coalesce(p_page_size, 10), 1), 100);
  v_filter text := lower(trim(coalesce(p_filter, 'all')));
  v_search text := lower(trim(coalesce(p_search, '')));
  v_total bigint;
  v_records jsonb;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'admin' then
    raise exception 'Admin session required' using errcode = '42501';
  end if;
  if v_page > 100000 or v_filter not in
      ('all', 'all movement types', 'sale', 'restock', 'write-off') then
    raise exception 'Invalid stock movement page or filter';
  end if;

  with matched as (
    select t.id, t.created_at, t.product_id, t.transaction_type,
      t.quantity_change, t.new_quantity, t.user_name, t.note,
      p.product_name, p.sku
    from public.transaction_history t
    left join public.products p on p.id = t.product_id
    where t.location_id = v_actor.location_id
      and (p_period_start is null or t.created_at >= p_period_start)
      and (p_period_end is null or t.created_at < p_period_end)
      and (v_filter in ('all', 'all movement types')
        or (v_filter = 'sale' and t.transaction_type in ('checkout', 'stock_out'))
        or (v_filter = 'restock' and t.transaction_type in ('stock_in', 'add'))
        or (v_filter = 'write-off' and t.transaction_type = 'write_off'))
      and (v_search = ''
        or strpos(lower(coalesce(p.product_name, '')), v_search) > 0
        or strpos(lower(coalesce(p.sku, '')), v_search) > 0
        or strpos(lower(coalesce(t.note, '')), v_search) > 0
        or strpos(lower(coalesce(t.transaction_type, '')), v_search) > 0
        or strpos(case
          when t.transaction_type in ('checkout', 'stock_out') then 'sale'
          when t.transaction_type in ('stock_in', 'add') then 'restock'
          when t.transaction_type = 'write_off' then 'write-off'
          when t.transaction_type = 'manual_adjustment' then 'adjustment'
          when t.transaction_type = 'order_cancelled' then 'return'
          else coalesce(t.transaction_type, '')
        end, v_search) > 0)
  ), total as (
    select count(*) as count from matched
  ), page_rows as (
    select * from matched
    order by created_at desc, id desc
    offset (v_page::bigint - 1) * v_size limit v_size
  ), enriched as (
    select page_rows.*, approval.requested_by_name,
      approval.reviewed_by_name, approval.reason, approval.request_note
    from page_rows
    left join lateral (
      select a.requested_by_name, a.reviewed_by_name,
        a.reason, a.note as request_note
      from public.approval_requests a
      where a.transaction_id = page_rows.id
        and a.location_id = v_actor.location_id
        and a.request_type = 'write_off'
        and a.status = 'approved'
      order by a.reviewed_at desc, a.id desc
      limit 1
    ) approval on page_rows.transaction_type = 'write_off'
  )
  select total.count, coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', row.id, 'created_at', row.created_at,
      'product_id', row.product_id, 'transaction_type', row.transaction_type,
      'quantity_change', row.quantity_change,
      'new_quantity', row.new_quantity, 'user_name', row.user_name,
      'note', row.note,
      'products', jsonb_build_object(
        'product_name', row.product_name, 'sku', row.sku),
      'requested_by_name', row.requested_by_name,
      'approved_by_name', row.reviewed_by_name,
      'write_off_reason', row.reason,
      'write_off_note', row.request_note
    ) order by row.created_at desc, row.id desc)
    from enriched row
  ), '[]'::jsonb)
  into v_total, v_records from total;

  return jsonb_build_object('records', v_records, 'total_count', v_total);
end;
$$;


--
-- Name: store_settings_snapshot_v1(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.store_settings_snapshot_v1(p_session_token text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'pg_temp'
    AS $$
declare
  v_session record;
  v_settings public.store_settings%rowtype;
  v_result jsonb;
begin
  select * into v_session
  from private.require_app_session_v1(p_session_token);
  if not found then
    raise exception 'invalid_or_expired_session' using errcode = '28000';
  end if;

  select * into v_settings
  from public.store_settings
  where location_id = v_session.location_id;
  if not found then return null; end if;

  v_result := jsonb_build_object(
    'gcash_qr_url', v_settings.gcash_qr_url,
    'gcash_account_name', v_settings.gcash_account_name,
    'gcash_number', v_settings.gcash_number,
    'gcash_alt_qr_url', v_settings.gcash_alt_qr_url,
    'gcash_alt_account_name', v_settings.gcash_alt_account_name,
    'gcash_alt_number', v_settings.gcash_alt_number,
    'cashier_auto_approved_discount_limit_pct',
      v_settings.cashier_auto_approved_discount_limit_pct
  );
  if v_session.role = 'admin' then
    v_result := v_result || jsonb_build_object(
      'auto_assign_orders', v_settings.auto_assign_orders,
      'max_active_orders_per_helper', v_settings.max_active_orders_per_helper,
      'max_approved_discount_pct', v_settings.max_approved_discount_pct
    );
  end if;
  return v_result;
end;
$$;


--
-- Name: supersede_forecast_job_v1(uuid, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.supersede_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'private', 'pg_temp'
    AS $$
BEGIN
    IF p_safe_error_code IS NULL OR p_safe_error_code NOT IN (
        'queued_input_digest_mismatch', 'queued_history_bounds_mismatch',
        'forecast_inputs_superseded'
    ) THEN
        RAISE EXCEPTION 'Invalid supersede reason' USING ERRCODE = '22023';
    END IF;
    UPDATE private.forecast_jobs
       SET status = 'superseded', completed_at = clock_timestamp(),
           safe_error_code = p_safe_error_code,
           lease_owner = NULL, lease_token = NULL, lease_expires_at = NULL,
           updated_at = clock_timestamp()
     WHERE id = p_job_id AND status = 'running'
       AND lease_token = p_lease_token
       AND lease_expires_at > clock_timestamp();
    RETURN FOUND;
END;
$$;


--
-- Name: sync_gcash_destination_history_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_gcash_destination_history_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  update public.order_history set
    gcash_destination_slot = new.gcash_destination_slot,
    gcash_destination_name = new.gcash_destination_name,
    gcash_destination_number = new.gcash_destination_number
  where order_id = new.id::text;
  return new;
end;
$$;


--
-- Name: sync_order_history_v1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_order_history_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
declare
  v_returned_by_name text;
begin
  if new.returned_by_id is not null then
    select profile.name
      into v_returned_by_name
      from public.profiles profile
     where profile.id::text = new.returned_by_id::text;
  end if;

  insert into public.order_history (
    order_id, location_id, status, items, created_at,
    assigned_at, prepared_at, completed_at, cancelled_at, returned_at,
    created_by_id, created_by_name,
    assigned_helper_id, assigned_helper_name,
    prepared_by_id, prepared_by_name,
    completed_by_id, completed_by_name,
    cancelled_by_id, cancelled_by_name,
    returned_by_id, returned_by_name,
    total_amount, discount_amount, payment_mode, payment_reference,
    cash_given, change_amount, snapshot_updated_at
  ) values (
    new.id::text, new.location_id, new.status,
    coalesce(new.items::jsonb, '[]'::jsonb), new.created_at,
    new.assigned_at, new.prepared_at, new.completed_at,
    new.cancelled_at, new.returned_at,
    new.created_by_id::text, new.created_by_name,
    new.assigned_helper_id::text, new.assigned_helper_name,
    new.prepared_by_id::text, new.prepared_by_name,
    new.completed_by_id::text, new.completed_by_name,
    new.cancelled_by_id::text, new.cancelled_by_name,
    new.returned_by_id::text, v_returned_by_name,
    coalesce(new.total_amount, 0), coalesce(new.discount_amount, 0),
    new.payment_mode, new.payment_reference, new.cash_given,
    new.change_amount, now()
  )
  on conflict (order_id) do update set
    location_id = excluded.location_id,
    status = excluded.status,
    items = excluded.items,
    created_at = excluded.created_at,
    assigned_at = excluded.assigned_at,
    prepared_at = excluded.prepared_at,
    completed_at = excluded.completed_at,
    cancelled_at = excluded.cancelled_at,
    returned_at = excluded.returned_at,
    created_by_id = excluded.created_by_id,
    created_by_name = excluded.created_by_name,
    assigned_helper_id = excluded.assigned_helper_id,
    assigned_helper_name = excluded.assigned_helper_name,
    prepared_by_id = excluded.prepared_by_id,
    prepared_by_name = excluded.prepared_by_name,
    completed_by_id = excluded.completed_by_id,
    completed_by_name = excluded.completed_by_name,
    cancelled_by_id = excluded.cancelled_by_id,
    cancelled_by_name = excluded.cancelled_by_name,
    returned_by_id = excluded.returned_by_id,
    returned_by_name = coalesce(
      excluded.returned_by_name, public.order_history.returned_by_name),
    total_amount = excluded.total_amount,
    discount_amount = excluded.discount_amount,
    payment_mode = excluded.payment_mode,
    payment_reference = excluded.payment_reference,
    cash_given = excluded.cash_given,
    change_amount = excluded.change_amount,
    snapshot_updated_at = excluded.snapshot_updated_at;

  return new;
end;
$$;


--
-- Name: transition_stock_notification_v1(text, text, text, text, text, text, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.transition_stock_notification_v1(p_session_token text, p_item_id text, p_status text, p_title text, p_body text, p_type text, p_priority text, p_payload jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_state public.stock_notification_states;
  v_item_id text := nullif(trim(coalesce(p_item_id, '')), '');
  v_status text := lower(trim(coalesce(p_status, '')));
  v_lifecycle_key text;
  v_changed boolean;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Notification session is invalid or expired'; end if;
  if v_item_id is null or v_status not in ('ok', 'low', 'critical', 'dead') then
    raise exception 'stock_notification_transition_invalid';
  end if;
  v_lifecycle_key := 'stock-alert:admin:' || v_item_id;

  perform pg_advisory_xact_lock(hashtextextended(
    'stock-notification:' || v_profile.location_id::text || ':' || v_item_id,
    0
  ));
  select state.* into v_state
  from public.stock_notification_states state
  where state.location_id = v_profile.location_id::text
    and state.item_id = v_item_id
  for update;

  if not found then
    insert into public.stock_notification_states (
      location_id, item_id, last_status, updated_at
    ) values (
      v_profile.location_id::text, v_item_id, v_status, now()
    );
    return jsonb_build_object(
      'initialized', true,
      'changed', false,
      'status', v_status
    );
  end if;

  v_changed := v_state.last_status is distinct from v_status;
  if v_status = 'ok' then
    update public.notifications notification
    set is_resolved = true,
        resolved_at = now()
    where notification.location_id = v_profile.location_id::text
      and notification.lifecycle_key = v_lifecycle_key
      and notification.is_resolved = false;
  else
    if p_title is null or p_body is null or p_type is null
        or p_priority is null or p_payload is null then
      raise exception 'stock_notification_payload_invalid';
    end if;
    if v_changed then
      perform private.upsert_notification_lifecycle_v1(
        v_profile.location_id::text,
        v_lifecycle_key,
        array['admin']::text[],
        p_title,
        p_body,
        p_type,
        p_priority,
        p_payload,
        now()
      );
    else
      update public.notifications notification
      set target_roles = array['admin']::text[],
          title = p_title,
          body = p_body,
          type = p_type,
          priority = p_priority,
          payload = p_payload
      where notification.location_id = v_profile.location_id::text
        and notification.lifecycle_key = v_lifecycle_key
        and notification.is_resolved = false;
    end if;
  end if;

  update public.stock_notification_states state
  set last_status = v_status,
      updated_at = now()
  where state.id = v_state.id;
  return jsonb_build_object(
    'initialized', false,
    'changed', v_changed,
    'status', v_status
  );
end;
$$;


--
-- Name: update_cashier_discount_limit_v1(text, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_cashier_discount_limit_v1(p_session_token text, p_limit_pct numeric) RETURNS numeric
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_limit numeric;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Settings session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may update the discount limit';
  end if;
  if p_limit_pct is null or p_limit_pct < 0 or p_limit_pct > 100 then
    raise exception 'Discount limit must be between 0 and 100';
  end if;

  insert into public.store_settings (
    location_id, cashier_auto_approved_discount_limit_pct
  ) values (v_profile.location_id, p_limit_pct)
  on conflict (location_id) do update set
    cashier_auto_approved_discount_limit_pct = excluded.cashier_auto_approved_discount_limit_pct
  returning cashier_auto_approved_discount_limit_pct into v_limit;
  return v_limit;
end;
$$;


--
-- Name: update_secondary_gcash_qr_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_secondary_gcash_qr_v1(p_session_token text, p_gcash_qr_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_qr_url text;
begin
  select * into v_profile from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Settings session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may update payment settings';
  end if;
  v_qr_url := trim(coalesce(p_gcash_qr_url, ''));
  insert into public.store_settings (location_id, gcash_alt_qr_url)
  values (v_profile.location_id, v_qr_url)
  on conflict (location_id) do update set gcash_alt_qr_url = excluded.gcash_alt_qr_url;
  return v_qr_url;
end;
$$;


--
-- Name: update_settings_dashboard_v1(text, boolean, integer, numeric, numeric, boolean, text, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_settings_dashboard_v1(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_enabled boolean, p_gcash_account_name text, p_gcash_number text, p_cashier_limits jsonb) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_cashier record;
  v_limit numeric;
  v_updated integer;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Settings session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may update store settings';
  end if;
  if p_auto_assign_orders is null or p_gcash_enabled is null
     or p_max_helper_orders is null or p_max_helper_orders not between 1 and 30
     or p_max_approved_discount is null or p_max_approved_discount not between 0 and 100
     or p_default_cashier_limit is null
     or p_default_cashier_limit not between 0 and p_max_approved_discount then
    raise exception 'Store settings contain invalid limits';
  end if;
  if p_cashier_limits is null or jsonb_typeof(p_cashier_limits) <> 'object' then
    raise exception 'Cashier limits must be an object';
  end if;

  insert into public.store_settings (
    location_id,
    auto_assign_orders,
    max_active_orders_per_helper,
    max_approved_discount_pct,
    cashier_auto_approved_discount_limit_pct,
    gcash_enabled,
    gcash_account_name,
    gcash_number
  ) values (
    v_profile.location_id,
    p_auto_assign_orders,
    p_max_helper_orders,
    p_max_approved_discount,
    p_default_cashier_limit,
    p_gcash_enabled,
    trim(coalesce(p_gcash_account_name, '')),
    trim(coalesce(p_gcash_number, ''))
  )
  on conflict (location_id) do update set
    auto_assign_orders = excluded.auto_assign_orders,
    max_active_orders_per_helper = excluded.max_active_orders_per_helper,
    max_approved_discount_pct = excluded.max_approved_discount_pct,
    cashier_auto_approved_discount_limit_pct = excluded.cashier_auto_approved_discount_limit_pct,
    gcash_enabled = excluded.gcash_enabled,
    gcash_account_name = excluded.gcash_account_name,
    gcash_number = excluded.gcash_number;

  for v_cashier in select key, value from jsonb_each_text(p_cashier_limits) loop
    begin
      v_limit := v_cashier.value::numeric;
    exception when invalid_text_representation then
      raise exception 'Cashier limits must be valid percentages';
    end;
    if v_limit is null or v_limit < 0 or v_limit > p_max_approved_discount then
      raise exception 'Cashier limits must be within the approved maximum';
    end if;
    update public.profiles
    set cashier_discount_limit_pct = v_limit
    where id::text = v_cashier.key
      and location_id = v_profile.location_id
      and role in ('staff', 'cashier');
    get diagnostics v_updated = row_count;
    if v_updated <> 1 then
      raise exception 'Cashier account is no longer available';
    end if;
  end loop;
  return true;
end;
$$;


--
-- Name: update_settings_dashboard_v2(text, boolean, integer, numeric, numeric, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_settings_dashboard_v2(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_account_name text, p_gcash_number text, p_gcash_alt_account_name text, p_gcash_alt_number text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $_$
declare
  v_profile record;
begin
  select * into v_profile from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Settings session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may update store settings';
  end if;
  if p_auto_assign_orders is null
     or p_max_helper_orders is null or p_max_helper_orders not between 1 and 30
     or p_max_approved_discount is null or p_max_approved_discount not between 0 and 100
     or p_default_cashier_limit is null
     or p_default_cashier_limit not between 0 and p_max_approved_discount
     or (trim(coalesce(p_gcash_alt_account_name, '')) = '') <>
        (trim(coalesce(p_gcash_alt_number, '')) = '')
     or (trim(coalesce(p_gcash_alt_number, '')) <> '' and
         trim(p_gcash_alt_number) !~ '^09[0-9]{9}$')
     or (trim(coalesce(p_gcash_alt_number, '')) <> '' and
         trim(p_gcash_alt_number) = trim(coalesce(p_gcash_number, ''))) then
    raise exception 'Store settings contain invalid limits or GCash details';
  end if;

  insert into public.store_settings (
    location_id, auto_assign_orders, max_active_orders_per_helper,
    max_approved_discount_pct, cashier_auto_approved_discount_limit_pct,
    gcash_enabled, gcash_account_name, gcash_number,
    gcash_alt_account_name, gcash_alt_number
  ) values (
    v_profile.location_id, p_auto_assign_orders, p_max_helper_orders,
    p_max_approved_discount, p_default_cashier_limit,
    true, trim(coalesce(p_gcash_account_name, '')),
    trim(coalesce(p_gcash_number, '')),
    trim(coalesce(p_gcash_alt_account_name, '')),
    trim(coalesce(p_gcash_alt_number, ''))
  ) on conflict (location_id) do update set
    auto_assign_orders = excluded.auto_assign_orders,
    max_active_orders_per_helper = excluded.max_active_orders_per_helper,
    max_approved_discount_pct = excluded.max_approved_discount_pct,
    cashier_auto_approved_discount_limit_pct = excluded.cashier_auto_approved_discount_limit_pct,
    gcash_enabled = true,
    gcash_account_name = excluded.gcash_account_name,
    gcash_number = excluded.gcash_number,
    gcash_alt_account_name = excluded.gcash_alt_account_name,
    gcash_alt_number = excluded.gcash_alt_number;
  return true;
end;
$_$;


--
-- Name: update_staff_account_v1(text, bigint, text, text, text, text, boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_staff_account_v1(p_session_token text, p_target_profile_id bigint, p_name text, p_email text, p_phone text, p_role text, p_is_active boolean, p_address text DEFAULT NULL::text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_admin_id bigint;
  v_admin_role text;
  v_location_id uuid;
  v_target public.profiles%rowtype;
  v_role text := lower(trim(coalesce(p_role, '')));
begin
  select session_profile.profile_id, session_profile.role,
         session_profile.location_id
    into v_admin_id, v_admin_role, v_location_id
  from private.require_app_session_v1(p_session_token) session_profile;
  if not found or v_admin_role <> 'admin' then
    return false;
  end if;

  if trim(coalesce(p_name, '')) = '' or
     v_role not in ('admin', 'staff', 'helper', 'bodegero') or
     p_is_active is null then
    return false;
  end if;

  -- Serialize account status changes within the store so two admins cannot
  -- simultaneously remove the last active administrator.
  perform pg_advisory_xact_lock(hashtextextended(v_location_id::text, 0));
  select * into v_target
  from public.profiles
  where id = p_target_profile_id and location_id = v_location_id
  for update;
  if not found then return false; end if;

  if v_target.id = v_admin_id and
     (v_role <> 'admin' or not p_is_active) then
    return false;
  end if;
  if v_target.role = 'admin' and v_target.is_active and
     (v_role <> 'admin' or not p_is_active) and
     (select count(*) from public.profiles
      where location_id = v_location_id and role = 'admin' and is_active) <= 1 then
    return false;
  end if;

  update public.profiles
  set name = trim(p_name),
      email = nullif(trim(coalesce(p_email, '')), ''),
      phone = nullif(trim(coalesce(p_phone, '')), ''),
      address = case when p_address is null then address else nullif(trim(p_address), '') end,
      role = v_role,
      is_active = p_is_active
  where id = p_target_profile_id;

  if v_target.role is distinct from v_role or
     (v_target.is_active and not p_is_active) then
    update private.app_sessions
    set revoked_at = now()
    where profile_id = p_target_profile_id and revoked_at is null;
  end if;
  if not p_is_active then
    update public.staff_presence
    set is_online = false,
        current_module = null,
        logged_out_at = now()
    where user_id = p_target_profile_id::text;
  end if;
  return true;
end;
$$;


--
-- Name: update_store_access_settings_v1(text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_store_access_settings_v1(p_session_token text, p_settings jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_weekly jsonb;
  v_day jsonb;
  v_day_number integer;
  v_weekly_count integer;
  v_open_days integer := 0;
  v_duration_minutes integer;
  v_before integer;
  v_after integer;
  v_saved public.store_access_settings%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'admin' then
    raise exception 'Admin session required' using errcode = '42501';
  end if;
  if p_settings is null or jsonb_typeof(p_settings) <> 'object'
      or p_settings ->> 'location_id' is distinct from v_actor.location_id::text then
    raise exception 'Invalid store access location' using errcode = '22023';
  end if;

  v_before := (p_settings ->> 'staff_access_before_minutes')::integer;
  v_after := (p_settings ->> 'staff_access_after_minutes')::integer;
  if v_before is null or v_before not between 0 and 240
      or v_after is null or v_after not between 0 and 240 then
    raise exception 'Access allowance must be between 0 and 240 minutes'
      using errcode = '22023';
  end if;

  v_weekly := p_settings -> 'weekly_hours';
  if v_weekly is null or jsonb_typeof(v_weekly) <> 'object' then
    raise exception 'Store hours must include all seven days'
      using errcode = '22023';
  end if;
  select count(*) into v_weekly_count from jsonb_object_keys(v_weekly);
  if v_weekly_count <> 7 then
    raise exception 'Store hours must include all seven days'
      using errcode = '22023';
  end if;
  for v_day_number in 1..7 loop
    v_day := v_weekly -> v_day_number::text;
    if v_day is null or jsonb_typeof(v_day) <> 'object'
        or jsonb_typeof(v_day -> 'closed') <> 'boolean'
        or nullif(v_day ->> 'open', '') is null
        or nullif(v_day ->> 'close', '') is null then
      raise exception 'Invalid hours for day %', v_day_number
        using errcode = '22023';
    end if;
    perform (v_day ->> 'open')::time;
    perform (v_day ->> 'close')::time;
    if (v_day ->> 'closed')::boolean then
      if nullif(trim(coalesce(v_day ->> 'closed_reason', '')), '') is null then
        raise exception 'Closed days require a reason'
          using errcode = '22023';
      end if;
    else
      v_duration_minutes := mod(
        (extract(epoch from (v_day ->> 'close')::time)::integer
          - extract(epoch from (v_day ->> 'open')::time)::integer) / 60
          + 1440,
        1440
      );
      if v_duration_minutes = 0 or v_duration_minutes > 1080 then
        raise exception 'Invalid store hours for day %. Closing before opening means next day; maximum shift is 18 hours', v_day_number
          using errcode = '22023';
      end if;
      v_open_days := v_open_days + 1;
    end if;
  end loop;
  if v_open_days = 0 then
    raise exception 'At least one day must be open' using errcode = '22023';
  end if;

  insert into public.store_access_settings (
    location_id, opening_time, closing_time,
    staff_access_before_minutes, staff_access_after_minutes,
    restrict_staff_login, allow_admin_anytime, weekly_hours, updated_at
  ) values (
    v_actor.location_id::text,
    (p_settings ->> 'opening_time')::time,
    (p_settings ->> 'closing_time')::time,
    v_before, v_after,
    (p_settings ->> 'restrict_staff_login')::boolean,
    true, v_weekly, now()
  )
  on conflict (location_id) do update set
    opening_time = excluded.opening_time,
    closing_time = excluded.closing_time,
    staff_access_before_minutes = excluded.staff_access_before_minutes,
    staff_access_after_minutes = excluded.staff_access_after_minutes,
    restrict_staff_login = excluded.restrict_staff_login,
    allow_admin_anytime = true,
    weekly_hours = excluded.weekly_hours,
    updated_at = excluded.updated_at
  returning * into v_saved;

  return to_jsonb(v_saved);
end;
$$;


--
-- Name: update_store_dashboard_settings_v1(text, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_store_dashboard_settings_v1(p_session_token text, p_section text, p_payload jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_limit jsonb;
  v_staff_id bigint;
  v_value numeric;
begin
  select * into v_profile
    from private.require_app_session_v1(p_session_token);
  if not found or v_profile.role <> 'admin' then
    raise exception 'Only Administrators may update store settings';
  end if;

  if p_section = 'assignment' then
    if not ((p_payload->>'max_active_orders_per_helper')::integer between 1 and 20) then
      raise exception 'Helper order limit must be between 1 and 20';
    end if;
    insert into public.store_settings (
      location_id, auto_assign_orders, max_active_orders_per_helper
    ) values (
      v_profile.location_id,
      (p_payload->>'auto_assign_orders')::boolean,
      (p_payload->>'max_active_orders_per_helper')::integer
    ) on conflict (location_id) do update set
      auto_assign_orders = excluded.auto_assign_orders,
      max_active_orders_per_helper = excluded.max_active_orders_per_helper;

  elsif p_section = 'gcash' then
    insert into public.store_settings (
      location_id, gcash_enabled, gcash_account_name, gcash_number,
      gcash_merchant_id
    ) values (
      v_profile.location_id,
      (p_payload->>'gcash_enabled')::boolean,
      trim(coalesce(p_payload->>'gcash_account_name', '')),
      trim(coalesce(p_payload->>'gcash_number', '')),
      trim(coalesce(p_payload->>'gcash_merchant_id', ''))
    ) on conflict (location_id) do update set
      gcash_enabled = excluded.gcash_enabled,
      gcash_account_name = excluded.gcash_account_name,
      gcash_number = excluded.gcash_number,
      gcash_merchant_id = excluded.gcash_merchant_id;

  elsif p_section = 'discounts' then
    if not ((p_payload->>'default_limit_pct')::numeric between 0 and 100)
        or not ((p_payload->>'max_approved_discount_pct')::numeric between 0 and 100)
        or (p_payload->>'default_limit_pct')::numeric >
           (p_payload->>'max_approved_discount_pct')::numeric then
      raise exception 'Discount limits must be between 0 and 100, with the default at or below the maximum';
    end if;
    insert into public.store_settings (
      location_id, cashier_auto_approved_discount_limit_pct,
      max_approved_discount_pct
    ) values (
      v_profile.location_id,
      (p_payload->>'default_limit_pct')::numeric,
      (p_payload->>'max_approved_discount_pct')::numeric
    ) on conflict (location_id) do update set
      cashier_auto_approved_discount_limit_pct =
        excluded.cashier_auto_approved_discount_limit_pct,
      max_approved_discount_pct = excluded.max_approved_discount_pct;

    for v_limit in select * from jsonb_array_elements(
      coalesce(p_payload->'cashier_limits', '[]'::jsonb)
    ) loop
      v_staff_id := (v_limit->>'id')::bigint;
      v_value := (v_limit->>'limit_pct')::numeric;
      if v_value is not null and
         (v_value < 0 or v_value >
          (p_payload->>'max_approved_discount_pct')::numeric) then
        raise exception 'Per-cashier limit exceeds the approved maximum';
      end if;
      update public.profiles
         set cashier_discount_limit_pct = v_value
       where id = v_staff_id
         and location_id = v_profile.location_id
         and role in ('staff', 'cashier');
      if not found then
        raise exception 'Cashier account was not found in this store';
      end if;
    end loop;
  else
    raise exception 'Unknown settings section';
  end if;

  return p_payload;
end;
$$;


--
-- Name: update_store_payment_settings_v1(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_store_payment_settings_v1(p_session_token text, p_gcash_qr_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_qr_url text;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Settings session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Only Admin accounts may update payment settings';
  end if;

  v_qr_url := trim(coalesce(p_gcash_qr_url, ''));
  insert into public.store_settings (location_id, gcash_qr_url)
  values (v_profile.location_id, v_qr_url)
  on conflict (location_id) do update set
    gcash_qr_url = excluded.gcash_qr_url;
  return v_qr_url;
end;
$$;


--
-- Name: upsert_forecast_replenishment_config_v1(text, uuid, integer, integer, numeric, numeric, numeric, text, numeric, numeric, boolean, numeric, boolean, text, text, timestamp with time zone, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.upsert_forecast_replenishment_config_v1(p_session_token text, p_product_id uuid, p_supplier_lead_time_days integer, p_review_period_days integer, p_safety_stock numeric, p_minimum_order_quantity numeric, p_supplier_pack_size numeric, p_supplier_order_unit text, p_unit_conversion_factor numeric, p_confirmed_incoming_quantity numeric, p_incoming_quantity_verified boolean, p_backorder_quantity numeric, p_backorder_quantity_verified boolean, p_supplier_availability text, p_data_source text, p_source_captured_at timestamp with time zone, p_rationale text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_product record;
  v_config public.forecast_replenishment_configs;
  v_order_unit text := nullif(pg_catalog.btrim(coalesce(p_supplier_order_unit, '')), '');
  v_availability text := nullif(pg_catalog.lower(pg_catalog.btrim(coalesce(p_supplier_availability, ''))), '');
  v_source text := pg_catalog.lower(pg_catalog.btrim(coalesce(p_data_source, '')));
  v_rationale text := nullif(pg_catalog.btrim(coalesce(p_rationale, '')), '');
  v_source_captured_at timestamp with time zone := coalesce(p_source_captured_at, pg_catalog.now());
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Forecasting session is invalid or expired'; end if;
  if v_profile.role <> 'admin' then
    raise exception 'Forecast replenishment configuration is not allowed for this profile';
  end if;

  select product.id, product.location_id, product.unit
  into v_product
  from public.products product
  where product.id = p_product_id
    and product.location_id = v_profile.location_id
    and product.is_active;
  if not found then raise exception 'Forecast product was not found in the authorized location'; end if;
  if nullif(pg_catalog.btrim(v_product.unit), '') is null then
    raise exception 'Forecast product inventory unit is invalid';
  end if;

  if p_supplier_lead_time_days is not null and (p_supplier_lead_time_days < 0 or p_supplier_lead_time_days > 3650)
      or p_review_period_days is not null and (p_review_period_days < 0 or p_review_period_days > 365)
      or p_safety_stock is not null and (p_safety_stock < 0 or p_safety_stock = 'NaN'::numeric)
      or p_minimum_order_quantity is not null and (p_minimum_order_quantity < 0 or p_minimum_order_quantity = 'NaN'::numeric)
      or p_supplier_pack_size is not null and (p_supplier_pack_size <= 0 or p_supplier_pack_size = 'NaN'::numeric)
      or p_unit_conversion_factor is not null and (p_unit_conversion_factor <= 0 or p_unit_conversion_factor = 'NaN'::numeric)
  then raise exception 'Forecast replenishment configuration contains invalid values'; end if;
  if v_availability is not null and v_availability not in ('available', 'unavailable', 'unknown') then
    raise exception 'Forecast supplier availability is invalid';
  end if;
  if v_source not in ('admin_estimate', 'verified_record') then
    raise exception 'Forecast replenishment data source is invalid';
  end if;
  if v_source = 'admin_estimate' and v_rationale is null then
    raise exception 'Admin estimates require a rationale';
  end if;
  if v_source_captured_at > pg_catalog.now() + interval '5 minutes' then
    raise exception 'Forecast replenishment source timestamp is invalid';
  end if;
  if (p_minimum_order_quantity is not null or p_supplier_pack_size is not null)
      and v_order_unit is null then
    raise exception 'Supplier order unit is required for MOQ or pack size';
  end if;
  if p_unit_conversion_factor is not null and v_order_unit is null then
    raise exception 'Supplier order unit is required for unit conversion';
  end if;
  if v_order_unit is not null
      and pg_catalog.lower(v_order_unit) <> pg_catalog.lower(v_product.unit)
      and p_unit_conversion_factor is null then
    raise exception 'Supplier unit conversion is required';
  end if;
  if (p_confirmed_incoming_quantity is null) is distinct from (not coalesce(p_incoming_quantity_verified, false))
      or p_confirmed_incoming_quantity is not null
        and (p_confirmed_incoming_quantity < 0 or p_confirmed_incoming_quantity = 'NaN'::numeric) then
    raise exception 'Incoming quantity must be present only when verified';
  end if;
  if (p_backorder_quantity is null) is distinct from (not coalesce(p_backorder_quantity_verified, false))
      or p_backorder_quantity is not null
        and (p_backorder_quantity < 0 or p_backorder_quantity = 'NaN'::numeric) then
    raise exception 'Backorder quantity must be present only when verified';
  end if;

  insert into public.forecast_replenishment_configs as config (
    product_id, location_id, supplier_lead_time_days, review_period_days,
    safety_stock, minimum_order_quantity, supplier_pack_size,
    supplier_order_unit, unit_conversion_factor,
    confirmed_incoming_quantity, incoming_quantity_verified,
    backorder_quantity, backorder_quantity_verified, supplier_availability,
    data_source, source_captured_at, rationale, updated_at,
    updated_by_profile_id
  ) values (
    v_product.id, v_profile.location_id, p_supplier_lead_time_days,
    p_review_period_days, p_safety_stock, p_minimum_order_quantity,
    p_supplier_pack_size, v_order_unit, p_unit_conversion_factor,
    p_confirmed_incoming_quantity, coalesce(p_incoming_quantity_verified, false),
    p_backorder_quantity, coalesce(p_backorder_quantity_verified, false),
    v_availability, v_source, v_source_captured_at, v_rationale,
    pg_catalog.now(), v_profile.profile_id
  )
  on conflict (product_id, location_id) do update set
    supplier_lead_time_days = excluded.supplier_lead_time_days,
    review_period_days = excluded.review_period_days,
    safety_stock = excluded.safety_stock,
    minimum_order_quantity = excluded.minimum_order_quantity,
    supplier_pack_size = excluded.supplier_pack_size,
    supplier_order_unit = excluded.supplier_order_unit,
    unit_conversion_factor = excluded.unit_conversion_factor,
    confirmed_incoming_quantity = excluded.confirmed_incoming_quantity,
    incoming_quantity_verified = excluded.incoming_quantity_verified,
    backorder_quantity = excluded.backorder_quantity,
    backorder_quantity_verified = excluded.backorder_quantity_verified,
    supplier_availability = excluded.supplier_availability,
    data_source = excluded.data_source,
    source_captured_at = excluded.source_captured_at,
    rationale = excluded.rationale,
    updated_at = excluded.updated_at,
    updated_by_profile_id = excluded.updated_by_profile_id
  returning config.* into v_config;

  return pg_catalog.jsonb_build_object(
    'configured', true,
    'product_id', v_config.product_id,
    'location_id', v_config.location_id,
    'inventory_unit', v_product.unit,
    'supplier_lead_time_days', v_config.supplier_lead_time_days,
    'review_period_days', v_config.review_period_days,
    'safety_stock', v_config.safety_stock,
    'minimum_order_quantity', v_config.minimum_order_quantity,
    'supplier_pack_size', v_config.supplier_pack_size,
    'supplier_order_unit', v_config.supplier_order_unit,
    'unit_conversion_factor', v_config.unit_conversion_factor,
    'confirmed_incoming_quantity', v_config.confirmed_incoming_quantity,
    'incoming_quantity_verified', v_config.incoming_quantity_verified,
    'backorder_quantity', v_config.backorder_quantity,
    'backorder_quantity_verified', v_config.backorder_quantity_verified,
    'supplier_availability', v_config.supplier_availability,
    'data_source', v_config.data_source,
    'source_captured_at', v_config.source_captured_at,
    'rationale', v_config.rationale,
    'updated_at', v_config.updated_at,
    'updated_by_profile_id', v_config.updated_by_profile_id
  );
end;
$$;


--
-- Name: upsert_notification_lifecycle_v1(text, text, text[], text, text, text, text, jsonb, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.upsert_notification_lifecycle_v1(p_session_token text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone DEFAULT now()) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_profile record;
  v_notification_id uuid;
  v_notification public.notifications;
begin
  select * into v_profile
  from private.require_app_session_v1(p_session_token);
  if not found then raise exception 'Notification session is invalid or expired'; end if;

  v_notification_id := private.upsert_notification_lifecycle_v1(
    v_profile.location_id::text,
    nullif(trim(coalesce(p_lifecycle_key, '')), ''),
    p_target_roles,
    p_title,
    p_body,
    p_type,
    p_priority,
    p_payload,
    p_created_at
  );
  select notification.* into v_notification
  from public.notifications notification
  where notification.id = v_notification_id;
  return to_jsonb(v_notification);
end;
$$;


--
-- Name: verify_heavy_order_item_v1(text, uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.verify_heavy_order_item_v1(p_session_token text, p_order_id uuid, p_product_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'private', 'extensions', 'pg_temp'
    AS $$
declare
  v_actor record;
  v_order public.orders%rowtype;
begin
  select * into v_actor from private.require_app_session_v1(p_session_token);
  if not found or v_actor.role <> 'bodegero' then
    raise exception 'bodegero_required' using errcode = '42501';
  end if;
  select * into v_order from public.orders
  where id = p_order_id and location_id = v_actor.location_id
    and assigned_bodegero_id = v_actor.profile_id::text
    and status in ('pending', 'solo_picking') for update;
  if not found then raise exception 'loading_assignment_conflict'; end if;
  if not exists (
    select 1 from jsonb_array_elements(v_order.items) item
    where item ->> 'product_id' = p_product_id::text
      and item ->> 'requires_loading' = 'true'
  ) then raise exception 'heavy_item_not_on_order'; end if;

  insert into public.order_heavy_scans (order_id, product_id, bodegero_id)
  values (p_order_id, p_product_id, v_actor.profile_id)
  on conflict (order_id, product_id) do update
    set bodegero_id = excluded.bodegero_id, scanned_at = now();

  update public.orders set items = (
    select jsonb_agg(
      case when item.value ->> 'product_id' = p_product_id::text
        then item.value || '{"heavy_verified":true}'::jsonb
        else item.value end order by item.position)
    from jsonb_array_elements(v_order.items) with ordinality item(value, position)
  ), updated_at = now()
  where id = p_order_id returning * into v_order;
  return to_jsonb(v_order);
end;
$$;


--
-- Name: app_sessions; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.app_sessions (
    token_hash bytea NOT NULL,
    profile_id bigint NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone
);


--
-- Name: approval_evidence_uploads; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.approval_evidence_uploads (
    id uuid DEFAULT extensions.gen_random_uuid() NOT NULL,
    location_id uuid NOT NULL,
    requested_by_id bigint NOT NULL,
    storage_path text NOT NULL,
    file_name text NOT NULL,
    mime_type text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone DEFAULT (now() + '00:15:00'::interval) NOT NULL,
    operation_id text,
    cleanup_claimed_at timestamp with time zone,
    CONSTRAINT approval_evidence_uploads_mime_type_check CHECK ((mime_type = ANY (ARRAY['image/jpeg'::text, 'image/png'::text, 'image/webp'::text, 'image/gif'::text])))
);


--
-- Name: auth_rate_limits; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.auth_rate_limits (
    action_type text NOT NULL,
    subject_key_hash bytea NOT NULL,
    window_started_at timestamp with time zone NOT NULL,
    attempt_count integer DEFAULT 0 NOT NULL,
    blocked_until timestamp with time zone,
    last_attempt_at timestamp with time zone NOT NULL,
    CONSTRAINT auth_rate_limits_action_type_check CHECK ((action_type = ANY (ARRAY['login'::text, 'current_password'::text]))),
    CONSTRAINT auth_rate_limits_attempt_count_check CHECK ((attempt_count >= 0)),
    CONSTRAINT auth_rate_limits_subject_hash_check CHECK ((octet_length(subject_key_hash) = 32))
);


--
-- Name: demo_workflow_revision_audit; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.demo_workflow_revision_audit (
    order_id uuid NOT NULL,
    recorded_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    purpose text NOT NULL,
    before_order jsonb NOT NULL,
    before_movements jsonb NOT NULL,
    reconstruction jsonb NOT NULL
);


--
-- Name: forecast_defense_actual_snapshots_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_defense_actual_snapshots_v1 (
    run_key text NOT NULL,
    location_id uuid NOT NULL,
    prediction_sha256 text NOT NULL,
    verified_days integer NOT NULL,
    certified_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    source_reference text NOT NULL,
    payload jsonb NOT NULL,
    CONSTRAINT forecast_defense_actual_snapshots_v1_verified_days_check CHECK ((verified_days = ANY (ARRAY[14, 28])))
);


--
-- Name: forecast_defense_checkout_repair_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_defense_checkout_repair_v1 (
    movement_id uuid NOT NULL,
    location_id uuid,
    product_id uuid,
    order_id text,
    source_receipt_created_at timestamp with time zone,
    receipt_quantity numeric,
    old_balance numeric,
    reconstructed_balance numeric,
    old_note text,
    repair_action text,
    repaired_at timestamp with time zone,
    provenance text
);


--
-- Name: forecast_receipt_staging; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_receipt_staging (
    location_id uuid NOT NULL,
    receipt_date date NOT NULL,
    receipt_number integer NOT NULL,
    line_number integer NOT NULL,
    product_id uuid NOT NULL,
    sku text NOT NULL,
    source_article text NOT NULL,
    quantity numeric NOT NULL,
    unit text NOT NULL,
    source_unit_price numeric NOT NULL,
    source_line_amount numeric NOT NULL,
    mapped_unit_price numeric NOT NULL,
    mapping_note text NOT NULL,
    source_reference text NOT NULL,
    made_to_order boolean DEFAULT false NOT NULL,
    stock_availability_verified boolean DEFAULT false NOT NULL,
    recorded_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT forecast_receipt_staging_line_number_check CHECK ((line_number > 0)),
    CONSTRAINT forecast_receipt_staging_mapped_unit_price_check CHECK ((mapped_unit_price >= (0)::numeric)),
    CONSTRAINT forecast_receipt_staging_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT forecast_receipt_staging_source_line_amount_check CHECK ((source_line_amount >= (0)::numeric)),
    CONSTRAINT forecast_receipt_staging_source_unit_price_check CHECK ((source_unit_price >= (0)::numeric)),
    CONSTRAINT forecast_receipt_staging_stock_availability_verified_check CHECK ((NOT stock_availability_verified))
);


--
-- Name: order_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_history (
    order_id text NOT NULL,
    location_id uuid NOT NULL,
    status text NOT NULL,
    items jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone NOT NULL,
    assigned_at timestamp with time zone,
    prepared_at timestamp with time zone,
    completed_at timestamp with time zone,
    cancelled_at timestamp with time zone,
    returned_at timestamp with time zone,
    created_by_id text,
    created_by_name text,
    assigned_helper_id text,
    assigned_helper_name text,
    prepared_by_id text,
    prepared_by_name text,
    completed_by_id text,
    completed_by_name text,
    cancelled_by_id text,
    cancelled_by_name text,
    returned_by_id text,
    returned_by_name text,
    total_amount numeric DEFAULT 0 NOT NULL,
    discount_amount numeric DEFAULT 0 NOT NULL,
    payment_mode text,
    cash_given numeric,
    change_amount numeric,
    snapshot_updated_at timestamp with time zone DEFAULT now() NOT NULL,
    payment_reference text,
    assigned_bodegero_id text,
    assigned_bodegero_name text,
    bodegero_assigned_at timestamp with time zone,
    loading_started_at timestamp with time zone,
    loading_verified_at timestamp with time zone,
    loading_paused_seconds numeric,
    gcash_destination_slot text,
    gcash_destination_name text,
    gcash_destination_number text
);


--
-- Name: orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    items jsonb NOT NULL,
    location_id uuid,
    created_by bigint,
    prepared_by bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    total_amount numeric DEFAULT 0 NOT NULL,
    discount_amount numeric DEFAULT 0 NOT NULL,
    payment_mode text DEFAULT 'Cash'::text,
    cash_given double precision DEFAULT '0'::double precision,
    change_amount double precision DEFAULT '0'::double precision,
    completed_at timestamp with time zone,
    prepared_at timestamp with time zone,
    created_by_id text,
    created_by_name text,
    prepared_by_id text,
    prepared_by_name text,
    completed_by_id text,
    completed_by_name text,
    cancelled_by_id text,
    cancelled_by_name text,
    cancelled_at timestamp with time zone,
    returned_by_id text,
    returned_by_name text,
    returned_at timestamp with time zone,
    return_reason text,
    assigned_helper_id text,
    assigned_helper_name text,
    assigned_at timestamp with time zone,
    assigned_by_admin_id text,
    assigned_by_admin_name text,
    payment_reference text,
    discount_approval_request_id uuid,
    checkout_operation_id text,
    assigned_bodegero_id text,
    assigned_bodegero_name text,
    loading_verified_at timestamp with time zone,
    gcash_destination_slot text,
    gcash_destination_name text,
    gcash_destination_number text,
    CONSTRAINT orders_gcash_destination_slot_check CHECK (((gcash_destination_slot IS NULL) OR (gcash_destination_slot = ANY (ARRAY['primary'::text, 'alternate'::text])))),
    CONSTRAINT orders_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'prepared'::text, 'completed'::text, 'solo_picking'::text, 'cancelled'::text])))
);


--
-- Name: products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    sku text NOT NULL,
    product_name text NOT NULL,
    category text,
    manufacturer text,
    model text,
    product_size text,
    product_price numeric(12,2) DEFAULT 0.00,
    product_quantity numeric DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    image_url text,
    location_id uuid,
    shelf_level text,
    bin_number text,
    description text,
    unit text DEFAULT 'pcs'::text,
    max_quantity numeric DEFAULT 100.0,
    is_active boolean DEFAULT true NOT NULL,
    map_element_id text,
    create_operation_id text,
    requires_loading boolean DEFAULT false NOT NULL,
    color text,
    CONSTRAINT products_product_price_check CHECK ((product_price >= (0)::numeric)),
    CONSTRAINT products_product_quantity_check CHECK ((product_quantity >= (0)::numeric))
);


--
-- Name: forecast_defense_receipt_lines_v1; Type: VIEW; Schema: private; Owner: -
--

CREATE VIEW private.forecast_defense_receipt_lines_v1 WITH (security_invoker='true') AS
 SELECT h.location_id,
    ((h.completed_at AT TIME ZONE 'Asia/Manila'::text))::date AS business_date,
        CASE
            WHEN (o.id = ANY (ARRAY['52a602cb-710c-480e-a1ed-db148cb17240'::uuid, '4fba3a94-9c75-480b-a010-e25febe611d9'::uuid, '8d14e15e-da4e-4b0b-bbdc-f362a254096f'::uuid, '506083c2-1e36-4e38-ab99-6a5f1e80f070'::uuid, 'b981af51-b71f-4525-b0f3-1f07e9ff2a15'::uuid, 'da9a69cc-3e3f-49a9-aa0f-a0b8a1ae3627'::uuid, '514c59ca-be82-4aec-9510-baf5c44e3f34'::uuid, '517d3129-b853-44a2-ae6d-30a3b7afd5a7'::uuid, 'd0e6bcc9-b0be-4505-a2a9-4b350ad9b61a'::uuid, '5f1cd659-8dcf-4135-9764-bf8474f462e9'::uuid, 'ae2f6287-5661-444c-989d-0af180ecc32f'::uuid, '8972e9bf-8760-4e4e-b480-44b8c88bdade'::uuid, '6d96db92-429b-47bb-bf81-9a2cc03cb763'::uuid, 'f513085f-aedf-4c76-92de-7a19e0ce6d8c'::uuid, 'f059f191-b5cb-48c2-bf6a-f952b81dcf5b'::uuid, '12d08e0d-9ae9-4ff3-8f28-ec0c60f174fe'::uuid, 'e1401272-344a-40b9-a7dc-03c0595320b5'::uuid, '6cd5ce3d-b843-4f75-9c9f-c7e337d58cf4'::uuid, '65d04960-cc36-4216-93cb-75974adf7440'::uuid, 'ed369f95-85c9-414a-9d75-1fc9d9dc133a'::uuid, '4d5bd907-75ad-45ba-96b6-20954e53ecf5'::uuid, '0f8e1ecf-42d4-4239-b4ab-d6c1ad1bbed4'::uuid, '4c833c40-76be-4f9d-89f2-a83ecaca7666'::uuid, '3bb3675c-fec3-4b00-9d22-78da45a0458f'::uuid, 'db31078b-7a45-4267-bc3e-3e1b144312d8'::uuid, '8b5c9c21-4eb1-4c0d-8ae6-c980c3eab757'::uuid])) THEN ('defense-reconstructed-order:'::text || (o.id)::text)
            ELSE o.checkout_operation_id
        END AS receipt_key,
    (i.ordinality)::integer AS line_number,
    (COALESCE((i.value ->> 'product_id'::text), (i.value ->> 'productId'::text)))::uuid AS product_id,
    p.sku,
    p.product_name,
    COALESCE(NULLIF(TRIM(BOTH FROM (i.value ->> 'unit'::text)), ''::text), p.unit) AS unit,
    ((i.value ->> 'quantity'::text))::numeric AS quantity,
    'reconstructed_order_history'::text AS source_kind,
    false AS stock_availability_verified,
    NULL::boolean AS made_to_order
   FROM (((public.orders o
     JOIN public.order_history h ON (((h.order_id = (o.id)::text) AND (h.location_id = o.location_id))))
     CROSS JOIN LATERAL jsonb_array_elements(h.items) WITH ORDINALITY i(value, ordinality))
     JOIN public.products p ON (((p.id = (COALESCE((i.value ->> 'product_id'::text), (i.value ->> 'productId'::text)))::uuid) AND (p.location_id = h.location_id))))
  WHERE (((o.checkout_operation_id ~~ 'historical-receipt:%'::text) OR ((o.id = ANY (ARRAY['52a602cb-710c-480e-a1ed-db148cb17240'::uuid, '4fba3a94-9c75-480b-a010-e25febe611d9'::uuid, '8d14e15e-da4e-4b0b-bbdc-f362a254096f'::uuid, '506083c2-1e36-4e38-ab99-6a5f1e80f070'::uuid, 'b981af51-b71f-4525-b0f3-1f07e9ff2a15'::uuid, 'da9a69cc-3e3f-49a9-aa0f-a0b8a1ae3627'::uuid, '514c59ca-be82-4aec-9510-baf5c44e3f34'::uuid, '517d3129-b853-44a2-ae6d-30a3b7afd5a7'::uuid, 'd0e6bcc9-b0be-4505-a2a9-4b350ad9b61a'::uuid, '5f1cd659-8dcf-4135-9764-bf8474f462e9'::uuid, 'ae2f6287-5661-444c-989d-0af180ecc32f'::uuid, '8972e9bf-8760-4e4e-b480-44b8c88bdade'::uuid, '6d96db92-429b-47bb-bf81-9a2cc03cb763'::uuid, 'f513085f-aedf-4c76-92de-7a19e0ce6d8c'::uuid, 'f059f191-b5cb-48c2-bf6a-f952b81dcf5b'::uuid, '12d08e0d-9ae9-4ff3-8f28-ec0c60f174fe'::uuid, 'e1401272-344a-40b9-a7dc-03c0595320b5'::uuid, '6cd5ce3d-b843-4f75-9c9f-c7e337d58cf4'::uuid, '65d04960-cc36-4216-93cb-75974adf7440'::uuid, 'ed369f95-85c9-414a-9d75-1fc9d9dc133a'::uuid, '4d5bd907-75ad-45ba-96b6-20954e53ecf5'::uuid, '0f8e1ecf-42d4-4239-b4ab-d6c1ad1bbed4'::uuid, '4c833c40-76be-4f9d-89f2-a83ecaca7666'::uuid, '3bb3675c-fec3-4b00-9d22-78da45a0458f'::uuid, 'db31078b-7a45-4267-bc3e-3e1b144312d8'::uuid, '8b5c9c21-4eb1-4c0d-8ae6-c980c3eab757'::uuid])) AND ((((h.completed_at AT TIME ZONE 'Asia/Manila'::text))::date >= '2026-10-13'::date) AND (((h.completed_at AT TIME ZONE 'Asia/Manila'::text))::date <= '2026-10-14'::date)) AND (EXISTS ( SELECT 1
           FROM private.forecast_receipt_staging s
          WHERE (s.location_id = o.location_id))))) AND (lower(TRIM(BOTH FROM h.status)) = 'completed'::text) AND (h.completed_at IS NOT NULL) AND (h.returned_at IS NULL))
UNION ALL
 SELECT s.location_id,
    s.receipt_date AS business_date,
    ((('historical-receipt:'::text || (s.receipt_date)::text) || ':order-'::text) || (s.receipt_number)::text) AS receipt_key,
    s.line_number,
    s.product_id,
    s.sku,
    p.product_name,
    s.unit,
    s.quantity,
    'receipt_staging'::text AS source_kind,
    false AS stock_availability_verified,
    s.made_to_order
   FROM (private.forecast_receipt_staging s
     JOIN public.products p ON (((p.id = s.product_id) AND (p.location_id = s.location_id))))
  WHERE (NOT (EXISTS ( SELECT 1
           FROM public.orders o
          WHERE ((o.location_id = s.location_id) AND (o.checkout_operation_id = ((('historical-receipt:'::text || (s.receipt_date)::text) || ':order-'::text) || (s.receipt_number)::text))))));


--
-- Name: VIEW forecast_defense_receipt_lines_v1; Type: COMMENT; Schema: private; Owner: -
--

COMMENT ON VIEW private.forecast_defense_receipt_lines_v1 IS 'Defense-only historical reconstructed demand and receipt staging. Fixed allowlist restores 26 existing orders whose original receipt keys are absent; stable UUID-based defense keys are not original receipt numbers. Stock availability unverified. Not an operational sales ledger.';


--
-- Name: forecast_defense_daily_demand_v1; Type: VIEW; Schema: private; Owner: -
--

CREATE VIEW private.forecast_defense_daily_demand_v1 WITH (security_invoker='true') AS
 SELECT business_date,
    location_id,
    product_id,
    sku,
    max(product_name) AS product_name,
    unit,
    sum(quantity) AS quantity,
    count(DISTINCT receipt_key) AS receipt_count,
    COALESCE(sum(quantity) FILTER (WHERE (source_kind = 'receipt_staging'::text)), (0)::numeric) AS staged_quantity,
    count(DISTINCT receipt_key) FILTER (WHERE (source_kind = 'receipt_staging'::text)) AS staged_receipt_count,
    false AS stock_availability_verified
   FROM private.forecast_defense_receipt_lines_v1
  GROUP BY business_date, location_id, product_id, sku, unit;


--
-- Name: VIEW forecast_defense_daily_demand_v1; Type: COMMENT; Schema: private; Owner: -
--

COMMENT ON VIEW private.forecast_defense_daily_demand_v1 IS 'Defense-only imported receipt demand, not a production checkout or verified in-stock series. Staged receipts are suppressed when the same historical receipt key exists in orders. Do not use for verified operational performance or automatically trigger restocking.';


--
-- Name: forecast_defense_evaluation_manifest_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_defense_evaluation_manifest_v1 (
    run_key text NOT NULL,
    frozen_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    training_sha256 text NOT NULL,
    prediction_sha256 text NOT NULL,
    manifest jsonb NOT NULL
);


--
-- Name: forecast_defense_frozen_payload_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_defense_frozen_payload_v1 (
    run_key text NOT NULL,
    location_id uuid NOT NULL,
    prediction_sha256 text NOT NULL,
    payload jsonb NOT NULL,
    cached_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT forecast_defense_frozen_payload_v1_check CHECK ((((payload ->> 'prediction_sha256'::text) = prediction_sha256) IS TRUE)),
    CONSTRAINT forecast_defense_frozen_payload_v1_check1 CHECK ((((payload ->> 'run_key'::text) = run_key) IS TRUE)),
    CONSTRAINT forecast_defense_frozen_payload_v1_payload_check CHECK ((((jsonb_typeof((payload -> 'records'::text)) = 'array'::text) AND (jsonb_array_length((payload -> 'records'::text)) = 416)) IS TRUE)),
    CONSTRAINT forecast_defense_frozen_payload_v1_prediction_sha256_check CHECK ((prediction_sha256 = 'e0d6373f0e424a310db11c97df5621557dced2bc53e4bd6dbccb4c57d9e050f0'::text)),
    CONSTRAINT forecast_defense_frozen_payload_v1_run_key_check CHECK ((run_key = 'receipt-backtest-2026-10-27'::text))
);


--
-- Name: forecast_defense_inventory_reconciliation_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_defense_inventory_reconciliation_v1 (
    location_id uuid NOT NULL,
    product_id uuid NOT NULL,
    sku text,
    product_name text,
    inventory_unit text NOT NULL,
    opening_record_id uuid NOT NULL,
    opening_recorded_at timestamp with time zone NOT NULL,
    opening_quantity numeric NOT NULL,
    recorded_sales numeric NOT NULL,
    already_deducted numeric NOT NULL,
    missing_deduction numeric NOT NULL,
    previous_quantity numeric NOT NULL,
    reconciled_quantity numeric NOT NULL,
    previous_updated_at timestamp with time zone,
    corrected_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    training_sha256 text NOT NULL,
    reason text DEFAULT 'Retrospective imported-receipt stock reconciliation; opening stock less recorded sales; assumes no unrecorded stock movements'::text NOT NULL,
    CONSTRAINT forecast_defense_inventory_reconcilia_reconciled_quantity_check CHECK ((reconciled_quantity >= (0)::numeric)),
    CONSTRAINT forecast_defense_inventory_reconciliati_missing_deduction_check CHECK ((missing_deduction > (0)::numeric)),
    CONSTRAINT forecast_defense_inventory_reconciliation_v1_check CHECK (((previous_quantity - missing_deduction) = reconciled_quantity))
);


--
-- Name: forecast_defense_preliminary_payload_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_defense_preliminary_payload_v1 (
    run_key text NOT NULL,
    location_id uuid NOT NULL,
    prediction_sha256 text NOT NULL,
    calculated_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    payload jsonb NOT NULL
);


--
-- Name: forecast_execution_results; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_execution_results (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid,
    location_id uuid NOT NULL,
    product_id uuid NOT NULL,
    requested_model_key text NOT NULL,
    requested_model_version text NOT NULL,
    requested_model_config_digest text NOT NULL,
    requested_implementation_digest text NOT NULL,
    horizon_days integer NOT NULL,
    history_window_days integer NOT NULL,
    as_of_business_date date NOT NULL,
    as_of_at timestamp with time zone NOT NULL,
    sales_revision bigint NOT NULL,
    product_revision bigint NOT NULL,
    request_input_digest text NOT NULL,
    forecast_start_date date NOT NULL,
    forecast_end_date date NOT NULL,
    inventory_unit text NOT NULL,
    source_data_as_of timestamp with time zone NOT NULL,
    bundle_schema_version smallint NOT NULL,
    output_bundle jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT forecast_execution_results_bundle_schema_version_check CHECK ((bundle_schema_version = 1)),
    CONSTRAINT forecast_execution_results_canonical_as_of_ck CHECK ((as_of_at = ((as_of_business_date)::timestamp without time zone AT TIME ZONE 'Asia/Manila'::text))),
    CONSTRAINT forecast_execution_results_dates_ck CHECK ((forecast_end_date = (forecast_start_date + (horizon_days - 1)))),
    CONSTRAINT forecast_execution_results_history_window_days_check CHECK ((history_window_days = ANY (ARRAY[365, 1095]))),
    CONSTRAINT forecast_execution_results_horizon_days_check CHECK (((horizon_days >= 1) AND (horizon_days <= 90))),
    CONSTRAINT forecast_execution_results_inventory_unit_check CHECK ((length(btrim(inventory_unit)) > 0)),
    CONSTRAINT forecast_execution_results_output_bundle_check CHECK ((jsonb_typeof(output_bundle) = 'object'::text)),
    CONSTRAINT forecast_execution_results_product_revision_check CHECK ((product_revision >= 0)),
    CONSTRAINT forecast_execution_results_request_input_digest_check CHECK ((request_input_digest ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_execution_results_requested_implementation_diges_check CHECK ((requested_implementation_digest ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_execution_results_requested_model_config_digest_check CHECK ((requested_model_config_digest ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_execution_results_requested_model_key_check CHECK ((requested_model_key = ANY (ARRAY['mean28'::text, 'lightgbm'::text, 'blend'::text, 'seasonal_experimental'::text]))),
    CONSTRAINT forecast_execution_results_sales_revision_check CHECK ((sales_revision >= 0))
);


--
-- Name: forecast_input_revisions; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_input_revisions (
    location_id uuid NOT NULL,
    product_id uuid NOT NULL,
    sales_revision bigint DEFAULT 0 NOT NULL,
    product_revision bigint DEFAULT 0 NOT NULL,
    inventory_revision bigint DEFAULT 0 NOT NULL,
    configuration_revision bigint DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    sales_event_revision bigint DEFAULT 0 NOT NULL,
    initial_forecast_pending boolean DEFAULT false NOT NULL,
    CONSTRAINT forecast_input_revisions_configuration_revision_check CHECK ((configuration_revision >= 0)),
    CONSTRAINT forecast_input_revisions_inventory_revision_check CHECK ((inventory_revision >= 0)),
    CONSTRAINT forecast_input_revisions_product_revision_check CHECK ((product_revision >= 0)),
    CONSTRAINT forecast_input_revisions_sales_event_revision_check CHECK ((sales_event_revision >= 0)),
    CONSTRAINT forecast_input_revisions_sales_revision_check CHECK ((sales_revision >= 0))
);


--
-- Name: COLUMN forecast_input_revisions.sales_event_revision; Type: COMMENT; Schema: private; Owner: -
--

COMMENT ON COLUMN private.forecast_input_revisions.sales_event_revision IS 'Demand-changing order-row events since Stage 6B, including intraday sales. sales_revision remains the revision for inputs before today Manila midnight.';


--
-- Name: forecast_jobs; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_jobs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    idempotency_key uuid DEFAULT gen_random_uuid() NOT NULL,
    location_id uuid NOT NULL,
    product_id uuid NOT NULL,
    requested_model_key text NOT NULL,
    requested_model_version text NOT NULL,
    requested_model_config_digest text NOT NULL,
    requested_implementation_digest text NOT NULL,
    horizon_days integer NOT NULL,
    history_window_days integer NOT NULL,
    as_of_business_date date NOT NULL,
    as_of_at timestamp with time zone NOT NULL,
    sales_revision bigint NOT NULL,
    product_revision bigint NOT NULL,
    request_input_digest text NOT NULL,
    priority smallint DEFAULT 0 NOT NULL,
    status text DEFAULT 'queued'::text NOT NULL,
    attempt_count integer DEFAULT 0 NOT NULL,
    max_attempts integer DEFAULT 3 NOT NULL,
    available_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    lease_owner text,
    lease_token uuid,
    lease_expires_at timestamp with time zone,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    safe_error_code text,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    updated_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    recovery_generation smallint DEFAULT 0 NOT NULL,
    recovery_parent_id uuid,
    recovery_approval_id uuid,
    recovery_operator_id bigint,
    recovery_reason text,
    CONSTRAINT forecast_jobs_attempt_count_check CHECK ((attempt_count >= 0)),
    CONSTRAINT forecast_jobs_attempt_limit_ck CHECK ((attempt_count <= max_attempts)),
    CONSTRAINT forecast_jobs_canonical_as_of_ck CHECK ((as_of_at = ((as_of_business_date)::timestamp without time zone AT TIME ZONE 'Asia/Manila'::text))),
    CONSTRAINT forecast_jobs_history_window_days_check CHECK ((history_window_days = ANY (ARRAY[365, 1095]))),
    CONSTRAINT forecast_jobs_horizon_days_check CHECK (((horizon_days >= 1) AND (horizon_days <= 90))),
    CONSTRAINT forecast_jobs_lease_state_ck CHECK ((((status = 'running'::text) AND (lease_owner IS NOT NULL) AND (lease_token IS NOT NULL) AND (lease_expires_at IS NOT NULL)) OR ((status <> 'running'::text) AND (lease_owner IS NULL) AND (lease_token IS NULL) AND (lease_expires_at IS NULL)))),
    CONSTRAINT forecast_jobs_max_attempts_check CHECK (((max_attempts >= 1) AND (max_attempts <= 10))),
    CONSTRAINT forecast_jobs_product_revision_check CHECK ((product_revision >= 0)),
    CONSTRAINT forecast_jobs_recovery_generation_check CHECK (((recovery_generation >= 0) AND (recovery_generation <= 3))),
    CONSTRAINT forecast_jobs_recovery_metadata_ck CHECK ((((recovery_generation = 0) AND (recovery_parent_id IS NULL) AND (recovery_approval_id IS NULL) AND (recovery_operator_id IS NULL) AND (recovery_reason IS NULL)) OR ((recovery_generation > 0) AND (recovery_parent_id IS NOT NULL) AND (recovery_approval_id IS NOT NULL) AND (recovery_operator_id IS NOT NULL) AND (recovery_reason IS NOT NULL) AND (recovery_reason = ANY (ARRAY['publication_serialization_corrected'::text, 'dependency_corrected'::text, 'input_adapter_corrected'::text, 'execution_environment_corrected'::text]))))),
    CONSTRAINT forecast_jobs_request_input_digest_check CHECK ((request_input_digest ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_jobs_requested_implementation_digest_check CHECK ((requested_implementation_digest ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_jobs_requested_model_config_digest_check CHECK ((requested_model_config_digest ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_jobs_requested_model_key_check CHECK ((requested_model_key = ANY (ARRAY['mean28'::text, 'lightgbm'::text, 'blend'::text, 'seasonal_experimental'::text]))),
    CONSTRAINT forecast_jobs_requested_model_version_check CHECK ((length(btrim(requested_model_version)) > 0)),
    CONSTRAINT forecast_jobs_sales_revision_check CHECK ((sales_revision >= 0)),
    CONSTRAINT forecast_jobs_status_check CHECK ((status = ANY (ARRAY['queued'::text, 'running'::text, 'succeeded'::text, 'failed'::text, 'cancelled'::text, 'superseded'::text])))
);


--
-- Name: COLUMN forecast_jobs.recovery_operator_id; Type: COMMENT; Schema: private; Owner: -
--

COMMENT ON COLUMN private.forecast_jobs.recovery_operator_id IS 'Approving public.profiles.id, checked by the service-only recovery RPC; retained as historical audit identity.';


--
-- Name: forecast_receipt_mapping_review_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.forecast_receipt_mapping_review_v1 (
    location_id uuid NOT NULL,
    receipt_date date NOT NULL,
    receipt_number integer NOT NULL,
    line_number integer NOT NULL,
    source_workbook text NOT NULL,
    source_sheet text NOT NULL,
    source_row integer NOT NULL,
    source_article text NOT NULL,
    source_quantity numeric NOT NULL,
    source_unit text,
    source_unit_price numeric,
    source_line_amount numeric,
    source_note text,
    assumed_date boolean NOT NULL,
    disposition text NOT NULL,
    candidate_sku text,
    candidate_quantity numeric,
    candidate_unit text,
    candidate_unit_price numeric,
    review_note text NOT NULL,
    recorded_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT forecast_receipt_mapping_review_v1_disposition_check CHECK ((disposition = ANY (ARRAY['staged'::text, 'unmatched_product'::text, 'pending_date'::text])))
);


--
-- Name: TABLE forecast_receipt_mapping_review_v1; Type: COMMENT; Schema: private; Owner: -
--

COMMENT ON TABLE private.forecast_receipt_mapping_review_v1 IS 'Defense-only source receipt line review; retains transcription values including unmatched products and uncertain dates. Not a forecasting demand input or an operational sales ledger.';


--
-- Name: order_tracking_links; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.order_tracking_links (
    order_id uuid NOT NULL,
    token uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: password_recovery_challenges; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.password_recovery_challenges (
    id uuid DEFAULT extensions.gen_random_uuid() NOT NULL,
    profile_id bigint NOT NULL,
    channel text NOT NULL,
    code_hash bytea NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    verified_at timestamp with time zone,
    reset_token_hash bytea,
    reset_expires_at timestamp with time zone,
    consumed_at timestamp with time zone,
    CONSTRAINT password_recovery_challenges_channel_check CHECK ((channel = ANY (ARRAY['sms'::text, 'email'::text])))
);


--
-- Name: password_recovery_question_challenges; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.password_recovery_question_challenges (
    id uuid DEFAULT extensions.gen_random_uuid() NOT NULL,
    profile_id bigint NOT NULL,
    first_question_id text NOT NULL,
    second_question_id text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    reset_token_hash bytea,
    reset_expires_at timestamp with time zone,
    consumed_at timestamp with time zone,
    third_question_id text
);


--
-- Name: password_recovery_questions; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.password_recovery_questions (
    profile_id bigint NOT NULL,
    question_id text NOT NULL,
    answer_hash text NOT NULL
);


--
-- Name: restock_forecast_evidence; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.restock_forecast_evidence (
    transaction_id uuid NOT NULL,
    location_id uuid NOT NULL,
    product_id uuid NOT NULL,
    approval_id uuid NOT NULL,
    result_id uuid NOT NULL,
    transaction_at timestamp with time zone NOT NULL,
    result_created_at timestamp with time zone NOT NULL,
    stock_before numeric NOT NULL,
    actual_stock_in numeric NOT NULL,
    payload jsonb NOT NULL,
    supporting_series jsonb NOT NULL,
    captured_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT restock_forecast_evidence_actual_stock_in_check CHECK ((actual_stock_in > (0)::numeric)),
    CONSTRAINT restock_forecast_evidence_check CHECK ((result_created_at < transaction_at)),
    CONSTRAINT restock_forecast_evidence_payload_check CHECK ((jsonb_typeof(payload) = 'object'::text)),
    CONSTRAINT restock_forecast_evidence_stock_before_check CHECK ((stock_before >= (0)::numeric))
);


--
-- Name: sales_reset_archive; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.sales_reset_archive (
    reset_id uuid DEFAULT gen_random_uuid() NOT NULL,
    archived_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    reason text NOT NULL,
    original_orders jsonb NOT NULL,
    original_order_history jsonb NOT NULL,
    original_checkout_movements jsonb NOT NULL,
    original_stock_balances jsonb NOT NULL
);


--
-- Name: simulation_checkout_stock_movements_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.simulation_checkout_stock_movements_v1 (
    transaction_id uuid NOT NULL,
    location_id uuid NOT NULL,
    operation_id text NOT NULL,
    previous_user_id bigint,
    previous_user_name text,
    previous_note text,
    simulated_user_id bigint NOT NULL,
    simulated_user_name text NOT NULL,
    simulated_note text NOT NULL,
    applied_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);


--
-- Name: simulation_completed_order_staff_v1; Type: TABLE; Schema: private; Owner: -
--

CREATE TABLE private.simulation_completed_order_staff_v1 (
    order_id uuid NOT NULL,
    role text NOT NULL,
    previous_id text,
    previous_name text,
    simulated_id text NOT NULL,
    simulated_name text NOT NULL,
    simulated_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT simulation_completed_order_staff_v1_role_check CHECK ((role = ANY (ARRAY['helper'::text, 'bodegero'::text])))
);


--
-- Name: approval_request_realtime_signals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.approval_request_realtime_signals (
    location_id uuid NOT NULL,
    revision bigint DEFAULT 1 NOT NULL,
    changed_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);


--
-- Name: bodegero_loading_clocks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bodegero_loading_clocks (
    order_id uuid NOT NULL,
    location_id uuid NOT NULL,
    bodegero_id bigint NOT NULL,
    assigned_at timestamp with time zone NOT NULL,
    started_at timestamp with time zone,
    paused_at timestamp with time zone,
    paused_seconds numeric DEFAULT 0 NOT NULL,
    finished_at timestamp with time zone,
    CONSTRAINT bodegero_clock_pause_nonnegative CHECK ((paused_seconds >= (0)::numeric))
);


--
-- Name: export_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.export_log (
    id bigint NOT NULL,
    location_id text NOT NULL,
    report_type text NOT NULL,
    period_type text NOT NULL,
    period_key text NOT NULL,
    exported_at timestamp with time zone DEFAULT now() NOT NULL,
    exported_by bigint
);


--
-- Name: export_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.export_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.export_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: forecast_recommendation_receipt_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.forecast_recommendation_receipt_allocations (
    id bigint NOT NULL,
    recommendation_id bigint NOT NULL,
    transaction_history_id_snapshot uuid NOT NULL,
    receipt_created_at_snapshot timestamp with time zone NOT NULL,
    receipt_quantity_snapshot numeric NOT NULL,
    allocated_inventory_quantity numeric NOT NULL,
    receipt_product_id_snapshot uuid NOT NULL,
    receipt_location_id_snapshot uuid NOT NULL,
    receipt_inventory_unit_snapshot text NOT NULL,
    receipt_unit_evidence text NOT NULL,
    receipt_operation_id_snapshot text,
    receipt_operation_scope_snapshot text,
    matched_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    matched_by_profile_id_snapshot bigint NOT NULL,
    matched_by_name_snapshot text NOT NULL,
    CONSTRAINT forecast_recommendation_receipt_identity_check CHECK (((length(btrim(receipt_inventory_unit_snapshot)) > 0) AND (length(btrim(matched_by_name_snapshot)) > 0))),
    CONSTRAINT forecast_recommendation_receipt_quantity_check CHECK (((receipt_quantity_snapshot > (0)::numeric) AND (allocated_inventory_quantity > (0)::numeric) AND (allocated_inventory_quantity <= receipt_quantity_snapshot) AND ((receipt_quantity_snapshot)::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND ((allocated_inventory_quantity)::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])))),
    CONSTRAINT forecast_recommendation_receipt_unit_evidence_check CHECK ((receipt_unit_evidence = ANY (ARRAY['approved_restock_request_snapshot'::text, 'current_product_canonical_unit'::text])))
);


--
-- Name: TABLE forecast_recommendation_receipt_allocations; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.forecast_recommendation_receipt_allocations IS 'Explicit immutable allocations of genuine stock_in receipt snapshots to earlier recommendations; not backorders or forecast accuracy.';


--
-- Name: forecast_recommendation_receipt_allocations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.forecast_recommendation_receipt_allocations ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.forecast_recommendation_receipt_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: forecast_recommendation_reconciliations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.forecast_recommendation_reconciliations (
    id bigint NOT NULL,
    recommendation_id bigint NOT NULL,
    request_id uuid NOT NULL,
    location_id_snapshot uuid NOT NULL,
    confirmed_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    confirmed_by_profile_id_snapshot bigint NOT NULL,
    confirmed_by_name_snapshot text NOT NULL,
    confirmed_no_receipts boolean NOT NULL,
    matched_received_quantity_at_confirmation numeric NOT NULL,
    receipt_count_at_confirmation bigint NOT NULL,
    first_receipt_date_at_confirmation timestamp with time zone,
    last_receipt_date_at_confirmation timestamp with time zone,
    confirmation_note text,
    CONSTRAINT forecast_recommendation_reconcile_actor_check CHECK ((length(btrim(confirmed_by_name_snapshot)) > 0)),
    CONSTRAINT forecast_recommendation_reconcile_quantity_check CHECK (((matched_received_quantity_at_confirmation >= (0)::numeric) AND ((matched_received_quantity_at_confirmation)::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (receipt_count_at_confirmation >= 0))),
    CONSTRAINT forecast_recommendation_reconcile_receipt_state_check CHECK (((confirmed_no_receipts AND (receipt_count_at_confirmation = 0) AND (matched_received_quantity_at_confirmation = (0)::numeric) AND (first_receipt_date_at_confirmation IS NULL) AND (last_receipt_date_at_confirmation IS NULL)) OR ((NOT confirmed_no_receipts) AND (receipt_count_at_confirmation > 0) AND (matched_received_quantity_at_confirmation > (0)::numeric) AND (first_receipt_date_at_confirmation IS NOT NULL) AND (last_receipt_date_at_confirmation IS NOT NULL))))
);


--
-- Name: TABLE forecast_recommendation_reconciliations; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.forecast_recommendation_reconciliations IS 'Explicit owner confirmation that a recommendation-to-receipt comparison is complete.';


--
-- Name: forecast_recommendation_reconciliations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.forecast_recommendation_reconciliations ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.forecast_recommendation_reconciliations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: forecast_recommendation_snapshots; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.forecast_recommendation_snapshots (
    id bigint NOT NULL,
    request_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    location_id_snapshot uuid NOT NULL,
    product_id_snapshot uuid NOT NULL,
    product_name_snapshot text NOT NULL,
    product_sku_snapshot text NOT NULL,
    inventory_unit_snapshot text NOT NULL,
    saved_by_profile_id_snapshot bigint NOT NULL,
    saved_by_name_snapshot text NOT NULL,
    forecast_model text NOT NULL,
    forecast_version text NOT NULL,
    training_history_days integer NOT NULL,
    experimental_model boolean NOT NULL,
    forecast_generated_at timestamp with time zone NOT NULL,
    forecast_source_data_as_of timestamp with time zone NOT NULL,
    planning_horizon_days integer NOT NULL,
    forecast_period_start date NOT NULL,
    forecast_period_end date NOT NULL,
    predicted_demand numeric NOT NULL,
    available_inventory numeric NOT NULL,
    recommended_restock_quantity numeric NOT NULL,
    assumptions jsonb NOT NULL,
    request_payload_sha256 text NOT NULL,
    schema_version text DEFAULT 'stage2.9c-v2'::text NOT NULL,
    CONSTRAINT forecast_recommendation_snapshots_assumptions_check CHECK ((jsonb_typeof(assumptions) = 'array'::text)),
    CONSTRAINT forecast_recommendation_snapshots_hash_check CHECK ((request_payload_sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT forecast_recommendation_snapshots_horizon_check CHECK ((planning_horizon_days = 28)),
    CONSTRAINT forecast_recommendation_snapshots_identity_check CHECK (((length(btrim(product_name_snapshot)) > 0) AND (length(btrim(product_sku_snapshot)) > 0) AND (length(btrim(inventory_unit_snapshot)) > 0) AND (length(btrim(saved_by_name_snapshot)) > 0))),
    CONSTRAINT forecast_recommendation_snapshots_inventory_check CHECK (((available_inventory >= (0)::numeric) AND ((available_inventory)::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])))),
    CONSTRAINT forecast_recommendation_snapshots_model_check CHECK (((forecast_model = 'lightgbm'::text) AND (forecast_version = '1'::text) AND (training_history_days = 365) AND (experimental_model = false))),
    CONSTRAINT forecast_recommendation_snapshots_period_check CHECK ((forecast_period_end = (forecast_period_start + (planning_horizon_days - 1)))),
    CONSTRAINT forecast_recommendation_snapshots_predicted_check CHECK (((predicted_demand >= (0)::numeric) AND ((predicted_demand)::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])))),
    CONSTRAINT forecast_recommendation_snapshots_recommended_check CHECK (((recommended_restock_quantity >= (0)::numeric) AND ((recommended_restock_quantity)::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (recommended_restock_quantity = GREATEST((0)::numeric, ceil((predicted_demand - available_inventory))))))
);


--
-- Name: TABLE forecast_recommendation_snapshots; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.forecast_recommendation_snapshots IS 'Immutable owner-saved demand-minus-stock recommendation snapshots; no external FKs so product deletion does not erase or block history.';


--
-- Name: forecast_recommendation_snapshots_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.forecast_recommendation_snapshots ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.forecast_recommendation_snapshots_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: forecast_replenishment_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.forecast_replenishment_configs (
    product_id uuid NOT NULL,
    location_id uuid NOT NULL,
    supplier_lead_time_days integer,
    review_period_days integer,
    safety_stock numeric,
    minimum_order_quantity numeric,
    supplier_pack_size numeric,
    supplier_order_unit text,
    unit_conversion_factor numeric,
    confirmed_incoming_quantity numeric,
    incoming_quantity_verified boolean DEFAULT false NOT NULL,
    backorder_quantity numeric,
    backorder_quantity_verified boolean DEFAULT false NOT NULL,
    supplier_availability text,
    data_source text NOT NULL,
    source_captured_at timestamp with time zone NOT NULL,
    rationale text,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_by_profile_id bigint NOT NULL,
    CONSTRAINT forecast_replenishment_availability_check CHECK (((supplier_availability IS NULL) OR (supplier_availability = ANY (ARRAY['available'::text, 'unavailable'::text, 'unknown'::text])))),
    CONSTRAINT forecast_replenishment_backorder_check CHECK ((((backorder_quantity IS NULL) AND (NOT backorder_quantity_verified)) OR ((backorder_quantity >= (0)::numeric) AND (backorder_quantity <> 'NaN'::numeric) AND backorder_quantity_verified))),
    CONSTRAINT forecast_replenishment_conversion_check CHECK (((unit_conversion_factor IS NULL) OR ((unit_conversion_factor > (0)::numeric) AND (unit_conversion_factor <> 'NaN'::numeric)))),
    CONSTRAINT forecast_replenishment_conversion_unit_check CHECK (((unit_conversion_factor IS NULL) OR (NULLIF(btrim(supplier_order_unit), ''::text) IS NOT NULL))),
    CONSTRAINT forecast_replenishment_incoming_check CHECK ((((confirmed_incoming_quantity IS NULL) AND (NOT incoming_quantity_verified)) OR ((confirmed_incoming_quantity >= (0)::numeric) AND (confirmed_incoming_quantity <> 'NaN'::numeric) AND incoming_quantity_verified))),
    CONSTRAINT forecast_replenishment_lead_time_check CHECK (((supplier_lead_time_days IS NULL) OR ((supplier_lead_time_days >= 0) AND (supplier_lead_time_days <= 3650)))),
    CONSTRAINT forecast_replenishment_moq_check CHECK (((minimum_order_quantity IS NULL) OR ((minimum_order_quantity >= (0)::numeric) AND (minimum_order_quantity <> 'NaN'::numeric)))),
    CONSTRAINT forecast_replenishment_pack_size_check CHECK (((supplier_pack_size IS NULL) OR ((supplier_pack_size > (0)::numeric) AND (supplier_pack_size <> 'NaN'::numeric)))),
    CONSTRAINT forecast_replenishment_rationale_check CHECK (((data_source <> 'admin_estimate'::text) OR (NULLIF(btrim(rationale), ''::text) IS NOT NULL))),
    CONSTRAINT forecast_replenishment_review_period_check CHECK (((review_period_days IS NULL) OR ((review_period_days >= 0) AND (review_period_days <= 365)))),
    CONSTRAINT forecast_replenishment_safety_stock_check CHECK (((safety_stock IS NULL) OR ((safety_stock >= (0)::numeric) AND (safety_stock <> 'NaN'::numeric)))),
    CONSTRAINT forecast_replenishment_source_check CHECK ((data_source = ANY (ARRAY['admin_estimate'::text, 'verified_record'::text])))
);


--
-- Name: locations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.locations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    location_name text NOT NULL,
    store_key text NOT NULL,
    address text,
    created_at timestamp with time zone DEFAULT now(),
    layout_data jsonb
);


--
-- Name: measurements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.measurements (
    id bigint NOT NULL,
    name text NOT NULL,
    symbol text NOT NULL
);


--
-- Name: measurements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.measurements ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.measurements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: notification_reads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_reads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    notification_id uuid NOT NULL,
    user_id text NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    read_at timestamp with time zone,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone
);


--
-- Name: notification_realtime_signals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_realtime_signals (
    id boolean DEFAULT true NOT NULL,
    revision bigint DEFAULT 0 NOT NULL,
    changed_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT notification_realtime_signals_one_row CHECK (id)
);


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    location_id text NOT NULL,
    target_roles text[] DEFAULT '{}'::text[] NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    type text NOT NULL,
    priority text NOT NULL,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    is_resolved boolean DEFAULT false NOT NULL,
    resolved_at timestamp with time zone,
    lifecycle_key text
);


--
-- Name: order_heavy_scans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_heavy_scans (
    order_id uuid NOT NULL,
    product_id uuid NOT NULL,
    bodegero_id bigint NOT NULL,
    scanned_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: order_history_realtime_signals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_history_realtime_signals (
    location_id uuid NOT NULL,
    revision bigint DEFAULT 1 NOT NULL,
    changed_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);


--
-- Name: order_loading_proofs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_loading_proofs (
    order_id uuid NOT NULL,
    location_id uuid NOT NULL,
    bodegero_id bigint NOT NULL,
    truck_plate text NOT NULL,
    loaded_quantities jsonb NOT NULL,
    photo_jpeg bytea NOT NULL,
    captured_at timestamp with time zone DEFAULT now() NOT NULL,
    truck_photo_jpeg bytea
);


--
-- Name: product_forecasts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_forecasts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_name text NOT NULL,
    forecast_type text NOT NULL,
    predicted_demand numeric NOT NULL,
    lower_bound numeric NOT NULL,
    upper_bound numeric NOT NULL,
    trend text DEFAULT 'Stable'::text,
    calculated_at timestamp with time zone DEFAULT now()
);


--
-- Name: profile_session_realtime_signals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_session_realtime_signals (
    id boolean DEFAULT true NOT NULL,
    revision bigint DEFAULT 0 NOT NULL,
    changed_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT profile_session_realtime_signals_one_row CHECK (id)
);


--
-- Name: profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profiles (
    id bigint NOT NULL,
    name text NOT NULL,
    username text NOT NULL,
    password text NOT NULL,
    role text DEFAULT 'staff'::text,
    created_at timestamp with time zone DEFAULT now(),
    location_id uuid,
    email text,
    phone text,
    address text,
    must_change_password boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    cashier_discount_limit_pct numeric,
    CONSTRAINT profiles_cashier_discount_limit_check CHECK (((cashier_discount_limit_pct IS NULL) OR ((cashier_discount_limit_pct >= (0)::numeric) AND (cashier_discount_limit_pct <= (100)::numeric)))),
    CONSTRAINT profiles_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'staff'::text, 'helper'::text, 'bodegero'::text])))
);


--
-- Name: profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.profiles ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profiles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: staff_presence; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staff_presence (
    user_id text NOT NULL,
    user_name text NOT NULL,
    user_role text NOT NULL,
    location_id text NOT NULL,
    is_online boolean DEFAULT false NOT NULL,
    current_module text,
    logged_in_at timestamp with time zone,
    last_seen_at timestamp with time zone,
    logged_out_at timestamp with time zone
);


--
-- Name: staff_presence_realtime_signals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staff_presence_realtime_signals (
    id boolean DEFAULT true NOT NULL,
    revision bigint DEFAULT 0 NOT NULL,
    changed_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT staff_presence_realtime_signals_one_row CHECK (id)
);


--
-- Name: staff_session_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staff_session_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id text NOT NULL,
    user_name text NOT NULL,
    user_role text NOT NULL,
    location_id text NOT NULL,
    login_at timestamp with time zone DEFAULT now() NOT NULL,
    logout_at timestamp with time zone,
    logout_reason text,
    blocked_by_store_hours boolean DEFAULT false NOT NULL,
    block_reason text
);


--
-- Name: stock_notification_states; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_notification_states (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    location_id text NOT NULL,
    item_id text NOT NULL,
    last_status text DEFAULT 'ok'::text NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: store_access_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.store_access_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    location_id text NOT NULL,
    opening_time time without time zone DEFAULT '08:00:00'::time without time zone NOT NULL,
    closing_time time without time zone DEFAULT '21:00:00'::time without time zone NOT NULL,
    staff_access_before_minutes integer DEFAULT 30 NOT NULL,
    staff_access_after_minutes integer DEFAULT 30 NOT NULL,
    restrict_staff_login boolean DEFAULT true NOT NULL,
    allow_admin_anytime boolean DEFAULT true NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    weekly_hours jsonb DEFAULT '{}'::jsonb NOT NULL
);


--
-- Name: store_map; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.store_map (
    id integer DEFAULT 1 NOT NULL,
    layout_data jsonb DEFAULT '[]'::jsonb NOT NULL
);


--
-- Name: store_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.store_settings (
    id integer NOT NULL,
    gcash_qr_url text DEFAULT ''::text,
    location_id uuid,
    cashier_auto_approved_discount_limit_pct numeric DEFAULT 10 NOT NULL,
    auto_assign_orders boolean DEFAULT true NOT NULL,
    max_active_orders_per_helper integer DEFAULT 3 NOT NULL,
    gcash_enabled boolean DEFAULT true NOT NULL,
    gcash_account_name text DEFAULT ''::text NOT NULL,
    gcash_number text DEFAULT ''::text NOT NULL,
    gcash_merchant_id text DEFAULT ''::text NOT NULL,
    max_approved_discount_pct numeric DEFAULT 25 NOT NULL,
    gcash_alt_account_name text DEFAULT ''::text NOT NULL,
    gcash_alt_number text DEFAULT ''::text NOT NULL,
    gcash_alt_qr_url text DEFAULT ''::text NOT NULL,
    CONSTRAINT store_settings_cashier_discount_limit_check CHECK (((cashier_auto_approved_discount_limit_pct >= (0)::numeric) AND (cashier_auto_approved_discount_limit_pct <= (100)::numeric))),
    CONSTRAINT store_settings_gcash_always_enabled_check CHECK ((gcash_enabled = true)),
    CONSTRAINT store_settings_max_active_orders_check CHECK (((max_active_orders_per_helper >= 1) AND (max_active_orders_per_helper <= 20))),
    CONSTRAINT store_settings_max_approved_discount_check CHECK (((max_approved_discount_pct >= (0)::numeric) AND (max_approved_discount_pct <= (100)::numeric)))
);


--
-- Name: store_settings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.store_settings ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.store_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: threshold; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.threshold (
    id bigint NOT NULL,
    critical real NOT NULL,
    low_stock real NOT NULL
);


--
-- Name: threshold_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.threshold ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.threshold_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: transaction_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.transaction_history (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    product_id uuid,
    user_id bigint,
    user_name text,
    transaction_type text,
    quantity_change numeric,
    new_quantity numeric,
    location_id uuid,
    note text,
    operation_id text,
    operation_scope text
);


--
-- Name: app_sessions app_sessions_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.app_sessions
    ADD CONSTRAINT app_sessions_pkey PRIMARY KEY (token_hash);


--
-- Name: approval_evidence_uploads approval_evidence_uploads_operation_key; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.approval_evidence_uploads
    ADD CONSTRAINT approval_evidence_uploads_operation_key UNIQUE (location_id, requested_by_id, operation_id);


--
-- Name: approval_evidence_uploads approval_evidence_uploads_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.approval_evidence_uploads
    ADD CONSTRAINT approval_evidence_uploads_pkey PRIMARY KEY (id);


--
-- Name: approval_evidence_uploads approval_evidence_uploads_storage_path_key; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.approval_evidence_uploads
    ADD CONSTRAINT approval_evidence_uploads_storage_path_key UNIQUE (storage_path);


--
-- Name: auth_rate_limits auth_rate_limits_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.auth_rate_limits
    ADD CONSTRAINT auth_rate_limits_pkey PRIMARY KEY (action_type, subject_key_hash);


--
-- Name: demo_workflow_revision_audit demo_workflow_revision_audit_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.demo_workflow_revision_audit
    ADD CONSTRAINT demo_workflow_revision_audit_pkey PRIMARY KEY (order_id);


--
-- Name: forecast_defense_actual_snapshots_v1 forecast_defense_actual_snapshots_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_actual_snapshots_v1
    ADD CONSTRAINT forecast_defense_actual_snapshots_v1_pkey PRIMARY KEY (run_key, verified_days);


--
-- Name: forecast_defense_checkout_repair_v1 forecast_defense_checkout_repair_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_checkout_repair_v1
    ADD CONSTRAINT forecast_defense_checkout_repair_v1_pkey PRIMARY KEY (movement_id);


--
-- Name: forecast_defense_evaluation_manifest_v1 forecast_defense_evaluation_manifest_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_evaluation_manifest_v1
    ADD CONSTRAINT forecast_defense_evaluation_manifest_v1_pkey PRIMARY KEY (run_key);


--
-- Name: forecast_defense_frozen_payload_v1 forecast_defense_frozen_payload_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_frozen_payload_v1
    ADD CONSTRAINT forecast_defense_frozen_payload_v1_pkey PRIMARY KEY (run_key);


--
-- Name: forecast_defense_inventory_reconciliation_v1 forecast_defense_inventory_reconciliation_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_inventory_reconciliation_v1
    ADD CONSTRAINT forecast_defense_inventory_reconciliation_v1_pkey PRIMARY KEY (location_id, product_id);


--
-- Name: forecast_defense_preliminary_payload_v1 forecast_defense_preliminary_payload_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_preliminary_payload_v1
    ADD CONSTRAINT forecast_defense_preliminary_payload_v1_pkey PRIMARY KEY (run_key);


--
-- Name: forecast_execution_results forecast_execution_results_job_id_key; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_execution_results
    ADD CONSTRAINT forecast_execution_results_job_id_key UNIQUE (job_id);


--
-- Name: forecast_execution_results forecast_execution_results_logical_identity_uq; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_execution_results
    ADD CONSTRAINT forecast_execution_results_logical_identity_uq UNIQUE (location_id, product_id, requested_model_key, requested_model_version, requested_model_config_digest, requested_implementation_digest, horizon_days, history_window_days, as_of_at, as_of_business_date, sales_revision, product_revision, request_input_digest);


--
-- Name: forecast_execution_results forecast_execution_results_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_execution_results
    ADD CONSTRAINT forecast_execution_results_pkey PRIMARY KEY (id);


--
-- Name: forecast_input_revisions forecast_input_revisions_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_input_revisions
    ADD CONSTRAINT forecast_input_revisions_pkey PRIMARY KEY (location_id, product_id);


--
-- Name: forecast_jobs forecast_jobs_location_idempotency_uq; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_location_idempotency_uq UNIQUE (location_id, idempotency_key);


--
-- Name: forecast_jobs forecast_jobs_logical_identity_uq; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_logical_identity_uq UNIQUE (location_id, product_id, requested_model_key, requested_model_version, requested_model_config_digest, requested_implementation_digest, horizon_days, history_window_days, as_of_at, as_of_business_date, sales_revision, product_revision, request_input_digest, recovery_generation);


--
-- Name: forecast_jobs forecast_jobs_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_pkey PRIMARY KEY (id);


--
-- Name: forecast_jobs forecast_jobs_recovery_approval_uq; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_recovery_approval_uq UNIQUE (recovery_approval_id);


--
-- Name: forecast_jobs forecast_jobs_recovery_parent_uq; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_recovery_parent_uq UNIQUE (recovery_parent_id);


--
-- Name: forecast_receipt_mapping_review_v1 forecast_receipt_mapping_revi_location_id_source_workbook_s_key; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_receipt_mapping_review_v1
    ADD CONSTRAINT forecast_receipt_mapping_revi_location_id_source_workbook_s_key UNIQUE (location_id, source_workbook, source_sheet, source_row);


--
-- Name: forecast_receipt_mapping_review_v1 forecast_receipt_mapping_review_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_receipt_mapping_review_v1
    ADD CONSTRAINT forecast_receipt_mapping_review_v1_pkey PRIMARY KEY (location_id, receipt_date, receipt_number, line_number);


--
-- Name: forecast_receipt_staging forecast_receipt_staging_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_receipt_staging
    ADD CONSTRAINT forecast_receipt_staging_pkey PRIMARY KEY (location_id, receipt_date, receipt_number, line_number);


--
-- Name: order_tracking_links order_tracking_links_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.order_tracking_links
    ADD CONSTRAINT order_tracking_links_pkey PRIMARY KEY (order_id);


--
-- Name: order_tracking_links order_tracking_links_token_key; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.order_tracking_links
    ADD CONSTRAINT order_tracking_links_token_key UNIQUE (token);


--
-- Name: password_recovery_challenges password_recovery_challenges_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.password_recovery_challenges
    ADD CONSTRAINT password_recovery_challenges_pkey PRIMARY KEY (id);


--
-- Name: password_recovery_question_challenges password_recovery_question_challenges_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.password_recovery_question_challenges
    ADD CONSTRAINT password_recovery_question_challenges_pkey PRIMARY KEY (id);


--
-- Name: password_recovery_questions password_recovery_questions_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.password_recovery_questions
    ADD CONSTRAINT password_recovery_questions_pkey PRIMARY KEY (profile_id, question_id);


--
-- Name: restock_forecast_evidence restock_forecast_evidence_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.restock_forecast_evidence
    ADD CONSTRAINT restock_forecast_evidence_pkey PRIMARY KEY (transaction_id);


--
-- Name: sales_reset_archive sales_reset_archive_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.sales_reset_archive
    ADD CONSTRAINT sales_reset_archive_pkey PRIMARY KEY (reset_id);


--
-- Name: simulation_checkout_stock_movements_v1 simulation_checkout_stock_movements_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.simulation_checkout_stock_movements_v1
    ADD CONSTRAINT simulation_checkout_stock_movements_v1_pkey PRIMARY KEY (transaction_id);


--
-- Name: simulation_completed_order_staff_v1 simulation_completed_order_staff_v1_pkey; Type: CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.simulation_completed_order_staff_v1
    ADD CONSTRAINT simulation_completed_order_staff_v1_pkey PRIMARY KEY (order_id, role);


--
-- Name: approval_request_realtime_signals approval_request_realtime_signals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_request_realtime_signals
    ADD CONSTRAINT approval_request_realtime_signals_pkey PRIMARY KEY (location_id);


--
-- Name: approval_requests approval_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_pkey PRIMARY KEY (id);


--
-- Name: bodegero_loading_clocks bodegero_loading_clocks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bodegero_loading_clocks
    ADD CONSTRAINT bodegero_loading_clocks_pkey PRIMARY KEY (order_id);


--
-- Name: export_log export_log_location_id_report_type_period_type_period_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_log
    ADD CONSTRAINT export_log_location_id_report_type_period_type_period_key_key UNIQUE (location_id, report_type, period_type, period_key);


--
-- Name: export_log export_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_log
    ADD CONSTRAINT export_log_pkey PRIMARY KEY (id);


--
-- Name: forecast_recommendation_receipt_allocations forecast_recommendation_receipt_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_receipt_allocations
    ADD CONSTRAINT forecast_recommendation_receipt_allocations_pkey PRIMARY KEY (id);


--
-- Name: forecast_recommendation_receipt_allocations forecast_recommendation_receipt_pair_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_receipt_allocations
    ADD CONSTRAINT forecast_recommendation_receipt_pair_unique UNIQUE (recommendation_id, transaction_history_id_snapshot);


--
-- Name: forecast_recommendation_reconciliations forecast_recommendation_reconcile_request_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_reconciliations
    ADD CONSTRAINT forecast_recommendation_reconcile_request_unique UNIQUE (location_id_snapshot, request_id);


--
-- Name: forecast_recommendation_reconciliations forecast_recommendation_reconciliations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_reconciliations
    ADD CONSTRAINT forecast_recommendation_reconciliations_pkey PRIMARY KEY (id);


--
-- Name: forecast_recommendation_reconciliations forecast_recommendation_reconciliations_recommendation_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_reconciliations
    ADD CONSTRAINT forecast_recommendation_reconciliations_recommendation_id_key UNIQUE (recommendation_id);


--
-- Name: forecast_recommendation_snapshots forecast_recommendation_snapshots_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_snapshots
    ADD CONSTRAINT forecast_recommendation_snapshots_pkey PRIMARY KEY (id);


--
-- Name: forecast_recommendation_snapshots forecast_recommendation_snapshots_request_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_snapshots
    ADD CONSTRAINT forecast_recommendation_snapshots_request_unique UNIQUE (location_id_snapshot, request_id);


--
-- Name: forecast_replenishment_configs forecast_replenishment_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_replenishment_configs
    ADD CONSTRAINT forecast_replenishment_configs_pkey PRIMARY KEY (product_id, location_id);


--
-- Name: locations locations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.locations
    ADD CONSTRAINT locations_pkey PRIMARY KEY (id);


--
-- Name: locations locations_store_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.locations
    ADD CONSTRAINT locations_store_key_key UNIQUE (store_key);


--
-- Name: measurements measurements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.measurements
    ADD CONSTRAINT measurements_pkey PRIMARY KEY (id);


--
-- Name: notification_reads notification_reads_notification_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_reads
    ADD CONSTRAINT notification_reads_notification_id_user_id_key UNIQUE (notification_id, user_id);


--
-- Name: notification_reads notification_reads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_reads
    ADD CONSTRAINT notification_reads_pkey PRIMARY KEY (id);


--
-- Name: notification_realtime_signals notification_realtime_signals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_realtime_signals
    ADD CONSTRAINT notification_realtime_signals_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: order_heavy_scans order_heavy_scans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_heavy_scans
    ADD CONSTRAINT order_heavy_scans_pkey PRIMARY KEY (order_id, product_id);


--
-- Name: order_history order_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_history
    ADD CONSTRAINT order_history_pkey PRIMARY KEY (order_id);


--
-- Name: order_history_realtime_signals order_history_realtime_signals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_history_realtime_signals
    ADD CONSTRAINT order_history_realtime_signals_pkey PRIMARY KEY (location_id);


--
-- Name: order_loading_proofs order_loading_proofs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_loading_proofs
    ADD CONSTRAINT order_loading_proofs_pkey PRIMARY KEY (order_id);


--
-- Name: orders orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (id);


--
-- Name: product_forecasts product_forecasts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_forecasts
    ADD CONSTRAINT product_forecasts_pkey PRIMARY KEY (id);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);


--
-- Name: products products_sku_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_sku_key UNIQUE (sku);


--
-- Name: profile_session_realtime_signals profile_session_realtime_signals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_session_realtime_signals
    ADD CONSTRAINT profile_session_realtime_signals_pkey PRIMARY KEY (id);


--
-- Name: profiles profiles_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_email_key UNIQUE (email);


--
-- Name: profiles profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);


--
-- Name: profiles profiles_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_username_key UNIQUE (username);


--
-- Name: staff_presence staff_presence_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff_presence
    ADD CONSTRAINT staff_presence_pkey PRIMARY KEY (user_id);


--
-- Name: staff_presence_realtime_signals staff_presence_realtime_signals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff_presence_realtime_signals
    ADD CONSTRAINT staff_presence_realtime_signals_pkey PRIMARY KEY (id);


--
-- Name: staff_session_logs staff_session_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff_session_logs
    ADD CONSTRAINT staff_session_logs_pkey PRIMARY KEY (id);


--
-- Name: stock_notification_states stock_notification_states_location_id_item_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_notification_states
    ADD CONSTRAINT stock_notification_states_location_id_item_id_key UNIQUE (location_id, item_id);


--
-- Name: stock_notification_states stock_notification_states_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_notification_states
    ADD CONSTRAINT stock_notification_states_pkey PRIMARY KEY (id);


--
-- Name: store_access_settings store_access_settings_location_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_access_settings
    ADD CONSTRAINT store_access_settings_location_id_key UNIQUE (location_id);


--
-- Name: store_access_settings store_access_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_access_settings
    ADD CONSTRAINT store_access_settings_pkey PRIMARY KEY (id);


--
-- Name: store_map store_map_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_map
    ADD CONSTRAINT store_map_pkey PRIMARY KEY (id);


--
-- Name: store_settings store_settings_location_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_settings
    ADD CONSTRAINT store_settings_location_id_key UNIQUE (location_id);


--
-- Name: store_settings store_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_settings
    ADD CONSTRAINT store_settings_pkey PRIMARY KEY (id);


--
-- Name: threshold threshold_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.threshold
    ADD CONSTRAINT threshold_pkey PRIMARY KEY (id);


--
-- Name: transaction_history transaction_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transaction_history
    ADD CONSTRAINT transaction_history_pkey PRIMARY KEY (id);


--
-- Name: app_sessions_profile_active_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX app_sessions_profile_active_idx ON private.app_sessions USING btree (profile_id, expires_at DESC) WHERE (revoked_at IS NULL);


--
-- Name: auth_rate_limits_last_attempt_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX auth_rate_limits_last_attempt_idx ON private.auth_rate_limits USING btree (last_attempt_at);


--
-- Name: forecast_execution_results_lookup_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX forecast_execution_results_lookup_idx ON private.forecast_execution_results USING btree (location_id, product_id, requested_model_key, horizon_days, as_of_business_date DESC, created_at DESC);


--
-- Name: forecast_initial_pending_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX forecast_initial_pending_idx ON private.forecast_input_revisions USING btree (location_id, product_id) WHERE initial_forecast_pending;


--
-- Name: forecast_jobs_claim_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX forecast_jobs_claim_idx ON private.forecast_jobs USING btree (priority DESC, available_at, created_at) WHERE (status = 'queued'::text);


--
-- Name: forecast_jobs_expired_lease_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX forecast_jobs_expired_lease_idx ON private.forecast_jobs USING btree (lease_expires_at) WHERE (status = 'running'::text);


--
-- Name: forecast_jobs_product_status_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX forecast_jobs_product_status_idx ON private.forecast_jobs USING btree (location_id, product_id, status, created_at DESC);


--
-- Name: password_recovery_profile_created_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX password_recovery_profile_created_idx ON private.password_recovery_challenges USING btree (profile_id, created_at DESC);


--
-- Name: password_recovery_question_challenges_profile_idx; Type: INDEX; Schema: private; Owner: -
--

CREATE INDEX password_recovery_question_challenges_profile_idx ON private.password_recovery_question_challenges USING btree (profile_id, created_at DESC);


--
-- Name: approval_requests_discount_active_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX approval_requests_discount_active_unique ON public.approval_requests USING btree (location_id, requested_by_id, checkout_token, cart_fingerprint) WHERE ((request_type = 'discount'::text) AND (status = ANY (ARRAY['pending'::text, 'approved'::text])) AND (used_at IS NULL));


--
-- Name: approval_requests_location_status_requested_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX approval_requests_location_status_requested_idx ON public.approval_requests USING btree (location_id, status, requested_at DESC, id DESC);


--
-- Name: approval_requests_requester_requested_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX approval_requests_requester_requested_idx ON public.approval_requests USING btree (location_id, requested_by_id, requested_at DESC);


--
-- Name: approval_requests_stock_pending_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX approval_requests_stock_pending_unique ON public.approval_requests USING btree (location_id, product_id, request_type) WHERE ((request_type = ANY (ARRAY['restock'::text, 'write_off'::text])) AND (status = 'pending'::text));


--
-- Name: approval_requests_submission_operation_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX approval_requests_submission_operation_unique ON public.approval_requests USING btree (submission_operation_id) WHERE (submission_operation_id IS NOT NULL);


--
-- Name: approval_requests_transaction_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX approval_requests_transaction_id_idx ON public.approval_requests USING btree (location_id, transaction_id) WHERE (transaction_id IS NOT NULL);


--
-- Name: bodegero_loading_clocks_staff_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bodegero_loading_clocks_staff_idx ON public.bodegero_loading_clocks USING btree (location_id, bodegero_id, assigned_at);


--
-- Name: forecast_recommendation_receipts_recommendation_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX forecast_recommendation_receipts_recommendation_idx ON public.forecast_recommendation_receipt_allocations USING btree (recommendation_id, receipt_created_at_snapshot, id);


--
-- Name: forecast_recommendation_receipts_transaction_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX forecast_recommendation_receipts_transaction_idx ON public.forecast_recommendation_receipt_allocations USING btree (transaction_history_id_snapshot);


--
-- Name: forecast_recommendation_snapshots_product_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX forecast_recommendation_snapshots_product_created_idx ON public.forecast_recommendation_snapshots USING btree (location_id_snapshot, product_id_snapshot, created_at DESC, id DESC);


--
-- Name: forecast_replenishment_configs_location_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX forecast_replenishment_configs_location_idx ON public.forecast_replenishment_configs USING btree (location_id, product_id);


--
-- Name: idx_forecast_lookup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_forecast_lookup ON public.product_forecasts USING btree (product_name, forecast_type);


--
-- Name: idx_notifications_resolved; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_resolved ON public.notifications USING btree (is_resolved);


--
-- Name: idx_orders_assigned_helper_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_orders_assigned_helper_id ON public.orders USING btree (assigned_helper_id);


--
-- Name: idx_orders_completed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_orders_completed_by_id ON public.orders USING btree (completed_by_id);


--
-- Name: idx_orders_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_orders_created_by_id ON public.orders USING btree (created_by_id);


--
-- Name: idx_orders_prepared_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_orders_prepared_by_id ON public.orders USING btree (prepared_by_id);


--
-- Name: idx_staff_presence_last_seen; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staff_presence_last_seen ON public.staff_presence USING btree (last_seen_at);


--
-- Name: idx_staff_presence_location; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staff_presence_location ON public.staff_presence USING btree (location_id);


--
-- Name: idx_staff_presence_role; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staff_presence_role ON public.staff_presence USING btree (user_role);


--
-- Name: idx_staff_session_logs_location; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staff_session_logs_location ON public.staff_session_logs USING btree (location_id);


--
-- Name: idx_staff_session_logs_login; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staff_session_logs_login ON public.staff_session_logs USING btree (login_at);


--
-- Name: idx_staff_session_logs_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staff_session_logs_user ON public.staff_session_logs USING btree (user_id);


--
-- Name: idx_stock_notification_states_item; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_notification_states_item ON public.stock_notification_states USING btree (item_id);


--
-- Name: idx_stock_notification_states_location; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_notification_states_location ON public.stock_notification_states USING btree (location_id);


--
-- Name: idx_store_access_settings_location; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_store_access_settings_location ON public.store_access_settings USING btree (location_id);


--
-- Name: notifications_active_lifecycle_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX notifications_active_lifecycle_unique ON public.notifications USING btree (location_id, lifecycle_key) WHERE ((lifecycle_key IS NOT NULL) AND (is_resolved = false));


--
-- Name: order_history_assigned_helper_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_assigned_helper_idx ON public.order_history USING btree (location_id, assigned_helper_id);


--
-- Name: order_history_cancelled_actor_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_cancelled_actor_idx ON public.order_history USING btree (location_id, cancelled_by_id);


--
-- Name: order_history_cashier_period_v1_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_cashier_period_v1_idx ON public.order_history USING btree (location_id, completed_at, completed_by_id) WHERE ((completed_at IS NOT NULL) AND (completed_by_id IS NOT NULL));


--
-- Name: order_history_completed_actor_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_completed_actor_idx ON public.order_history USING btree (location_id, completed_by_id);


--
-- Name: order_history_created_actor_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_created_actor_idx ON public.order_history USING btree (location_id, created_by_id);


--
-- Name: order_history_event_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_event_idx ON public.order_history USING btree (location_id, COALESCE(completed_at, prepared_at, created_at) DESC, order_id DESC);


--
-- Name: order_history_helper_period_v1_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_helper_period_v1_idx ON public.order_history USING btree (location_id, prepared_at, prepared_by_id) WHERE ((prepared_at IS NOT NULL) AND (prepared_by_id IS NOT NULL));


--
-- Name: order_history_prepared_helper_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_prepared_helper_idx ON public.order_history USING btree (location_id, prepared_by_id);


--
-- Name: order_history_returned_actor_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX order_history_returned_actor_idx ON public.order_history USING btree (location_id, returned_by_id);


--
-- Name: orders_analytics_period_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX orders_analytics_period_idx ON public.orders USING btree (location_id, created_at DESC) INCLUDE (status, total_amount);


--
-- Name: orders_bodegero_pending_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX orders_bodegero_pending_idx ON public.orders USING btree (location_id, assigned_bodegero_id) WHERE (status = ANY (ARRAY['pending'::text, 'solo_picking'::text]));


--
-- Name: orders_checkout_operation_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX orders_checkout_operation_unique ON public.orders USING btree (checkout_operation_id) WHERE (checkout_operation_id IS NOT NULL);


--
-- Name: orders_completed_gcash_reference_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX orders_completed_gcash_reference_unique ON public.orders USING btree (location_id, lower(TRIM(BOTH FROM payment_reference))) WHERE ((status = 'completed'::text) AND (lower(TRIM(BOTH FROM payment_mode)) = 'gcash'::text) AND (payment_reference IS NOT NULL) AND (TRIM(BOTH FROM payment_reference) <> ''::text));


--
-- Name: orders_discount_approval_request_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX orders_discount_approval_request_unique ON public.orders USING btree (discount_approval_request_id) WHERE (discount_approval_request_id IS NOT NULL);


--
-- Name: orders_gcash_destination_history_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX orders_gcash_destination_history_idx ON public.orders USING btree (location_id, gcash_destination_slot, completed_at DESC) WHERE ((status = 'completed'::text) AND (lower(TRIM(BOTH FROM payment_mode)) = 'gcash'::text));


--
-- Name: orders_helper_current_workload_v1_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX orders_helper_current_workload_v1_idx ON public.orders USING btree (location_id, assigned_helper_id) WHERE ((status = 'pending'::text) AND (assigned_helper_id IS NOT NULL));


--
-- Name: orders_history_event_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX orders_history_event_idx ON public.orders USING btree (location_id, COALESCE(completed_at, prepared_at, created_at) DESC, id DESC);


--
-- Name: products_create_operation_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX products_create_operation_unique ON public.products USING btree (create_operation_id) WHERE (create_operation_id IS NOT NULL);


--
-- Name: products_forecast_scope_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX products_forecast_scope_uq ON public.products USING btree (id, location_id);


--
-- Name: transaction_history_checkout_analytics_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX transaction_history_checkout_analytics_idx ON public.transaction_history USING btree (location_id, product_id, created_at DESC) INCLUDE (quantity_change) WHERE (transaction_type = 'checkout'::text);


--
-- Name: transaction_history_inventory_adjustment_operation_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX transaction_history_inventory_adjustment_operation_unique ON public.transaction_history USING btree (operation_id) WHERE ((operation_scope = 'inventory_adjustment'::text) AND (operation_id IS NOT NULL));


--
-- Name: transaction_history_location_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX transaction_history_location_created_idx ON public.transaction_history USING btree (location_id, created_at DESC, id DESC);


--
-- Name: transaction_history_operation_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX transaction_history_operation_unique ON public.transaction_history USING btree (location_id, operation_id, product_id, transaction_type) WHERE (operation_id IS NOT NULL);


--
-- Name: transaction_history_restock_actor_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX transaction_history_restock_actor_idx ON public.transaction_history USING btree (location_id, ((user_id)::text), transaction_type, created_at DESC, id DESC);


--
-- Name: forecast_jobs acknowledge_initial_forecast_v1; Type: TRIGGER; Schema: private; Owner: -
--

CREATE TRIGGER acknowledge_initial_forecast_v1 AFTER INSERT ON private.forecast_jobs FOR EACH ROW EXECUTE FUNCTION private.acknowledge_initial_forecast_v1();


--
-- Name: forecast_execution_results forecast_execution_results_immutable_v1; Type: TRIGGER; Schema: private; Owner: -
--

CREATE TRIGGER forecast_execution_results_immutable_v1 BEFORE DELETE OR UPDATE ON private.forecast_execution_results FOR EACH ROW EXECUTE FUNCTION private.protect_forecast_execution_result_v1();


--
-- Name: forecast_execution_results forecast_execution_results_validate_v1; Type: TRIGGER; Schema: private; Owner: -
--

CREATE TRIGGER forecast_execution_results_validate_v1 BEFORE INSERT ON private.forecast_execution_results FOR EACH ROW EXECUTE FUNCTION private.validate_forecast_execution_result_v1();


--
-- Name: forecast_jobs forecast_jobs_recovery_guard; Type: TRIGGER; Schema: private; Owner: -
--

CREATE TRIGGER forecast_jobs_recovery_guard BEFORE INSERT OR UPDATE ON private.forecast_jobs FOR EACH ROW EXECUTE FUNCTION private.guard_forecast_recovery_v1();


--
-- Name: forecast_jobs forecast_jobs_require_result_v1; Type: TRIGGER; Schema: private; Owner: -
--

CREATE CONSTRAINT TRIGGER forecast_jobs_require_result_v1 AFTER INSERT OR UPDATE ON private.forecast_jobs DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.assert_successful_forecast_job_has_result_v1();


--
-- Name: restock_forecast_evidence restock_evidence_immutable; Type: TRIGGER; Schema: private; Owner: -
--

CREATE TRIGGER restock_evidence_immutable BEFORE DELETE OR UPDATE ON private.restock_forecast_evidence FOR EACH ROW EXECUTE FUNCTION private.reject_restock_evidence_mutation_v1();


--
-- Name: restock_forecast_evidence restock_evidence_no_truncate; Type: TRIGGER; Schema: private; Owner: -
--

CREATE TRIGGER restock_evidence_no_truncate BEFORE TRUNCATE ON private.restock_forecast_evidence FOR EACH STATEMENT EXECUTE FUNCTION private.reject_restock_evidence_mutation_v1();


--
-- Name: approval_requests approval_request_signal_realtime_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER approval_request_signal_realtime_v1 AFTER INSERT OR DELETE OR UPDATE ON public.approval_requests FOR EACH ROW EXECUTE FUNCTION public.signal_approval_request_change_v1();


--
-- Name: forecast_recommendation_receipt_allocations forecast_recommendation_receipts_immutable_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER forecast_recommendation_receipts_immutable_v1 BEFORE DELETE OR UPDATE ON public.forecast_recommendation_receipt_allocations FOR EACH ROW EXECUTE FUNCTION private.reject_forecast_recommendation_mutation_v1();


--
-- Name: forecast_recommendation_reconciliations forecast_recommendation_reconciliations_immutable_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER forecast_recommendation_reconciliations_immutable_v1 BEFORE DELETE OR UPDATE ON public.forecast_recommendation_reconciliations FOR EACH ROW EXECUTE FUNCTION private.reject_forecast_recommendation_mutation_v1();


--
-- Name: forecast_recommendation_snapshots forecast_recommendation_snapshots_immutable_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER forecast_recommendation_snapshots_immutable_v1 BEFORE DELETE OR UPDATE ON public.forecast_recommendation_snapshots FOR EACH ROW EXECUTE FUNCTION private.reject_forecast_recommendation_mutation_v1();


--
-- Name: notification_reads notification_reads_signal_realtime_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER notification_reads_signal_realtime_v1 AFTER INSERT OR DELETE OR UPDATE ON public.notification_reads FOR EACH ROW EXECUTE FUNCTION public.signal_notification_change_v1();


--
-- Name: notifications notifications_signal_realtime_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER notifications_signal_realtime_v1 AFTER INSERT OR DELETE OR UPDATE ON public.notifications FOR EACH ROW EXECUTE FUNCTION public.signal_notification_change_v1();


--
-- Name: order_history order_history_forecast_demand_revision_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER order_history_forecast_demand_revision_v1 AFTER INSERT OR DELETE OR UPDATE ON public.order_history FOR EACH ROW EXECUTE FUNCTION private.track_order_history_demand_revision_v1();


--
-- Name: order_history order_history_signal_realtime_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER order_history_signal_realtime_v1 AFTER INSERT OR DELETE OR UPDATE ON public.order_history FOR EACH ROW EXECUTE FUNCTION public.signal_order_history_change_v1();


--
-- Name: order_history order_history_validate_completed_snapshot_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER order_history_validate_completed_snapshot_v1 BEFORE INSERT OR UPDATE OF status, items, completed_at ON public.order_history FOR EACH ROW EXECUTE FUNCTION private.assert_completed_order_snapshot_v1();


--
-- Name: orders orders_assign_loading_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_assign_loading_v1 BEFORE INSERT ON public.orders FOR EACH ROW EXECUTE FUNCTION private.assign_order_loading_v1();


--
-- Name: orders orders_create_tracking_link_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_create_tracking_link_v1 AFTER INSERT ON public.orders FOR EACH ROW EXECUTE FUNCTION private.create_order_tracking_link_v1();


--
-- Name: orders orders_enforce_discount_max_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_enforce_discount_max_v1 BEFORE INSERT OR UPDATE OF discount_amount, total_amount ON public.orders FOR EACH ROW EXECUTE FUNCTION public.enforce_order_discount_max_v1();


--
-- Name: orders orders_reject_heavy_only_helper_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_reject_heavy_only_helper_v1 BEFORE UPDATE OF assigned_helper_id ON public.orders FOR EACH ROW EXECUTE FUNCTION private.reject_heavy_only_helper_assignment_v1();


--
-- Name: orders orders_require_work_verified_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_require_work_verified_v1 BEFORE UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION private.require_order_work_verified_v1();


--
-- Name: orders orders_resolve_notifications_on_complete_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_resolve_notifications_on_complete_v1 AFTER UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION public.resolve_order_notifications_on_complete_v1();


--
-- Name: orders orders_sync_order_history_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_sync_order_history_v1 AFTER INSERT OR UPDATE ON public.orders FOR EACH ROW EXECUTE FUNCTION public.sync_order_history_v1();


--
-- Name: orders orders_validate_completed_snapshot_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_validate_completed_snapshot_v1 BEFORE INSERT OR UPDATE OF status, items, completed_at ON public.orders FOR EACH ROW EXECUTE FUNCTION private.assert_completed_order_snapshot_v1();


--
-- Name: orders orders_zz_bodegero_clock_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER orders_zz_bodegero_clock_v1 AFTER INSERT OR UPDATE ON public.orders FOR EACH ROW EXECUTE FUNCTION private.sync_bodegero_loading_clock_v1();


--
-- Name: products products_forecast_input_revision_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER products_forecast_input_revision_v1 AFTER UPDATE OF product_name, sku, unit ON public.products FOR EACH ROW EXECUTE FUNCTION private.track_product_forecast_revision_v1();


--
-- Name: profiles profiles_revoke_sessions_on_password_change_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER profiles_revoke_sessions_on_password_change_v1 AFTER UPDATE OF password ON public.profiles FOR EACH ROW EXECUTE FUNCTION private.revoke_sessions_on_password_change_v1();


--
-- Name: profiles profiles_signal_session_change_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER profiles_signal_session_change_v1 AFTER UPDATE OF password, role, is_active ON public.profiles FOR EACH ROW WHEN (((old.password IS DISTINCT FROM new.password) OR (old.role IS DISTINCT FROM new.role) OR (old.is_active IS DISTINCT FROM new.is_active))) EXECUTE FUNCTION public.signal_profile_session_change_v1();


--
-- Name: products signal_initial_forecast_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER signal_initial_forecast_v1 AFTER INSERT OR UPDATE OF is_active, location_id, unit ON public.products FOR EACH ROW EXECUTE FUNCTION private.signal_initial_forecast_v1();


--
-- Name: staff_presence staff_presence_signal_realtime_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER staff_presence_signal_realtime_v1 AFTER INSERT OR DELETE OR UPDATE ON public.staff_presence FOR EACH ROW EXECUTE FUNCTION public.signal_staff_presence_change_v1();


--
-- Name: orders zz_orders_sync_gcash_destination_v1; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER zz_orders_sync_gcash_destination_v1 AFTER UPDATE OF gcash_destination_slot, gcash_destination_name, gcash_destination_number ON public.orders FOR EACH ROW EXECUTE FUNCTION public.sync_gcash_destination_history_v1();


--
-- Name: app_sessions app_sessions_profile_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.app_sessions
    ADD CONSTRAINT app_sessions_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: approval_evidence_uploads approval_evidence_uploads_location_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.approval_evidence_uploads
    ADD CONSTRAINT approval_evidence_uploads_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id);


--
-- Name: approval_evidence_uploads approval_evidence_uploads_requested_by_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.approval_evidence_uploads
    ADD CONSTRAINT approval_evidence_uploads_requested_by_id_fkey FOREIGN KEY (requested_by_id) REFERENCES public.profiles(id);


--
-- Name: forecast_defense_actual_snapshots_v1 forecast_defense_actual_snapshots_v1_run_key_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_actual_snapshots_v1
    ADD CONSTRAINT forecast_defense_actual_snapshots_v1_run_key_fkey FOREIGN KEY (run_key) REFERENCES private.forecast_defense_frozen_payload_v1(run_key);


--
-- Name: forecast_defense_preliminary_payload_v1 forecast_defense_preliminary_payload_v1_run_key_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_defense_preliminary_payload_v1
    ADD CONSTRAINT forecast_defense_preliminary_payload_v1_run_key_fkey FOREIGN KEY (run_key) REFERENCES private.forecast_defense_frozen_payload_v1(run_key);


--
-- Name: forecast_execution_results forecast_execution_results_job_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_execution_results
    ADD CONSTRAINT forecast_execution_results_job_fkey FOREIGN KEY (job_id) REFERENCES private.forecast_jobs(id) ON DELETE SET NULL;


--
-- Name: forecast_input_revisions forecast_input_revisions_product_scope_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_input_revisions
    ADD CONSTRAINT forecast_input_revisions_product_scope_fkey FOREIGN KEY (product_id, location_id) REFERENCES public.products(id, location_id) ON DELETE CASCADE;


--
-- Name: forecast_jobs forecast_jobs_product_scope_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_product_scope_fkey FOREIGN KEY (product_id, location_id) REFERENCES public.products(id, location_id) ON DELETE CASCADE;


--
-- Name: forecast_jobs forecast_jobs_recovery_parent_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_jobs
    ADD CONSTRAINT forecast_jobs_recovery_parent_id_fkey FOREIGN KEY (recovery_parent_id) REFERENCES private.forecast_jobs(id) ON DELETE RESTRICT;


--
-- Name: forecast_receipt_staging forecast_receipt_staging_product_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.forecast_receipt_staging
    ADD CONSTRAINT forecast_receipt_staging_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);


--
-- Name: order_tracking_links order_tracking_links_order_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.order_tracking_links
    ADD CONSTRAINT order_tracking_links_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: password_recovery_challenges password_recovery_challenges_profile_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.password_recovery_challenges
    ADD CONSTRAINT password_recovery_challenges_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: password_recovery_question_challenges password_recovery_question_challenges_profile_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.password_recovery_question_challenges
    ADD CONSTRAINT password_recovery_question_challenges_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: password_recovery_questions password_recovery_questions_profile_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.password_recovery_questions
    ADD CONSTRAINT password_recovery_questions_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: simulation_checkout_stock_movements_v1 simulation_checkout_stock_movements_v1_transaction_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.simulation_checkout_stock_movements_v1
    ADD CONSTRAINT simulation_checkout_stock_movements_v1_transaction_id_fkey FOREIGN KEY (transaction_id) REFERENCES public.transaction_history(id) ON DELETE RESTRICT;


--
-- Name: simulation_completed_order_staff_v1 simulation_completed_order_staff_v1_order_id_fkey; Type: FK CONSTRAINT; Schema: private; Owner: -
--

ALTER TABLE ONLY private.simulation_completed_order_staff_v1
    ADD CONSTRAINT simulation_completed_order_staff_v1_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE RESTRICT;


--
-- Name: approval_requests approval_requests_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);


--
-- Name: approval_requests approval_requests_requested_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_requested_by_id_fkey FOREIGN KEY (requested_by_id) REFERENCES public.profiles(id);


--
-- Name: approval_requests approval_requests_reviewed_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_reviewed_by_id_fkey FOREIGN KEY (reviewed_by_id) REFERENCES public.profiles(id);


--
-- Name: approval_requests approval_requests_used_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_used_order_id_fkey FOREIGN KEY (used_order_id) REFERENCES public.orders(id) ON DELETE SET NULL;


--
-- Name: bodegero_loading_clocks bodegero_loading_clocks_bodegero_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bodegero_loading_clocks
    ADD CONSTRAINT bodegero_loading_clocks_bodegero_id_fkey FOREIGN KEY (bodegero_id) REFERENCES public.profiles(id);


--
-- Name: bodegero_loading_clocks bodegero_loading_clocks_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bodegero_loading_clocks
    ADD CONSTRAINT bodegero_loading_clocks_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id);


--
-- Name: bodegero_loading_clocks bodegero_loading_clocks_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bodegero_loading_clocks
    ADD CONSTRAINT bodegero_loading_clocks_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: forecast_recommendation_receipt_allocations forecast_recommendation_receipt_allocati_recommendation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_receipt_allocations
    ADD CONSTRAINT forecast_recommendation_receipt_allocati_recommendation_id_fkey FOREIGN KEY (recommendation_id) REFERENCES public.forecast_recommendation_snapshots(id) ON DELETE RESTRICT;


--
-- Name: forecast_recommendation_reconciliations forecast_recommendation_reconciliations_recommendation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_recommendation_reconciliations
    ADD CONSTRAINT forecast_recommendation_reconciliations_recommendation_id_fkey FOREIGN KEY (recommendation_id) REFERENCES public.forecast_recommendation_snapshots(id) ON DELETE RESTRICT;


--
-- Name: forecast_replenishment_configs forecast_replenishment_configs_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_replenishment_configs
    ADD CONSTRAINT forecast_replenishment_configs_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id) ON DELETE CASCADE;


--
-- Name: forecast_replenishment_configs forecast_replenishment_configs_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_replenishment_configs
    ADD CONSTRAINT forecast_replenishment_configs_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: forecast_replenishment_configs forecast_replenishment_configs_updated_by_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forecast_replenishment_configs
    ADD CONSTRAINT forecast_replenishment_configs_updated_by_profile_id_fkey FOREIGN KEY (updated_by_profile_id) REFERENCES public.profiles(id);


--
-- Name: notification_reads notification_reads_notification_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_reads
    ADD CONSTRAINT notification_reads_notification_id_fkey FOREIGN KEY (notification_id) REFERENCES public.notifications(id) ON DELETE CASCADE;


--
-- Name: order_heavy_scans order_heavy_scans_bodegero_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_heavy_scans
    ADD CONSTRAINT order_heavy_scans_bodegero_id_fkey FOREIGN KEY (bodegero_id) REFERENCES public.profiles(id);


--
-- Name: order_heavy_scans order_heavy_scans_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_heavy_scans
    ADD CONSTRAINT order_heavy_scans_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: order_heavy_scans order_heavy_scans_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_heavy_scans
    ADD CONSTRAINT order_heavy_scans_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);


--
-- Name: order_loading_proofs order_loading_proofs_bodegero_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_loading_proofs
    ADD CONSTRAINT order_loading_proofs_bodegero_id_fkey FOREIGN KEY (bodegero_id) REFERENCES public.profiles(id);


--
-- Name: order_loading_proofs order_loading_proofs_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_loading_proofs
    ADD CONSTRAINT order_loading_proofs_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id);


--
-- Name: order_loading_proofs order_loading_proofs_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_loading_proofs
    ADD CONSTRAINT order_loading_proofs_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: orders orders_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: orders orders_discount_approval_request_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_discount_approval_request_id_fkey FOREIGN KEY (discount_approval_request_id) REFERENCES public.approval_requests(id) ON DELETE SET NULL;


--
-- Name: orders orders_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id) ON DELETE CASCADE;


--
-- Name: orders orders_prepared_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: products products_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id);


--
-- Name: profiles profiles_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id);


--
-- Name: store_settings store_settings_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_settings
    ADD CONSTRAINT store_settings_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id) ON DELETE CASCADE;


--
-- Name: transaction_history transaction_history_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transaction_history
    ADD CONSTRAINT transaction_history_location_id_fkey FOREIGN KEY (location_id) REFERENCES public.locations(id);


--
-- Name: transaction_history transaction_history_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transaction_history
    ADD CONSTRAINT transaction_history_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: transaction_history transaction_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transaction_history
    ADD CONSTRAINT transaction_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);


--
-- Name: app_sessions; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.app_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: approval_evidence_uploads; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.approval_evidence_uploads ENABLE ROW LEVEL SECURITY;

--
-- Name: auth_rate_limits; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.auth_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: demo_workflow_revision_audit; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.demo_workflow_revision_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_defense_actual_snapshots_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_defense_actual_snapshots_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_defense_checkout_repair_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_defense_checkout_repair_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_defense_evaluation_manifest_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_defense_evaluation_manifest_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_defense_frozen_payload_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_defense_frozen_payload_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_defense_inventory_reconciliation_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_defense_inventory_reconciliation_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_defense_preliminary_payload_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_defense_preliminary_payload_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_execution_results; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_execution_results ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_input_revisions; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_input_revisions ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_jobs; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_jobs ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_receipt_mapping_review_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_receipt_mapping_review_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_receipt_staging; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.forecast_receipt_staging ENABLE ROW LEVEL SECURITY;

--
-- Name: password_recovery_question_challenges; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.password_recovery_question_challenges ENABLE ROW LEVEL SECURITY;

--
-- Name: password_recovery_questions; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.password_recovery_questions ENABLE ROW LEVEL SECURITY;

--
-- Name: restock_forecast_evidence; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.restock_forecast_evidence ENABLE ROW LEVEL SECURITY;

--
-- Name: sales_reset_archive; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.sales_reset_archive ENABLE ROW LEVEL SECURITY;

--
-- Name: simulation_checkout_stock_movements_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.simulation_checkout_stock_movements_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: simulation_completed_order_staff_v1; Type: ROW SECURITY; Schema: private; Owner: -
--

ALTER TABLE private.simulation_completed_order_staff_v1 ENABLE ROW LEVEL SECURITY;

--
-- Name: products Allow public read products; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow public read products" ON public.products FOR SELECT USING (true);


--
-- Name: orders Enable all for authenticated POS users; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Enable all for authenticated POS users" ON public.orders TO authenticated USING (true) WITH CHECK (true);


--
-- Name: orders Public orders are viewable by everyone; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Public orders are viewable by everyone" ON public.orders FOR SELECT TO anon USING (true);


--
-- Name: measurements app_all_measurements; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY app_all_measurements ON public.measurements TO authenticated, anon USING (true) WITH CHECK (true);


--
-- Name: threshold app_all_threshold; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY app_all_threshold ON public.threshold TO authenticated, anon USING (true) WITH CHECK (true);


--
-- Name: approval_request_realtime_signals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.approval_request_realtime_signals ENABLE ROW LEVEL SECURITY;

--
-- Name: approval_request_realtime_signals approval_request_realtime_signals_anon_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY approval_request_realtime_signals_anon_read ON public.approval_request_realtime_signals FOR SELECT TO anon USING (true);


--
-- Name: approval_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.approval_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: bodegero_loading_clocks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.bodegero_loading_clocks ENABLE ROW LEVEL SECURITY;

--
-- Name: export_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.export_log ENABLE ROW LEVEL SECURITY;

--
-- Name: export_log export_log_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY export_log_insert ON public.export_log FOR INSERT WITH CHECK (true);


--
-- Name: export_log export_log_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY export_log_select ON public.export_log FOR SELECT USING (true);


--
-- Name: export_log export_log_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY export_log_update ON public.export_log FOR UPDATE USING (true) WITH CHECK (true);


--
-- Name: forecast_recommendation_receipt_allocations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.forecast_recommendation_receipt_allocations ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_recommendation_reconciliations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.forecast_recommendation_reconciliations ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_recommendation_snapshots; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.forecast_recommendation_snapshots ENABLE ROW LEVEL SECURITY;

--
-- Name: forecast_replenishment_configs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.forecast_replenishment_configs ENABLE ROW LEVEL SECURITY;

--
-- Name: locations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.locations ENABLE ROW LEVEL SECURITY;

--
-- Name: measurements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.measurements ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_reads; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_reads ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_realtime_signals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_realtime_signals ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_realtime_signals notification_realtime_signals_anon_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_realtime_signals_anon_read ON public.notification_realtime_signals FOR SELECT TO anon USING (true);


--
-- Name: notifications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

--
-- Name: order_heavy_scans; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.order_heavy_scans ENABLE ROW LEVEL SECURITY;

--
-- Name: order_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.order_history ENABLE ROW LEVEL SECURITY;

--
-- Name: order_history_realtime_signals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.order_history_realtime_signals ENABLE ROW LEVEL SECURITY;

--
-- Name: order_history_realtime_signals order_history_realtime_signals_anon_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY order_history_realtime_signals_anon_read ON public.order_history_realtime_signals FOR SELECT TO anon USING (true);


--
-- Name: order_loading_proofs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.order_loading_proofs ENABLE ROW LEVEL SECURITY;

--
-- Name: orders; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

--
-- Name: product_forecasts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.product_forecasts ENABLE ROW LEVEL SECURITY;

--
-- Name: products; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_session_realtime_signals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_session_realtime_signals ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_session_realtime_signals profile_session_realtime_signals_anon_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_session_realtime_signals_anon_read ON public.profile_session_realtime_signals FOR SELECT TO anon USING (true);


--
-- Name: profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: staff_presence; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.staff_presence ENABLE ROW LEVEL SECURITY;

--
-- Name: staff_presence_realtime_signals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.staff_presence_realtime_signals ENABLE ROW LEVEL SECURITY;

--
-- Name: staff_presence_realtime_signals staff_presence_realtime_signals_anon_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY staff_presence_realtime_signals_anon_read ON public.staff_presence_realtime_signals FOR SELECT TO anon USING (true);


--
-- Name: staff_session_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.staff_session_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: stock_notification_states; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.stock_notification_states ENABLE ROW LEVEL SECURITY;

--
-- Name: store_access_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.store_access_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: store_access_settings store_access_settings_login_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY store_access_settings_login_read ON public.store_access_settings FOR SELECT TO authenticated, anon USING (true);


--
-- Name: store_map; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.store_map ENABLE ROW LEVEL SECURITY;

--
-- Name: store_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.store_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: threshold; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.threshold ENABLE ROW LEVEL SECURITY;

--
-- Name: transaction_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.transaction_history ENABLE ROW LEVEL SECURITY;

--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA public TO postgres;
GRANT USAGE ON SCHEMA public TO anon;
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT USAGE ON SCHEMA public TO service_role;


--
-- Name: FUNCTION acknowledge_initial_forecast_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.acknowledge_initial_forecast_v1() FROM PUBLIC;


--
-- Name: TABLE approval_requests; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.approval_requests TO service_role;


--
-- Name: FUNCTION approval_request_json_v1(p_request public.approval_requests); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.approval_request_json_v1(p_request public.approval_requests) FROM PUBLIC;


--
-- Name: FUNCTION assert_completed_order_snapshot_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.assert_completed_order_snapshot_v1() FROM PUBLIC;


--
-- Name: FUNCTION assert_successful_forecast_job_has_result_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.assert_successful_forecast_job_has_result_v1() FROM PUBLIC;


--
-- Name: FUNCTION auth_rate_limit_is_blocked_v1(p_action_type text, p_subject_key_hash bytea); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.auth_rate_limit_is_blocked_v1(p_action_type text, p_subject_key_hash bytea) FROM PUBLIC;


--
-- Name: FUNCTION auth_rate_limit_retry_after_seconds_v1(p_action_type text, p_subject_key_hash bytea); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.auth_rate_limit_retry_after_seconds_v1(p_action_type text, p_subject_key_hash bytea) FROM PUBLIC;


--
-- Name: FUNCTION create_order_tracking_link_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.create_order_tracking_link_v1() FROM PUBLIC;


--
-- Name: FUNCTION discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_checkout_token text); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_checkout_token text) FROM PUBLIC;


--
-- Name: FUNCTION discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.discount_cart_snapshot_v1(p_location_id uuid, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text) FROM PUBLIC;


--
-- Name: FUNCTION forecast_defense_certify_actuals_v1(p_expected_counts jsonb, p_source_reference text, p_confirm_complete boolean); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.forecast_defense_certify_actuals_v1(p_expected_counts jsonb, p_source_reference text, p_confirm_complete boolean) FROM PUBLIC;


--
-- Name: FUNCTION forecast_maintenance_scope_v1(p_location_id uuid); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.forecast_maintenance_scope_v1(p_location_id uuid) FROM PUBLIC;


--
-- Name: FUNCTION forecast_order_demand_contributions_v1(p_location_id uuid, p_status text, p_items jsonb, p_completed_at timestamp with time zone, p_returned_at timestamp with time zone); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.forecast_order_demand_contributions_v1(p_location_id uuid, p_status text, p_items jsonb, p_completed_at timestamp with time zone, p_returned_at timestamp with time zone) FROM PUBLIC;


--
-- Name: FUNCTION guard_forecast_recovery_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.guard_forecast_recovery_v1() FROM PUBLIC;


--
-- Name: FUNCTION historical_preliminary_evidence_v1(p_bundle jsonb, p_day date, p_unit text, p_stock numeric); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.historical_preliminary_evidence_v1(p_bundle jsonb, p_day date, p_unit text, p_stock numeric) FROM PUBLIC;


--
-- Name: FUNCTION issue_app_session_v1(p_profile_id bigint); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.issue_app_session_v1(p_profile_id bigint) FROM PUBLIC;


--
-- Name: FUNCTION order_complexity_v1(p_items jsonb, p_location_id uuid, p_include_location boolean, p_payment_mode text, p_discount_amount numeric, p_has_discount_approval boolean); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.order_complexity_v1(p_items jsonb, p_location_id uuid, p_include_location boolean, p_payment_mode text, p_discount_amount numeric, p_has_discount_approval boolean) FROM PUBLIC;


--
-- Name: FUNCTION pending_stock_request_json_v1(p_request public.approval_requests); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.pending_stock_request_json_v1(p_request public.approval_requests) FROM PUBLIC;


--
-- Name: FUNCTION protect_forecast_execution_result_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.protect_forecast_execution_result_v1() FROM PUBLIC;


--
-- Name: FUNCTION record_auth_rate_limit_failure_v1(p_action_type text, p_subject_key_hash bytea, p_max_attempts integer, p_window interval, p_block_duration interval); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.record_auth_rate_limit_failure_v1(p_action_type text, p_subject_key_hash bytea, p_max_attempts integer, p_window interval, p_block_duration interval) FROM PUBLIC;


--
-- Name: FUNCTION reject_forecast_recommendation_mutation_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.reject_forecast_recommendation_mutation_v1() FROM PUBLIC;


--
-- Name: FUNCTION reject_restock_evidence_mutation_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.reject_restock_evidence_mutation_v1() FROM PUBLIC;


--
-- Name: FUNCTION require_app_session_v1(p_session_token text); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.require_app_session_v1(p_session_token text) FROM PUBLIC;


--
-- Name: FUNCTION reset_auth_rate_limit_v1(p_action_type text, p_subject_key_hash bytea); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.reset_auth_rate_limit_v1(p_action_type text, p_subject_key_hash bytea) FROM PUBLIC;


--
-- Name: FUNCTION revoke_sessions_on_password_change_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.revoke_sessions_on_password_change_v1() FROM PUBLIC;


--
-- Name: FUNCTION signal_initial_forecast_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.signal_initial_forecast_v1() FROM PUBLIC;


--
-- Name: FUNCTION sync_bodegero_loading_clock_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.sync_bodegero_loading_clock_v1() FROM PUBLIC;


--
-- Name: FUNCTION track_order_history_demand_revision_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.track_order_history_demand_revision_v1() FROM PUBLIC;


--
-- Name: FUNCTION track_product_forecast_revision_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.track_product_forecast_revision_v1() FROM PUBLIC;


--
-- Name: FUNCTION upsert_inventory_approval_notification_v1(p_request public.approval_requests); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.upsert_inventory_approval_notification_v1(p_request public.approval_requests) FROM PUBLIC;


--
-- Name: FUNCTION upsert_notification_lifecycle_v1(p_location_id text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.upsert_notification_lifecycle_v1(p_location_id text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone) FROM PUBLIC;


--
-- Name: FUNCTION validate_forecast_execution_result_v1(); Type: ACL; Schema: private; Owner: -
--

REVOKE ALL ON FUNCTION private.validate_forecast_execution_result_v1() FROM PUBLIC;


--
-- Name: FUNCTION adjust_inventory_quantity_v1(p_session_token text, p_operation_id text, p_product_id uuid, p_expected_quantity numeric, p_new_quantity numeric, p_transaction_type text, p_note text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.adjust_inventory_quantity_v1(p_session_token text, p_operation_id text, p_product_id uuid, p_expected_quantity numeric, p_new_quantity numeric, p_transaction_type text, p_note text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.adjust_inventory_quantity_v1(p_session_token text, p_operation_id text, p_product_id uuid, p_expected_quantity numeric, p_new_quantity numeric, p_transaction_type text, p_note text) TO anon;
GRANT ALL ON FUNCTION public.adjust_inventory_quantity_v1(p_session_token text, p_operation_id text, p_product_id uuid, p_expected_quantity numeric, p_new_quantity numeric, p_transaction_type text, p_note text) TO service_role;


--
-- Name: FUNCTION analytics_summary_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_previous_start timestamp with time zone, p_month_start timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.analytics_summary_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_previous_start timestamp with time zone, p_month_start timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.analytics_summary_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_previous_start timestamp with time zone, p_month_start timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.analytics_summary_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_previous_start timestamp with time zone, p_month_start timestamp with time zone) TO service_role;


--
-- Name: FUNCTION approval_requests_page_v1(p_session_token text, p_status text, p_page integer, p_page_size integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.approval_requests_page_v1(p_session_token text, p_status text, p_page integer, p_page_size integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.approval_requests_page_v1(p_session_token text, p_status text, p_page integer, p_page_size integer) TO anon;
GRANT ALL ON FUNCTION public.approval_requests_page_v1(p_session_token text, p_status text, p_page integer, p_page_size integer) TO service_role;


--
-- Name: FUNCTION approval_requests_page_v2(p_session_token text, p_status text, p_page integer, p_page_size integer, p_requested_from timestamp with time zone, p_requested_before timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.approval_requests_page_v2(p_session_token text, p_status text, p_page integer, p_page_size integer, p_requested_from timestamp with time zone, p_requested_before timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.approval_requests_page_v2(p_session_token text, p_status text, p_page integer, p_page_size integer, p_requested_from timestamp with time zone, p_requested_before timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.approval_requests_page_v2(p_session_token text, p_status text, p_page integer, p_page_size integer, p_requested_from timestamp with time zone, p_requested_before timestamp with time zone) TO service_role;


--
-- Name: FUNCTION approve_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.approve_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.approve_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text) TO anon;
GRANT ALL ON FUNCTION public.approve_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text) TO service_role;


--
-- Name: FUNCTION assign_order_helper_v1(p_session_token text, p_order_id uuid, p_helper_id text, p_expected_helper_id text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.assign_order_helper_v1(p_session_token text, p_order_id uuid, p_helper_id text, p_expected_helper_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.assign_order_helper_v1(p_session_token text, p_order_id uuid, p_helper_id text, p_expected_helper_id text) TO anon;
GRANT ALL ON FUNCTION public.assign_order_helper_v1(p_session_token text, p_order_id uuid, p_helper_id text, p_expected_helper_id text) TO service_role;


--
-- Name: FUNCTION auto_assign_pending_orders_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.auto_assign_pending_orders_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.auto_assign_pending_orders_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.auto_assign_pending_orders_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION bodegero_loading_history_v1(p_session_token text, p_page integer, p_search text, p_page_size integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.bodegero_loading_history_v1(p_session_token text, p_page integer, p_search text, p_page_size integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.bodegero_loading_history_v1(p_session_token text, p_page integer, p_search text, p_page_size integer) TO anon;
GRANT ALL ON FUNCTION public.bodegero_loading_history_v1(p_session_token text, p_page integer, p_search text, p_page_size integer) TO service_role;


--
-- Name: FUNCTION bodegero_loading_history_v2(p_session_token text, p_page integer, p_search text, p_page_size integer, p_start timestamp with time zone, p_end timestamp with time zone, p_status text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.bodegero_loading_history_v2(p_session_token text, p_page integer, p_search text, p_page_size integer, p_start timestamp with time zone, p_end timestamp with time zone, p_status text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.bodegero_loading_history_v2(p_session_token text, p_page integer, p_search text, p_page_size integer, p_start timestamp with time zone, p_end timestamp with time zone, p_status text) TO anon;
GRANT ALL ON FUNCTION public.bodegero_loading_history_v2(p_session_token text, p_page integer, p_search text, p_page_size integer, p_start timestamp with time zone, p_end timestamp with time zone, p_status text) TO service_role;


--
-- Name: FUNCTION bodegero_performance_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.bodegero_performance_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.bodegero_performance_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.bodegero_performance_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO service_role;


--
-- Name: FUNCTION cancel_customer_order_v1(p_session_token text, p_order_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.cancel_customer_order_v1(p_session_token text, p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.cancel_customer_order_v1(p_session_token text, p_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.cancel_customer_order_v1(p_session_token text, p_order_id uuid) TO service_role;


--
-- Name: FUNCTION capture_restock_forecast_evidence_v1(p_location_id uuid, p_after uuid, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.capture_restock_forecast_evidence_v1(p_location_id uuid, p_after uuid, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.capture_restock_forecast_evidence_v1(p_location_id uuid, p_after uuid, p_limit integer) TO service_role;


--
-- Name: FUNCTION claim_expired_approval_evidence_v1(p_session_token text, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.claim_expired_approval_evidence_v1(p_session_token text, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.claim_expired_approval_evidence_v1(p_session_token text, p_limit integer) TO anon;
GRANT ALL ON FUNCTION public.claim_expired_approval_evidence_v1(p_session_token text, p_limit integer) TO service_role;


--
-- Name: FUNCTION claim_forecast_job_v1(p_worker_id text, p_lease_seconds integer, p_job_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.claim_forecast_job_v1(p_worker_id text, p_lease_seconds integer, p_job_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.claim_forecast_job_v1(p_worker_id text, p_lease_seconds integer, p_job_id uuid) TO service_role;


--
-- Name: FUNCTION claim_order_loading_v1(p_session_token text, p_order_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.claim_order_loading_v1(p_session_token text, p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.claim_order_loading_v1(p_session_token text, p_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.claim_order_loading_v1(p_session_token text, p_order_id uuid) TO service_role;


--
-- Name: FUNCTION complete_customer_order_v1(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.complete_customer_order_v1(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.complete_customer_order_v1(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text) TO anon;
GRANT ALL ON FUNCTION public.complete_customer_order_v1(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text) TO service_role;


--
-- Name: FUNCTION complete_customer_order_v2(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text, p_gcash_account_slot text, p_gcash_destination_name text, p_gcash_destination_number text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.complete_customer_order_v2(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text, p_gcash_account_slot text, p_gcash_destination_name text, p_gcash_destination_number text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.complete_customer_order_v2(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text, p_gcash_account_slot text, p_gcash_destination_name text, p_gcash_destination_number text) TO anon;
GRANT ALL ON FUNCTION public.complete_customer_order_v2(p_session_token text, p_order_id uuid, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_payment_reference text, p_gcash_account_slot text, p_gcash_destination_name text, p_gcash_destination_number text) TO service_role;


--
-- Name: FUNCTION create_customer_order_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_customer_order_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_customer_order_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) TO anon;
GRANT ALL ON FUNCTION public.create_customer_order_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) TO service_role;


--
-- Name: FUNCTION create_customer_order_v2(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_customer_order_v2(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_customer_order_v2(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) TO anon;
GRANT ALL ON FUNCTION public.create_customer_order_v2(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision) TO service_role;


--
-- Name: FUNCTION create_customer_order_with_bodegero_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_selected_bodegero_id text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_customer_order_with_bodegero_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_selected_bodegero_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_customer_order_with_bodegero_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_selected_bodegero_id text) TO anon;
GRANT ALL ON FUNCTION public.create_customer_order_with_bodegero_v1(p_session_token text, p_items jsonb, p_total_amount numeric, p_discount_amount numeric, p_discount_mode text, p_discount_value numeric, p_discount_reason text, p_checkout_token text, p_discount_approval_request_id uuid, p_solo_handled boolean, p_assigned_helper_id text, p_assigned_helper_name text, p_assigned_at timestamp with time zone, p_assigned_by_admin_id text, p_assigned_by_admin_name text, p_payment_mode text, p_cash_given double precision, p_change_amount double precision, p_selected_bodegero_id text) TO service_role;


--
-- Name: FUNCTION create_discount_approval_request_v1(p_session_token text, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_discount_approval_request_v1(p_session_token text, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_discount_approval_request_v1(p_session_token text, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text) TO anon;
GRANT ALL ON FUNCTION public.create_discount_approval_request_v1(p_session_token text, p_items jsonb, p_discount_mode text, p_discount_value numeric, p_reason text, p_checkout_token text) TO service_role;


--
-- Name: FUNCTION create_inventory_approval_request_v1(p_session_token text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_inventory_approval_request_v1(p_session_token text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_inventory_approval_request_v1(p_session_token text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) TO anon;
GRANT ALL ON FUNCTION public.create_inventory_approval_request_v1(p_session_token text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) TO service_role;


--
-- Name: FUNCTION create_inventory_approval_request_v2(p_session_token text, p_operation_id text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_inventory_approval_request_v2(p_session_token text, p_operation_id text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_inventory_approval_request_v2(p_session_token text, p_operation_id text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) TO anon;
GRANT ALL ON FUNCTION public.create_inventory_approval_request_v2(p_session_token text, p_operation_id text, p_request_type text, p_product_id uuid, p_quantity numeric, p_reason text, p_note text, p_proof_storage_path text, p_proof_file_name text, p_proof_mime_type text) TO service_role;


--
-- Name: FUNCTION create_product_v1(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_product_v1(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_product_v1(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric) TO anon;
GRANT ALL ON FUNCTION public.create_product_v1(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric) TO service_role;


--
-- Name: FUNCTION create_product_v2(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_product_v2(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_product_v2(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) TO anon;
GRANT ALL ON FUNCTION public.create_product_v2(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) TO service_role;


--
-- Name: FUNCTION create_product_v3(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_product_v3(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_product_v3(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) TO anon;
GRANT ALL ON FUNCTION public.create_product_v3(p_session_token text, p_operation_id text, p_sku text, p_product_name text, p_category text, p_product_price numeric, p_product_quantity numeric, p_description text, p_image_url text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) TO service_role;


--
-- Name: FUNCTION current_profile_update_v1(p_session_token text, p_name text, p_email text, p_address text, p_phone text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.current_profile_update_v1(p_session_token text, p_name text, p_email text, p_address text, p_phone text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.current_profile_update_v1(p_session_token text, p_name text, p_email text, p_address text, p_phone text) TO anon;
GRANT ALL ON FUNCTION public.current_profile_update_v1(p_session_token text, p_name text, p_email text, p_address text, p_phone text) TO service_role;


--
-- Name: FUNCTION customer_order_status_v1(p_token uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.customer_order_status_v1(p_token uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.customer_order_status_v1(p_token uuid) TO service_role;
GRANT ALL ON FUNCTION public.customer_order_status_v1(p_token uuid) TO anon;


--
-- Name: FUNCTION customer_order_tracking_token_v1(p_session_token text, p_order_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.customer_order_tracking_token_v1(p_session_token text, p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.customer_order_tracking_token_v1(p_session_token text, p_order_id uuid) TO service_role;
GRANT ALL ON FUNCTION public.customer_order_tracking_token_v1(p_session_token text, p_order_id uuid) TO anon;


--
-- Name: FUNCTION discount_approval_request_v1(p_session_token text, p_request_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.discount_approval_request_v1(p_session_token text, p_request_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.discount_approval_request_v1(p_session_token text, p_request_id uuid) TO anon;
GRANT ALL ON FUNCTION public.discount_approval_request_v1(p_session_token text, p_request_id uuid) TO service_role;


--
-- Name: FUNCTION enforce_order_discount_max_v1(); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.enforce_order_discount_max_v1() TO anon;
GRANT ALL ON FUNCTION public.enforce_order_discount_max_v1() TO authenticated;
GRANT ALL ON FUNCTION public.enforce_order_discount_max_v1() TO service_role;


--
-- Name: FUNCTION fail_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text, p_retryable boolean, p_retry_delay_seconds integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fail_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text, p_retryable boolean, p_retry_delay_seconds integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fail_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text, p_retryable boolean, p_retry_delay_seconds integer) TO service_role;


--
-- Name: FUNCTION finalize_approval_evidence_cleanup_v1(p_session_token text, p_storage_paths text[]); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.finalize_approval_evidence_cleanup_v1(p_session_token text, p_storage_paths text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.finalize_approval_evidence_cleanup_v1(p_session_token text, p_storage_paths text[]) TO anon;
GRANT ALL ON FUNCTION public.finalize_approval_evidence_cleanup_v1(p_session_token text, p_storage_paths text[]) TO service_role;


--
-- Name: FUNCTION finish_order_loading_v1(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_photo_base64 text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.finish_order_loading_v1(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_photo_base64 text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.finish_order_loading_v1(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_photo_base64 text) TO service_role;


--
-- Name: FUNCTION finish_order_loading_v2(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_truck_photo_base64 text, p_goods_photo_base64 text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.finish_order_loading_v2(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_truck_photo_base64 text, p_goods_photo_base64 text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.finish_order_loading_v2(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_truck_photo_base64 text, p_goods_photo_base64 text) TO anon;
GRANT ALL ON FUNCTION public.finish_order_loading_v2(p_session_token text, p_order_id uuid, p_truck_plate text, p_loaded_quantities jsonb, p_truck_photo_base64 text, p_goods_photo_base64 text) TO service_role;


--
-- Name: FUNCTION forecast_active_products_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_active_products_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_active_products_v1(p_session_token text) TO service_role;
GRANT ALL ON FUNCTION public.forecast_active_products_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.forecast_active_products_v1(p_session_token text) TO authenticated;


--
-- Name: FUNCTION forecast_applied_restocks_v1(p_session_token text, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_applied_restocks_v1(p_session_token text, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_applied_restocks_v1(p_session_token text, p_product_id uuid) TO service_role;
GRANT ALL ON FUNCTION public.forecast_applied_restocks_v1(p_session_token text, p_product_id uuid) TO anon;


--
-- Name: FUNCTION forecast_daily_demand_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_business_timezone text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_daily_demand_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_business_timezone text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_daily_demand_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_business_timezone text) TO anon;
GRANT ALL ON FUNCTION public.forecast_daily_demand_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_business_timezone text) TO service_role;


--
-- Name: FUNCTION forecast_defense_read_frozen_v1(p_location_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_defense_read_frozen_v1(p_location_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_defense_read_frozen_v1(p_location_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_enqueue_jobs_v1(p_location_id uuid, p_jobs jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_enqueue_jobs_v1(p_location_id uuid, p_jobs jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_enqueue_jobs_v1(p_location_id uuid, p_jobs jsonb) TO service_role;


--
-- Name: FUNCTION forecast_history_breakdown_page_v1(p_location_id uuid, p_model_key text, p_unit text, p_search text, p_category text, p_product_id uuid, p_state text, p_page integer, p_page_size integer, p_scope_search text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_history_breakdown_page_v1(p_location_id uuid, p_model_key text, p_unit text, p_search text, p_category text, p_product_id uuid, p_state text, p_page integer, p_page_size integer, p_scope_search text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_history_breakdown_page_v1(p_location_id uuid, p_model_key text, p_unit text, p_search text, p_category text, p_product_id uuid, p_state text, p_page integer, p_page_size integer, p_scope_search text) TO service_role;


--
-- Name: FUNCTION forecast_history_coverage_v2(p_location_id uuid, p_model_key text, p_unit text, p_search text, p_category text, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_history_coverage_v2(p_location_id uuid, p_model_key text, p_unit text, p_search text, p_category text, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_history_coverage_v2(p_location_id uuid, p_model_key text, p_unit text, p_search text, p_category text, p_product_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_initial_pending_page_v1(p_location_id uuid, p_business_date date, p_after uuid, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_initial_pending_page_v1(p_location_id uuid, p_business_date date, p_after uuid, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_initial_pending_page_v1(p_location_id uuid, p_business_date date, p_after uuid, p_limit integer) TO service_role;


--
-- Name: FUNCTION forecast_initialize_revisions_v1(p_location_id uuid, p_product_ids uuid[]); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_initialize_revisions_v1(p_location_id uuid, p_product_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_initialize_revisions_v1(p_location_id uuid, p_product_ids uuid[]) TO service_role;


--
-- Name: FUNCTION forecast_jobs_page_v1(p_location_id uuid, p_page integer, p_page_size integer, p_latest_only boolean, p_search text, p_model_key text, p_status text, p_from_business_date date, p_to_business_date date); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_jobs_page_v1(p_location_id uuid, p_page integer, p_page_size integer, p_latest_only boolean, p_search text, p_model_key text, p_status text, p_from_business_date date, p_to_business_date date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_jobs_page_v1(p_location_id uuid, p_page integer, p_page_size integer, p_latest_only boolean, p_search text, p_model_key text, p_status text, p_from_business_date date, p_to_business_date date) TO service_role;


--
-- Name: FUNCTION forecast_maintenance_demand_v1(p_location_id uuid, p_business_date date, p_offset integer, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_maintenance_demand_v1(p_location_id uuid, p_business_date date, p_offset integer, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_maintenance_demand_v1(p_location_id uuid, p_business_date date, p_offset integer, p_limit integer) TO service_role;


--
-- Name: FUNCTION forecast_maintenance_enqueue_v1(p_location_id uuid, p_jobs jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_maintenance_enqueue_v1(p_location_id uuid, p_jobs jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_maintenance_enqueue_v1(p_location_id uuid, p_jobs jsonb) TO service_role;


--
-- Name: FUNCTION forecast_maintenance_lightgbm_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_maintenance_lightgbm_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_maintenance_lightgbm_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid, p_limit integer) TO service_role;


--
-- Name: FUNCTION forecast_maintenance_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_maintenance_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_maintenance_page_v1(p_location_id uuid, p_business_date date, p_config_digest text, p_implementation_digest text, p_after uuid, p_limit integer) TO service_role;


--
-- Name: FUNCTION forecast_monitoring_cycle_page_v1(p_location_id uuid, p_product_ids uuid[], p_model_key text, p_as_of_business_date date); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_monitoring_cycle_page_v1(p_location_id uuid, p_product_ids uuid[], p_model_key text, p_as_of_business_date date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_monitoring_cycle_page_v1(p_location_id uuid, p_product_ids uuid[], p_model_key text, p_as_of_business_date date) TO service_role;


--
-- Name: FUNCTION forecast_product_context_v1(p_session_token text, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_product_context_v1(p_session_token text, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_product_context_v1(p_session_token text, p_product_id uuid) TO anon;
GRANT ALL ON FUNCTION public.forecast_product_context_v1(p_session_token text, p_product_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_recommendation_snapshot_by_request_v1(p_session_token text, p_request_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_recommendation_snapshot_by_request_v1(p_session_token text, p_request_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_recommendation_snapshot_by_request_v1(p_session_token text, p_request_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_recommendation_tracking_v1(p_session_token text, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_recommendation_tracking_v1(p_session_token text, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_recommendation_tracking_v1(p_session_token text, p_product_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_replenishment_config_v1(p_session_token text, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_replenishment_config_v1(p_session_token text, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_replenishment_config_v1(p_session_token text, p_product_id uuid) TO anon;
GRANT ALL ON FUNCTION public.forecast_replenishment_config_v1(p_session_token text, p_product_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_request_jobs_v1(p_location_id uuid, p_jobs jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_request_jobs_v1(p_location_id uuid, p_jobs jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_request_jobs_v1(p_location_id uuid, p_jobs jsonb) TO service_role;


--
-- Name: FUNCTION forecast_restock_cycles_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_restock_cycles_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_restock_cycles_v1(p_session_token text) TO service_role;
GRANT ALL ON FUNCTION public.forecast_restock_cycles_v1(p_session_token text) TO anon;


--
-- Name: FUNCTION forecast_saved_result_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_result_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_saved_result_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_result_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_saved_result_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_result_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_snapshot_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_unit text, p_search text, p_include_bundle boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_snapshot_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_unit text, p_search text, p_include_bundle boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_snapshot_page_v1(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_unit text, p_search text, p_include_bundle boolean) TO service_role;


--
-- Name: FUNCTION forecast_snapshot_page_v2(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_unit text, p_search text, p_include_bundle boolean, p_scope_category text, p_scope_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_snapshot_page_v2(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_unit text, p_search text, p_include_bundle boolean, p_scope_category text, p_scope_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_snapshot_page_v2(p_location_id uuid, p_product_id uuid, p_model_key text, p_page integer, p_page_size integer, p_unit text, p_search text, p_include_bundle boolean, p_scope_category text, p_scope_product_id uuid) TO service_role;


--
-- Name: FUNCTION forecast_worker_daily_demand_v1(p_job_id uuid, p_lease_token uuid, p_offset integer, p_limit integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.forecast_worker_daily_demand_v1(p_job_id uuid, p_lease_token uuid, p_offset integer, p_limit integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.forecast_worker_daily_demand_v1(p_job_id uuid, p_lease_token uuid, p_offset integer, p_limit integer) TO service_role;


--
-- Name: FUNCTION gcash_destination_feature_ready_v1(); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.gcash_destination_feature_ready_v1() TO anon;
GRANT ALL ON FUNCTION public.gcash_destination_feature_ready_v1() TO authenticated;
GRANT ALL ON FUNCTION public.gcash_destination_feature_ready_v1() TO service_role;


--
-- Name: FUNCTION get_order_loading_proof_v1(p_session_token text, p_order_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_order_loading_proof_v1(p_session_token text, p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_order_loading_proof_v1(p_session_token text, p_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.get_order_loading_proof_v1(p_session_token text, p_order_id uuid) TO service_role;


--
-- Name: FUNCTION get_order_loading_proof_v2(p_session_token text, p_order_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_order_loading_proof_v2(p_session_token text, p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_order_loading_proof_v2(p_session_token text, p_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.get_order_loading_proof_v2(p_session_token text, p_order_id uuid) TO service_role;


--
-- Name: FUNCTION history_export_sales_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.history_export_sales_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.history_export_sales_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.history_export_sales_v1(p_session_token text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO service_role;


--
-- Name: FUNCTION history_order_detail_v1(p_session_token text, p_order_id text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.history_order_detail_v1(p_session_token text, p_order_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.history_order_detail_v1(p_session_token text, p_order_id text) TO anon;
GRANT ALL ON FUNCTION public.history_order_detail_v1(p_session_token text, p_order_id text) TO service_role;


--
-- Name: FUNCTION history_page_v1(p_session_token text, p_domain text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_filter text, p_search text, p_page integer, p_page_size integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.history_page_v1(p_session_token text, p_domain text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_filter text, p_search text, p_page integer, p_page_size integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.history_page_v1(p_session_token text, p_domain text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_filter text, p_search text, p_page integer, p_page_size integer) TO anon;
GRANT ALL ON FUNCTION public.history_page_v1(p_session_token text, p_domain text, p_period_start timestamp with time zone, p_period_end timestamp with time zone, p_filter text, p_search text, p_page integer, p_page_size integer) TO service_role;


--
-- Name: FUNCTION inventory_approval_evidence_access_v1(p_session_token text, p_request_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.inventory_approval_evidence_access_v1(p_session_token text, p_request_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.inventory_approval_evidence_access_v1(p_session_token text, p_request_id uuid) TO anon;
GRANT ALL ON FUNCTION public.inventory_approval_evidence_access_v1(p_session_token text, p_request_id uuid) TO service_role;


--
-- Name: FUNCTION inventory_snapshot_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.inventory_snapshot_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.inventory_snapshot_v1(p_session_token text) TO authenticated;
GRANT ALL ON FUNCTION public.inventory_snapshot_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION mark_order_item_picked_v1(p_session_token text, p_order_id uuid, p_product_id text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.mark_order_item_picked_v1(p_session_token text, p_order_id uuid, p_product_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_order_item_picked_v1(p_session_token text, p_order_id uuid, p_product_id text) TO anon;
GRANT ALL ON FUNCTION public.mark_order_item_picked_v1(p_session_token text, p_order_id uuid, p_product_id text) TO service_role;


--
-- Name: FUNCTION match_forecast_recommendation_receipt_v1(p_session_token text, p_recommendation_id bigint, p_transaction_history_id uuid, p_allocated_inventory_quantity numeric); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.match_forecast_recommendation_receipt_v1(p_session_token text, p_recommendation_id bigint, p_transaction_history_id uuid, p_allocated_inventory_quantity numeric) FROM PUBLIC;
GRANT ALL ON FUNCTION public.match_forecast_recommendation_receipt_v1(p_session_token text, p_recommendation_id bigint, p_transaction_history_id uuid, p_allocated_inventory_quantity numeric) TO service_role;


--
-- Name: FUNCTION my_inventory_approval_requests_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.my_inventory_approval_requests_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.my_inventory_approval_requests_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.my_inventory_approval_requests_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION notification_feed_v1(p_session_token text, p_archived boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.notification_feed_v1(p_session_token text, p_archived boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.notification_feed_v1(p_session_token text, p_archived boolean) TO anon;
GRANT ALL ON FUNCTION public.notification_feed_v1(p_session_token text, p_archived boolean) TO service_role;


--
-- Name: FUNCTION notification_user_action_v1(p_session_token text, p_notification_ids text[], p_action text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.notification_user_action_v1(p_session_token text, p_notification_ids text[], p_action text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.notification_user_action_v1(p_session_token text, p_notification_ids text[], p_action text) TO anon;
GRANT ALL ON FUNCTION public.notification_user_action_v1(p_session_token text, p_notification_ids text[], p_action text) TO service_role;


--
-- Name: FUNCTION operational_orders_snapshot_v1(p_session_token text, p_created_since timestamp with time zone, p_event_since timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.operational_orders_snapshot_v1(p_session_token text, p_created_since timestamp with time zone, p_event_since timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.operational_orders_snapshot_v1(p_session_token text, p_created_since timestamp with time zone, p_event_since timestamp with time zone) TO authenticated;
GRANT ALL ON FUNCTION public.operational_orders_snapshot_v1(p_session_token text, p_created_since timestamp with time zone, p_event_since timestamp with time zone) TO service_role;


--
-- Name: FUNCTION password_recovery_begin_v1(p_username text, p_channel text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_begin_v1(p_username text, p_channel text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_begin_v1(p_username text, p_channel text) TO service_role;


--
-- Name: FUNCTION password_recovery_cancel_v1(p_challenge_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_cancel_v1(p_challenge_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_cancel_v1(p_challenge_id uuid) TO service_role;


--
-- Name: FUNCTION password_recovery_complete_v1(p_reset_token text, p_new_password text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_complete_v1(p_reset_token text, p_new_password text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_complete_v1(p_reset_token text, p_new_password text) TO service_role;


--
-- Name: FUNCTION password_recovery_questions_begin_v1(p_username text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_questions_begin_v1(p_username text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_questions_begin_v1(p_username text) TO service_role;


--
-- Name: FUNCTION password_recovery_questions_complete_v1(p_reset_token text, p_new_password text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_questions_complete_v1(p_reset_token text, p_new_password text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_questions_complete_v1(p_reset_token text, p_new_password text) TO service_role;


--
-- Name: FUNCTION password_recovery_questions_set_v1(p_session_token text, p_current_password text, p_questions jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_questions_set_v1(p_session_token text, p_current_password text, p_questions jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_questions_set_v1(p_session_token text, p_current_password text, p_questions jsonb) TO anon;
GRANT ALL ON FUNCTION public.password_recovery_questions_set_v1(p_session_token text, p_current_password text, p_questions jsonb) TO service_role;


--
-- Name: FUNCTION password_recovery_questions_status_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_questions_status_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_questions_status_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.password_recovery_questions_status_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION password_recovery_questions_verify_v1(p_challenge_id uuid, p_first_answer text, p_second_answer text, p_third_answer text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_questions_verify_v1(p_challenge_id uuid, p_first_answer text, p_second_answer text, p_third_answer text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_questions_verify_v1(p_challenge_id uuid, p_first_answer text, p_second_answer text, p_third_answer text) TO service_role;


--
-- Name: FUNCTION password_recovery_verify_v1(p_challenge_id uuid, p_code text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.password_recovery_verify_v1(p_challenge_id uuid, p_code text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.password_recovery_verify_v1(p_challenge_id uuid, p_code text) TO service_role;


--
-- Name: FUNCTION pending_stock_request_for_product_v1(p_session_token text, p_product_id uuid, p_request_type text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.pending_stock_request_for_product_v1(p_session_token text, p_product_id uuid, p_request_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.pending_stock_request_for_product_v1(p_session_token text, p_product_id uuid, p_request_type text) TO anon;
GRANT ALL ON FUNCTION public.pending_stock_request_for_product_v1(p_session_token text, p_product_id uuid, p_request_type text) TO service_role;


--
-- Name: FUNCTION prepare_customer_order_v1(p_session_token text, p_order_id uuid, p_expected_status text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.prepare_customer_order_v1(p_session_token text, p_order_id uuid, p_expected_status text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.prepare_customer_order_v1(p_session_token text, p_order_id uuid, p_expected_status text) TO anon;
GRANT ALL ON FUNCTION public.prepare_customer_order_v1(p_session_token text, p_order_id uuid, p_expected_status text) TO service_role;


--
-- Name: FUNCTION prepare_inventory_approval_evidence_v1(p_session_token text, p_file_name text, p_mime_type text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.prepare_inventory_approval_evidence_v1(p_session_token text, p_file_name text, p_mime_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.prepare_inventory_approval_evidence_v1(p_session_token text, p_file_name text, p_mime_type text) TO anon;
GRANT ALL ON FUNCTION public.prepare_inventory_approval_evidence_v1(p_session_token text, p_file_name text, p_mime_type text) TO service_role;


--
-- Name: FUNCTION prepare_inventory_approval_evidence_v2(p_session_token text, p_operation_id text, p_file_name text, p_mime_type text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.prepare_inventory_approval_evidence_v2(p_session_token text, p_operation_id text, p_file_name text, p_mime_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.prepare_inventory_approval_evidence_v2(p_session_token text, p_operation_id text, p_file_name text, p_mime_type text) TO anon;
GRANT ALL ON FUNCTION public.prepare_inventory_approval_evidence_v2(p_session_token text, p_operation_id text, p_file_name text, p_mime_type text) TO service_role;


--
-- Name: FUNCTION product_details_update_v1(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.product_details_update_v1(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric) FROM PUBLIC;
GRANT ALL ON FUNCTION public.product_details_update_v1(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric) TO anon;
GRANT ALL ON FUNCTION public.product_details_update_v1(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric) TO service_role;


--
-- Name: FUNCTION product_details_update_v2(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.product_details_update_v2(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.product_details_update_v2(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) TO anon;
GRANT ALL ON FUNCTION public.product_details_update_v2(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean) TO service_role;


--
-- Name: FUNCTION product_details_update_v3(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.product_details_update_v3(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.product_details_update_v3(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) TO anon;
GRANT ALL ON FUNCTION public.product_details_update_v3(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text) TO service_role;


--
-- Name: FUNCTION product_details_update_v4(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text, p_category text, p_map_element_id text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.product_details_update_v4(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text, p_category text, p_map_element_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.product_details_update_v4(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text, p_category text, p_map_element_id text) TO anon;
GRANT ALL ON FUNCTION public.product_details_update_v4(p_session_token text, p_product_id uuid, p_product_name text, p_sku text, p_product_price numeric, p_description text, p_manufacturer text, p_model text, p_product_size text, p_shelf_level text, p_bin_number text, p_image_url text, p_unit text, p_max_quantity numeric, p_requires_loading boolean, p_color text, p_category text, p_map_element_id text) TO service_role;


--
-- Name: FUNCTION product_map_assignment_v1(p_session_token text, p_product_id uuid, p_map_element_id text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.product_map_assignment_v1(p_session_token text, p_product_id uuid, p_map_element_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.product_map_assignment_v1(p_session_token text, p_product_id uuid, p_map_element_id text) TO anon;
GRANT ALL ON FUNCTION public.product_map_assignment_v1(p_session_token text, p_product_id uuid, p_map_element_id text) TO service_role;


--
-- Name: FUNCTION product_stock_history_v1(p_session_token text, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.product_stock_history_v1(p_session_token text, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.product_stock_history_v1(p_session_token text, p_product_id uuid) TO anon;
GRANT ALL ON FUNCTION public.product_stock_history_v1(p_session_token text, p_product_id uuid) TO service_role;


--
-- Name: FUNCTION profile_admin_reset_password_v1(p_session_token text, p_target_profile_id bigint, p_new_password text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.profile_admin_reset_password_v1(p_session_token text, p_target_profile_id bigint, p_new_password text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.profile_admin_reset_password_v1(p_session_token text, p_target_profile_id bigint, p_new_password text) TO anon;
GRANT ALL ON FUNCTION public.profile_admin_reset_password_v1(p_session_token text, p_target_profile_id bigint, p_new_password text) TO service_role;


--
-- Name: FUNCTION profile_change_password_v1(p_session_token text, p_current_password text, p_new_password text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.profile_change_password_v1(p_session_token text, p_current_password text, p_new_password text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.profile_change_password_v1(p_session_token text, p_current_password text, p_new_password text) TO anon;
GRANT ALL ON FUNCTION public.profile_change_password_v1(p_session_token text, p_current_password text, p_new_password text) TO service_role;


--
-- Name: FUNCTION profile_login_v1(p_username text, p_password text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.profile_login_v1(p_username text, p_password text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.profile_login_v1(p_username text, p_password text) TO anon;
GRANT ALL ON FUNCTION public.profile_login_v1(p_username text, p_password text) TO service_role;


--
-- Name: FUNCTION profile_logout_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.profile_logout_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.profile_logout_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.profile_logout_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION profile_restore_session_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.profile_restore_session_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.profile_restore_session_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.profile_restore_session_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION profile_verify_password_v1(p_session_token text, p_password text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.profile_verify_password_v1(p_session_token text, p_password text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.profile_verify_password_v1(p_session_token text, p_password text) TO anon;
GRANT ALL ON FUNCTION public.profile_verify_password_v1(p_session_token text, p_password text) TO service_role;


--
-- Name: FUNCTION publish_forecast_execution_result_v1(p_job_id uuid, p_lease_token uuid, p_output_bundle jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.publish_forecast_execution_result_v1(p_job_id uuid, p_lease_token uuid, p_output_bundle jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.publish_forecast_execution_result_v1(p_job_id uuid, p_lease_token uuid, p_output_bundle jsonb) TO service_role;


--
-- Name: FUNCTION read_store_map_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.read_store_map_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.read_store_map_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.read_store_map_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION reconcile_forecast_recommendation_v1(p_session_token text, p_request_id uuid, p_recommendation_id bigint, p_confirm_no_receipts boolean, p_confirmation_note text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.reconcile_forecast_recommendation_v1(p_session_token text, p_request_id uuid, p_recommendation_id bigint, p_confirm_no_receipts boolean, p_confirmation_note text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.reconcile_forecast_recommendation_v1(p_session_token text, p_request_id uuid, p_recommendation_id bigint, p_confirm_no_receipts boolean, p_confirmation_note text) TO service_role;


--
-- Name: FUNCTION record_blocked_staff_login_v1(p_session_token text, p_reason text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.record_blocked_staff_login_v1(p_session_token text, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_blocked_staff_login_v1(p_session_token text, p_reason text) TO anon;
GRANT ALL ON FUNCTION public.record_blocked_staff_login_v1(p_session_token text, p_reason text) TO service_role;


--
-- Name: FUNCTION recover_forecast_job_v1(p_location_id uuid, p_job_id uuid, p_approval_id uuid, p_operator_id bigint, p_reason text, p_expected_implementation_digest text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.recover_forecast_job_v1(p_location_id uuid, p_job_id uuid, p_approval_id uuid, p_operator_id bigint, p_reason text, p_expected_implementation_digest text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.recover_forecast_job_v1(p_location_id uuid, p_job_id uuid, p_approval_id uuid, p_operator_id bigint, p_reason text, p_expected_implementation_digest text) TO service_role;


--
-- Name: FUNCTION reject_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.reject_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.reject_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text) TO anon;
GRANT ALL ON FUNCTION public.reject_inventory_approval_request_v1(p_session_token text, p_request_id uuid, p_review_note text) TO service_role;


--
-- Name: FUNCTION renew_forecast_job_lease_v1(p_job_id uuid, p_lease_token uuid, p_lease_seconds integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.renew_forecast_job_lease_v1(p_job_id uuid, p_lease_token uuid, p_lease_seconds integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.renew_forecast_job_lease_v1(p_job_id uuid, p_lease_token uuid, p_lease_seconds integer) TO service_role;


--
-- Name: FUNCTION resolve_order_notifications_on_complete_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.resolve_order_notifications_on_complete_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.resolve_order_notifications_on_complete_v1() TO service_role;


--
-- Name: FUNCTION rolling_checkout_sales_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.rolling_checkout_sales_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.rolling_checkout_sales_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.rolling_checkout_sales_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION save_forecast_recommendation_snapshot_v1(p_session_token text, p_request_id uuid, p_product_id uuid, p_forecast_model text, p_forecast_version text, p_training_history_days integer, p_experimental_model boolean, p_forecast_generated_at timestamp with time zone, p_forecast_source_data_as_of timestamp with time zone, p_planning_horizon_days integer, p_forecast_period_start date, p_forecast_period_end date, p_predicted_demand numeric, p_available_inventory numeric, p_inventory_unit text, p_assumptions jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.save_forecast_recommendation_snapshot_v1(p_session_token text, p_request_id uuid, p_product_id uuid, p_forecast_model text, p_forecast_version text, p_training_history_days integer, p_experimental_model boolean, p_forecast_generated_at timestamp with time zone, p_forecast_source_data_as_of timestamp with time zone, p_planning_horizon_days integer, p_forecast_period_start date, p_forecast_period_end date, p_predicted_demand numeric, p_available_inventory numeric, p_inventory_unit text, p_assumptions jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.save_forecast_recommendation_snapshot_v1(p_session_token text, p_request_id uuid, p_product_id uuid, p_forecast_model text, p_forecast_version text, p_training_history_days integer, p_experimental_model boolean, p_forecast_generated_at timestamp with time zone, p_forecast_source_data_as_of timestamp with time zone, p_planning_horizon_days integer, p_forecast_period_start date, p_forecast_period_end date, p_predicted_demand numeric, p_available_inventory numeric, p_inventory_unit text, p_assumptions jsonb) TO service_role;


--
-- Name: FUNCTION save_store_map_v1(p_session_token text, p_expected_layout jsonb, p_new_layout jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.save_store_map_v1(p_session_token text, p_expected_layout jsonb, p_new_layout jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.save_store_map_v1(p_session_token text, p_expected_layout jsonb, p_new_layout jsonb) TO anon;
GRANT ALL ON FUNCTION public.save_store_map_v1(p_session_token text, p_expected_layout jsonb, p_new_layout jsonb) TO service_role;


--
-- Name: FUNCTION set_order_loading_instructions_v1(p_session_token text, p_order_id uuid, p_truck_identifier text, p_bodegero_note text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_order_loading_instructions_v1(p_session_token text, p_order_id uuid, p_truck_identifier text, p_bodegero_note text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_order_loading_instructions_v1(p_session_token text, p_order_id uuid, p_truck_identifier text, p_bodegero_note text) TO anon;
GRANT ALL ON FUNCTION public.set_order_loading_instructions_v1(p_session_token text, p_order_id uuid, p_truck_identifier text, p_bodegero_note text) TO service_role;


--
-- Name: FUNCTION signal_approval_request_change_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.signal_approval_request_change_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.signal_approval_request_change_v1() TO service_role;


--
-- Name: FUNCTION signal_notification_change_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.signal_notification_change_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.signal_notification_change_v1() TO service_role;


--
-- Name: FUNCTION signal_order_history_change_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.signal_order_history_change_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.signal_order_history_change_v1() TO service_role;


--
-- Name: FUNCTION signal_profile_session_change_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.signal_profile_session_change_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.signal_profile_session_change_v1() TO service_role;


--
-- Name: FUNCTION signal_staff_presence_change_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.signal_staff_presence_change_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.signal_staff_presence_change_v1() TO service_role;


--
-- Name: FUNCTION staff_configuration_snapshot_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.staff_configuration_snapshot_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.staff_configuration_snapshot_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.staff_configuration_snapshot_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION staff_create_v1(p_session_token text, p_name text, p_username text, p_password text, p_role text, p_email text, p_phone text, p_address text); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.staff_create_v1(p_session_token text, p_name text, p_username text, p_password text, p_role text, p_email text, p_phone text, p_address text) TO anon;
GRANT ALL ON FUNCTION public.staff_create_v1(p_session_token text, p_name text, p_username text, p_password text, p_role text, p_email text, p_phone text, p_address text) TO authenticated;
GRANT ALL ON FUNCTION public.staff_create_v1(p_session_token text, p_name text, p_username text, p_password text, p_role text, p_email text, p_phone text, p_address text) TO service_role;


--
-- Name: FUNCTION staff_performance_v1(p_session_token text, p_role text, p_period_start timestamp with time zone, p_period_end timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.staff_performance_v1(p_session_token text, p_role text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.staff_performance_v1(p_session_token text, p_role text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.staff_performance_v1(p_session_token text, p_role text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO service_role;


--
-- Name: FUNCTION staff_presence_list_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.staff_presence_list_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.staff_presence_list_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.staff_presence_list_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION staff_presence_write_v1(p_session_token text, p_event text, p_is_online boolean, p_current_module text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.staff_presence_write_v1(p_session_token text, p_event text, p_is_online boolean, p_current_module text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.staff_presence_write_v1(p_session_token text, p_event text, p_is_online boolean, p_current_module text) TO anon;
GRANT ALL ON FUNCTION public.staff_presence_write_v1(p_session_token text, p_event text, p_is_online boolean, p_current_module text) TO service_role;


--
-- Name: FUNCTION staff_profile_v1(p_session_token text, p_target_profile_id bigint); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.staff_profile_v1(p_session_token text, p_target_profile_id bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION public.staff_profile_v1(p_session_token text, p_target_profile_id bigint) TO anon;
GRANT ALL ON FUNCTION public.staff_profile_v1(p_session_token text, p_target_profile_id bigint) TO service_role;


--
-- Name: FUNCTION staff_update_role_v1(p_session_token text, p_target_profile_id bigint, p_role text); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.staff_update_role_v1(p_session_token text, p_target_profile_id bigint, p_role text) TO anon;
GRANT ALL ON FUNCTION public.staff_update_role_v1(p_session_token text, p_target_profile_id bigint, p_role text) TO authenticated;
GRANT ALL ON FUNCTION public.staff_update_role_v1(p_session_token text, p_target_profile_id bigint, p_role text) TO service_role;


--
-- Name: FUNCTION start_order_loading_clock_v1(p_session_token text, p_order_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.start_order_loading_clock_v1(p_session_token text, p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.start_order_loading_clock_v1(p_session_token text, p_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.start_order_loading_clock_v1(p_session_token text, p_order_id uuid) TO service_role;


--
-- Name: FUNCTION stock_movements_page_v1(p_session_token text, p_page integer, p_page_size integer, p_filter text, p_search text, p_period_start timestamp with time zone, p_period_end timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.stock_movements_page_v1(p_session_token text, p_page integer, p_page_size integer, p_filter text, p_search text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.stock_movements_page_v1(p_session_token text, p_page integer, p_page_size integer, p_filter text, p_search text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.stock_movements_page_v1(p_session_token text, p_page integer, p_page_size integer, p_filter text, p_search text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO authenticated;
GRANT ALL ON FUNCTION public.stock_movements_page_v1(p_session_token text, p_page integer, p_page_size integer, p_filter text, p_search text, p_period_start timestamp with time zone, p_period_end timestamp with time zone) TO service_role;


--
-- Name: FUNCTION store_settings_snapshot_v1(p_session_token text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.store_settings_snapshot_v1(p_session_token text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.store_settings_snapshot_v1(p_session_token text) TO anon;
GRANT ALL ON FUNCTION public.store_settings_snapshot_v1(p_session_token text) TO service_role;


--
-- Name: FUNCTION supersede_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.supersede_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.supersede_forecast_job_v1(p_job_id uuid, p_lease_token uuid, p_safe_error_code text) TO service_role;


--
-- Name: FUNCTION sync_gcash_destination_history_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.sync_gcash_destination_history_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.sync_gcash_destination_history_v1() TO service_role;


--
-- Name: FUNCTION sync_order_history_v1(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.sync_order_history_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.sync_order_history_v1() TO service_role;


--
-- Name: FUNCTION transition_stock_notification_v1(p_session_token text, p_item_id text, p_status text, p_title text, p_body text, p_type text, p_priority text, p_payload jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.transition_stock_notification_v1(p_session_token text, p_item_id text, p_status text, p_title text, p_body text, p_type text, p_priority text, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.transition_stock_notification_v1(p_session_token text, p_item_id text, p_status text, p_title text, p_body text, p_type text, p_priority text, p_payload jsonb) TO anon;
GRANT ALL ON FUNCTION public.transition_stock_notification_v1(p_session_token text, p_item_id text, p_status text, p_title text, p_body text, p_type text, p_priority text, p_payload jsonb) TO service_role;


--
-- Name: FUNCTION update_cashier_discount_limit_v1(p_session_token text, p_limit_pct numeric); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_cashier_discount_limit_v1(p_session_token text, p_limit_pct numeric) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_cashier_discount_limit_v1(p_session_token text, p_limit_pct numeric) TO anon;
GRANT ALL ON FUNCTION public.update_cashier_discount_limit_v1(p_session_token text, p_limit_pct numeric) TO service_role;


--
-- Name: FUNCTION update_secondary_gcash_qr_v1(p_session_token text, p_gcash_qr_url text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_secondary_gcash_qr_v1(p_session_token text, p_gcash_qr_url text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_secondary_gcash_qr_v1(p_session_token text, p_gcash_qr_url text) TO anon;
GRANT ALL ON FUNCTION public.update_secondary_gcash_qr_v1(p_session_token text, p_gcash_qr_url text) TO service_role;


--
-- Name: FUNCTION update_settings_dashboard_v1(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_enabled boolean, p_gcash_account_name text, p_gcash_number text, p_cashier_limits jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_settings_dashboard_v1(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_enabled boolean, p_gcash_account_name text, p_gcash_number text, p_cashier_limits jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_settings_dashboard_v1(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_enabled boolean, p_gcash_account_name text, p_gcash_number text, p_cashier_limits jsonb) TO anon;
GRANT ALL ON FUNCTION public.update_settings_dashboard_v1(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_enabled boolean, p_gcash_account_name text, p_gcash_number text, p_cashier_limits jsonb) TO service_role;


--
-- Name: FUNCTION update_settings_dashboard_v2(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_account_name text, p_gcash_number text, p_gcash_alt_account_name text, p_gcash_alt_number text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_settings_dashboard_v2(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_account_name text, p_gcash_number text, p_gcash_alt_account_name text, p_gcash_alt_number text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_settings_dashboard_v2(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_account_name text, p_gcash_number text, p_gcash_alt_account_name text, p_gcash_alt_number text) TO anon;
GRANT ALL ON FUNCTION public.update_settings_dashboard_v2(p_session_token text, p_auto_assign_orders boolean, p_max_helper_orders integer, p_max_approved_discount numeric, p_default_cashier_limit numeric, p_gcash_account_name text, p_gcash_number text, p_gcash_alt_account_name text, p_gcash_alt_number text) TO service_role;


--
-- Name: FUNCTION update_staff_account_v1(p_session_token text, p_target_profile_id bigint, p_name text, p_email text, p_phone text, p_role text, p_is_active boolean, p_address text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_staff_account_v1(p_session_token text, p_target_profile_id bigint, p_name text, p_email text, p_phone text, p_role text, p_is_active boolean, p_address text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_staff_account_v1(p_session_token text, p_target_profile_id bigint, p_name text, p_email text, p_phone text, p_role text, p_is_active boolean, p_address text) TO anon;
GRANT ALL ON FUNCTION public.update_staff_account_v1(p_session_token text, p_target_profile_id bigint, p_name text, p_email text, p_phone text, p_role text, p_is_active boolean, p_address text) TO service_role;


--
-- Name: FUNCTION update_store_access_settings_v1(p_session_token text, p_settings jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_store_access_settings_v1(p_session_token text, p_settings jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_store_access_settings_v1(p_session_token text, p_settings jsonb) TO anon;
GRANT ALL ON FUNCTION public.update_store_access_settings_v1(p_session_token text, p_settings jsonb) TO service_role;


--
-- Name: FUNCTION update_store_dashboard_settings_v1(p_session_token text, p_section text, p_payload jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_store_dashboard_settings_v1(p_session_token text, p_section text, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_store_dashboard_settings_v1(p_session_token text, p_section text, p_payload jsonb) TO anon;
GRANT ALL ON FUNCTION public.update_store_dashboard_settings_v1(p_session_token text, p_section text, p_payload jsonb) TO service_role;


--
-- Name: FUNCTION update_store_payment_settings_v1(p_session_token text, p_gcash_qr_url text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_store_payment_settings_v1(p_session_token text, p_gcash_qr_url text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_store_payment_settings_v1(p_session_token text, p_gcash_qr_url text) TO anon;
GRANT ALL ON FUNCTION public.update_store_payment_settings_v1(p_session_token text, p_gcash_qr_url text) TO service_role;


--
-- Name: FUNCTION upsert_forecast_replenishment_config_v1(p_session_token text, p_product_id uuid, p_supplier_lead_time_days integer, p_review_period_days integer, p_safety_stock numeric, p_minimum_order_quantity numeric, p_supplier_pack_size numeric, p_supplier_order_unit text, p_unit_conversion_factor numeric, p_confirmed_incoming_quantity numeric, p_incoming_quantity_verified boolean, p_backorder_quantity numeric, p_backorder_quantity_verified boolean, p_supplier_availability text, p_data_source text, p_source_captured_at timestamp with time zone, p_rationale text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.upsert_forecast_replenishment_config_v1(p_session_token text, p_product_id uuid, p_supplier_lead_time_days integer, p_review_period_days integer, p_safety_stock numeric, p_minimum_order_quantity numeric, p_supplier_pack_size numeric, p_supplier_order_unit text, p_unit_conversion_factor numeric, p_confirmed_incoming_quantity numeric, p_incoming_quantity_verified boolean, p_backorder_quantity numeric, p_backorder_quantity_verified boolean, p_supplier_availability text, p_data_source text, p_source_captured_at timestamp with time zone, p_rationale text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.upsert_forecast_replenishment_config_v1(p_session_token text, p_product_id uuid, p_supplier_lead_time_days integer, p_review_period_days integer, p_safety_stock numeric, p_minimum_order_quantity numeric, p_supplier_pack_size numeric, p_supplier_order_unit text, p_unit_conversion_factor numeric, p_confirmed_incoming_quantity numeric, p_incoming_quantity_verified boolean, p_backorder_quantity numeric, p_backorder_quantity_verified boolean, p_supplier_availability text, p_data_source text, p_source_captured_at timestamp with time zone, p_rationale text) TO anon;
GRANT ALL ON FUNCTION public.upsert_forecast_replenishment_config_v1(p_session_token text, p_product_id uuid, p_supplier_lead_time_days integer, p_review_period_days integer, p_safety_stock numeric, p_minimum_order_quantity numeric, p_supplier_pack_size numeric, p_supplier_order_unit text, p_unit_conversion_factor numeric, p_confirmed_incoming_quantity numeric, p_incoming_quantity_verified boolean, p_backorder_quantity numeric, p_backorder_quantity_verified boolean, p_supplier_availability text, p_data_source text, p_source_captured_at timestamp with time zone, p_rationale text) TO service_role;


--
-- Name: FUNCTION upsert_notification_lifecycle_v1(p_session_token text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.upsert_notification_lifecycle_v1(p_session_token text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION public.upsert_notification_lifecycle_v1(p_session_token text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone) TO anon;
GRANT ALL ON FUNCTION public.upsert_notification_lifecycle_v1(p_session_token text, p_lifecycle_key text, p_target_roles text[], p_title text, p_body text, p_type text, p_priority text, p_payload jsonb, p_created_at timestamp with time zone) TO service_role;


--
-- Name: FUNCTION verify_heavy_order_item_v1(p_session_token text, p_order_id uuid, p_product_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.verify_heavy_order_item_v1(p_session_token text, p_order_id uuid, p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.verify_heavy_order_item_v1(p_session_token text, p_order_id uuid, p_product_id uuid) TO anon;
GRANT ALL ON FUNCTION public.verify_heavy_order_item_v1(p_session_token text, p_order_id uuid, p_product_id uuid) TO service_role;


--
-- Name: TABLE order_history; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.order_history TO service_role;


--
-- Name: TABLE orders; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN,UPDATE ON TABLE public.orders TO anon;
GRANT SELECT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN,UPDATE ON TABLE public.orders TO authenticated;
GRANT ALL ON TABLE public.orders TO service_role;


--
-- Name: TABLE products; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.products TO anon;
GRANT ALL ON TABLE public.products TO authenticated;
GRANT ALL ON TABLE public.products TO service_role;


--
-- Name: TABLE password_recovery_challenges; Type: ACL; Schema: private; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE private.password_recovery_challenges TO service_role;


--
-- Name: TABLE approval_request_realtime_signals; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.approval_request_realtime_signals TO service_role;
GRANT SELECT ON TABLE public.approval_request_realtime_signals TO anon;


--
-- Name: TABLE bodegero_loading_clocks; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.bodegero_loading_clocks TO service_role;


--
-- Name: TABLE export_log; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.export_log TO anon;
GRANT ALL ON TABLE public.export_log TO authenticated;
GRANT ALL ON TABLE public.export_log TO service_role;


--
-- Name: SEQUENCE export_log_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON SEQUENCE public.export_log_id_seq TO anon;
GRANT ALL ON SEQUENCE public.export_log_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.export_log_id_seq TO service_role;


--
-- Name: TABLE locations; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.locations TO anon;
GRANT ALL ON TABLE public.locations TO authenticated;
GRANT ALL ON TABLE public.locations TO service_role;


--
-- Name: TABLE measurements; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.measurements TO anon;
GRANT ALL ON TABLE public.measurements TO authenticated;
GRANT ALL ON TABLE public.measurements TO service_role;


--
-- Name: SEQUENCE measurements_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON SEQUENCE public.measurements_id_seq TO anon;
GRANT ALL ON SEQUENCE public.measurements_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.measurements_id_seq TO service_role;


--
-- Name: TABLE notification_reads; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.notification_reads TO anon;
GRANT ALL ON TABLE public.notification_reads TO authenticated;
GRANT ALL ON TABLE public.notification_reads TO service_role;


--
-- Name: TABLE notification_realtime_signals; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.notification_realtime_signals TO service_role;
GRANT SELECT ON TABLE public.notification_realtime_signals TO anon;


--
-- Name: TABLE notifications; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.notifications TO anon;
GRANT ALL ON TABLE public.notifications TO authenticated;
GRANT ALL ON TABLE public.notifications TO service_role;


--
-- Name: TABLE order_heavy_scans; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.order_heavy_scans TO service_role;


--
-- Name: TABLE order_history_realtime_signals; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.order_history_realtime_signals TO service_role;
GRANT SELECT ON TABLE public.order_history_realtime_signals TO anon;


--
-- Name: TABLE order_loading_proofs; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.order_loading_proofs TO service_role;


--
-- Name: TABLE product_forecasts; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.product_forecasts TO anon;
GRANT ALL ON TABLE public.product_forecasts TO authenticated;
GRANT ALL ON TABLE public.product_forecasts TO service_role;


--
-- Name: TABLE profile_session_realtime_signals; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.profile_session_realtime_signals TO service_role;
GRANT SELECT ON TABLE public.profile_session_realtime_signals TO anon;


--
-- Name: TABLE profiles; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.profiles TO anon;
GRANT ALL ON TABLE public.profiles TO authenticated;
GRANT ALL ON TABLE public.profiles TO service_role;


--
-- Name: SEQUENCE profiles_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON SEQUENCE public.profiles_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profiles_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profiles_id_seq TO service_role;


--
-- Name: TABLE staff_presence; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.staff_presence TO anon;
GRANT ALL ON TABLE public.staff_presence TO authenticated;
GRANT ALL ON TABLE public.staff_presence TO service_role;


--
-- Name: TABLE staff_presence_realtime_signals; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.staff_presence_realtime_signals TO service_role;
GRANT SELECT ON TABLE public.staff_presence_realtime_signals TO anon;


--
-- Name: TABLE staff_session_logs; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.staff_session_logs TO anon;
GRANT ALL ON TABLE public.staff_session_logs TO authenticated;
GRANT ALL ON TABLE public.staff_session_logs TO service_role;


--
-- Name: TABLE stock_notification_states; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.stock_notification_states TO anon;
GRANT ALL ON TABLE public.stock_notification_states TO authenticated;
GRANT ALL ON TABLE public.stock_notification_states TO service_role;


--
-- Name: TABLE store_access_settings; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.store_access_settings TO anon;
GRANT ALL ON TABLE public.store_access_settings TO authenticated;
GRANT ALL ON TABLE public.store_access_settings TO service_role;


--
-- Name: TABLE store_map; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.store_map TO anon;
GRANT ALL ON TABLE public.store_map TO authenticated;
GRANT ALL ON TABLE public.store_map TO service_role;


--
-- Name: TABLE store_settings; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.store_settings TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.store_settings TO authenticated;
GRANT ALL ON TABLE public.store_settings TO service_role;


--
-- Name: SEQUENCE store_settings_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON SEQUENCE public.store_settings_id_seq TO anon;
GRANT ALL ON SEQUENCE public.store_settings_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.store_settings_id_seq TO service_role;


--
-- Name: TABLE threshold; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.threshold TO anon;
GRANT ALL ON TABLE public.threshold TO authenticated;
GRANT ALL ON TABLE public.threshold TO service_role;


--
-- Name: SEQUENCE threshold_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON SEQUENCE public.threshold_id_seq TO anon;
GRANT ALL ON SEQUENCE public.threshold_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.threshold_id_seq TO service_role;


--
-- Name: TABLE transaction_history; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.transaction_history TO anon;
GRANT ALL ON TABLE public.transaction_history TO authenticated;
GRANT ALL ON TABLE public.transaction_history TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: -
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: -
--



--
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: public; Owner: -
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: public; Owner: -
--



--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: -
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: -
--



--
-- PostgreSQL database dump complete
--


