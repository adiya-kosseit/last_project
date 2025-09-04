CREATE DATABASE last_project;

UPDATE customers SET Gender = NULL WHERE Gender = '';

UPDATE customers SET Age = NULL WHERE Age = '';

ALTER TABLE customers MODIFY Age INT NULL;

SELECT * FROM customers;

SELECT * FROM transactions;

SELECT ID_client
FROM (
    SELECT ID_client, DATE_FORMAT(date_new, '%Y-%m') AS y_month
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY ID_client, y_month
) AS monthly_activity
GROUP BY ID_client
HAVING COUNT(DISTINCT y_month) = 12;

SELECT
    t.ID_client,
    COUNT(*) AS total_operations,
    SUM(t.Sum_payment) AS total_payment,
    ROUND(AVG(t.Sum_payment), 2) AS avg_check,
    ROUND(SUM(t.Sum_payment) / 12, 2) AS avg_monthly_payment
FROM transactions t
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
  AND t.ID_client IN (
    SELECT ID_client
    FROM (
        SELECT ID_client, DATE_FORMAT(date_new, '%Y-%m') AS y_month
        FROM transactions
        WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
        GROUP BY ID_client, y_month
    ) AS monthly_activity
    GROUP BY ID_client
    HAVING COUNT(DISTINCT y_month) = 12
)
GROUP BY t.ID_client;

SELECT
  DATE_FORMAT(date_new, '%Y-%m') AS month,
  ROUND(AVG(Sum_payment), 2) AS avg_check
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY month
ORDER BY month;

SELECT
  ROUND(AVG(client_count), 2) AS avg_clients_per_month
FROM (
  SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(DISTINCT ID_client) AS client_count
  FROM transactions
  WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
  GROUP BY month
) AS monthly_clients;

SELECT
  DATE_FORMAT(date_new, '%Y-%m') AS month,
  COUNT(*) AS operations_in_month,
  ROUND(COUNT(*) / (SELECT COUNT(*) FROM transactions 
                    WHERE date_new BETWEEN '2015-06-01' AND '2016-05-31') * 100, 2) AS percent_of_operations,
  ROUND(SUM(Sum_payment), 2) AS sum_in_month,
  ROUND(SUM(Sum_payment) / (SELECT SUM(Sum_payment) FROM transactions 
                             WHERE date_new BETWEEN '2015-06-01' AND '2016-05-31') * 100, 2) AS percent_of_sum
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-05-31'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY month;

SELECT
  t.month,
  COALESCE(c.Gender, 'NA') AS gender,
  COUNT(DISTINCT t.ID_client) AS num_clients,
  ROUND(SUM(t.Sum_payment), 2) AS total_spent,
  ROUND(COUNT(DISTINCT t.ID_client) / month_total.total_clients * 100, 2) AS percent_clients,
  ROUND(SUM(t.Sum_payment) / month_total.total_spent * 100, 2) AS percent_spending
FROM (
  SELECT *, DATE_FORMAT(date_new, '%Y-%m') AS month
  FROM transactions
  WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
) AS t
LEFT JOIN customers c ON t.ID_client = c.Id_client
JOIN (
  SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(DISTINCT ID_client) AS total_clients,
    SUM(Sum_payment) AS total_spent
  FROM transactions
  WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
  GROUP BY month
) AS month_total ON t.month = month_total.month
GROUP BY t.month, gender
ORDER BY t.month, gender;

WITH grouped AS (
  SELECT
    CASE 
      WHEN Age IS NULL THEN 'NA'
      WHEN Age < 20 THEN '10-19'
      WHEN Age < 30 THEN '20-29'
      WHEN Age < 40 THEN '30-39'
      WHEN Age < 50 THEN '40-49'
      WHEN Age < 60 THEN '50-59'
      WHEN Age < 70 THEN '60-69'
      ELSE '70+'
    END AS age_group,
    t.ID_client,
    t.Sum_payment,
    QUARTER(t.date_new) AS qtr,
    YEAR(t.date_new) AS yr
  FROM transactions t
  LEFT JOIN customers c ON t.ID_client = c.Id_client
  WHERE t.date_new BETWEEN '2015-06-01' AND '2016-05-31'
)

-- Общая сводка + поквартальные показатели
SELECT
  age_group,
  yr,
  qtr,
  COUNT(*) AS total_operations,
  ROUND(SUM(Sum_payment), 2) AS total_sum,
  ROUND(AVG(Sum_payment), 2) AS avg_check,
  ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT ID_client), 2) AS avg_operations_per_client,
  ROUND(
    COUNT(*) / (
      SELECT COUNT(*) FROM transactions
      WHERE QUARTER(date_new) = g.qtr AND YEAR(date_new) = g.yr
    ) * 100, 2
  ) AS percent_of_quarter_operations
FROM grouped g
GROUP BY age_group, yr, qtr
ORDER BY age_group, yr, qtr;