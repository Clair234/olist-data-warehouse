USE Staging_DB;
GO
CREATE OR ALTER PROCEDURE stg.usp_Load_Staging AS
BEGIN
    SET NOCOUNT ON;

    DROP TABLE IF EXISTS stg.customers, stg.orders, stg.order_items,
        stg.order_payments, stg.order_reviews, stg.products, stg.sellers;

    SELECT customer_id, customer_unique_id,
           TRIM(customer_city) AS city,
           REPLACE(customer_state, CHAR(13), '') AS state
    INTO stg.customers FROM raw.customers;

    SELECT order_id, customer_id, order_status,
           TRY_CONVERT(datetime2(0), NULLIF(order_purchase_timestamp, ''), 120) AS purchase_date,
           TRY_CONVERT(datetime2(0), NULLIF(order_delivered_customer_date, ''), 120) AS delivered_date,
           TRY_CONVERT(datetime2(0), NULLIF(REPLACE(order_estimated_delivery_date, CHAR(13), ''), ''), 120) AS estimated_date
    INTO stg.orders FROM raw.orders;

    SELECT order_id, TRY_CONVERT(int, order_item_id) AS order_item_id,
           product_id, seller_id,
           TRY_CONVERT(decimal(10,2), price) AS price,
           TRY_CONVERT(decimal(10,2), REPLACE(freight_value, CHAR(13), '')) AS freight_value
    INTO stg.order_items FROM raw.order_items;

    SELECT order_id, TRY_CONVERT(int, payment_sequential) AS payment_sequential,
           payment_type, TRY_CONVERT(int, payment_installments) AS installments,
           TRY_CONVERT(decimal(10,2), REPLACE(payment_value, CHAR(13), '')) AS payment_value
    INTO stg.order_payments FROM raw.order_payments;

    SELECT order_id, TRY_CONVERT(int, review_score) AS review_score
    INTO stg.order_reviews
    FROM (SELECT order_id, review_score,
                 ROW_NUMBER() OVER (PARTITION BY order_id
                     ORDER BY review_answer_timestamp DESC) AS rn
          FROM raw.order_reviews) r
    WHERE rn = 1;

    SELECT p.product_id,
           COALESCE(REPLACE(t.product_category_name_english, CHAR(13), ''),
                    NULLIF(p.product_category_name, ''), 'unknown') AS category_english
    INTO stg.products
    FROM raw.products p
    LEFT JOIN raw.category_translation t
           ON p.product_category_name = t.product_category_name;

    SELECT seller_id, TRIM(seller_city) AS city,
           REPLACE(seller_state, CHAR(13), '') AS state
    INTO stg.sellers FROM raw.sellers;
END;
GO
EXEC stg.usp_Load_Staging;

SELECT COUNT(*) AS orders, COUNT(purchase_date) AS with_date FROM stg.orders;