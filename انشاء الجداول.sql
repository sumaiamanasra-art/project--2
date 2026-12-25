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