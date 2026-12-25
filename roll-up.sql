SELECT
    s.region,
    d.year,
    d.quarter,
    SUM(f.quantity_sold) AS total_qty,
    SUM(f.gross_sales) AS total_gross,
    SUM(f.net_sales) AS total_net
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_date d ON f.date_key = d.date_key
GROUP BY ROLLUP (s.region, d.year, d.quarter)
ORDER BY s.region NULLS LAST, d.year NULLS LAST, d.quarter NULLS LAST;