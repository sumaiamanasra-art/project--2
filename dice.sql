SELECT
    s.region,
    s.store_type,
    d.quarter,
    p.category,
    SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_id = p.product_id
WHERE s.region IN ('Central', 'North')
  AND d.quarter IN (1, 2)
  AND f.discount_amount > 0
GROUP BY s.region, s.store_type, d.quarter, p.category
ORDER BY d.quarter, s.region;