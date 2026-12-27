/* ============================================================
04_views.sql
Views for Power BI: one view per star schema table,
plus a yearly summary view
============================================================ */

USE Superstore;

-- yearly summary
GO

CREATE VIEW vw_yearly_sales AS
SELECT d.year,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct
FROM fact_orders AS f
JOIN dim_date AS  d
	ON f.order_date = d.date
GROUP BY d.year;

GO

SELECT * FROM vw_yearly_sales ORDER BY year;

-- Fact table
GO
CREATE VIEW vw_fact_orders AS
SELECT row_id, order_id, order_date, ship_date, ship_mode,
customer_id, product_key, location_key,
sales, quantity, discount, profit, ship_days
FROM fact_orders;
GO

SELECT COUNT(*) AS row_count FROM vw_fact_orders;

-- Customer dimension 
GO
CREATE VIEW vw_dim_customer AS
SELECT customer_id, customer_name, segment
FROM dim_customer;
GO

SELECT COUNT(*) AS row_count FROM vw_dim_customer;

-- Product dimension
GO
CREATE VIEW vw_dim_product AS
SELECT product_key, product_id, product_name, category, sub_category, manufacturer
FROM dim_product;
GO

SELECT COUNT(*) AS row_count FROM vw_dim_product;

-- Location dimension
GO
CREATE VIEW vw_dim_location AS
SELECT location_key, city, state, postal_code, region
FROM dim_location;
GO

SELECT COUNT(*) AS row_count FROM vw_dim_location;

-- Date dimension with labels for the dashboard (Jan, Q1)
GO
CREATE VIEW vw_dim_date AS
SELECT date, year, quarter, month, month_name, day, weekday_name, 
	LEFT(month_name,3) AS month_short, 
	CONCAT('Q',quarter) AS quarter_label
FROM dim_date;
GO

SELECT COUNT(*) AS row_count FROM vw_dim_date;  

SELECT TOP 5 * FROM vw_dim_date;  