-- ============================================================
-- MartCart E-commerce Analytics Database
-- Analysis queries (03_queries.sql)
--
-- 22 questions a store owner actually asks, answered with
-- CTEs and window functions. Revenue means delivered orders
-- only: cancelled orders never paid, returned orders were refunded.
-- Run the whole file:  sqlite3 ecommerce.db < 03_queries.sql
-- ============================================================

-- Q1. Monthly revenue trend, with a running total.
-- Window function: SUM() OVER (ORDER BY month).
SELECT
    strftime('%Y-%m', o.order_date) AS month,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS revenue,
    printf('PKR %s', printf('%.0f', SUM(SUM(oi.quantity * oi.unit_price))
        OVER (ORDER BY strftime('%Y-%m', o.order_date)))) AS running_total
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY month
ORDER BY month;

-- Q2. Revenue by category, with share of total.
SELECT
    c.category_name,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS revenue,
    ROUND(100.0 * SUM(oi.quantity * oi.unit_price) /
        SUM(SUM(oi.quantity * oi.unit_price)) OVER (), 1) AS share_pct
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY c.category_name
ORDER BY revenue DESC;

-- Q3. Top 10 products by revenue.
SELECT
    p.product_name,
    c.category_name,
    SUM(oi.quantity) AS units_sold,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS revenue
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY p.product_id
ORDER BY revenue DESC
LIMIT 10;

-- Q4. Top 10 customers by lifetime value.
SELECT
    cu.first_name || ' ' || cu.last_name AS customer,
    cu.city,
    COUNT(DISTINCT o.order_id) AS orders,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS lifetime_value
FROM orders o
JOIN customers cu ON cu.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY cu.customer_id
ORDER BY lifetime_value DESC
LIMIT 10;

-- Q5. Monthly active customers (distinct buyers per month).
SELECT
    strftime('%Y-%m', order_date) AS month,
    COUNT(DISTINCT customer_id) AS active_customers
FROM orders
WHERE status = 'Delivered'
GROUP BY month
ORDER BY month;

-- Q6. Average order value by month.
SELECT
    strftime('%Y-%m', o.order_date) AS month,
    COUNT(DISTINCT o.order_id) AS orders,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price) * 1.0 /
        COUNT(DISTINCT o.order_id))) AS avg_order_value
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY month
ORDER BY month;

-- Q7. Month-over-month revenue growth (LAG window function).
WITH monthly AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY month
)
SELECT
    month,
    printf('PKR %s', printf('%.0f', revenue)) AS revenue,
    printf('PKR %s', printf('%.0f', LAG(revenue) OVER (ORDER BY month))) AS prev_month,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month)) /
        LAG(revenue) OVER (ORDER BY month), 1) AS growth_pct
FROM monthly
ORDER BY month;

-- Q8. Same month, previous year: 2025 vs 2024 revenue.
WITH monthly AS (
    SELECT
        strftime('%Y', o.order_date) AS yr,
        strftime('%m', o.order_date) AS mo,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY yr, mo
)
SELECT
    a.mo AS month,
    printf('PKR %s', printf('%.0f', a.revenue)) AS revenue_2024,
    printf('PKR %s', printf('%.0f', b.revenue)) AS revenue_2025,
    ROUND(100.0 * (b.revenue - a.revenue) / a.revenue, 1) AS yoy_growth_pct
FROM monthly a
JOIN monthly b ON b.mo = a.mo AND b.yr = '2025'
WHERE a.yr = '2024'
ORDER BY month;

-- Q9. Category rank within each year (RANK window function).
WITH yearly AS (
    SELECT
        strftime('%Y', o.order_date) AS yr,
        c.category_name,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM order_items oi
    JOIN products p ON p.product_id = oi.product_id
    JOIN categories c ON c.category_id = p.category_id
    JOIN orders o ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY yr, c.category_name
)
SELECT
    yr AS year,
    category_name,
    printf('PKR %s', printf('%.0f', revenue)) AS revenue,
    RANK() OVER (PARTITION BY yr ORDER BY revenue DESC) AS category_rank
FROM yearly
ORDER BY yr, category_rank;

