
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