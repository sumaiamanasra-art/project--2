-- =========================================================
-- 1) فحص الجداول والأعمدة
-- =========================================================
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
ORDER BY table_name, ordinal_position;


-- =========================================================
-- 2) إنشاء الجداول الخمسة (Star Schema)
-- =========================================================
DROP TABLE IF EXISTS fact_sales CASCADE;
DROP TABLE IF EXISTS dim_customer CASCADE;
DROP TABLE IF EXISTS dim_product CASCADE;
DROP TABLE IF EXISTS dim_store CASCADE;
DROP TABLE IF EXISTS dim_date CASCADE;

CREATE TABLE dim_customer (
    customer_id VARCHAR(20) PRIMARY KEY,
    customer_segment VARCHAR(50),
    city VARCHAR(50),
    loyalty_tier VARCHAR(30)
);

CREATE TABLE dim_product (
    product_id VARCHAR(20) PRIMARY KEY,
    product_name VARCHAR(150),
    category VARCHAR(80),
    sub_category VARCHAR(80),
    brand VARCHAR(50),
    standard_cost NUMERIC(12,2)
);

CREATE TABLE dim_store (
    store_id VARCHAR(20) PRIMARY KEY,
    store_name VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(30),
    store_type VARCHAR(30)
);

CREATE TABLE dim_date (
    date_key INT PRIMARY KEY,
    full_date DATE UNIQUE NOT NULL,
    year INT NOT NULL,
    quarter INT NOT NULL,
    month INT NOT NULL,
    month_name VARCHAR(20) NOT NULL,
    day INT NOT NULL
);

CREATE TABLE fact_sales (
    invoice_id VARCHAR(30) PRIMARY KEY,
    date_key INT NOT NULL REFERENCES dim_date(date_key),
    product_id VARCHAR(20) NOT NULL REFERENCES dim_product(product_id),
    store_id VARCHAR(20) NOT NULL REFERENCES dim_store(store_id),
    customer_id VARCHAR(20) NOT NULL REFERENCES dim_customer(customer_id),
    quantity_sold INT NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL,
    discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    gross_sales NUMERIC(12,2) NOT NULL,
    net_sales NUMERIC(12,2) NOT NULL
);


-- =========================================================
-- 3) إدخال البيانات (مع تنظيف المسافات وتوحيد التواريخ و Unkn)
-- =========================================================
INSERT INTO dim_store (store_id, store_name, city, region, store_type) VALUES
('S01', TRIM('Amman City Mall'), TRIM('Amman'), TRIM('Central'), TRIM('Mall')),
('S02', TRIM('Zarqa Downtown '), TRIM('Zarqa'), TRIM('Central'), TRIM('Street')),
('S03', TRIM('Irbid Plaza    '), TRIM('Irbid'), TRIM('North  '), TRIM('Mall')),
('S04', TRIM('Aqaba Marina   '), TRIM('Aqaba'), TRIM('South  '), TRIM('Outlet'));

INSERT INTO dim_customer (customer_id, customer_segment, city, loyalty_tier) VALUES
('Unkn', 'Unknown', 'Unknown', 'None'),
('C101', 'Retail', 'Amman', 'Silver'),
('C102', 'Retail', 'Zarqa', 'Bronze'),
('C103', 'Retail', 'Irbid', 'Gold'),
('C104', 'Corporate', 'Aqaba', 'Gold'),
('C105', 'Retail', 'Amman', 'Silver'),
('C106', 'Retail', 'Zarqa', 'Bronze');

INSERT INTO dim_product (product_id, product_name, category, sub_category, brand, standard_cost) VALUES
('P001', 'Product P001', 'General', 'Item', 'BrandA', 15.0),
('P002', 'Product P002', 'Electronics', 'Accessories', 'BrandB', 50.0),
('P003', 'Product P003', 'Home', 'Decor', 'BrandA', 25.0),
('P004', 'Product P004', 'Fashion', 'Apparel', 'BrandC', 30.0),
('P005', 'Product P005', 'Home', 'Kitchen', 'BrandB', 40.0),
('P006', 'Product P006', 'Electronics', 'Audio', 'BrandC', 65.0),
('P007', 'Product P007', 'Fashion', 'Footwear', 'BrandA', 28.0),
('P008', 'Product P008', 'Electronics', 'Gadgets', 'BrandB', 45.0);

