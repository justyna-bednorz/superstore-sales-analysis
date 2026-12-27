/* ============================================================
   03_business_questions.sql
   Answers the business questions using the star schema
   plus window functions (LAG, RANK, running totals) and PIVOT
   ============================================================ */

USE Superstore;

-- Q1. Sales, profit and margin by year
SELECT d.year,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct
FROM fact_orders AS f
JOIN dim_date AS  d
	ON f.order_date = d.date
GROUP BY d.year
ORDER BY d.year;

-- Q2. Sales by month (seasonality)
SELECT d.month, d.month_name,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales
FROM fact_orders AS f
JOIN dim_date AS  d
	ON f.order_date = d.date
GROUP BY d.month, d.month_name
ORDER BY d.month;

-- Q3. Sales, profit and margin by category
SELECT p.category,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct
FROM fact_orders AS f
JOIN dim_product AS  p
	ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY total_sales DESC;

-- Q4. Loss-making sub-categories
SELECT p.sub_category,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit
FROM fact_orders AS f
JOIN dim_product AS  p
	ON f.product_key = p.product_key
GROUP BY p.sub_category
HAVING SUM(f.profit) < 0
ORDER BY total_profit;

-- Q5. Margin by discount level
SELECT discount,
	CAST(SUM(sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(profit) / SUM(sales) * 100 AS decimal(5,1)) AS margin_pct,
	COUNT(row_id) AS order_lines
FROM fact_orders
GROUP BY discount
ORDER BY discount;

-- Q6. Sales, profit and margin by region
SELECT l.region,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct
FROM fact_orders AS f
JOIN dim_location AS l
ON f.location_key = l.location_key
GROUP BY l.region
ORDER BY margin_pct DESC;

-- Q7. Top 10 states with the biggest losses
SELECT TOP 10 l.state,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct
FROM fact_orders AS f
JOIN dim_location AS l
ON f.location_key = l.location_key
GROUP BY l.state
ORDER BY total_profit;

-- Q8. Sales, profit, margin and customers by segment
SELECT c.segment,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct,
	COUNT(DISTINCT c.customer_id) AS customer_count
FROM fact_orders AS f
JOIN dim_customer AS c
ON f.customer_id = c.customer_id
GROUP BY c.segment
ORDER BY total_sales DESC;

-- Q9. Top 10 customers by sales
SELECT TOP 10 f.customer_id, c.customer_name, c.segment,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	COUNT(DISTINCT f.order_id) AS order_count
FROM fact_orders AS f
JOIN dim_customer AS c
ON f.customer_id = c.customer_id
GROUP BY f.customer_id, c.customer_name, c.segment
ORDER BY total_sales DESC;

-- Q10. Top 10 manufacturers by sales
SELECT TOP 10 p.manufacturer,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(SUM(f.profit) AS decimal(12,2)) AS total_profit,
	CAST(SUM(f.profit) / SUM(f.sales) * 100 AS decimal(5,1)) AS margin_pct,
	COUNT(DISTINCT p.product_key) AS product_count
FROM fact_orders AS f
JOIN dim_product AS p
ON f.product_key = p.product_key
GROUP BY p.manufacturer
ORDER BY total_sales DESC;

-- Q10b. 466 manufacturers in SQL vs 478 in Python: SQL Server ignores letter case (Hon = HON)
SELECT COUNT (DISTINCT manufacturer) AS manufacturer_count
FROM dim_product;

SELECT COUNT(DISTINCT manufacturer COLLATE Latin1_General_CS_AS) AS manufacturer_count
FROM dim_product;

SELECT manufacturer, COUNT(DISTINCT manufacturer COLLATE Latin1_General_CS_AS) AS spelling_count
FROM dim_product
GROUP BY manufacturer
HAVING COUNT(DISTINCT manufacturer COLLATE Latin1_General_CS_AS) > 1;

-- Q11. Average shipping days by ship mode (* 1.0: AVG of integers drops decimals)
SELECT ship_mode,
	CAST(AVG(ship_days * 1.0) AS decimal(4,1)) AS avg_shipdays,
	MAX(ship_days) AS max_shipdays,
	MIN(ship_days) AS min_shipdays,
	COUNT(order_id) AS order_lines
FROM fact_orders
GROUP BY ship_mode
ORDER BY avg_shipdays;



-- Window functions and PIVOT

-- W1. Year-over-year sales change (LAG)
SELECT d.year,
	CAST(SUM(f.sales)  AS decimal(12,2)) AS total_sales,
	CAST(LAG(SUM(f.sales)) OVER (ORDER BY d.year) AS decimal(12,2)) AS prev_year_sales,
	CAST(
	(SUM(f.sales) 
	- (LAG(SUM(f.sales)) OVER (ORDER BY d.year)))/ LAG(SUM(f.sales)) OVER (ORDER BY d.year) 
	* 100 AS decimal(5,1)) AS yoy_pct
FROM fact_orders AS f
JOIN dim_date AS  d
	ON f.order_date = d.date
GROUP BY d.year
ORDER BY d.year;

-- W2. Category share of total sales
SELECT p.category, 
		CAST(SUM(f.sales) AS decimal(12,2)) AS total_sales,
		CAST(SUM(f.sales)/SUM(SUM(f.sales)) OVER() * 100 AS decimal(5,1)) AS share_pct
FROM fact_orders AS f
JOIN dim_product AS p
	ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY p.category;

-- W3. Running total of sales within each year
SELECT d.year, d.month, 
	CAST(SUM(f.sales) AS DECIMAL (12,2)) AS monthly_sales,
	CAST(SUM(SUM(f.sales)) OVER(PARTITION BY d.year ORDER BY d.month) AS DECIMAL (12,2)) AS running_total
FROM fact_orders AS f
JOIN dim_date AS d
	ON f.order_date = d.date
GROUP BY d.year, d.month
ORDER BY d.year, d.month;

-- W4. Sub-category ranking within each category
SELECT p.category, p.sub_category,
	CAST(SUM(f.sales) AS decimal(12,2)) AS total_sales,
	RANK() OVER(PARTITION BY p.category ORDER BY SUM(f.sales) DESC) AS ranking
FROM fact_orders AS f
JOIN dim_product AS p
	ON f.product_key = p.product_key
GROUP BY p.category, p.sub_category
ORDER BY p.category, ranking;

-- W5. Top 3 products in each category (CTE + RANK)
WITH product_ranking AS(

SELECT p.category, p.product_name,
	CAST(SUM(f.sales) AS decimal(12,2)) AS total_sales,
	RANK() OVER(PARTITION BY p.category ORDER BY SUM(f.sales) DESC) AS ranking
FROM fact_orders AS f
JOIN dim_product AS p
	ON f.product_key = p.product_key
GROUP BY p.category, p.product_key, p.product_name
)
SELECT *
FROM product_ranking
WHERE ranking <=3
ORDER BY category, ranking;

-- W6. PIVOT: sales by month (rows) and year (columns)
SELECT month, [2014], [2015], [2016], [2017]
FROM (
    SELECT d.month, d.year, f.sales
    FROM dim_date AS d
	JOIN fact_orders AS f
	ON d.date = f.order_date
) AS s_table
PIVOT (
    SUM(sales)                                          
    FOR year IN ([2014], [2015], [2016], [2017])
) AS pivot_table
ORDER BY month;