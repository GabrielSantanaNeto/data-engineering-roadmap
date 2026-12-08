USE ecommerce_dw;

-- ----------------------------------------------------------------------------
-- 1. Receita líquida, margem bruta e evolução mensal (vendas concluídas)
-- ----------------------------------------------------------------------------
SELECT
  d.year_num,
  d.month_number,
  d.month_name,
  COUNT(DISTINCT f.order_number) AS total_pedidos,
  COUNT(*) AS total_itens,
  SUM(f.quantity) AS unidades_vendidas,
  ROUND(SUM(f.net_revenue), 2) AS receita_liquida,
  ROUND(SUM(f.gross_margin), 2) AS margem_bruta,
  ROUND(
    (SUM(f.gross_margin) / NULLIF(SUM(f.net_revenue), 0)) * 100,
    2
  ) AS margem_pct
FROM fact_sales f
JOIN dim_date d
  ON f.date_key = d.date_key
WHERE f.order_status = 'Concluido'
GROUP BY
  d.year_num,
  d.month_number,
  d.month_name
ORDER BY
  d.year_num,
  d.month_number;

-- ----------------------------------------------------------------------------
-- 2. Ranking de produtos por receita líquida dentro de cada categoria
-- ----------------------------------------------------------------------------
WITH receita_por_produto AS (
  SELECT
    p.category,
    p.sku,
    p.product_name,
    ROUND(SUM(f.net_revenue), 2) AS receita_liquida,
    ROUND(SUM(f.gross_margin), 2) AS margem_bruta
  FROM fact_sales f
  JOIN dim_product p
    ON f.product_key = p.product_key
  WHERE f.order_status = 'Concluido'
  GROUP BY
    p.category,
    p.sku,
    p.product_name
)
SELECT
  category,
  sku,
  product_name,
  receita_liquida,
  margem_bruta,
  DENSE_RANK() OVER (
    PARTITION BY category
    ORDER BY receita_liquida DESC
  ) AS ranking_na_categoria,
  ROUND(
    (receita_liquida / NULLIF(SUM(receita_liquida) OVER (PARTITION BY category), 0)) * 100,
    2
  ) AS share_categoria_pct
FROM receita_por_produto
ORDER BY
  category,
  ranking_na_categoria;

-- ----------------------------------------------------------------------------
-- 3. SCD Type 2: Vendas por segmento do cliente NO MOMENTO DA COMPRA
-- ----------------------------------------------------------------------------
SELECT
  c.segment AS segmento_na_epoca_da_compra,
  COUNT(DISTINCT f.order_number) AS pedidos,
  SUM(f.quantity) AS unidades,
  ROUND(SUM(f.net_revenue), 2) AS receita_liquida,
  ROUND(SUM(f.gross_margin), 2) AS margem_bruta
FROM fact_sales f
JOIN dim_date d
  ON f.date_key = d.date_key
JOIN dim_customer c
  ON f.customer_key = c.customer_key
WHERE f.order_status = 'Concluido'
  AND d.full_date >= c.effective_from
  AND (c.effective_to IS NULL OR d.full_date <= c.effective_to)
GROUP BY
  c.segment
ORDER BY
  receita_liquida DESC;

-- ----------------------------------------------------------------------------
-- 4. Comparação SCD Type 2: Segmento na época da compra vs. Segmento atual
-- ----------------------------------------------------------------------------
SELECT
  c_hist.segment AS segmento_na_compra,
  c_curr.segment AS segmento_atual,
  COUNT(*) AS linhas_venda,
  ROUND(SUM(f.net_revenue), 2) AS receita_liquida
FROM fact_sales f
JOIN dim_customer c_hist
  ON f.customer_key = c_hist.customer_key
JOIN dim_customer c_curr
  ON c_hist.customer_id = c_curr.customer_id
 AND c_curr.is_current = TRUE
WHERE f.order_status = 'Concluido'
GROUP BY
  c_hist.segment,
  c_curr.segment
ORDER BY
  receita_liquida DESC;

-- ----------------------------------------------------------------------------
-- 5. Checagem rápida de integridade (não deve retornar linhas problemáticas)
-- ----------------------------------------------------------------------------
SELECT
  SUM(CASE WHEN f.net_revenue < 0 THEN 1 ELSE 0 END) AS receita_negativa,
  SUM(CASE WHEN c.customer_key IS NULL THEN 1 ELSE 0 END) AS sem_cliente,
  SUM(CASE WHEN p.product_key IS NULL THEN 1 ELSE 0 END) AS sem_produto,
  SUM(CASE WHEN d.date_key IS NULL THEN 1 ELSE 0 END) AS sem_data
FROM fact_sales f
LEFT JOIN dim_customer c ON f.customer_key = c.customer_key
LEFT JOIN dim_product  p ON f.product_key  = p.product_key
LEFT JOIN dim_date     d ON f.date_key     = d.date_key;