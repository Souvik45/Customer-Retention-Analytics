-- ============================================================================
-- File: 02_views_and_kpis.sql
-- Purpose: Create order-level view and analyze monthly trends, repeat rate & returns
-- ============================================================================

USE retail_retention_db;

-- Step 1: Create an order-level view (1 row = 1 valid invoice)
CREATE OR REPLACE VIEW orders AS
SELECT 
    Invoice,
    Customer_ID,
    MIN(InvoiceDate) AS order_date,
    SUM(Total_Revenue) AS order_value
FROM online_retail_clean
GROUP BY Invoice, Customer_ID;

-- Query 1: Monthly Active Customers, Orders, Gross Revenue & AOV
-- Note: 2011-12 is partial (data ends on Dec 9, 2011)
SELECT 
    DATE_FORMAT(order_date, '%Y-%m') AS sales_month, -- 1. Convert '2009-12-01 07:45:00' -> '2009-12'
    COUNT(DISTINCT Customer_ID) AS active_customers, -- 2. Count unique buyers (1 person buying 3x = 1 active customer)
    COUNT(*) AS orders_count,                        -- 3. Count total orders (since 1 row in 'orders' = 1 order)
    ROUND(SUM(order_value), 2) AS revenue,           -- 4. Total monthly sales rounded to 2 decimals
    ROUND(AVG(order_value), 2) AS avg_order_value    -- 5. Average cart total per order (AOV)
FROM orders
GROUP BY sales_month                                 -- 6. Group all orders into monthly buckets
ORDER BY sales_month;                                -- 7. Sort chronologically from Dec 2009 to Dec 2011

-- Query 2: One-Time vs. Repeat Customer Share (by Distinct Purchase Days)
WITH customer_activity AS (
    SELECT 
        Customer_ID,                                           -- 1. Group by each unique shopper
        COUNT(DISTINCT DATE(order_date)) AS purchase_days,     -- 2. Count unique calendar days they shopped
        SUM(order_value) AS gross_revenue                      -- 3. Add up all their orders into total spend
    FROM orders
    GROUP BY Customer_ID                                       -- 4. Squash all orders for 1 person into 1 row
)
SELECT 
    CASE 
        WHEN purchase_days = 1 THEN '1. One-time Buyer'        -- 1. Label anyone with 1 shopping day
        ELSE '2. Repeat Buyer'                                 -- 2. Label anyone with 2+ shopping days
    END AS customer_type,
    COUNT(*) AS customers,                                     -- 3. Count how many people are in each bucket
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_customers, -- 4. Share of total customers (%)
    ROUND(SUM(gross_revenue), 2) AS gross_revenue,             -- 5. Total £ spent by each bucket
    ROUND(100.0 * SUM(gross_revenue) / SUM(SUM(gross_revenue)) OVER (), 1) AS pct_revenue -- 6. Share of total £ (%)
FROM customer_activity
GROUP BY customer_type                                         -- 7. Group into those 2 labels
ORDER BY customer_type;                                        -- 8. Show '1. One-time' first, '2. Repeat' second

-- Query 3: Monthly Cancellation Invoices & Value (from online_retail_returns)
SELECT 
    DATE_FORMAT(InvoiceDate, '%Y-%m') AS cancel_month,     -- 1. Extract 'YYYY-MM' from timestamp to group by month
    COUNT(DISTINCT Invoice) AS cancelled_invoices,         -- 2. Count unique cancelled receipts (1 receipt = multiple item rows)
    ROUND(ABS(SUM(Total_Revenue)), 2) AS cancelled_value   -- 3. Sum negative return values & flip to positive (£) using ABS()
FROM online_retail_returns
GROUP BY cancel_month                                      -- 4. Aggregate all returns per calendar month
ORDER BY cancel_month;                                     -- 5. Sort chronologically from 2009-12 to 2011-12
