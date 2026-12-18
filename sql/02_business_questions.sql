-- ============================================================
-- 02 - Business questions (MySQL 8)
-- Run 01_create_table.sql first.
-- Most questions use only real orders (is_valid_order = 1).
-- Cancelled and suspected-fraud orders were never shipped or paid.
-- ============================================================

USE dataco;


-- ------------------------------------------------------------
-- PART 1: DELIVERIES
-- ------------------------------------------------------------

-- Q1. What share of deliveries are late?
SELECT
    ROUND(AVG(is_late) * 100, 1) AS late_percent
FROM supply_chain
WHERE is_valid_order = 1;


-- Q2. Late deliveries by shipping mode, with promised vs actual days
SELECT
    shipping_mode,
    COUNT(*)                        AS items,
    ROUND(AVG(is_late) * 100, 1)    AS late_percent,
    ROUND(AVG(days_scheduled), 1)   AS promised_days,
    ROUND(AVG(days_real), 1)        AS actual_days
FROM supply_chain
WHERE is_valid_order = 1
GROUP BY shipping_mode
ORDER BY late_percent DESC;


-- Q3. Late deliveries by market
SELECT
    market,
    ROUND(AVG(is_late) * 100, 1) AS late_percent
FROM supply_chain
WHERE is_valid_order = 1
GROUP BY market
ORDER BY late_percent DESC;


-- Q4. The 5 regions with the most late deliveries
SELECT
    order_region,
    ROUND(AVG(is_late) * 100, 1) AS late_percent
FROM supply_chain
WHERE is_valid_order = 1
GROUP BY order_region
ORDER BY late_percent DESC
LIMIT 5;


-- Q5. What if First Class promised 2 days and Second Class 4 days?
-- Both numbers use the same rule: late = took more days than promised.
SELECT
    ROUND(AVG(CASE WHEN days_real > days_scheduled THEN 1 ELSE 0 END) * 100, 1) AS late_percent_today,
    ROUND(AVG(
        CASE
            WHEN shipping_mode = 'First Class'  AND days_real > 2 THEN 1
            WHEN shipping_mode = 'Second Class' AND days_real > 4 THEN 1
            WHEN shipping_mode NOT IN ('First Class', 'Second Class')
                 AND days_real > days_scheduled THEN 1
            ELSE 0
        END
    ) * 100, 1) AS late_percent_with_new_promise
FROM supply_chain
WHERE is_valid_order = 1;


-- Q6. Late deliveries per month (months with complete data only)
SELECT
    order_year_month,
    ROUND(AVG(is_late) * 100, 1) AS late_percent
FROM supply_chain
WHERE is_valid_order = 1
  AND is_complete_period = 1
GROUP BY order_year_month
ORDER BY order_year_month;


-- ------------------------------------------------------------
-- PART 2: PROFIT
-- ------------------------------------------------------------

-- Q7. Total sales, profit, margin and losses
SELECT
    ROUND(SUM(net_sales), 0)                                   AS total_sales,
    ROUND(SUM(profit), 0)                                      AS total_profit,
    ROUND(SUM(profit) / SUM(net_sales) * 100, 1)               AS margin_percent,
    ROUND(AVG(is_loss) * 100, 1)                               AS loss_items_percent,
    ROUND(SUM(CASE WHEN profit < 0 THEN profit ELSE 0 END), 0) AS money_lost_on_loss_items
FROM supply_chain
WHERE is_valid_order = 1;


-- Q8. Which products lose money overall?
-- Add up ALL the profit of each product, not only the loss-making items.
-- Product names live in the products table, so join it on product_id.
SELECT
    p.product_name,
    ROUND(SUM(s.net_sales), 0) AS sales,
    ROUND(SUM(s.profit), 0)    AS profit
FROM supply_chain AS s
JOIN products     AS p ON p.product_id = s.product_id
WHERE s.is_valid_order = 1
GROUP BY p.product_name
HAVING SUM(s.profit) < 0
ORDER BY profit;


-- Q9. Profit and margin by category (lowest margin first)
SELECT
    p.category_name,
    ROUND(SUM(s.net_sales), 0)                          AS sales,
    ROUND(SUM(s.profit), 0)                             AS profit,
    ROUND(SUM(s.profit) / SUM(s.net_sales) * 100, 1)    AS margin_percent
FROM supply_chain AS s
JOIN products     AS p ON p.product_id = s.product_id
WHERE s.is_valid_order = 1
GROUP BY p.category_name
ORDER BY margin_percent;


-- Q10. Profit and margin by market
SELECT
    market,
    ROUND(SUM(net_sales), 0)                        AS sales,
    ROUND(SUM(profit), 0)                           AS profit,
    ROUND(SUM(profit) / SUM(net_sales) * 100, 1)    AS margin_percent
FROM supply_chain
WHERE is_valid_order = 1
GROUP BY market
ORDER BY profit DESC;


-- Q11. Do bigger discounts lower the margin?
SELECT
    discount_band,
    COUNT(*)                                        AS items,
    ROUND(AVG(profit), 2)                           AS avg_profit,
    ROUND(SUM(profit) / SUM(net_sales) * 100, 1)    AS margin_percent,
    ROUND(AVG(is_loss) * 100, 1)                    AS loss_items_percent
FROM supply_chain
WHERE is_valid_order = 1
GROUP BY discount_band
ORDER BY MIN(discount_rate);


-- Q12. Do late deliveries make less profit?
SELECT
    CASE WHEN is_late = 1 THEN 'Late' ELSE 'Not late' END AS delivery,
    ROUND(AVG(profit), 2)           AS avg_profit,
    ROUND(AVG(is_loss) * 100, 1)    AS loss_items_percent
