-- ============================================================
--  Litabase ClickHouse Example Queries
--  Start with: ./dev.sh --clickhouse
--  Connection: type=clickhouse  host=localhost  port=8123
--              db=analytics  user=demo_reader  pass=demo
-- ============================================================

-- Monthly completed sales revenue
SELECT
  toStartOfMonth(sold_at) AS month,
  sumIf(total_amount, status = 'completed') AS revenue
FROM analytics.sales
GROUP BY month
ORDER BY month
LIMIT 1000;

-- Revenue by product category
SELECT
  p.category,
  sumIf(s.total_amount, s.status = 'completed') AS revenue,
  countIf(s.status = 'completed') AS sales
FROM analytics.sales AS s
JOIN analytics.products AS p USING (product_id)
GROUP BY p.category
ORDER BY revenue DESC
LIMIT 1000;

-- Customer segments by sales region
SELECT
  c.segment,
  s.region,
  countIf(s.status = 'completed') AS completed_sales,
  sumIf(s.total_amount, s.status = 'completed') AS revenue
FROM analytics.sales AS s
JOIN analytics.customers AS c USING (customer_id)
GROUP BY c.segment, s.region
ORDER BY revenue DESC
LIMIT 1000;
