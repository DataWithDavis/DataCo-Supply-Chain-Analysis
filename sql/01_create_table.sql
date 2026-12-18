-- ============================================================
-- 01 - Create the database and load the clean data (MySQL)
-- Run notebooks/01_cleaning.ipynb first to make the CSV file.
-- ============================================================

CREATE DATABASE IF NOT EXISTS dataco;
USE dataco;

-- Drop the fact table first: it points to products and customers.
DROP TABLE IF EXISTS supply_chain;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

-- One row = one item in an order
CREATE TABLE supply_chain (
    payment_type        VARCHAR(20),
    days_real           INT,            -- days it really took to ship
    days_scheduled      INT,            -- days we promised
    delivery_status     VARCHAR(30),
    is_late             TINYINT,        -- 1 = late, 0 = not late
    category_id         INT,
    category_name       VARCHAR(50),
    customer_city       VARCHAR(50),
    customer_country    VARCHAR(50),
    customer_id         INT,
    customer_segment    VARCHAR(20),
    customer_state      VARCHAR(10),
    department_id       INT,
    department_name     VARCHAR(50),
    market              VARCHAR(20),
    order_city          VARCHAR(100),
    order_country       VARCHAR(100),
    order_date          DATETIME,
    order_id            INT,
    discount_amount     DECIMAL(10,2),
    discount_rate       DECIMAL(4,2),
    order_item_id       INT PRIMARY KEY,
    profit_ratio        DECIMAL(6,2),
    quantity            INT,
    gross_sales         DECIMAL(10,2),  -- before discount
    net_sales           DECIMAL(10,2),  -- after discount
    profit              DECIMAL(10,2),
    order_region        VARCHAR(50),
    order_state         VARCHAR(100),
    order_status        VARCHAR(30),
    product_id          INT,
    product_name        VARCHAR(100),
    product_price       DECIMAL(10,2),
    shipping_date       DATETIME,
    shipping_mode       VARCHAR(20),
    delay_days          INT,            -- above 0 = late by that many days
    order_year          INT,
    order_month         INT,
    order_month_name    CHAR(3),
    order_quarter       CHAR(2),
    order_weekday       VARCHAR(10),
    order_year_month    CHAR(7),        -- e.g. 2017-09
    discount_band       VARCHAR(10),
    is_loss             TINYINT,        -- 1 = this item lost money
    is_complete_period  TINYINT,        -- 1 = Jan 2015 to Sep 2017 (months with full data)
    is_valid_order      TINYINT         -- 0 = cancelled or suspected fraud (never shipped or paid)
);

-- Load the CSV.
-- Change the path to where the file is on your computer (use / not \).
-- If MySQL refuses, run this once:  SET GLOBAL local_infile = 1;
-- and in MySQL Workbench add  OPT_LOCAL_INFILE=1  under Connection > Advanced > Others.
LOAD DATA LOCAL INFILE 'C:/path/to/DataCo-Supply-Chain-Analysis/data/processed/supply_chain_clean.csv'
INTO TABLE supply_chain
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Check: should return 180519
SELECT COUNT(*) AS total_rows FROM supply_chain;


-- ------------------------------------------------------------
-- Star schema: move product and customer details into their own tables.
-- Each product and each customer has exactly one name, category, segment, etc.,
-- so keeping them on every order item only repeats them 180,519 times.
-- supply_chain stays the fact table: one row per order item, with product_id and customer_id as keys.
-- ------------------------------------------------------------

CREATE TABLE products AS
SELECT DISTINCT product_id, product_name, product_price, category_id, category_name, department_id, department_name
FROM supply_chain;

CREATE TABLE customers AS
SELECT DISTINCT customer_id, customer_segment, customer_city, customer_state, customer_country
FROM supply_chain;

ALTER TABLE products  ADD PRIMARY KEY (product_id);
ALTER TABLE customers ADD PRIMARY KEY (customer_id);

ALTER TABLE supply_chain
    DROP COLUMN product_name,
    DROP COLUMN product_price,
    DROP COLUMN category_id,
    DROP COLUMN category_name,
    DROP COLUMN department_id,
    DROP COLUMN department_name,
    DROP COLUMN customer_segment,
    DROP COLUMN customer_city,
    DROP COLUMN customer_state,
    DROP COLUMN customer_country,
    ADD CONSTRAINT fk_items_product  FOREIGN KEY (product_id)  REFERENCES products (product_id),
    ADD CONSTRAINT fk_items_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id);

-- Check: should return 118 and 20652
SELECT
    (SELECT COUNT(*) FROM products)  AS products,
    (SELECT COUNT(*) FROM customers) AS customers;
