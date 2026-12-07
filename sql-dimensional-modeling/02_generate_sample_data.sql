-- ============================================================================
-- 02_generate_sample_data.sql
-- Popula o Star Schema ecommerce_dw (dim_date, dim_customer SCD2, dim_product, fact_sales)
-- ============================================================================

USE ecommerce_dw;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE fact_sales;
TRUNCATE TABLE dim_customer;
TRUNCATE TABLE dim_product;
TRUNCATE TABLE dim_date;
SET FOREIGN_KEY_CHECKS = 1;

SET SESSION max_recursive_iterations = 7000;

-- ============================================================================
-- 1. POPULAÇÃO DE dim_date (2024-01-01 até 2026-12-31 = 1.096 dias)
-- ============================================================================
INSERT INTO dim_date (
  date_key, full_date, day_of_month, day_name, day_of_week,
  week_of_year, month_number, month_name, quarter_num, year_num, is_weekend
)
WITH RECURSIVE dates AS (
  SELECT CAST('2024-01-01' AS DATE) AS dt
  UNION ALL
  SELECT DATE_ADD(dt, INTERVAL 1 DAY)
  FROM dates
  WHERE dt < '2026-12-31'
)
SELECT
  CAST(DATE_FORMAT(dt, '%Y%m%d') AS UNSIGNED) AS date_key,
  dt AS full_date,
  DAY(dt) AS day_of_month,
  DAYNAME(dt) AS day_name,
  DAYOFWEEK(dt) AS day_of_week,
  WEEK(dt, 3) AS week_of_year,
  MONTH(dt) AS month_number,
  MONTHNAME(dt) AS month_name,
  QUARTER(dt) AS quarter_num,
  YEAR(dt) AS year_num,
  CASE WHEN DAYOFWEEK(dt) IN (1, 7) THEN TRUE ELSE FALSE END AS is_weekend
FROM dates;

-- ============================================================================
-- 2. POPULAÇÃO DE dim_customer COM SCD TYPE 2 (120 clientes + versões históricas)
-- ============================================================================
INSERT INTO dim_customer (
  customer_id, full_name, email, city, state_code, segment,
  effective_from, effective_to, is_current
)
WITH RECURSIVE seq AS (
  SELECT 1 AS n
  UNION ALL
  SELECT n + 1 FROM seq WHERE n < 120
)
SELECT
  n,
  CONCAT('Cliente ', LPAD(n, 3, '0')),
  CONCAT('cliente', n, '@exemplo.com.br'),
  ELT(((n - 1) % 8) + 1,
      'Belo Horizonte', 'Sao Paulo', 'Rio de Janeiro', 'Curitiba',
      'Porto Alegre', 'Florianopolis', 'Campinas', 'Juiz de Fora'),
  ELT(((n - 1) % 8) + 1,
      'MG', 'SP', 'RJ', 'PR',
      'RS', 'SC', 'SP', 'MG'),
  ELT(((n - 1) % 4) + 1, 'Standard', 'Silver', 'Gold', 'VIP'),
  '2024-01-01',
  NULL,
  TRUE
FROM seq;

-- Primeira mudança SCD Type 2 em 30 clientes (01/03/2025)
UPDATE dim_customer
SET effective_to = '2025-02-28', is_current = FALSE
WHERE customer_id BETWEEN 1 AND 30
  AND is_current = TRUE;

INSERT INTO dim_customer (
  customer_id, full_name, email, city, state_code, segment,
  effective_from, effective_to, is_current
)
SELECT
  customer_id,
  full_name,
  email,
  CASE WHEN customer_id % 3 = 0 THEN 'Belo Horizonte' ELSE city END,
  CASE WHEN customer_id % 3 = 0 THEN 'MG' ELSE state_code END,
  CASE
    WHEN segment = 'Standard' THEN 'Silver'
    WHEN segment = 'Silver'   THEN 'Gold'
    WHEN segment = 'Gold'     THEN 'VIP'
    ELSE 'VIP'
  END,
  '2025-03-01',
  NULL,
  TRUE
FROM dim_customer
WHERE customer_id BETWEEN 1 AND 30
  AND effective_to = '2025-02-28';

-- Segunda mudança SCD Type 2 em 10 clientes (15/01/2026)
UPDATE dim_customer
SET effective_to = '2026-01-14', is_current = FALSE
WHERE customer_id BETWEEN 1 AND 10
  AND is_current = TRUE;

INSERT INTO dim_customer (
  customer_id, full_name, email, city, state_code, segment,
  effective_from, effective_to, is_current
)
SELECT
  customer_id,
  full_name,
  email,
  city,
  state_code,
  'VIP',
  '2026-01-15',
  NULL,
  TRUE
