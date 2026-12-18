#   1. SETUP AND FIRST LOOK
CREATE DATABASE IF NOT EXISTS Coffee;
USE Coffee;

-- Rebuilds the table from scratch (run this block only when you need to reload)
DROP TABLE IF EXISTS Coffee;
CREATE TABLE Coffee (
    transaction_id    INT PRIMARY KEY,
    transaction_date  VARCHAR(10),        -- text for now, converted to DATE below
    transaction_time  TIME,
    store_id          INT,
    store_location    VARCHAR(50),
    product_id        INT,
    transaction_qty   INT,
    unit_price        DECIMAL(6,2),
    Total_Bill        DECIMAL(8,2),
    product_category  VARCHAR(50),
    product_type      VARCHAR(60),
    product_detail    VARCHAR(80),
    Size              VARCHAR(20),
    Month_Name        VARCHAR(15),
    Day_Name          VARCHAR(15),
    Hour              INT,
    Month             INT,
    Day_of_Week       INT
);

LOAD DATA LOCAL INFILE 'C:/data/Coffee Sales Data.csv'   -- change to your path
INTO TABLE Coffee
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;
SHOW WARNINGS LIMIT 10;      -- should be empty

-- Dates in the file are day-month-year, so convert them to real dates
SET SQL_SAFE_UPDATES = 0;
UPDATE Coffee SET transaction_date = STR_TO_DATE(transaction_date, '%d-%m-%Y');
ALTER TABLE Coffee MODIFY transaction_date DATE;
SET SQL_SAFE_UPDATES = 1;

SELECT MIN(transaction_date), MAX(transaction_date) FROM Coffee;  -- 2023-01-01 and 2023-06-30
SELECT COUNT(*) FROM Coffee;                                      -- 149116
SELECT ROUND(SUM(Total_Bill),2) FROM Coffee;                      -- 698812.33

DESCRIBE Coffee;
SELECT * FROM Coffee LIMIT 10;

 #  2. DATA CHECKS

-- 2.1 Blank (NULL) values in each important column
SELECT
    SUM(transaction_id    IS NULL) AS null_id,
    SUM(transaction_date  IS NULL) AS null_date,
    SUM(transaction_time  IS NULL) AS null_time,
    SUM(transaction_qty   IS NULL) AS null_qty,
    SUM(store_location    IS NULL) AS null_store,
    SUM(product_category  IS NULL) AS null_category,
    SUM(unit_price        IS NULL) AS null_price,
    SUM(Total_Bill        IS NULL) AS null_bill
FROM Coffee;

-- 2.2 Duplicate transaction IDs (should return no rows)
SELECT transaction_id, COUNT(*) AS times
FROM Coffee
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- 2.3 Does Total_Bill = quantity x unit price? (should return no rows)
SELECT transaction_id, transaction_qty, unit_price, Total_Bill
FROM Coffee
WHERE ROUND(transaction_qty * unit_price, 2) <> ROUND(Total_Bill, 2);

-- 2.4 Date range of the data
SELECT MIN(transaction_date) AS first_day,
       MAX(transaction_date) AS last_day
FROM Coffee;

-- 2.5 Unique values in the main text columns
SELECT DISTINCT store_location   FROM Coffee;
SELECT DISTINCT product_category FROM Coffee;
SELECT DISTINCT Size             FROM Coffee;


--   3. KEY NUMBERS (KPIs)

-- 3.1 Total revenue                                  -- expected: 698812.33
SELECT ROUND(SUM(Total_Bill), 2) AS total_revenue FROM Coffee;

-- 3.2 Total orders, items sold, average bill
SELECT
    COUNT(DISTINCT transaction_id)        AS total_orders,
    SUM(transaction_qty)                  AS total_items_sold,
    ROUND(AVG(Total_Bill), 2)             AS avg_bill_per_order,
    ROUND(AVG(transaction_qty), 2)        AS avg_items_per_order,
    ROUND(SUM(Total_Bill) / COUNT(*), 2)  AS revenue_per_transaction
FROM Coffee;

-- 3.3 Highest and lowest bill
SELECT MAX(Total_Bill) AS highest_bill,
       MIN(Total_Bill) AS lowest_bill
FROM Coffee;

 --  4. SALES OVER TIME
    
-- 4.1 Revenue by month
SELECT
    MONTH(transaction_date)      AS month_no,
    MONTHNAME(transaction_date)  AS month_name,
    ROUND(SUM(Total_Bill), 2)    AS revenue,
    COUNT(*)                     AS orders
FROM Coffee
GROUP BY month_no, month_name
ORDER BY month_no;

-- 4.2 Month-on-month growth %
WITH monthly AS (
    SELECT MONTH(transaction_date)     AS month_no,
           MONTHNAME(transaction_date) AS month_name,
           SUM(Total_Bill)             AS revenue
    FROM Coffee
    GROUP BY month_no, month_name
)
SELECT
    month_name,
    ROUND(revenue, 2) AS revenue,
    ROUND(LAG(revenue) OVER (ORDER BY month_no), 2) AS previous_month,
    ROUND((revenue - LAG(revenue) OVER (ORDER BY month_no))
          / LAG(revenue) OVER (ORDER BY month_no) * 100, 1) AS growth_pct
