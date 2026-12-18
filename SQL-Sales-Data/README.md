# Coffee Shop Sales Analysis (SQL)

SQL analysis of six months of transactions from Maven Roasters, a fictitious three-store coffee shop in New York City. Covers data loading, quality checks, KPIs, sales trends, store and product performance, and dashboard views.

## Dataset

- **Source:** [Maven Analytics, Coffee Shop Sales](https://mavenanalytics.io/data-playground/coffee-shop-sales) (Public Domain). The data file is not included here.
- **Size:** 149,116 transactions, 1 Jan to 30 Jun 2023, 3 stores
- **Total revenue:** 698,812.33
- **Note:** the version used has 7 extra derived columns (`Total_Bill`, `Size`, `Month Name`, `Day Name`, `Hour`, `Month`, `Day of Week`) and `dd-mm-yyyy` dates. The original has 11 columns and `MM/DD/YY` dates, so adjust the `CREATE TABLE` and `STR_TO_DATE` format if you use it.

## How to run (MySQL 8.0)

1. Download the data and save it as CSV.
2. Enable local loading: `OPT_LOCAL_INFILE=1` in the Workbench connection (*Advanced > Others*) and `SET GLOBAL local_infile = 1;`.
3. Change the file path in the `LOAD DATA LOCAL INFILE` line of the SQL file.
4. Run section 1 once (it rebuilds the table), then sections 2 to 9.

Check after loading: 149,116 rows, revenue 698,812.33, dates 2023-01-01 to 2023-06-30.

## Data quality

No NULLs, no duplicate IDs, and `Total_Bill = qty x unit_price` on every row. Money columns must be `DECIMAL`, or the prices are rounded and the total is wrong.

## Key findings

- **Trend:** revenue roughly doubled from January (81,678) to June (166,486). February was the only decline (-6.8%); May was the biggest rise (+31.8%).
- **Stores:** almost equal, Hell's Kitchen 33.8%, Astoria 33.2%, Lower Manhattan 32.9%. Lower Manhattan has the highest average bill (4.81).
- **Products:** Coffee (38.6%) and Tea (28.1%) bring about two thirds of revenue. Barista Espresso is the top product type.
- **Time:** mornings (6 to 11) give 55.6% of revenue, and 10:00 is the busiest hour. Revenue is even across the week (Saturday lowest, Monday highest).
- **Sizes:** Large averages 5.30 per transaction vs 4.36 for Regular. About 30% of transactions have no size, such as bakery items and beans.

**Limits:** only six months of data (seasonality unclear), no customer IDs, no cost data, and the data is simulated.

## SQL skills

Window functions (`LAG`, `RANK`, `ROW_NUMBER`), CTEs, subqueries, `GROUP BY` / `HAVING`, `CASE`, date functions, data validation, views.
