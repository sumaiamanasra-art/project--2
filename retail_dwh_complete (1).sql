-- =====================================================================
-- 1. إنشاء المخطط والجداول الخمسة داخل قاعدة retail_dwh_db
-- =====================================================================
DROP SCHEMA IF EXISTS retail_dwh CASCADE;
CREATE SCHEMA retail_dwh;
SET search_path TO retail_dwh;

CREATE TABLE dim_date (
    date_key     integer PRIMARY KEY,
    full_date    date NOT NULL UNIQUE,
    day_name     varchar(15) NOT NULL,
    month_num    integer NOT NULL,
    month_name   varchar(15) NOT NULL,
    quarter      integer NOT NULL,
    year         integer NOT NULL,
    is_weekend   boolean NOT NULL
);

CREATE TABLE dim_product (
    product_key   serial PRIMARY KEY,
    product_id    varchar(50) NOT NULL UNIQUE,
    product_name  varchar(150) NOT NULL,
    category      varchar(80) NOT NULL,
    sub_category  varchar(80),
    brand         varchar(80),
    standard_cost numeric(12,2) NOT NULL CHECK (standard_cost >= 0)
);

CREATE TABLE dim_store (
    store_key   serial PRIMARY KEY,
    store_id    varchar(50) NOT NULL UNIQUE,
    store_name  varchar(120) NOT NULL,
    city        varchar(80) NOT NULL,
    region      varchar(80) NOT NULL,
    store_type  varchar(50)
);

CREATE TABLE dim_customer (
    customer_key     serial PRIMARY KEY,
    customer_id      varchar(50) NOT NULL UNIQUE,
    customer_segment varchar(50),
    city             varchar(80),
    loyalty_tier     varchar(40)
);

