-- ============================================================================
-- File: 04_rfm_and_risk.sql
-- Purpose: Measure inter-purchase gaps, build Net RFM segments & Revenue at Risk
-- ============================================================================

USE retail_retention_db;

-- Query 1: How many days do repeat customers normally wait between orders?
WITH purchase_days AS (
    SELECT DISTINCT 
        Customer_ID, 
        DATE(order_date) AS shop_date                          -- 1. Get each unique calendar day a customer shopped
    FROM orders
),
order_gaps AS (
    SELECT 
        Customer_ID,
        shop_date,
        LAG(shop_date) OVER (PARTITION BY Customer_ID ORDER BY shop_date) AS prev_shop_date, -- 2. Grab their previous shopping date
        DATEDIFF(
            shop_date, 
            LAG(shop_date) OVER (PARTITION BY Customer_ID ORDER BY shop_date)
        ) AS gap_days                                          -- 3. Subtract previous date from current date = days between orders
    FROM purchase_days
)
SELECT 
    COUNT(*) AS total_repeat_gaps,
    ROUND(AVG(gap_days), 1) AS avg_gap_days,
    MIN(gap_days) AS min_gap_days,
    MAX(gap_days) AS max_gap_days
FROM order_gaps
WHERE gap_days IS NOT NULL;                                    -- 4. Ignore each customer's 1st order (since there is no previous order)


-- Query 2: Create Net RFM View (subtracting returns so cancelled orders don't inflate VIPs)
CREATE OR REPLACE VIEW customer_rfm AS
WITH gross_base AS (
    SELECT 
        Customer_ID,
        DATEDIFF(
            (SELECT DATE(MAX(InvoiceDate)) FROM online_retail_clean),  -- 1. Dataset's final date ('2011-12-09')
            DATE(MAX(order_date))                                      -- 2. Customer's most recent order date
        ) AS recency_days,                                             -- 3. Days quiet since last purchase
        COUNT(DISTINCT DATE(order_date)) AS frequency,                 -- 4. Total distinct shopping days
        SUM(order_value) AS gross_monetary                             -- 5. Total gross spending (£)
    FROM orders
    GROUP BY Customer_ID
),
returns_base AS (
    SELECT 
        Customer_ID,
        SUM(Total_Revenue) AS return_value                             -- 6. Total returns per customer (negative £)
    FROM online_retail_returns
    GROUP BY Customer_ID
),
net_base AS (
    SELECT 
        g.Customer_ID,
        g.recency_days,
        g.frequency,
        ROUND(g.gross_monetary + COALESCE(r.return_value, 0), 2) AS monetary -- 7. Net spend = Gross + (negative Returns)
    FROM gross_base g
    LEFT JOIN returns_base r ON g.Customer_ID = r.Customer_ID          -- 8. Keep all 5,852 buyers even if 0 returns
),
scored AS (
    SELECT 
        net_base.*,
        NTILE(5) OVER (ORDER BY recency_days DESC, Customer_ID) AS r_score, -- 9. Split into 5 equal groups: oldest=1, newest=5
        CASE 
            WHEN frequency >= 10 THEN 5                                     -- 10. Custom frequency tiers (10+ days = 5)
            WHEN frequency >= 6  THEN 4
            WHEN frequency >= 3  THEN 3
            WHEN frequency = 2   THEN 2
            ELSE 1 
        END AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC, Customer_ID) AS m_score       -- 11. Split net spend into 5 groups: lowest=1, highest=5
    FROM net_base
)
SELECT 
    scored.*,
    CASE 
        WHEN r_score >= 4 AND f_score >= 4 THEN '1. Champions'              -- 12. Bought recently & buy very often
        WHEN r_score >= 3 AND f_score >= 3 THEN '2. Loyal'                  -- 13. Regular, steady repeat buyers
        WHEN r_score >= 4                  THEN '3. New or Promising'       -- 14. Bought recently, low frequency so far
        WHEN r_score <= 2 AND f_score >= 3 THEN '4. At Risk'                -- 15. Used to buy often, now quiet!
        WHEN r_score <= 2                  THEN '5. Lapsed'                 -- 16. Quiet for a long time & low frequency
        ELSE '6. Needs Attention'                                           -- 17. Middle-recency buyers slipping away
    END AS segment
FROM scored;

-- Quick Sanity Check: Verify Customers 16446 & 12346 have £0.00 net monetary!
SELECT * FROM customer_rfm WHERE Customer_ID IN ('16446', '12346');


-- Query 3: Customer Count, Net Revenue & Average Recency by RFM Segment
SELECT 
    segment,
    COUNT(*) AS customers,                                                -- 1. Number of customers in this segment
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_customers,  -- 2. Share of total customer base (%)
    ROUND(SUM(monetary), 2) AS net_revenue,                               -- 3. Total net revenue generated (£)
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue, -- 4. Share of total net revenue (%)
    ROUND(AVG(recency_days), 0) AS avg_recency_days                       -- 5. Average days since last purchase
FROM customer_rfm
GROUP BY segment
ORDER BY net_revenue DESC;                                                -- 6. Rank segments from highest revenue to lowest

-- Query 4: Top 20 High-Value 'At Risk' Customers for Win-Back Campaign
SELECT 
    Customer_ID,
    recency_days,                                                         -- 1. How many days they have been quiet
    frequency,                                                            -- 2. How many times they used to buy
    monetary AS net_revenue                                               -- 3. Historical net spend at risk (£)
FROM customer_rfm
WHERE segment = '4. At Risk'                                              -- 4. Filter strictly to formerly loyal, now quiet buyers
ORDER BY monetary DESC                                                    -- 5. Prioritize highest-spending lost buyers first
LIMIT 20;

-- Query 5: Revenue Concentration (Pareto 80/20 Check across Top 20% Quintiles)
WITH ranked_customers AS (
    SELECT 
        monetary,
        NTILE(5) OVER (ORDER BY monetary DESC) AS revenue_quintile        -- 1. Quintile 1 = Top 20% highest spenders
    FROM customer_rfm
)
SELECT 
    revenue_quintile,
    COUNT(*) AS customers,
    ROUND(SUM(monetary), 2) AS net_revenue,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue -- 2. Share of company revenue per 20% tier
FROM ranked_customers
GROUP BY revenue_quintile
ORDER BY revenue_quintile;

SELECT * FROM customer_rfm;