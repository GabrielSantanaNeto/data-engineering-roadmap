## Objective
Design a Star Schema data model in MySQL/MariaDB and write analytical SQL queries to answer key business questions using CTEs, Window Functions, and execution plan analysis (`EXPLAIN`).

## Data Model (Star Schema)
A hands-on data engineering module demonstrating dimensional modeling (**Star Schema**), historical attribute tracking (**Slowly Changing Dimension Type 2**), and analytical SQL queries on **MariaDB**, paired with visual inspection in **DBeaver**.

## Warehouse Architecture (Star Schema)

The `ecommerce_dw` database separates transactional sales line items from descriptive attributes across four core tables, enforcing `DECIMAL` types for financial precision and `utf8mb4` for character encoding:

* **`fact_sales` (Fact Table):** Stores order line metrics (`order_number`, `order_line`, `quantity`, `unit_price`, `discount_amt`, `net_revenue`, `gross_margin`, `order_status`) linked to dimension keys (`date_key`, `customer_key`, `product_key`).
* **`dim_date` (Date Dimension):** Pre-populated calendar (`2024-01-01` to `2026-12-31`) using a `YYYYMMDD` `date_key`, along with year, quarter, month, week, day of week, and weekend flags (`is_weekend`).
* **`dim_customer` (SCD Type 2 Customer Dimension):** Preserves historical changes for mutable attributes (such as `segment`, `city`, and `state_code`) using a version surrogate key (`customer_key`), natural business key (`customer_id`), `effective_from`, `effective_to`, and `is_current`.
* **`dim_product` (Product Dimension):** Holds product catalog attributes and cost/pricing fields (`sku`, `product_name`, `category`, `brand`, `unit_cost`, `list_price`, `is_active`).

## SCD Type 2 Implementation in `dim_customer`

When a customer's segment (for example, moving from `Silver` to `Gold` or `VIP`) or location changes, historical rows are never overwritten:

1. The active row is closed by setting `effective_to` and flipping `is_current` to `FALSE`.
2. A new row is inserted with the same `customer_id`, a new `customer_key`, a new `effective_from` date, `effective_to = NULL`, and `is_current = TRUE`.

This design supports two analytical views in `03_analytical_queries.sql`:
* **Point-in-time (as-of sale date):** Joins sales dates against `[effective_from, effective_to]`.
* **Current state comparison:** Joins against the `is_current = TRUE` row to compare customer segment at purchase time versus current segment.

## Scripts Overview

| File | Role | Summary |
| :--- | :--- | :--- |
| `01_create_star_schema.sql` | **DDL** | Creates/selects `ecommerce_dw` and defines `dim_date`, `dim_customer`, `dim_product`, and `fact_sales` with `DECIMAL` and `utf8mb4`. |
| `02_generate_sample_data.sql` | **DML** | Populates calendar dates, generates multi-version SCD Type 2 customer records, creates products, and loads `fact_sales` aligned with customer effective date ranges. |
| `03_analytical_queries.sql` | **DQL** | Computes monthly revenue and gross margin, ranks products per category with window functions, compares SCD Type 2 states, and runs data integrity checks. |

## Running the Scripts on MariaDB (Ubuntu)

From the repository root (`~/dev/data-engineering-roadmap`), run the scripts in sequence:

```bash
# 1. Create the database schema and tables
mariadb -u de_user -p < sql-dimensional-modeling/01_create_star_schema.sql

# 2. Populate dimensions and fact_sales
mariadb -u de_user -p < sql-dimensional-modeling/02_generate_sample_data.sql

# 3. Run analytical queries with table-formatted output
mariadb -u de_user -p --table < sql-dimensional-modeling/03_analytical_queries.sql