FROM monthly
ORDER BY month_no;

-- 4.3 Revenue by day of the week
SELECT
    DAYNAME(transaction_date)         AS day_name,
    ROUND(SUM(Total_Bill), 2)         AS revenue,
    COUNT(*)                          AS orders
FROM Coffee
GROUP BY day_name, WEEKDAY(transaction_date)
ORDER BY WEEKDAY(transaction_date);

-- 4.4 Weekday vs weekend
SELECT
    CASE WHEN DAYOFWEEK(transaction_date) IN (1, 7)
         THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    ROUND(SUM(Total_Bill), 2)              AS revenue,
    COUNT(*)                               AS orders,
    ROUND(AVG(Total_Bill), 2)              AS avg_bill
FROM Coffee
GROUP BY day_type;

-- 4.5 Revenue by hour of the day
SELECT
    HOUR(transaction_time)     AS hour_of_day,
    ROUND(SUM(Total_Bill), 2)  AS revenue,
    COUNT(*)                   AS orders
FROM Coffee
GROUP BY hour_of_day
ORDER BY hour_of_day;

-- 4.6 Busiest hour
SELECT HOUR(transaction_time) AS busiest_hour, COUNT(*) AS orders
FROM Coffee
GROUP BY busiest_hour
ORDER BY orders DESC
LIMIT 1;

-- 4.7 Time of day groups
SELECT
    CASE
        WHEN HOUR(transaction_time) BETWEEN 6  AND 11 THEN '1. Morning (6-11)'
        WHEN HOUR(transaction_time) BETWEEN 12 AND 16 THEN '2. Afternoon (12-16)'
        ELSE '3. Evening (17-20)'
    END AS time_of_day,
    ROUND(SUM(Total_Bill), 2) AS revenue,
    COUNT(*)                  AS orders
FROM Coffee
GROUP BY time_of_day
ORDER BY time_of_day;

-- 4.8 Running (cumulative) revenue by month
WITH monthly AS (
    SELECT MONTH(transaction_date) AS month_no,
           MONTHNAME(transaction_date) AS month_name,
           SUM(Total_Bill) AS revenue
    FROM Coffee
    GROUP BY month_no, month_name
)
SELECT month_name,
       ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY month_no), 2) AS running_total
FROM monthly
ORDER BY month_no;


--   5. STORE LOCATION ANALYSIS

-- 5.1 Revenue and orders by store, with share of total
SELECT
    store_location,
    ROUND(SUM(Total_Bill), 2)                                   AS revenue,
    COUNT(*)                                                    AS orders,
    ROUND(AVG(Total_Bill), 2)                                   AS avg_bill,
    ROUND(SUM(Total_Bill) / SUM(SUM(Total_Bill)) OVER () * 100, 1) AS revenue_share_pct
FROM Coffee
GROUP BY store_location
ORDER BY revenue DESC;

-- 5.2 Store by month
SELECT
    store_location,
    MONTHNAME(transaction_date) AS month_name,
    ROUND(SUM(Total_Bill), 2)   AS revenue
FROM Coffee
GROUP BY store_location, month_name, MONTH(transaction_date)
ORDER BY store_location, MONTH(transaction_date);

-- 5.3 Store by day of the week (orders)
SELECT
    DAYNAME(transaction_date) AS day_name,
    store_location,
    COUNT(*)                  AS orders
FROM Coffee
GROUP BY day_name, WEEKDAY(transaction_date), store_location
ORDER BY WEEKDAY(transaction_date), store_location;

-- 5.4 Busiest hour at each store
WITH hourly AS (
    SELECT store_location,
           HOUR(transaction_time) AS hour_of_day,
           COUNT(*) AS orders,
           ROW_NUMBER() OVER (PARTITION BY store_location
                              ORDER BY COUNT(*) DESC) AS rnk
    FROM Coffee
    GROUP BY store_location, hour_of_day
)
SELECT store_location, hour_of_day, orders
FROM hourly
WHERE rnk = 1;


-- 6. PRODUCT ANALYSIS

-- 6.1 Revenue by product category, with share of total
SELECT
    product_category,
    ROUND(SUM(Total_Bill), 2)                                   AS revenue,
    SUM(transaction_qty)                                        AS items_sold,
    ROUND(SUM(Total_Bill) / SUM(SUM(Total_Bill)) OVER () * 100, 1) AS revenue_share_pct
FROM Coffee
GROUP BY product_category
ORDER BY revenue DESC;

-- 6.2 Revenue by product type
SELECT product_category, product_type,
       ROUND(SUM(Total_Bill), 2) AS revenue,
       SUM(transaction_qty)      AS items_sold
FROM Coffee
GROUP BY product_category, product_type
ORDER BY revenue DESC;

-- 6.3 Top 10 products (by detail)
SELECT product_detail,
       ROUND(SUM(Total_Bill), 2) AS revenue,
       SUM(transaction_qty)      AS items_sold
FROM Coffee
GROUP BY product_detail
ORDER BY revenue DESC
LIMIT 10;

