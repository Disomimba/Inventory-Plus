-- Inventory Plus Lite: 5 sample items copied from Inventory Plus v3
-- (name, category, brand, size, price, stock, unit and photo link).
-- Optional; not part of setup.sql. Safe to run more than once: an item
-- whose SKU is already in the store is skipped.

insert into public.products (
  sku, product_name, category, manufacturer, model, product_size,
  product_price, product_quantity, unit, max_quantity, color, image_url,
  location_id
)
select v.sku, v.product_name, v.category, v.manufacturer, v.model,
       v.product_size, v.product_price, v.product_quantity, v.unit,
       v.max_quantity, v.color, v.image_url, loc.id
from (values
  ('SKU-LIOA4WWZ', 'Sandpaper (Liha) #100', 'Abrasives & Tapes',
   null, null, 'Grit #100', 20.00, 263, 'pcs', 0, null,
   'https://image.made-in-china.com/2f0j00AoLlbCyKMvYg/Sandpaper-Sheets-100-Grit-Dry-Wet-Sand-Paper-9-X-11-Inch-Silicon-Carbide-Aluminum-Oxide-for-Wood-Furniture-Finishing-Metal-Sanding-and-Automotive-Polishing.jpg'),
  ('SKU-H396UFFN', 'Permacoat Semi-Gloss Latex White — 16 Liters (Tin)',
   'Latex & Masonry Paints', 'Boysen', 'B-715', '16 ltr', 3200.00, 3, 'tin',
   0, 'White', 'https://down-ph.img.susercontent.com/file/ph-11134207-7qul3-lk5bkl8vfkb3c5'),
  ('SKU-T9DMKH4A', 'Konstrukt Permaplast — 16 Liters (Tin)',
   'Putty, Skim Coat & Waterproofing', 'Boysen', 'K-201', '16 ltr', 1500.00,
   13, 'tin', 0, null,
   'https://down-ph.img.susercontent.com/file/5f68038232bc7f85d3b5af7acabb7480'),
  ('SKU-PYYE7K6Q', 'Roofgard Baguio Green — 16 Liters (Tin)',
   'Roofing Paints', 'Boysen', 'B-2550', '16 ltr', 3000.00, 4, 'tin', 0,
   'Baguio Green', 'https://ph-test-11.slatic.net/p/bbd449e9e30490762bd0b6e7938214de.jpg'),
  ('SKU-B949A5DC', 'Lacquer Thinner — 4 Liters (Gal)', 'Thinners & Reducers',
   null, null, '4 ltr', 720.00, 2, 'gal', 0, null,
   'https://images.squarespace-cdn.com/content/v1/5cff37762d1d0d00013d66cb/1588528088711-R0ABAFM9DD6XQ9G7IQ8X/Crown_LacquerThinner-1GallonCan.jpg')
) as v (sku, product_name, category, manufacturer, model, product_size,
        product_price, product_quantity, unit, max_quantity, color, image_url)
cross join public.locations loc
where loc.store_key = 'lite-main'
  and not exists (
    select 1 from public.products p
    where p.sku = v.sku and p.location_id = loc.id
  );

select count(*) as items_in_store from public.products;
