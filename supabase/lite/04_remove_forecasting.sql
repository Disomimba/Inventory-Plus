-- Inventory Plus Lite: remove v3's demand-forecasting system (forecast
-- jobs, results, recommendations, replenishment settings and the triggers
-- that fed them). The Lite app has no forecasting screens.
-- Safe to run more than once.

-- Triggers on core tables that wrote into the forecast tables.
drop trigger if exists order_history_forecast_demand_revision_v1 on public.order_history;
drop trigger if exists products_forecast_input_revision_v1 on public.products;
drop trigger if exists signal_initial_forecast_v1 on public.products;

-- Views.
drop view if exists private.forecast_defense_daily_demand_v1;
drop view if exists private.forecast_defense_receipt_lines_v1;

-- Tables (with their own triggers and keys).
drop table if exists private.forecast_defense_actual_snapshots_v1 cascade;
drop table if exists private.forecast_defense_checkout_repair_v1 cascade;
drop table if exists private.forecast_defense_evaluation_manifest_v1 cascade;
drop table if exists private.forecast_defense_frozen_payload_v1 cascade;
drop table if exists private.forecast_defense_inventory_reconciliation_v1 cascade;
drop table if exists private.forecast_defense_preliminary_payload_v1 cascade;
drop table if exists private.forecast_execution_results cascade;
drop table if exists private.forecast_input_revisions cascade;
drop table if exists private.forecast_jobs cascade;
drop table if exists private.forecast_receipt_mapping_review_v1 cascade;
drop table if exists private.forecast_receipt_staging cascade;
drop table if exists private.restock_forecast_evidence cascade;
drop table if exists public.forecast_recommendation_receipt_allocations cascade;
drop table if exists public.forecast_recommendation_reconciliations cascade;
drop table if exists public.forecast_recommendation_snapshots cascade;
drop table if exists public.forecast_replenishment_configs cascade;
drop table if exists public.product_forecasts cascade;

-- Functions.
drop function if exists private.acknowledge_initial_forecast_v1;
drop function if exists private.assert_successful_forecast_job_has_result_v1;
drop function if exists private.forecast_defense_certify_actuals_v1;
drop function if exists private.forecast_maintenance_scope_v1;
drop function if exists private.forecast_order_demand_contributions_v1;
drop function if exists private.guard_forecast_recovery_v1;
drop function if exists private.protect_forecast_execution_result_v1;
drop function if exists private.reject_forecast_recommendation_mutation_v1;
drop function if exists private.signal_initial_forecast_v1;
drop function if exists private.track_product_forecast_revision_v1;
drop function if exists private.validate_forecast_execution_result_v1;
drop function if exists public.capture_restock_forecast_evidence_v1;
drop function if exists public.claim_forecast_job_v1;
drop function if exists public.fail_forecast_job_v1;
drop function if exists public.forecast_active_products_v1;
drop function if exists public.forecast_applied_restocks_v1;
drop function if exists public.forecast_daily_demand_v1;
drop function if exists public.forecast_defense_read_frozen_v1;
drop function if exists public.forecast_enqueue_jobs_v1;
drop function if exists public.forecast_history_breakdown_page_v1;
drop function if exists public.forecast_history_coverage_v2;
drop function if exists public.forecast_initial_pending_page_v1;
drop function if exists public.forecast_initialize_revisions_v1;
drop function if exists public.forecast_jobs_page_v1;
drop function if exists public.forecast_maintenance_demand_v1;
drop function if exists public.forecast_maintenance_enqueue_v1;
drop function if exists public.forecast_maintenance_lightgbm_page_v1;
drop function if exists public.forecast_maintenance_page_v1;
drop function if exists public.forecast_monitoring_cycle_page_v1;
drop function if exists public.forecast_product_context_v1;
drop function if exists public.forecast_recommendation_snapshot_by_request_v1;
drop function if exists public.forecast_recommendation_tracking_v1;
drop function if exists public.forecast_replenishment_config_v1;
drop function if exists public.forecast_request_jobs_v1;
drop function if exists public.forecast_restock_cycles_v1;
drop function if exists public.forecast_saved_result_page_v1;
drop function if exists public.forecast_snapshot_page_v1;
drop function if exists public.forecast_snapshot_page_v2;
drop function if exists public.forecast_worker_daily_demand_v1;
drop function if exists public.match_forecast_recommendation_receipt_v1;
drop function if exists public.publish_forecast_execution_result_v1;
drop function if exists public.reconcile_forecast_recommendation_v1;
drop function if exists public.recover_forecast_job_v1;
drop function if exists public.renew_forecast_job_lease_v1;
drop function if exists public.save_forecast_recommendation_snapshot_v1;
drop function if exists public.supersede_forecast_job_v1;
drop function if exists public.upsert_forecast_replenishment_config_v1;
drop function if exists private.track_order_history_demand_revision_v1;
drop function if exists private.reject_restock_evidence_mutation_v1;
drop function if exists private.historical_preliminary_evidence_v1;

-- Index on products that only the forecast tables' keys used.
drop index if exists public.products_forecast_scope_uq;