-- 6.4 Bottom 5 products
SELECT product_detail,
       ROUND(SUM(Total_Bill), 2) AS revenue,
       SUM(transaction_qty)      AS items_sold
FROM Coffee
GROUP BY product_detail
ORDER BY revenue ASC
LIMIT 5;

-- 6.5 Best 3 product types in every category
WITH ranked AS (
    SELECT product_category, product_type,
           ROUND(SUM(Total_Bill), 2) AS revenue,
           ROW_NUMBER() OVER (PARTITION BY product_category
                              ORDER BY SUM(Total_Bill) DESC) AS rnk
    FROM Coffee
    GROUP BY product_category, product_type
)
SELECT product_category, product_type, revenue, rnk
FROM ranked
WHERE rnk <= 3
ORDER BY product_category, rnk;

-- 6.6 Category by month
SELECT
    product_category,
    MONTHNAME(transaction_date) AS month_name,
    ROUND(SUM(Total_Bill), 2)   AS revenue
FROM Coffee
GROUP BY product_category, month_name, MONTH(transaction_date)
ORDER BY product_category, MONTH(transaction_date);

-- 6.7 Best-selling category at each store
SELECT store_location, product_category, revenue
FROM (
    SELECT store_location, product_category,
           ROUND(SUM(Total_Bill), 2) AS revenue,
           RANK() OVER (PARTITION BY store_location
                        ORDER BY SUM(Total_Bill) DESC) AS rnk
    FROM Coffee
    GROUP BY store_location, product_category
) t
WHERE rnk = 1;

-- 6.8 Categories that earn more than the average category (HAVING + subquery)
SELECT product_category, ROUND(SUM(Total_Bill), 2) AS revenue
FROM Coffee
GROUP BY product_category
HAVING SUM(Total_Bill) > (
    SELECT AVG(cat_rev) FROM (
        SELECT SUM(Total_Bill) AS cat_rev
        FROM Coffee
        GROUP BY product_category
    ) x
)
ORDER BY revenue DESC;

--   7. SIZE ANALYSIS

-- 7.1 Orders and revenue by size, with share
SELECT
    Size,
    COUNT(*)                                                    AS orders,
    ROUND(SUM(Total_Bill), 2)                                   AS revenue,
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 1)            AS order_share_pct
FROM Coffee
GROUP BY Size
ORDER BY orders DESC;

-- 7.2 Size by category
SELECT product_category, Size, COUNT(*) AS orders
FROM Coffee
GROUP BY product_category, Size
ORDER BY product_category, orders DESC;

-- 7.3 Average bill by size
SELECT Size, ROUND(AVG(Total_Bill), 2) AS avg_bill
FROM Coffee
GROUP BY Size
ORDER BY avg_bill DESC;

--   8. EXTRA INSIGHTS

-- 8.1 Best day of each month (highest revenue)
WITH daily AS (
    SELECT transaction_date,
           MONTH(transaction_date) AS month_no,
           ROUND(SUM(Total_Bill), 2) AS revenue,
           RANK() OVER (PARTITION BY MONTH(transaction_date)
                        ORDER BY SUM(Total_Bill) DESC) AS rnk
    FROM Coffee
    GROUP BY transaction_date
)
SELECT transaction_date, revenue
FROM daily
WHERE rnk = 1
ORDER BY month_no;

-- 8.2 Large orders: bills above the overall average
SELECT COUNT(*) AS big_orders
FROM Coffee
WHERE Total_Bill > (SELECT AVG(Total_Bill) FROM Coffee);

-- 8.3 Price band of each order
SELECT
    CASE
        WHEN Total_Bill < 3  THEN 'Low (under 3)'
        WHEN Total_Bill < 6  THEN 'Medium (3 to 6)'
        ELSE 'High (6 and above)'
    END AS bill_band,
    COUNT(*)                  AS orders,
    ROUND(SUM(Total_Bill), 2) AS revenue
FROM Coffee
GROUP BY bill_band
ORDER BY orders DESC;

--   9. VIEWS (saved queries for the dashboard)

CREATE OR REPLACE VIEW v_kpis AS
SELECT
    ROUND(SUM(Total_Bill), 2)      AS total_revenue,
    COUNT(*)                       AS total_orders,
    SUM(transaction_qty)           AS total_items_sold,
    ROUND(AVG(Total_Bill), 2)      AS avg_bill
FROM Coffee;

CREATE OR REPLACE VIEW v_monthly_sales AS
SELECT MONTH(transaction_date)     AS month_no,
       MONTHNAME(transaction_date) AS month_name,
       ROUND(SUM(Total_Bill), 2)   AS revenue,
       COUNT(*)                    AS orders
FROM Coffee
GROUP BY month_no, month_name;

CREATE OR REPLACE VIEW v_store_sales AS
SELECT store_location,
       ROUND(SUM(Total_Bill), 2) AS revenue,
       COUNT(*)                  AS orders
FROM Coffee
GROUP BY store_location;

SELECT * FROM v_kpis;
SELECT * FROM v_monthly_sales ORDER BY month_no;
SELECT * FROM v_store_sales ORDER BY revenue DESC;


