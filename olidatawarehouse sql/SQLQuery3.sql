USE DWH_DB;
GO
CREATE OR ALTER PROCEDURE dw.usp_Load_Dims AS
BEGIN
    SET NOCOUNT ON;

    DROP TABLE IF EXISTS dw.Dim_Date, dw.Dim_Customer, dw.Dim_Product, dw.Dim_Seller;

    WITH d AS (
        SELECT CAST(MIN(purchase_date) AS date) AS full_date,
               CAST(MAX(purchase_date) AS date) AS end_date
        FROM Staging_DB.stg.orders
        UNION ALL
        SELECT DATEADD(day, 1, full_date), end_date FROM d WHERE full_date < end_date
    )
    SELECT CONVERT(int, CONVERT(char(8), full_date, 112)) AS date_key,
           full_date, MONTH(full_date) AS [month],
           DATEPART(quarter, full_date) AS [quarter], YEAR(full_date) AS [year]
    INTO dw.Dim_Date FROM d
    OPTION (MAXRECURSION 0);

    SELECT IDENTITY(int, 1, 1) AS customer_key, customer_unique_id, city, state
    INTO dw.Dim_Customer
    FROM (SELECT c.customer_unique_id, c.city, c.state,
                 ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                     ORDER BY o.purchase_date DESC) AS rn
          FROM Staging_DB.stg.customers c
          LEFT JOIN Staging_DB.stg.orders o ON o.customer_id = c.customer_id) x
    WHERE rn = 1;

    SELECT IDENTITY(int, 1, 1) AS product_key, product_id, category_english
    INTO dw.Dim_Product FROM Staging_DB.stg.products;

    SELECT IDENTITY(int, 1, 1) AS seller_key, seller_id, city, state
    INTO dw.Dim_Seller FROM Staging_DB.stg.sellers;
END;
GO
EXEC dw.usp_Load_Dims;

SELECT (SELECT COUNT(*) FROM dw.Dim_Customer) AS customers,
       (SELECT COUNT(*) FROM dw.Dim_Product)  AS products,
       (SELECT COUNT(*) FROM dw.Dim_Seller)   AS sellers,
       (SELECT COUNT(*) FROM dw.Dim_Date)     AS dates;