-- ============================================================================
-- File: 03_cohort_retention.sql
-- Purpose: Monthly customer acquisition cohorts, retention percentages & revenue
-- ============================================================================

USE retail_retention_db;

-- Query 1: Monthly Cohort Retention & Cohort Revenue Table
-- Note 1: Excludes partial Dec 2011 (< '2011-12-01') to avoid fake final-month drop
-- Note 2: Cohort 200912 includes pre-existing buyers; read 201001+ for true new cohorts
WITH monthly AS (
    SELECT 
        Customer_ID,
        CAST(DATE_FORMAT(order_date, '%Y%m') AS UNSIGNED) AS ym,  -- 1. Active month as YYYYMM
        SUM(order_value) AS revenue                               -- 2. Monthly spend per customer
    FROM orders
    WHERE order_date < '2011-12-01'                               -- 3. Keep only full months (Dec 2009 - Nov 2011)
    GROUP BY Customer_ID, ym
),
tagged AS (
    SELECT 
        Customer_ID,
        ym,
        revenue,
        MIN(ym) OVER (PARTITION BY Customer_ID) AS cohort_ym      -- 4. Each customer's first purchase month
    FROM monthly
),
activity AS (
    SELECT 
        cohort_ym,
        PERIOD_DIFF(ym, cohort_ym) AS month_no,                   -- 5. Months elapsed since acquisition (0, 1, 2...)
        COUNT(*) AS active_customers,                             -- 6. Returning customers in month_no
        SUM(revenue) AS revenue                                   -- 7. Cohort revenue in month_no
    FROM tagged
    GROUP BY cohort_ym, month_no
)
SELECT 
    cohort_ym,
    month_no,
    active_customers,
    FIRST_VALUE(active_customers) OVER w AS cohort_size,          -- 8. Month 0 starting size as denominator
    ROUND(100.0 * active_customers / FIRST_VALUE(active_customers) OVER w, 1) AS retention_pct, -- 9. Retention %
    ROUND(revenue, 2) AS revenue
FROM activity
WINDOW w AS (PARTITION BY cohort_ym ORDER BY month_no)            -- 10. Window sorted by month_no (0 first)
ORDER BY cohort_ym, month_no;
