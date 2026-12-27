/* ============================================================
   01_staging_checks.sql
   Checks the staging table loaded from Python (to_sql)
   ============================================================ */

USE Superstore;

-- 1. Row count = 9993
SELECT COUNT(*) AS row_count
FROM stg_orders;

-- 2. Column types created by to_sql
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'stg_orders';