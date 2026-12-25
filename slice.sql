SELECT
    s.store_name,
    d.month_name,
    SUM(f.quantity_sold) AS total_qty,
    SUM(f.net_sales) AS total_net_sales
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date d ON f.date_key = d.date_key
WHERE s.region = 'Central'
GROUP BY s.store_name, d.month, d.month_name
ORDER BY d.month;