CREATE TABLE fact_sales (
    sales_key          bigserial PRIMARY KEY,
    invoice_id         varchar(60) NOT NULL,
    date_key           integer NOT NULL REFERENCES dim_date(date_key),
    product_key        integer NOT NULL REFERENCES dim_product(product_key),
    store_key          integer NOT NULL REFERENCES dim_store(store_key),
    customer_key       integer NOT NULL REFERENCES dim_customer(customer_key),
    quantity_sold      integer NOT NULL CHECK (quantity_sold > 0),
    unit_price         numeric(12,2) NOT NULL CHECK (unit_price >= 0),
    discount_amount    numeric(12,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    gross_sales_amount numeric(14,2) NOT NULL,
    net_sales_amount   numeric(14,2) NOT NULL,
    cost_amount        numeric(14,2) NOT NULL,
    profit_amount      numeric(14,2) NOT NULL
);

-- =====================================================================
-- 2. تعبئة dim_date بـ 730 يوماً (2025-01-01 حتى 2026-12-31) بدون COPY
-- =====================================================================
INSERT INTO dim_date (
    date_key, full_date, day_name, month_num, month_name, quarter, year, is_weekend
)
SELECT
    TO_CHAR(d::date, 'YYYYMMDD')::integer AS date_key,
    d::date AS full_date,
    TO_CHAR(d, 'FMDay') AS day_name,
    EXTRACT(MONTH FROM d)::integer AS month_num,
    TO_CHAR(d, 'FMMonth') AS month_name,
    EXTRACT(QUARTER FROM d)::integer AS quarter,
    EXTRACT(YEAR FROM d)::integer AS year,
    (EXTRACT(ISODOW FROM d) IN (6, 7)) AS is_weekend
FROM generate_series('2025-01-01'::date, '2026-12-31'::date, '1 day'::interval) AS d;

-- =====================================================================
-- 3. تعبئة جداول الأبعاد وحركات المبيعات في fact_sales
-- =====================================================================
INSERT INTO dim_product (product_id, product_name, category, sub_category, brand, standard_cost) VALUES
('PRD-001', 'Wireless Noise Cancelling Headphones', 'Electronics', 'Audio', 'SoundMax', 65.00),
('PRD-002', 'Smart Fitness Watch Series 5', 'Electronics', 'Wearables', 'PulseTech', 95.00),
('PRD-003', 'Cotton Slim Fit Jacket', 'Clothing', 'Outerwear', 'UrbanWear', 35.00),
('PRD-004', 'Running Sport Sneakers', 'Clothing', 'Footwear', 'AeroStep', 45.00),
('PRD-005', 'Air Fryer Digital 6L', 'Home', 'Kitchen Appliances', 'HomeEase', 55.00),
('PRD-006', 'Ceramic Cookware Set 8-Piece', 'Home', 'Cookware', 'ChefPro', 70.00);

INSERT INTO dim_store (store_id, store_name, city, region, store_type) VALUES
('STR-01', 'Amman Flagship Mall', 'Amman', 'Central', 'Mall'),
('STR-02', 'Mecca Street Branch', 'Amman', 'Central', 'Street'),
('STR-03', 'Irbid City Center', 'Irbid', 'North', 'Mall'),
('STR-04', 'Aqaba Marina Outlet', 'Aqaba', 'South', 'Outlet');

INSERT INTO dim_customer (customer_id, customer_segment, city, loyalty_tier) VALUES
('CUS-101', 'Retail', 'Amman', 'Gold'),
('CUS-102', 'Retail', 'Irbid', 'Silver'),
('CUS-103', 'Corporate', 'Amman', 'Platinum'),
('CUS-104', 'Retail', 'Aqaba', 'Bronze');

WITH base_rows AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY d.date_key, p.product_key, s.store_key) AS rn,
        d.date_key,
        p.product_key,
        s.store_key,
        c.customer_key,
        ((ROW_NUMBER() OVER (ORDER BY d.date_key, p.product_key, s.store_key) % 4) + 1)::integer AS qty,
        (p.standard_cost * 1.45)::numeric(12,2) AS unit_price,
        CASE
            WHEN (ROW_NUMBER() OVER (ORDER BY d.date_key, p.product_key, s.store_key) % 5) = 0
                THEN (p.standard_cost * 0.10)::numeric(12,2)
            ELSE 0.00::numeric(12,2)
        END AS discount_per_unit,
        p.standard_cost
    FROM dim_date d
    CROSS JOIN dim_product p
    CROSS JOIN dim_store s
    CROSS JOIN dim_customer c
    WHERE d.full_date IN (
        '2025-01-15', '2025-02-14', '2025-03-20', '2025-04-10', '2025-05-18', '2025-06-25',
        '2025-07-12', '2025-08-22', '2025-09-09', '2025-10-17', '2025-11-28', '2025-12-19',
        '2026-01-11', '2026-02-19', '2026-03-15', '2026-04-08', '2026-05-21', '2026-06-14'
    )
    AND ((p.product_key + s.store_key + c.customer_key) % 3) = 0
)
INSERT INTO fact_sales (
    invoice_id, date_key, product_key, store_key, customer_key,
    quantity_sold, unit_price, discount_amount,
    gross_sales_amount, net_sales_amount, cost_amount, profit_amount
)
SELECT
    'INV-' || TO_CHAR(rn, 'FM000000') AS invoice_id,
    date_key,
    product_key,
    store_key,
    customer_key,
    qty AS quantity_sold,
    unit_price,
    (discount_per_unit * qty)::numeric(12,2) AS discount_amount,
    (unit_price * qty)::numeric(14,2) AS gross_sales_amount,
    ((unit_price - discount_per_unit) * qty)::numeric(14,2) AS net_sales_amount,
    (standard_cost * qty)::numeric(14,2) AS cost_amount,
    (((unit_price - discount_per_unit) - standard_cost) * qty)::numeric(14,2) AS profit_amount
FROM base_rows;

-- التحقق من عدد الصفوف في dim_date وبقية الجداول
SELECT COUNT(*) AS dim_date_count FROM dim_date;

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'retail_dwh'
ORDER BY table_name;