WITH raw_sales(invoice_id, raw_date, product_id, store_id, customer_id, quantity_sold, unit_price, discount_amount, gross_sales, net_sales) AS (
    VALUES
    ('INV-1001','2026-01-15','P001','S01','C101',2,20,2.0,40.0,38.0),
    ('INV-1002','16-01-2026','P002','S02','C102',1,65,0.0,65.0,65.0),
    ('INV-1003','2026-02-10','P004','S03','C103',3,42,0,126.0,126.0),
    ('INV-1004','2026-02-18','P006','S01','Unkn',1,85,10.0,85.0,75.0),
    ('INV-1005','25-03-2026','P003','S04','C104',4,35,5.0,140.0,135.0),
    ('INV-1006','2026-04-05','P005','S02','C106',2,55,0,110.0,110.0),
    ('INV-1007','2026-05-12','P007','S03','C103',5,38,8.0,190.0,182.0),
    ('INV-1008','20-06-2026','P008','S01','C105',1,60,0.0,60.0,60.0),
    ('INV-1009','2026-07-22','P001','S04','C104',3,20,3.0,60.0,57.0),
    ('INV-1010','2026-08-14','P002','S01','C101',2,65,5.0,130.0,125.0),
    ('INV-1011','30-09-2026','P006','S02','C102',1,85,0,85.0,85.0),
    ('INV-1012','2026-10-19','P004','S03','C105',2,42,4.0,84.0,80.0)
),
parsed_sales AS (
    SELECT
        invoice_id,
        CASE
            WHEN raw_date ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(raw_date, 'YYYY-MM-DD')
            ELSE TO_DATE(raw_date, 'DD-MM-YYYY')
        END AS dt,
        product_id, store_id, customer_id, quantity_sold, unit_price, discount_amount, gross_sales, net_sales
    FROM raw_sales
)
INSERT INTO dim_date (date_key, full_date, year, quarter, month, month_name, day)
SELECT DISTINCT
    TO_CHAR(dt, 'YYYYMMDD')::INT,
    dt,
    EXTRACT(YEAR FROM dt)::INT,
    EXTRACT(QUARTER FROM dt)::INT,
    EXTRACT(MONTH FROM dt)::INT,
    TO_CHAR(dt, 'Month'),
    EXTRACT(DAY FROM dt)::INT
FROM parsed_sales
ON CONFLICT (date_key) DO NOTHING;

WITH raw_sales(invoice_id, raw_date, product_id, store_id, customer_id, quantity_sold, unit_price, discount_amount, gross_sales, net_sales) AS (
    VALUES
    ('INV-1001','2026-01-15','P001','S01','C101',2,20,2.0,40.0,38.0),
    ('INV-1002','16-01-2026','P002','S02','C102',1,65,0.0,65.0,65.0),
    ('INV-1003','2026-02-10','P004','S03','C103',3,42,0,126.0,126.0),
    ('INV-1004','2026-02-18','P006','S01','Unkn',1,85,10.0,85.0,75.0),
    ('INV-1005','25-03-2026','P003','S04','C104',4,35,5.0,140.0,135.0),
    ('INV-1006','2026-04-05','P005','S02','C106',2,55,0,110.0,110.0),
    ('INV-1007','2026-05-12','P007','S03','C103',5,38,8.0,190.0,182.0),
    ('INV-1008','20-06-2026','P008','S01','C105',1,60,0.0,60.0,60.0),
    ('INV-1009','2026-07-22','P001','S04','C104',3,20,3.0,60.0,57.0),
    ('INV-1010','2026-08-14','P002','S01','C101',2,65,5.0,130.0,125.0),
    ('INV-1011','30-09-2026','P006','S02','C102',1,85,0,85.0,85.0),
    ('INV-1012','2026-10-19','P004','S03','C105',2,42,4.0,84.0,80.0)
)
INSERT INTO fact_sales (
    invoice_id, date_key, product_id, store_id, customer_id,
    quantity_sold, unit_price, discount_amount, gross_sales, net_sales
)
SELECT
    invoice_id,
    TO_CHAR(
        CASE
            WHEN raw_date ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(raw_date, 'YYYY-MM-DD')
            ELSE TO_DATE(raw_date, 'DD-MM-YYYY')
        END,
        'YYYYMMDD'
    )::INT,
    product_id, store_id, customer_id, quantity_sold, unit_price, discount_amount, gross_sales, net_sales
FROM raw_sales;


-- =========================================================
-- 4) التحقق من عدد الصفوف في كل جدول
-- =========================================================
SELECT 'dim_store' AS tbl, COUNT(*) FROM dim_store
UNION ALL SELECT 'dim_customer', COUNT(*) FROM dim_customer
UNION ALL SELECT 'dim_product', COUNT(*) FROM dim_product
UNION ALL SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL SELECT 'fact_sales', COUNT(*) FROM fact_sales;


-- =========================================================
-- 5)  View  Power
-- =========================================================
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
    c.city AS customer_city,
    c.loyalty_tier,
    f.quantity_sold,
    f.unit_price,
    f.discount_amount,
    f.gross_sales,
    f.net_sales,
    (f.net_sales - (f.quantity_sold * COALESCE(p.standard_cost, 0))) AS estimated_profit
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_product p ON f.product_id = p.product_id
JOIN dim_customer c ON f.customer_id = c.customer_id;

SELECT * FROM vw_sales_analytics;


-- =========================================================
-- 6) استعلامات OLAP الخمسة
-- =========================================================

-- أ) Roll-up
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

-- ب) Drill-down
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

-- ج) Slice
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

-- د) Dice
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

-- هـ) Pivot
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
```[cite: 6, 7] 