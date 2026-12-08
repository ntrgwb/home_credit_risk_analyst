DROP TABLE IF EXISTS mart.vintage_curve;
GO

WITH s AS (
    SELECT SK_ID_PREV,
           MIN(MONTHS_BALANCE) AS start_mb,
           MIN(CASE WHEN SK_DPD_DEF > 0 THEN MONTHS_BALANCE END) AS first_bad_mb
    FROM clean.pos_cash_balance
    GROUP BY SK_ID_PREV
),
v AS (
    SELECT SK_ID_PREV, start_mb,
           CONCAT('V', (-start_mb - 1) / 12 + 1) AS vintage,
           first_bad_mb - start_mb + 1 AS bad_mob
    FROM s
    WHERE -start_mb >= 12
),
m AS (
    SELECT TOP 12 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS mob
    FROM sys.all_objects
)
SELECT v.vintage, m.mob,
       COUNT(*) AS n_loans,
       SUM(CASE WHEN v.bad_mob <= m.mob THEN 1 ELSE 0 END) AS n_bad,
       CAST(100.0 * SUM(CASE WHEN v.bad_mob <= m.mob THEN 1 ELSE 0 END) / COUNT(*)
            AS DECIMAL(6,2)) AS bad_rate_pct
INTO mart.vintage_curve
FROM v CROSS JOIN m
GROUP BY v.vintage, m.mob;
GO
