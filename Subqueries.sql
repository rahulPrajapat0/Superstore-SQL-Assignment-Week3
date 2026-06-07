-- Step 1: Database banao
CREATE DATABASE IF NOT EXISTS superstore_db;
USE superstore_db;

-- '''Customers Table
CREATE TABLE customers (
    customer_id VARCHAR(30) PRIMARY KEY,
    customer_name VARCHAR(255),
    segment VARCHAR(50)
);

INSERT INTO customers
SELECT DISTINCT
    customer_id,
    customer_name,
    segment
FROM superstore_raw;
-- '''Products Table'''
CREATE TABLE products (
    product_id VARCHAR(30),
    product_name VARCHAR(255),
    category VARCHAR(50),
    sub_category VARCHAR(50)
);

INSERT INTO products
SELECT DISTINCT
    product_id,
    product_name,
    category,
    sub_category
FROM superstore_raw;

-- '''Orders Table'''
CREATE TABLE orders (
    order_id VARCHAR(30),
    customer_id VARCHAR(30),
    order_date DATE,
    sales DECIMAL(10,2)
);
INSERT INTO orders
SELECT DISTINCT
    order_id,
    customer_id,
    STR_TO_DATE(order_date,'%m/%d/%Y'),
    sales
FROM superstore_raw;

-- 1. Find all orders where sales are greater than the average sales. (Subquery)
SELECT *
FROM orders
WHERE sales >
(
    SELECT AVG(sales)
    FROM orders
);

-- 2.Find the highest sales order for each customer. (Subquery)  
SELECT o.*
FROM orders o
JOIN (
    SELECT
        customer_id,
        MAX(sales) AS max_sales
    FROM orders
    GROUP BY customer_id
) m
ON o.customer_id = m.customer_id
AND o.sales = m.max_sales;

-- 3.Calculate total sales for each customer. (CTE)  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) AS total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT *
FROM customer_sales;

-- 4.Find customers whose total sales are above average. (CTE + Subquery)  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) AS total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT *
FROM customer_sales
WHERE total_sales >
(
    SELECT AVG(total_sales)
    FROM customer_sales
);
-- 5.Rank all customers based on total sales. (Window Function)  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) AS total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT
    customer_id,
    total_sales,
    RANK() OVER(ORDER BY total_sales DESC) AS sales_rank
FROM customer_sales;

-- 6.Assign row numbers to each order within a customer. (Window Function + PARTITION BY)  
SELECT
    customer_id,
    order_id,
    sales,
    ROW_NUMBER() OVER
    (
        PARTITION BY customer_id
        ORDER BY sales DESC
    ) AS row_num
FROM orders;
-- 7.Display top 3 customers based on total sales. (Window Function)  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) AS total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT *
FROM
(
    SELECT
        customer_id,
        total_sales,
        RANK() OVER(ORDER BY total_sales DESC) AS rnk
    FROM customer_sales
) t
WHERE rnk <= 3;
-- Step 3 
-- Final Combined Query (JOIN + CTE + Window Function)
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) AS total_sales
    FROM orders
    GROUP BY customer_id
)

SELECT
    c.customer_name,
    cs.total_sales,
    RANK() OVER(ORDER BY cs.total_sales DESC) AS sales_rank
FROM customer_sales cs
JOIN customers c
ON cs.customer_id = c.customer_id;

-- Mini Project: Customer Sales Insights 
-- 1.Who are the top 5 customers?  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT *
FROM customer_sales
ORDER BY total_sales DESC
LIMIT 5;

-- 2.Who are the bottom 5 customers?  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT *
FROM customer_sales
ORDER BY total_sales ASC
LIMIT 5;

-- 3.Which customers made only one order?  
SELECT
    customer_id,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY customer_id
HAVING COUNT(order_id) = 1;

-- 4.Which customers have above-average sales?  
WITH customer_sales AS
(
    SELECT
        customer_id,
        SUM(sales) total_sales
    FROM orders
    GROUP BY customer_id
)
SELECT *
FROM customer_sales
WHERE total_sales >
(
    SELECT AVG(total_sales)
    FROM customer_sales
);

-- 5.What is the highest order value per customer? 
SELECT
    customer_id,
    MAX(sales) AS highest_order
FROM orders
GROUP BY customer_id;
