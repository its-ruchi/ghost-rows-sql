-- Ghost Rows: How Core SQL Concepts Quietly Corrupt Your Results
-- Dataset: Olist Brazilian E-Commerce Public Dataset (99,441 orders, 2016-2018)
-- Every number in the blog comes from these queries.


-- ===== GHOST 1: The JOIN that counts money twice =====
-- WRONG: join orders to their items AND their payments, then add up the payments
SELECT ROUND(SUM(p.payment_value), 2) AS revenue
FROM orders o
JOIN order_items    i ON i.order_id = o.order_id
JOIN order_payments p ON p.order_id = o.order_id;

-- One order, up close (the order I checked by hand)
SELECT i.order_item_id, i.price, p.payment_type, p.payment_value
FROM order_items i
JOIN order_payments p ON p.order_id = i.order_id
WHERE i.order_id = '03ecec245220b63fd7f68c1737ba99ba';

-- FIX
-- Step 1: one row per order, with the total paid for that order
WITH payments_per_order AS (
    SELECT order_id, SUM(payment_value) AS paid
    FROM order_payments
    GROUP BY order_id
),
-- Step 2: one row per order, with the number of items
items_per_order AS (
    SELECT order_id, COUNT(*) AS items
    FROM order_items
    GROUP BY order_id
)
-- Step 3: now every table has one row per order, so nothing gets copied
SELECT ROUND(SUM(pay.paid), 2) AS revenue
FROM orders o
JOIN items_per_order    it  ON it.order_id  = o.order_id
JOIN payments_per_order pay ON pay.order_id = o.order_id;

-- ===== GHOST 2: The LEFT JOIN that forgot its job =====
-- WRONG: keep every product, count its 2018 orders, then count products with zero
SELECT COUNT(*) AS unsold_products
FROM (
    SELECT p.product_id, COUNT(o.order_id) AS orders_2018
    FROM products p
    LEFT JOIN order_items i ON i.product_id = p.product_id
    LEFT JOIN orders o      ON o.order_id   = i.order_id
    WHERE o.order_purchase_timestamp >= '2018-01-01'   -- the ghost hides here
    GROUP BY p.product_id
) t
WHERE orders_2018 = 0;

-- FIX
-- Step 1: a list of 2018 sales only
WITH sales_2018 AS (
    SELECT i.product_id, i.order_id
    FROM order_items i
    JOIN orders o ON o.order_id = i.order_id
    WHERE o.order_purchase_timestamp >= '2018-01-01'
)
-- Step 2: keep every product and count its 2018 sales (zero if none)
SELECT COUNT(*) AS unsold_products
FROM (
    SELECT p.product_id, COUNT(s.order_id) AS orders_2018
    FROM products p
    LEFT JOIN sales_2018 s ON s.product_id = p.product_id
    GROUP BY p.product_id
) t
WHERE orders_2018 = 0;

-- ===== GHOST 3: One empty value that hides the answer =====
-- WRONG: keep the categories that are NOT IN the list of categories sold in 2018
SELECT c.product_category_name_english
FROM category_translation c
WHERE c.product_category_name NOT IN (
    SELECT p.product_category_name          -- this list contains an empty value
    FROM order_items i
    JOIN orders o   ON o.order_id   = i.order_id
    JOIN products p ON p.product_id = i.product_id
    WHERE o.order_purchase_timestamp >= '2018-01-01'
);

-- Where the empty value comes from
SELECT COUNT(*) AS items_without_category
FROM order_items i
JOIN orders o   ON o.order_id   = i.order_id
JOIN products p ON p.product_id = i.product_id
WHERE o.order_purchase_timestamp >= '2018-01-01'
  AND p.product_category_name IS NULL;

-- FIX: for each category, keep it only if NO 2018 sale exists for it
SELECT c.product_category_name_english
FROM category_translation c
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items i
    JOIN orders o   ON o.order_id   = i.order_id
    JOIN products p ON p.product_id = i.product_id
    WHERE o.order_purchase_timestamp >= '2018-01-01'
      AND p.product_category_name = c.product_category_name
);

-- ===== GHOST 4: Orders that never arrived, counted as "on time" =====
-- WRONG: on-time % = 100% minus the share of late orders
SELECT ROUND(100.0 * (1 - SUM(CASE WHEN order_delivered_customer_date
                                       > order_estimated_delivery_date
                                   THEN 1 ELSE 0 END)   -- 1 if late, 0 if not
                          * 1.0 / COUNT(*)), 2)         -- divided by ALL orders
       AS on_time_pct
FROM orders;

-- COUNT(*) vs COUNT(column)
SELECT COUNT(*) AS all_orders,
       COUNT(order_delivered_customer_date) AS delivered_orders
FROM orders;

-- FIX: sort every order into one clear group, empty dates included
SELECT CASE
         WHEN order_delivered_customer_date IS NULL THEN 'never delivered'
         WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 'late'
         ELSE 'on time'
       END AS delivery_status,
       COUNT(*) AS orders
FROM orders
GROUP BY delivery_status;
