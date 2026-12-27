USE DWH_DB;
GO
CREATE OR ALTER PROCEDURE dw.usp_Load_Facts AS
BEGIN
    SET NOCOUNT ON;

    DROP TABLE IF EXISTS dw.Fact_Sales, dw.Fact_Orders, dw.Fact_Payments;

    -- order + keys
    SELECT o.order_id, o.order_status, o.purchase_date, o.delivered_date, o.estimated_date,
           CONVERT(int, CONVERT(char(8), o.purchase_date, 112)) AS date_key,
           dc.customer_key
    INTO #o
    FROM Staging_DB.stg.orders o
    JOIN Staging_DB.stg.customers c ON c.customer_id = o.customer_id
    JOIN dw.Dim_Customer dc ON dc.customer_unique_id = c.customer_unique_id;

    SELECT i.order_id, i.order_item_id, o.date_key, o.customer_key,
           p.product_key, s.seller_key, i.price, i.freight_value
    INTO dw.Fact_Sales
    FROM Staging_DB.stg.order_items i
    JOIN #o o ON o.order_id = i.order_id
    JOIN dw.Dim_Product p ON p.product_id = i.product_id
    JOIN dw.Dim_Seller s ON s.seller_id = i.seller_id;

    SELECT o.order_id, o.date_key, o.customer_key, o.order_status,
           DATEDIFF(day, o.purchase_date, o.delivered_date) AS delivery_days,
           CASE WHEN o.delivered_date IS NULL THEN NULL
                WHEN CAST(o.delivered_date AS date) > CAST(o.estimated_date AS date) THEN 1
                ELSE 0 END AS is_late,
           r.review_score
    INTO dw.Fact_Orders
    FROM #o o
    LEFT JOIN Staging_DB.stg.order_reviews r ON r.order_id = o.order_id;

    SELECT y.order_id, y.payment_sequential, o.date_key, o.customer_key,
           y.payment_type, y.installments, y.payment_value
    INTO dw.Fact_Payments
    FROM Staging_DB.stg.order_payments y
    JOIN #o o ON o.order_id = y.order_id;
END;
GO
EXEC dw.usp_Load_Facts;

SELECT (SELECT COUNT(*) FROM dw.Fact_Sales)    AS sales,
       (SELECT COUNT(*) FROM dw.Fact_Orders)   AS orders,
       (SELECT COUNT(*) FROM dw.Fact_Payments) AS payments;