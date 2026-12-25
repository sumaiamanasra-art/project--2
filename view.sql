CREATE OR REPLACE VIEW vw_sales_analytics AS
SELECT
    f.invoice_id,
    d.full_date,
    d.year,
    d.quarter,
    d.month,
    d.month_name,
    s.store_id,
    s.store_name,
    s.city AS store_city,
    s.region,
    s.store_type,
    p.product_id,
    p.product_name,
    p.category,
    p.sub_category,
    p.brand,
    c.customer_id,
    c.customer_segment,
    c.loyalty_tier,
    f.quantity_sold,
    f.unit_price,
    f.discount_amount,
    f.gross_sales,
    f.net_sales
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_product p ON f.product_id = p.product_id
JOIN dim_customer c ON f.customer_id = c.customer_id;