FROM dim_customer
WHERE customer_id BETWEEN 1 AND 10
  AND effective_to = '2026-01-14';

-- ============================================================================
-- 3. POPULAÇÃO DE dim_product (40 produtos)
-- ============================================================================
INSERT INTO dim_product (
  sku, product_name, category, brand, unit_cost, list_price, is_active
)
WITH RECURSIVE prod_seq AS (
  SELECT 1 AS n
  UNION ALL
  SELECT n + 1 FROM prod_seq WHERE n < 40
)
SELECT
  CONCAT('SKU-', LPAD(n, 4, '0')),
  CONCAT(
    ELT(((n - 1) % 5) + 1, 'Fone Bluetooth', 'Teclado Mecanico', 'Cadeira Ergonomica', 'Monitor LED', 'Mochila Tech'),
    ' Modelo ', n
  ),
  ELT(((n - 1) % 5) + 1, 'Audio', 'Perifericos', 'Escritorio', 'Monitores', 'Acessorios'),
  ELT(((n - 1) % 4) + 1, 'ApexTech', 'NordicGear', 'UrbanLine', 'PrimeCore'),
  ROUND(45.00 + (n * 18.50), 2),
  ROUND((45.00 + (n * 18.50)) * 1.45, 2),
  CASE WHEN n <= 36 THEN TRUE ELSE FALSE END
FROM prod_seq;

-- ============================================================================
-- 4. POPULAÇÃO DE fact_sales (6.000 vendas ligadas à versão SCD2 vigente)
-- ============================================================================
DROP TEMPORARY TABLE IF EXISTS tmp_numbers;
CREATE TEMPORARY TABLE tmp_numbers (i INT NOT NULL PRIMARY KEY);

INSERT INTO tmp_numbers (i)
WITH RECURSIVE nums AS (
  SELECT 1 AS n
  UNION ALL
  SELECT n + 1 FROM nums WHERE n < 6000
)
SELECT n FROM nums;

INSERT INTO fact_sales (
  order_number, order_line, date_key, customer_key, product_key,
  quantity, unit_price, discount_amt, net_revenue, gross_margin, order_status
)
SELECT
  CONCAT('ORD-', LPAD(100000 + ((t.i - 1) DIV 2), 6, '0')),
  CAST(((t.i - 1) % 2) + 1 AS SIGNED),
  d.date_key,
  c.customer_key,
  p.product_key,
  base.qty,
  p.list_price,
  base.disc,
  ROUND((p.list_price * base.qty) - base.disc, 2),
  ROUND(((p.list_price - p.unit_cost) * base.qty) - base.disc, 2),
  CASE
    WHEN (t.i % 20) = 0 THEN 'Cancelado'
    WHEN (t.i % 13) = 0 THEN 'Devolvido'
    ELSE 'Concluido'
  END
FROM (
  SELECT
    i,
    DATE_ADD('2024-01-01', INTERVAL FLOOR(RAND(i * 17) * 1065) DAY) AS sale_dt,
    CAST(1 + FLOOR(RAND(i * 31) * 120) AS UNSIGNED) AS nat_customer_id,
    CAST(1 + FLOOR(RAND(i * 47) * 40) AS UNSIGNED) AS prod_key,
    CAST(1 + FLOOR(RAND(i * 59) * 4) AS UNSIGNED) AS qty,
    ROUND(RAND(i * 73) * 25.00, 2) AS disc
  FROM tmp_numbers
) AS base
JOIN tmp_numbers t ON t.i = base.i
JOIN dim_date d ON d.full_date = base.sale_dt
JOIN dim_product p ON p.product_key = base.prod_key
JOIN dim_customer c
  ON c.customer_id = base.nat_customer_id
 AND base.sale_dt >= c.effective_from
 AND (c.effective_to IS NULL OR base.sale_dt <= c.effective_to);

DROP TEMPORARY TABLE IF EXISTS tmp_numbers;

-- ============================================================================
-- 5. CONFERÊNCIA DE VOLUMETRIA
-- ============================================================================
SELECT 'dim_date'     AS tabela, COUNT(*) AS linhas FROM dim_date
UNION ALL
SELECT 'dim_customer' AS tabela, COUNT(*) AS linhas FROM dim_customer
UNION ALL
SELECT 'dim_product'  AS tabela, COUNT(*) AS linhas FROM dim_product
UNION ALL
SELECT 'fact_sales'   AS tabela, COUNT(*) AS linhas FROM fact_sales;
