# Olist E-Commerce Data Warehouse

An end-to-end data warehouse built on the Brazilian E-Commerce public dataset by Olist: CSV files are loaded with SSIS, cleaned and modelled in SQL Server, and reported in Power BI.

## Source data
![Source ERD](images/Source_ERD.png)

## Architecture

```mermaid
flowchart LR
    A[9 CSV files] -->|SSIS| B[Bronze: raw]
    B -->|SQL cleaning| C[Silver: stg]
    C -->|Star schema| D[Gold: dw]
    D --> E[Power BI]
```

| Layer | Location | What happens |
|---|---|---|
| Bronze | `Staging_DB.raw` | Data loaded as text, exactly as in the files |
| Silver | `Staging_DB.stg` | Data types, trimming, empty values, latest review per order, translated categories |
| Gold | `DWH_DB.dw` | Dimensions and facts with surrogate keys |

## Data model

```mermaid
erDiagram
    DIM_DATE ||--o{ FACT_SALES : date_key
    DIM_CUSTOMER ||--o{ FACT_SALES : customer_key
    DIM_PRODUCT ||--o{ FACT_SALES : product_key
    DIM_SELLER ||--o{ FACT_SALES : seller_key
    DIM_DATE ||--o{ FACT_ORDERS : date_key
    DIM_CUSTOMER ||--o{ FACT_ORDERS : customer_key
    DIM_DATE ||--o{ FACT_PAYMENTS : date_key
    DIM_CUSTOMER ||--o{ FACT_PAYMENTS : customer_key
```

| Fact table | Grain |
|---|---|
| `Fact_Sales` | One item in an order |
| `Fact_Orders` | One order |
| `Fact_Payments` | One payment in an order |

## ETL pipeline (SSIS)

1. For each of the 9 files: truncate the `raw` table, then load it (Flat File Source to OLE DB Destination).
2. `EXEC stg.usp_Load_Staging`
3. `EXEC DWH_DB.dw.usp_Load_Dims`
4. `EXEC DWH_DB.dw.usp_Load_Facts`

The pipeline is a full reload, so it can be run again without duplicating rows.

![SSIS Control Flow](images/ssis_control_flow.png)
## Dashboard

Pages: Home, Overview, Customers, Delivery, Payments.

![Overview](images/overview.png)

| Metric | Value |
|---|---|
| Total sales (item prices, BRL) | 13.59M |
| Orders | 99,441 |
| Customers | ~96K |
| Average review score | 4.09 |
| Average delivery time | 12.5 days |
| Late orders (share of delivered) | ~7% |
| Total payments (BRL) | 16.01M |

## Tools

SQL Server 2022, SSMS, Visual Studio with SSIS Projects, Power BI Desktop (DAX).

## Project structure

```
SQL/        Database scripts and stored procedures
SSIS/       Olist_DWH_ETL solution
PowerBI/    Dashboard (.pbix and .pdf)
Diagrams/   ERD, star schema, architecture
images/     Dashboard screenshots
```

## How to run

1. Download the dataset from [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). The CSV files are not included in this repository.
2. Run the scripts in `SQL/` to create `Staging_DB`, `DWH_DB`, the schemas, tables and procedures.
3. Open the SSIS solution and point the Flat File connections to your CSV folder.
4. Run the package.
5. Open the `.pbix` file and click **Refresh**.

## Future work

- Data quality tests
- Audit and error logging
- State-to-region data source for regional analysis

## Author

Clair
