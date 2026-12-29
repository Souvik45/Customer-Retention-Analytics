-- 1. Create and select the project database
CREATE DATABASE IF NOT EXISTS retail_retention_db;
USE retail_retention_db;

-- 2. Create the transactions table matching your 9 CSV columns
DROP TABLE IF EXISTS online_retail_clean;

CREATE TABLE online_retail_clean (
    Invoice VARCHAR(20) NOT NULL,
    StockCode VARCHAR(20) NOT NULL,
    Description VARCHAR(255),
    Quantity INT NOT NULL,
    InvoiceDate DATETIME NOT NULL,
    Price DECIMAL(10, 2) NOT NULL,
    Customer_ID VARCHAR(20) NOT NULL,
    Country VARCHAR(100) NOT NULL,
    Total_Revenue DECIMAL(12, 2) NOT NULL,
    INDEX idx_customer (Customer_ID),
    INDEX idx_invoice (Invoice),
    INDEX idx_date (InvoiceDate)
);


USE retail_retention_db;

SET GLOBAL local_infile = 1;

LOAD DATA LOCAL INFILE 'data/processed/cleaned_online_retail.csv'
INTO TABLE online_retail_clean
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- 4. Verify row count, distinct entities, revenue, and date boundaries
SELECT 
    COUNT(*) AS total_rows,
    COUNT(DISTINCT Customer_ID) AS unique_customers,
    COUNT(DISTINCT Invoice) AS unique_orders,
    ROUND(SUM(Total_Revenue), 2) AS total_revenue_gbp,
    MIN(InvoiceDate) AS min_date,
    MAX(InvoiceDate) AS max_date
FROM online_retail_clean;

-- 5. Create and load the returns table for Net Revenue & RFM accuracy
DROP TABLE IF EXISTS online_retail_returns;

CREATE TABLE online_retail_returns (
    Invoice VARCHAR(20) NOT NULL,
    StockCode VARCHAR(20) NOT NULL,
    Description VARCHAR(255),
    Quantity INT NOT NULL,
    InvoiceDate DATETIME NOT NULL,
    Price DECIMAL(10, 4) NOT NULL,
    Customer_ID VARCHAR(20) NOT NULL,
    Country VARCHAR(100) NOT NULL,
    Total_Revenue DECIMAL(12, 2) NOT NULL,
    INDEX idx_ret_customer (Customer_ID),
    INDEX idx_ret_invoice (Invoice),
    INDEX idx_ret_date (InvoiceDate)
);

LOAD DATA LOCAL INFILE 'data/processed/returns.csv'
INTO TABLE online_retail_returns
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- 6. Verify Returns table import
SELECT 
    COUNT(*) AS return_rows,
    COUNT(DISTINCT Customer_ID) AS customers_with_returns,
    ROUND(SUM(Total_Revenue), 2) AS total_returns_gbp
FROM online_retail_returns;




