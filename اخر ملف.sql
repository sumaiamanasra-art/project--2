

SELECT s.region, d.year, d.quarter,
       SUM(f.quantity_sold) AS total_qty,
       SUM(f.gross_sales)   AS total_gross,
       SUM(f.net_sales)     AS total_net
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date  d ON f.date_key = d.date_key
GROUP BY ROLLUP (s.region, d.year, d.quarter)
ORDER BY s.region NULLS LAST, d.year NULLS LAST, d.quarter NULLS LAST;


SELECT d.year, d.quarter, d.month, s.store_name,
       SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_date  d ON f.date_key = d.date_key
JOIN dim_store s ON f.store_id = s.store_id
GROUP BY d.year, d.quarter, d.month, s.store_name
ORDER BY d.year, d.quarter, d.month, s.store_name;


SELECT s.store_name, d.month_name,
       SUM(f.quantity_sold) AS total_qty,
       SUM(f.net_sales)     AS total_net_sales
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date  d ON f.date_key = d.date_key
WHERE s.region = 'Central'
GROUP BY s.store_name, d.month, d.month_name
ORDER BY d.month;

SELECT s.region, s.store_type, d.quarter, p.category,
       SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_store   s ON f.store_id   = s.store_id
JOIN dim_date    d ON f.date_key   = d.date_key
JOIN dim_product p ON f.product_id = p.product_id
WHERE s.region IN ('Central', 'North')
  AND d.quarter IN (1, 2)
  AND f.discount_amount > 0
GROUP BY s.region, s.store_type, d.quarter, p.category
ORDER BY d.quarter, s.region;


SELECT s.region,
       SUM(CASE WHEN d.quarter = 1 THEN f.net_sales ELSE 0 END) AS q1_net_sales,
       SUM(CASE WHEN d.quarter = 2 THEN f.net_sales ELSE 0 END) AS q2_net_sales,
       SUM(CASE WHEN d.quarter = 3 THEN f.net_sales ELSE 0 END) AS q3_net_sales,
       SUM(CASE WHEN d.quarter = 4 THEN f.net_sales ELSE 0 END) AS q4_net_sales,
       SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date  d ON f.date_key = d.date_key
GROUP BY s.region
ORDER BY s.region;