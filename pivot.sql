SELECT
    s.region,
    SUM(CASE WHEN d.quarter = 1 THEN f.net_sales ELSE 0 END) AS q1_net_sales,
    SUM(CASE WHEN d.quarter = 2 THEN f.net_sales ELSE 0 END) AS q2_net_sales,
    SUM(CASE WHEN d.quarter = 3 THEN f.net_sales ELSE 0 END) AS q3_net_sales,
    SUM(CASE WHEN d.quarter = 4 THEN f.net_sales ELSE 0 END) AS q4_net_sales,
    SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date d ON f.date_key = d.date_key
GROUP BY s.region
ORDER BY s.region;