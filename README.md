# Superstore Sales Analysis

An end-to-end sales analysis of a US office-supply retailer (2014–2017). I cleaned the data in Python, built a star schema in SQL Server and created a two-page Power BI dashboard. The main question: where does the company make money, and where does it lose it?

## 1. Data Source

I used the **Sample - Superstore** dataset (Kaggle), a well-known practice dataset of a fictional US store selling furniture, office supplies and technology.

- 9,994 rows and 21 columns, one row = one product line in an order
- 5,009 orders, 793 customers, 49 states (48 states + District of Columbia)
- Orders from January 2014 to December 2017

## 2. Business Questions

1. Is the business growing, and when are sales highest?
2. Which categories, sub-categories and manufacturers sell best?
3. Where do we make money, and where do we lose it?
4. How do discounts affect profit?
5. Which regions and states perform best and worst?
6. Who are the most important customers and segments?
7. How fast are orders shipped?

## 3. Tools Used

- **Python** (pandas, matplotlib) – data cleaning and exploratory analysis
- **SQL Server** – star schema, business questions, window functions, PIVOT and views
- **Power BI** – data model, DAX measures and an interactive dashboard

## 4. Project Workflow

**1. Data cleaning and EDA in Python**

I checked missing values, duplicates, data types and outliers, fixed the dates and postal codes, and added new columns: `ship_days`, `order_year`, `order_month` and `manufacturer`. Then I explored sales over time, categories, discounts, regions and shipping.

File: `notebooks/01_data_cleaning.ipynb`

**2. Loading to SQL Server**

I loaded the clean file into a staging table (`stg_orders`) with pandas `to_sql` and checked the row count and column types.

Files: `notebooks/02_load_to_sql.ipynb`, `sql/01_staging_checks.sql`

**3. Star schema**

From the staging table I built one fact table and four dimensions with proper data types (`decimal` for money, `date` for dates, `char(5)` for postal codes) and primary and foreign keys:

- `fact_orders` – sales, quantity, discount, profit, shipping days
- `dim_customer`, `dim_product`, `dim_location`, `dim_date`

File: `sql/02_star_schema.sql`

**4. Business questions in SQL**

I answered the business questions with joins on the star schema, window functions (`LAG`, `RANK`, running totals) and `PIVOT`.

File: `sql/03_business_questions.sql`

**5. Views for Power BI**

Power BI reads data only from views (`vw_fact_orders`, `vw_dim_...`), so changes in the tables don't break the report.

File: `sql/04_views.sql`

**6. Power BI dashboard**

I set up relationships in the model (order date as the active date relationship, ship date as inactive), marked the calendar as a date table and wrote DAX measures, including year-over-year comparisons.

File: `powerbi/superstore_dashboard.pbix`

The key numbers were calculated in Python, SQL and Power BI, and they match.

## 5. Data Quality Decisions

1. **Hidden duplicate:** rows 3406 and 3407 were identical except for `Row ID`. I removed the second copy, so the clean data has 9,993 rows.
2. **Product ID is not unique:** 32 Product IDs belong to two different product names. In SQL, a product is a pair of ID and name with its own key (`product_key`).
3. **Outliers kept:** very large sales (up to $22,638) and losses (down to −$6,600) are real transactions of expensive equipment, so I kept them.
4. **Country removed:** the column has only one value (United States), so the geographic analysis uses regions and states.
5. **Manufacturer:** the dataset has no manufacturer column, so I took the first word of the product name. It works for a top-10 ranking, but two-word brands are cut (Wilson Jones becomes Wilson).
6. **Shipping time, not delivery time:** there is no delivery date, so I measured days from order to shipment.

## 6. Key Findings

1. **Growth:** sales grew by 51.5% from 2014 to 2017 ($484K to $733K). The profit margin improved from 10.2% to 12.7%. In 2015 sales dropped slightly (−2.8%), but profit still went up.
2. **Seasonality:** September to December brings about 52% of yearly sales. November is the strongest month and February the weakest.
3. **Furniture is the main problem:** it makes 32% of sales but only 6% of profit (2.5% margin). Tables, Bookcases and Supplies are loss-making; Tables alone lost $17.7K.
4. **Discounts:** from a 30% discount upwards, every discount level loses money. These order lines cost the company $135K, which equals 47% of total profit.
5. **States:** Texas, Ohio, Pennsylvania, Illinois and Florida are in the top 10 by sales but lose money. All 10 loss-making states have an average discount of 28–39%, compared with 6–7% in profitable California and Washington.
6. **Regions:** West has the highest sales and the best margin (14.9%). Central has the lowest margin (7.9%), mainly because of Texas and Illinois.
7. **Shipping:** orders ship in about 4 days on average, and 60% go by Standard Class. 4.4% of Same Day orders shipped a day later, and First Class (1–4 days) overlaps with the cheaper Second Class (1–5 days).

## 7. Recommendations

1. **Limit discounts to 20%.** Above that level the company loses money on almost every order line, especially on tables, bookcases and machines.
2. **Review the loss-making states.** Discounting policy in Texas, Ohio, Pennsylvania and Illinois should be checked first, because these are large markets.
3. **Fix furniture profitability.** Prices and discounts for tables and bookcases need a closer look. Supplies lose money even with low discounts, so the reason there is different and needs a separate analysis.
4. **Plan for the end of the year.** Stock and marketing should be ready for September–December, when more than half of the sales happen.
5. **Check the First Class promise.** If First Class is often not faster than Second Class, customers pay extra for nothing.

## 8. Dashboard

The dashboard has two pages. Slicers filter by year, region, segment and category.

**Sales Overview:** KPIs compared with the prior year, sales by month, sales by state (map), sales by segment, category and sub-category, top 10 customers and top 10 manufacturers.

![Sales Overview](images/overview.png)

**Discounts & Profitability:** margin by discount level, profit lost at discounts of 30% or more, profit by sub-category and the loss-making states with their average discounts.

![Discounts](images/discounts.png)

## 9. Repository Structure

```text
superstore-sales-analysis/
├── data/
│   ├── raw/           Sample - Superstore.csv
│   └── clean/         superstore_clean.csv
├── notebooks/         01_data_cleaning, 02_load_to_sql
├── sql/               01_staging_checks, 02_star_schema, 03_business_questions, 04_views
├── powerbi/           superstore_dashboard.pbix
├── images/            overview.png, discounts.png
└── README.md
```
