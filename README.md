# Data Engineering Roadmap

A modular, hands-on portfolio of production-style data engineering projects built from first principles using open-source tools on Linux.

Each directory is a self-contained module covering a core data engineering capability—from dimensional warehouse design and analytical SQL to automated API ingestion and data quality validation.

## Repository Modules

| Module | Domain | Core Focus | Status |
| :--- | :--- | :--- | :--- |
| [`sql-dimensional-modeling`](./sql-dimensional-modeling) | E-Commerce (`ecommerce_dw`) | Star Schema DDL/DML, SCD Type 2 historical tracking, CTEs, Window Functions, and `EXPLAIN` execution plan analysis in MariaDB. | Completed |
| `financial-api-ingestion` | Financial Markets | Automated Python ETL pipeline extracting market data from public REST APIs, validating schemas, and executing idempotent upserts into MariaDB. | Planned |

## Core Stack & Environment

* **Databases & Modeling:** MariaDB, MySQL, Star Schema, Slowly Changing Dimensions (SCD Type 2), DBeaver
* **Languages & Scripting:** SQL, Python, Bash
* **Environment & Version Control:** Ubuntu Linux, Git, GitHub

## How to Navigate

1. Open any completed module directory above to review its architecture notes, SQL/Python source files, and step-by-step execution commands.
2. Follow the setup instructions inside each module's `README.md` to reproduce the database schema, seed data, and analytical outputs locally.
