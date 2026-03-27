-- Problem Statement:
-- This query identifies employees who have logged in for at least 3 consecutive days.
-- It uses the "Gaps and Islands" pattern to group consecutive login dates for each employee.
-- The query is written in Spark SQL for Databricks.

CREATE OR REPLACE TEMP VIEW emp_logins AS
SELECT * FROM VALUES
    (101, DATE('2024-01-01')),
    (101, DATE('2024-01-02')),
    (101, DATE('2024-01-03')),

    (102, DATE('2024-01-01')),
    (102, DATE('2024-01-03')),
    (102, DATE('2024-01-04')),

    (103, DATE('2024-01-10')),
    (103, DATE('2024-01-11')),
    (103, DATE('2024-01-12')),
    (103, DATE('2024-01-13')),
    (103, DATE('2024-01-13'))  -- duplicate as shown
AS emp_logins(emp_id, login_date);


--APPROACH 1: Using row_number() and date arithmetic to identify consecutive login dates

WITH distinct_logins AS (
    SELECT DISTINCT emp_id, login_date
    FROM emp_logins
),
login_with_row_number AS (
    SELECT
        emp_id,
        login_date,
        ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY login_date) AS rn
    FROM distinct_logins
),
login_with_group_key AS (
    SELECT
        emp_id,
        login_date,
        DATE_SUB(login_date, rn) AS group_key  -- Subtracting row number from date creates a constant value for consecutive dates
    FROM login_with_row_number
)
SELECT emp_id
FROM login_with_group_key
GROUP BY emp_id, group_key
HAVING COUNT(*) >= 3;


--APPROACH 2: Using LAG() to compare current login date with previous login date

WITH dedup AS (
    SELECT DISTINCT emp_id, login_date
    FROM emp_logins
),
base AS (
    SELECT 
        emp_id,
        login_date,
        LAG(login_date) OVER (PARTITION BY emp_id ORDER BY login_date) AS prev_date
    FROM dedup
),
flagged AS (
    SELECT 
        emp_id,
        login_date,
        CASE 
            WHEN DATEDIFF(login_date, prev_date) = 1 THEN 0
            ELSE 1
        END AS is_new_group
    FROM base
),
grouped AS (
    SELECT 
        emp_id,
        login_date,
        SUM(is_new_group) OVER (
            PARTITION BY emp_id 
            ORDER BY login_date
        ) AS grp
    FROM flagged
)
SELECT emp_id
FROM grouped
GROUP BY emp_id, grp
HAVING COUNT(*) >= 3;