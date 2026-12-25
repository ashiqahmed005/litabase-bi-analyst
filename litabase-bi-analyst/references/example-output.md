# Example output — demo shop database

Historical example: recorded 2026-12-08 against an earlier Litabase commit
(see `TEST-RESULTS.md`). The seed data and SQL are unchanged, but the demo login
is now `demo_reader` / `demo` and current Litabase releases require a bootstrap
code for the first admin and enforce read-only source logins.

Demo DB: Postgres `shop` on localhost:5433, user `demo_reader`, tables
`categories, products, customers, orders, order_items` (4,000 orders).

## Prompt

> Show me revenue by category from the demo shop database

## SQL used

```sql
SELECT
  c.name AS category,
  ROUND(SUM(oi.quantity * oi.unit_price)::numeric, 2) AS revenue
FROM order_items oi
JOIN products p  ON p.id  = oi.product_id
JOIN categories c ON c.id = p.category_id
GROUP BY c.name
ORDER BY revenue DESC
LIMIT 1000;
```

## Result — bar chart, 8 rows, 16 ms

| category | revenue |
|---|---:|
| Electronics | 358,286.04 |
| Home & Garden | 225,536.40 |
| Clothing | 145,627.43 |
| Sports | 84,546.33 |
| Books | 71,630.55 |
| Beauty | 43,540.59 |
| Toys | 36,814.21 |
| Grocery | 14,651.60 |

Widget config: `chart_type: "bar"`, `chart_config: { "x_column": "category", "y_column": "revenue", "number_format": "currency" }`.

## Prompt

> Show monthly revenue for 2023 as a line chart

## Result — line chart, 12 rows, 11 ms

| month | revenue |
|---|---:|
| 2023-01 | 22,324.82 |
| 2023-02 | 22,402.88 |
| 2023-03 | 25,731.77 |
| 2023-04 | 21,664.23 |
| 2023-05 | 17,694.26 |
| 2023-06 | 19,378.08 |
| 2023-07 | 21,463.15 |
| 2023-08 | 21,922.86 |
| 2023-09 | 21,935.89 |
| 2023-10 | 24,458.46 |
| 2023-11 | 21,908.87 |
| 2023-12 | 23,847.52 |

Only `status = 'completed'` orders are included. Widget config:
`chart_type: "line"`, `chart_config: { "x_column": "month", "y_column": "revenue", "number_format": "currency" }`.