-- Q10. Best product inside each category (ROW_NUMBER window function).
WITH ranked AS (
    SELECT
        c.category_name,
        p.product_name,
        SUM(oi.quantity * oi.unit_price) AS revenue,
        ROW_NUMBER() OVER (
            PARTITION BY c.category_name
            ORDER BY SUM(oi.quantity * oi.unit_price) DESC) AS rn
    FROM order_items oi
    JOIN products p ON p.product_id = oi.product_id
    JOIN categories c ON c.category_id = p.category_id
    JOIN orders o ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY c.category_name, p.product_id
)
SELECT category_name, product_name,
       printf('PKR %s', printf('%.0f', revenue)) AS revenue
FROM ranked
WHERE rn <= 3
ORDER BY category_name, rn;

-- Q11. RFM segmentation: recency, frequency, monetary, each in quartiles.
-- Reference date is the last day of the data, 2025-12-31.
WITH rfm AS (
    SELECT
        cu.customer_id,
        cu.first_name || ' ' || cu.last_name AS customer,
        CAST(julianday('2025-12-31') - julianday(MAX(o.order_date)) AS INTEGER) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(oi.quantity * oi.unit_price) AS monetary
    FROM orders o
    JOIN customers cu ON cu.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY cu.customer_id
),
scored AS (
    SELECT *,
        NTILE(4) OVER (ORDER BY recency_days ASC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm
)
SELECT
    customer,
    recency_days,
    frequency,
    printf('PKR %s', printf('%.0f', monetary)) AS monetary,
    CASE
        WHEN r_score = 1 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
        WHEN r_score <= 2 AND f_score >= 3 THEN 'Loyal'
        WHEN r_score >= 3 AND m_score >= 3 THEN 'At risk (big spenders)'
        WHEN r_score >= 3 THEN 'Lost'
        ELSE 'Regular'
    END AS segment
FROM scored
ORDER BY monetary DESC
LIMIT 20;

-- Q12. Repeat purchase rate: how many buyers came back?
WITH buyers AS (
    SELECT customer_id, COUNT(*) AS delivered_orders
    FROM orders
    WHERE status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS total_buyers,
    SUM(CASE WHEN delivered_orders > 1 THEN 1 ELSE 0 END) AS repeat_buyers,
    ROUND(100.0 * SUM(CASE WHEN delivered_orders > 1 THEN 1 ELSE 0 END) /
        COUNT(*), 1) AS repeat_rate_pct
FROM buyers;

-- Q13. Cohort retention: for each first-order month, how many of those
-- customers ordered again 1, 2 and 3 months later?
WITH first_order AS (
    SELECT customer_id, MIN(strftime('%Y-%m', order_date)) AS cohort
    FROM orders
    WHERE status = 'Delivered'
    GROUP BY customer_id
),
activity AS (
    SELECT
        f.cohort,
        (CAST(strftime('%Y', o.order_date) AS INTEGER) -
         CAST(substr(f.cohort, 1, 4) AS INTEGER)) * 12 +
        (CAST(strftime('%m', o.order_date) AS INTEGER) -
         CAST(substr(f.cohort, 6, 2) AS INTEGER)) AS months_since,
        COUNT(DISTINCT o.customer_id) AS customers
    FROM orders o
    JOIN first_order f ON f.customer_id = o.customer_id
    WHERE o.status = 'Delivered'
    GROUP BY f.cohort, months_since
)
SELECT
    cohort,
    MAX(CASE WHEN months_since = 0 THEN customers END) AS month_0,
    MAX(CASE WHEN months_since = 1 THEN customers END) AS month_1,
    MAX(CASE WHEN months_since = 2 THEN customers END) AS month_2,
    MAX(CASE WHEN months_since = 3 THEN customers END) AS month_3
FROM activity
GROUP BY cohort
ORDER BY cohort
LIMIT 12;

-- Q14. Payment method mix: orders, revenue and share.
SELECT
    p.payment_method,
    COUNT(*) AS payments,
    printf('PKR %s', printf('%.0f', SUM(p.amount))) AS revenue,
    ROUND(100.0 * SUM(p.amount) /
        SUM(SUM(p.amount)) OVER (), 1) AS share_pct
FROM payments p
GROUP BY p.payment_method
ORDER BY revenue DESC;

-- Q15. Revenue by city.
SELECT
    cu.city,
    COUNT(DISTINCT o.order_id) AS orders,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS revenue
FROM orders o
JOIN customers cu ON cu.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY cu.city
ORDER BY revenue DESC;

-- Q16. Basket size: how many items does a typical order hold?
SELECT
    items_per_order,
    COUNT(*) AS orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM (
    SELECT order_id, SUM(quantity) AS items_per_order
    FROM order_items
    GROUP BY order_id
)
GROUP BY items_per_order
ORDER BY items_per_order;

-- Q17. Pareto check: what share of revenue comes from the top 20% of customers?
WITH cust_rev AS (
    SELECT
        cu.customer_id,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders o
    JOIN customers cu ON cu.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY cu.customer_id
),
ranked AS (
    SELECT
        revenue,
        SUM(revenue) OVER (ORDER BY revenue DESC) AS running_revenue,
        SUM(revenue) OVER () AS total_revenue,
        COUNT(*) OVER () AS total_customers,
        ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rn
    FROM cust_rev
)
SELECT
    printf('PKR %s', printf('%.0f', total_revenue)) AS total_revenue,
    printf('PKR %s', printf('%.0f',
        (SELECT running_revenue FROM ranked
         WHERE rn = CAST(total_customers * 0.2 AS INTEGER) LIMIT 1))) AS top_20pct_revenue,
    ROUND(100.0 * (SELECT running_revenue FROM ranked
        WHERE rn = CAST(total_customers * 0.2 AS INTEGER) LIMIT 1) /
        total_revenue, 1) AS top_20pct_share_pct
FROM ranked
LIMIT 1;

-- Q18. Products never ordered (dead stock) and products low on stock.
SELECT
    p.product_name,
    c.category_name,
    p.stock_qty,
    COALESCE(SUM(oi.quantity), 0) AS units_sold
FROM products p
JOIN categories c ON c.category_id = p.category_id
LEFT JOIN order_items oi ON oi.product_id = p.product_id
LEFT JOIN orders o ON o.order_id = oi.order_id AND o.status = 'Delivered'
GROUP BY p.product_id
HAVING units_sold = 0 OR p.stock_qty < 10
ORDER BY units_sold ASC, p.stock_qty ASC
LIMIT 15;

-- Q19. Average rating by category, with review counts.
SELECT
    c.category_name,
    COUNT(r.review_id) AS reviews,
    ROUND(AVG(r.rating), 2) AS avg_rating
FROM product_reviews r
JOIN products p ON p.product_id = r.product_id
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.category_name
ORDER BY avg_rating DESC;

-- Q20. Churn proxy: delivered customers with no order in the last 90 days
-- (before the end of the data, 2025-12-31).
SELECT
    COUNT(*) AS churned_customers,
    printf('PKR %s', printf('%.0f', COALESCE(SUM(prev_revenue), 0))) AS their_prior_revenue
FROM (
    SELECT
        o.customer_id,
        SUM(oi.quantity * oi.unit_price) AS prev_revenue,
        MAX(o.order_date) AS last_order
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY o.customer_id
    HAVING last_order < date('2025-12-31', '-90 days')
);

-- Q21. First orders vs repeat orders: how much revenue comes from new buyers?
WITH first_order AS (
    SELECT customer_id, MIN(order_id) AS first_order_id
    FROM orders
    WHERE status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    CASE WHEN o.order_id = f.first_order_id THEN 'First order'
         ELSE 'Repeat order' END AS order_type,
    COUNT(DISTINCT o.order_id) AS orders,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS revenue
FROM orders o
JOIN first_order f ON f.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY order_type;

-- Q22. Gross profit by category (revenue minus cost of goods sold).
SELECT
    c.category_name,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * oi.unit_price))) AS revenue,
    printf('PKR %s', printf('%.0f', SUM(oi.quantity * p.cost_price))) AS cost,
    printf('PKR %s', printf('%.0f',
        SUM(oi.quantity * oi.unit_price) - SUM(oi.quantity * p.cost_price))) AS gross_profit,
    ROUND(100.0 * (SUM(oi.quantity * oi.unit_price) -
        SUM(oi.quantity * p.cost_price)) /
        SUM(oi.quantity * oi.unit_price), 1) AS margin_pct
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY c.category_name
ORDER BY gross_profit DESC;
