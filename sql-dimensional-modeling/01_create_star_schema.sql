-- ============================================================================
-- 01_create_star_schema.sql
-- Cria o banco e as tabelas do Star Schema de E-commerce (MariaDB / MySQL)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS ecommerce_dw
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ecommerce_dw;

-- Dimensão de datas (granularidade diária: 1 linha por dia)
CREATE TABLE IF NOT EXISTS dim_date (
  date_key      INT NOT NULL PRIMARY KEY,         -- Ex.: 20261206 (YYYYMMDD)
  full_date     DATE NOT NULL UNIQUE,
  day_of_month  TINYINT NOT NULL,
  day_name      VARCHAR(15) NOT NULL,
  day_of_week   TINYINT NOT NULL,
  week_of_year  TINYINT NOT NULL,
  month_number  TINYINT NOT NULL,
  month_name    VARCHAR(15) NOT NULL,
  quarter_num   TINYINT NOT NULL,
  year_num      SMALLINT NOT NULL,
  is_weekend    BOOLEAN NOT NULL
) ENGINE=InnoDB;

-- Dimensão de clientes com histórico SCD Type 2
CREATE TABLE IF NOT EXISTS dim_customer (
  customer_key   INT AUTO_INCREMENT PRIMARY KEY, -- Surrogate Key (chave do DW)
  customer_id    INT NOT NULL,                   -- Natural / Business Key (chave de origem)
  full_name      VARCHAR(120) NOT NULL,
  email          VARCHAR(150) NOT NULL,
  city           VARCHAR(80) NOT NULL,
  state_code     CHAR(2) NOT NULL,
  segment        VARCHAR(30) NOT NULL,
  effective_from DATE NOT NULL,
  effective_to   DATE NULL,
  is_current     BOOLEAN NOT NULL DEFAULT TRUE,
  INDEX idx_customer_nk_current (customer_id, is_current),
  INDEX idx_customer_dates (effective_from, effective_to)
) ENGINE=InnoDB;

-- Dimensão de produtos
CREATE TABLE IF NOT EXISTS dim_product (
  product_key   INT AUTO_INCREMENT PRIMARY KEY,
  sku           VARCHAR(30) NOT NULL UNIQUE,
  product_name  VARCHAR(150) NOT NULL,
  category      VARCHAR(60) NOT NULL,
  brand         VARCHAR(60) NOT NULL,
  unit_cost     DECIMAL(10, 2) NOT NULL,
  list_price    DECIMAL(10, 2) NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB;

-- Tabela fato de vendas (granularidade: 1 linha por item de pedido)
CREATE TABLE IF NOT EXISTS fact_sales (
  sale_id        BIGINT AUTO_INCREMENT PRIMARY KEY,
  order_number   VARCHAR(25) NOT NULL,
  order_line     SMALLINT NOT NULL,
  date_key       INT NOT NULL,
  customer_key   INT NOT NULL,
  product_key    INT NOT NULL,
  quantity       INT NOT NULL,
  unit_price     DECIMAL(10, 2) NOT NULL,
  discount_amt   DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
  net_revenue    DECIMAL(12, 2) NOT NULL,
  gross_margin   DECIMAL(12, 2) NOT NULL,
  order_status   VARCHAR(20) NOT NULL,
  CONSTRAINT fk_fact_date     FOREIGN KEY (date_key)     REFERENCES dim_date(date_key),
  CONSTRAINT fk_fact_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
  CONSTRAINT fk_fact_product  FOREIGN KEY (product_key)  REFERENCES dim_product(product_key),
  INDEX idx_fact_date (date_key),
  INDEX idx_fact_customer (customer_key),
  INDEX idx_fact_product (product_key)
) ENGINE=InnoDB;