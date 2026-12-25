SELECT
    d.year,
    d.quarter,
    d.month,
    s.store_name,
    SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_store s ON f.store_id = s.store_id
GROUP BY d.year, d.quarter, d.month, s.store_name
ORDER BY d.year, d.quarter, d.month, s.store_name;