FROM supply_chain
WHERE is_valid_order = 1
GROUP BY is_late;


-- Q13. Sales per month (months with complete data only)
SELECT
    order_year_month,
    ROUND(SUM(net_sales), 0) AS sales
FROM supply_chain
WHERE is_valid_order = 1
  AND is_complete_period = 1
GROUP BY order_year_month
ORDER BY order_year_month;


-- ------------------------------------------------------------
-- PART 3: CTEs AND WINDOW FUNCTIONS
-- A CTE (WITH ... AS) is a small named table we make first and use below.
-- A window function (... OVER (...)) looks at other rows without grouping them away.
-- ------------------------------------------------------------

-- Q14. Top 10 products by profit, with their share of all profit
-- SUM(profit) OVER () = the total of the whole column, written next to every row.
WITH product_profit AS (
    SELECT
        p.product_name,
        SUM(s.net_sales) AS sales,
        SUM(s.profit)    AS profit
    FROM supply_chain AS s
    JOIN products     AS p ON p.product_id = s.product_id
    WHERE s.is_valid_order = 1
    GROUP BY p.product_name
)
SELECT
    product_name,
    ROUND(sales, 0)                                   AS sales,
    ROUND(profit, 0)                                  AS profit,
    ROUND(profit / SUM(profit) OVER () * 100, 1)      AS share_of_all_profit
FROM product_profit
ORDER BY profit DESC
LIMIT 10;


-- Q15. Running total of sales, month by month
-- ORDER BY inside OVER makes the sum grow one month at a time.
WITH monthly_sales AS (
    SELECT
        order_year_month,
        SUM(net_sales) AS sales
    FROM supply_chain
    WHERE is_valid_order = 1
      AND is_complete_period = 1
    GROUP BY order_year_month
)
SELECT
    order_year_month,
    ROUND(sales, 0)                                         AS sales,
    ROUND(SUM(sales) OVER (ORDER BY order_year_month), 0)   AS running_total
FROM monthly_sales
ORDER BY order_year_month;


-- Q16. The best-selling product in each category
-- RANK() numbers the products 1, 2, 3 ... inside each category (PARTITION BY).
WITH product_sales AS (
    SELECT
        p.category_name,
        p.product_name,
        SUM(s.net_sales) AS sales
    FROM supply_chain AS s
    JOIN products     AS p ON p.product_id = s.product_id
    WHERE s.is_valid_order = 1
    GROUP BY p.category_name, p.product_name
),
ranked AS (
    SELECT
        category_name,
        product_name,
        sales,
        RANK() OVER (PARTITION BY category_name ORDER BY sales DESC) AS sales_rank
    FROM product_sales
)
SELECT
    category_name,
    product_name,
    ROUND(sales, 0) AS sales
FROM ranked
WHERE sales_rank = 1
ORDER BY sales DESC;


-- ------------------------------------------------------------
-- PART 4: SUSPECTED FRAUD (uses all orders)
-- ------------------------------------------------------------

-- Q17. Share of items flagged as suspected fraud, by payment type
SELECT
    payment_type,
    COUNT(*)                                                                    AS items,
    SUM(CASE WHEN order_status = 'SUSPECTED_FRAUD' THEN 1 ELSE 0 END)           AS fraud_items,
    ROUND(AVG(CASE WHEN order_status = 'SUSPECTED_FRAUD' THEN 1 ELSE 0 END) * 100, 1) AS fraud_percent
FROM supply_chain
GROUP BY payment_type
ORDER BY fraud_percent DESC;


-- ------------------------------------------------------------
-- PART 5: CUSTOMERS (months with complete data only)
-- ------------------------------------------------------------

-- Q18. Customers grouped by how many orders they placed, and their share of sales
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS orders,
        SUM(net_sales)           AS sales
    FROM supply_chain
    WHERE is_valid_order = 1
      AND is_complete_period = 1
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN orders = 1 THEN '1 order'
        WHEN orders <= 3 THEN '2-3 orders'
        WHEN orders <= 6 THEN '4-6 orders'
        ELSE '7+ orders'
    END                                             AS order_band,
    COUNT(*)                                        AS customers,
    ROUND(SUM(sales), 0)                            AS sales,
    ROUND(SUM(sales) / SUM(SUM(sales)) OVER () * 100, 1) AS share_of_sales
FROM customer_orders
GROUP BY order_band
ORDER BY MIN(orders);


-- Q19. Do late deliveries make customers buy less again?
-- LEAD() looks at the next row in the window: here, the same customer's next order.
-- Orders from the last 90 days are left out, because we cannot see yet whether those customers came back.
WITH orders AS (
    SELECT
        order_id,
        MIN(customer_id) AS customer_id,
        MIN(order_date)  AS order_date,
        MAX(is_late)     AS is_late
    FROM supply_chain
    WHERE is_valid_order = 1
      AND is_complete_period = 1
    GROUP BY order_id
),
with_next_order AS (
    SELECT
        *,
        LEAD(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS next_order_date
    FROM orders
)
SELECT
    CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END                    AS delivery,
    COUNT(*)                                                                AS orders,
    ROUND(AVG(CASE WHEN TIMESTAMPDIFF(DAY, order_date, next_order_date) <= 90
                   THEN 1 ELSE 0 END) * 100, 1)                             AS ordered_again_within_90_days_percent
FROM with_next_order
WHERE order_date <= (SELECT MAX(order_date) FROM orders) - INTERVAL 90 DAY
GROUP BY is_late;
