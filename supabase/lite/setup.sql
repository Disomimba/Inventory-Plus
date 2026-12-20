-- Inventory Plus Lite: set up a NEW, empty Supabase project.
-- Run from the repo root with psql (see supabase/lite/README.md):
--   psql -v ON_ERROR_STOP=1 --single-transaction -f supabase/lite/setup.sql "<Lite connection URI>"
-- Everything runs in one transaction: if any step fails, nothing is kept.

\echo 'Creating tables and functions...'
\ir 01_schema.sql
\echo 'Adding storage, realtime, cleanup job and starting rows...'
\ir 02_extras.sql
\echo 'Creating the owner account...'
\ir 03_owner.sql
\echo 'Removing forecasting...'
\ir 04_remove_forecasting.sql
\echo 'Adding per-product stock warnings...'
\ir 05_product_stock_warnings.sql
\echo 'Allowing owner price changes in the cart...'
\ir 06_cart_price_override.sql
