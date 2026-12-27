/* ============================================================
   02_star_schema.sql
   Builds the star schema from the staging table stg_orders:
   dim_customer, dim_product, dim_location, dim_date, fact_orders
   ============================================================ */

USE Superstore;

-- 1. dim_customer

SELECT COUNT(DISTINCT customer_id) AS customer_count
FROM stg_orders;

SELECT customer_id,
	   COUNT(DISTINCT customer_name) AS name_count
FROM stg_orders
GROUP BY customer_id
HAVING COUNT(DISTINCT customer_name) > 1;

SELECT customer_id,
	   COUNT(DISTINCT segment) AS segment_count
FROM stg_orders
GROUP BY customer_id
HAVING COUNT(DISTINCT segment) > 1;

SELECT MAX(LEN(customer_id))   AS max_id_length,
       MAX(LEN(customer_name)) AS max_name_length,
       MAX(LEN(segment))       AS max_segment_length
FROM stg_orders;


CREATE TABLE dim_customer (
    customer_id   varchar(10)  NOT NULL PRIMARY KEY,
    customer_name varchar(50)  NOT NULL,
    segment       varchar(20)  NOT NULL
);

INSERT INTO dim_customer (customer_id, customer_name, segment)
SELECT DISTINCT customer_id, customer_name, segment
FROM stg_orders;

SELECT COUNT(*) AS row_count FROM dim_customer;

-- 2. dim_product

SELECT COUNT(*) AS product_count
FROM (
    SELECT DISTINCT product_id, product_name
    FROM stg_orders
) AS p;

SELECT
       MAX(LEN(product_id)) AS max_productid_length,
       MAX(LEN(product_name)) AS max_productname_length,
       MAX(LEN(category)) AS max_category_length,
       MAX(LEN(sub_category)) AS max_subcategory_length,
       MAX(LEN(manufacturer)) AS max_manufacturer_length
FROM stg_orders;

-- product_id is not unique (32 IDs have two names), so the table gets a surrogate key
CREATE TABLE dim_product(
    product_key int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    product_id varchar(30)  NOT NULL,
    product_name varchar(150)  NOT NULL,
    category varchar(50)  NOT NULL,
    sub_category varchar(50)  NOT NULL,
    manufacturer varchar(40)  NOT NULL
);

INSERT INTO dim_product (product_id, product_name, category, sub_category, manufacturer)
SELECT DISTINCT product_id, product_name, category, sub_category, manufacturer
FROM stg_orders;

SELECT COUNT(*) AS row_count FROM dim_product;

-- 3. dim_location

SELECT COUNT(*) AS location_count
FROM (
    SELECT DISTINCT city, state, postal_code, region
    FROM stg_orders
) AS l;

SELECT postal_code,
       COUNT(DISTINCT city) AS city_count
FROM stg_orders
GROUP BY postal_code
HAVING COUNT(DISTINCT city) > 1;

SELECT COUNT(DISTINCT postal_code) AS postal_code_count
FROM stg_orders;

SELECT DISTINCT city, state, postal_code, region
FROM stg_orders
WHERE postal_code = '92024';

SELECT MAX(LEN(city)) AS max_city_length,
       MAX(LEN(state)) AS max_state_length,
       MAX(LEN(region)) AS max_region_length
FROM stg_orders;

-- postal_code is not unique (92024 = Encinitas and San Diego), so the table gets a surrogate key

CREATE TABLE dim_location(
    location_key int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    city varchar(50) NOT NULL,
    state varchar(50) NOT NULL,
    postal_code char(5) NOT NULL,
    region varchar(30) NOT NULL
);

INSERT INTO dim_location (city, state, postal_code, region)
SELECT DISTINCT city, state, postal_code, region
FROM stg_orders; 

SELECT COUNT(*) AS row_count FROM dim_location;

-- 4. dim_date

SELECT MIN(order_date) AS first_date,
       MAX(ship_date) AS last_date
FROM stg_orders; 


CREATE TABLE dim_date (
    date         date        NOT NULL PRIMARY KEY,
    year         smallint    NOT NULL,
    quarter      tinyint     NOT NULL,
    month        tinyint     NOT NULL,
    month_name   varchar(10) NOT NULL,
    day          tinyint     NOT NULL,
    weekday_name varchar(10) NOT NULL
);

WITH dates AS (
    SELECT CAST('2014-01-01' AS date) AS d       
    UNION ALL
    SELECT DATEADD(day, 1, d)                    
    FROM dates
    WHERE d < '2018-12-31'                      
)
INSERT INTO dim_date (date, year, quarter, month, month_name, day, weekday_name)
SELECT d,
       YEAR(d),
       DATEPART(quarter, d),
       MONTH(d),
       FORMAT(d, 'MMMM', 'en-US'),
       DAY(d),
       FORMAT(d, 'dddd', 'en-US')
FROM dates
OPTION (MAXRECURSION 0);

SELECT COUNT(*) AS row_count FROM dim_date;  

SELECT TOP 10 * FROM dim_date;

-- 5. fact_orders

SELECT COUNT(*) AS row_count
FROM stg_orders AS s
JOIN dim_product AS p
    ON s.product_id = p.product_id
    AND s.product_name = p.product_name
JOIN dim_location AS l
    ON s.city = l.city
    AND s.state = l.state
    AND s.postal_code = l.postal_code
    AND s.region = l.region;


CREATE TABLE fact_orders (
    row_id       int           NOT NULL PRIMARY KEY,
    order_id     varchar(20)   NOT NULL,
    order_date   date          NOT NULL REFERENCES dim_date(date),
    ship_date    date          NOT NULL REFERENCES dim_date(date),
    ship_mode    varchar(20)   NOT NULL,
    customer_id  varchar(10)   NOT NULL REFERENCES dim_customer(customer_id),
    product_key  int           NOT NULL REFERENCES dim_product(product_key),
    location_key int           NOT NULL REFERENCES dim_location(location_key),
    sales        decimal(12,4) NOT NULL,
    quantity     smallint      NOT NULL,
    discount     decimal(4,2)  NOT NULL,
    profit       decimal(12,4) NOT NULL,
    ship_days    tinyint       NOT NULL
);

-- Join on product_id AND product_name: product_id alone duplicates rows (10330 instead of 9993)

INSERT INTO fact_orders (row_id, order_id, order_date, ship_date, ship_mode,
                         customer_id, product_key, location_key,
                         sales, quantity, discount, profit, ship_days)

SELECT s.row_id, s.order_id, CAST(s.order_date AS date), CAST(s.ship_date AS date), s.ship_mode,
                         s.customer_id, p.product_key, l.location_key,
                         s.sales, s.quantity, s.discount, s.profit, s.ship_days
FROM stg_orders AS s
JOIN dim_product AS p
    ON s.product_id = p.product_id
    AND s.product_name = p.product_name
JOIN dim_location AS l
    ON s.city = l.city
    AND s.state = l.state
    AND s.postal_code = l.postal_code
    AND s.region = l.region;


SELECT COUNT(*) AS row_count FROM fact_orders;  

SELECT SUM(sales)  AS total_sales,
       SUM(profit) AS total_profit
FROM fact_orders;