SELECT 'dim_date' AS table_name, COUNT(*) AS row_count FROM dim_date
UNION ALL SELECT 'dim_product', COUNT(*) FROM dim_product
UNION ALL SELECT 'dim_store', COUNT(*) FROM dim_store
UNION ALL SELECT 'dim_customer', COUNT(*) FROM dim_customer
UNION ALL SELECT 'fact_sales', COUNT(*) FROM fact_sales;

-- =====================================================================
-- 4. استعلامات OLAP الخمسة (ظلّل كل استعلام واضغط F5 لأخذ لقطة)
-- =====================================================================

-- [OLAP 1 - ROLLUP] تجميع المبيعات والأرباح حسب السنة والربع والفئة
SET search_path TO retail_dwh;
SELECT
    d.year,
    d.quarter,
    p.category,
    SUM(f.quantity_sold) AS total_units,
    SUM(f.net_sales_amount) AS net_sales,
    SUM(f.profit_amount) AS total_profit
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY ROLLUP (d.year, d.quarter, p.category)
ORDER BY d.year NULLS LAST, d.quarter NULLS LAST, p.category NULLS LAST;

-- [OLAP 2 - CUBE] تحليل متعدد الأبعاد حسب المنطقة والفرع وفئة المنتج
SET search_path TO retail_dwh;
SELECT
    s.region,
    s.store_name,
    p.category,
    SUM(f.net_sales_amount) AS net_sales,
    SUM(f.profit_amount) AS total_profit
FROM fact_sales f
JOIN dim_store s ON f.store_key = s.store_key
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY CUBE (s.region, s.store_name, p.category)
ORDER BY s.region NULLS LAST, s.store_name NULLS LAST, p.category NULLS LAST;

-- [OLAP 3 - SLICE] تصفية على بُعد واحد (مبيعات سنة 2025 حسب الشهر والفئة)
SET search_path TO retail_dwh;
SELECT
    d.year,
    d.month_num,
    d.month_name,
    p.category,
    SUM(f.net_sales_amount) AS net_sales,
    SUM(f.profit_amount) AS total_profit
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_key = p.product_key
WHERE d.year = 2025
GROUP BY d.year, d.month_num, d.month_name, p.category
ORDER BY d.month_num, p.category;

-- [OLAP 4 - DICE] تصفية على عدة أبعاد (سنة 2025، الأرباع 1 و2، فئات ومنطقة محددة)
SET search_path TO retail_dwh;
SELECT
    d.year,
    d.quarter,
    s.region,
    p.category,
    SUM(f.quantity_sold) AS total_units,
    SUM(f.net_sales_amount) AS net_sales,
    SUM(f.profit_amount) AS total_profit
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_store s ON f.store_key = s.store_key
JOIN dim_product p ON f.product_key = p.product_key
WHERE d.year = 2025
  AND d.quarter IN (1, 2)
  AND s.region IN ('Central', 'North')
  AND p.category IN ('Electronics', 'Clothing', 'Home')
GROUP BY d.year, d.quarter, s.region, p.category
ORDER BY d.quarter, s.region, p.category;

-- [OLAP 5 - WINDOW FUNCTIONS] مجموع تراكمي شهري وترتيب المنتجات حسب الربح
SET search_path TO retail_dwh;
SELECT
    d.year,
    d.month_num,
    d.month_name,
    p.category,
    p.product_name,
    SUM(f.net_sales_amount) AS monthly_net_sales,
    SUM(SUM(f.net_sales_amount)) OVER (
        PARTITION BY d.year
        ORDER BY d.month_num, p.product_key
    ) AS ytd_running_sales,
    DENSE_RANK() OVER (
        PARTITION BY p.category
        ORDER BY SUM(f.profit_amount) DESC
    ) AS profit_rank_in_category
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY d.year, d.month_num, d.month_name, p.category, p.product_name, p.product_key
ORDER BY d.year, d.month_num, profit_rank_in_category;
