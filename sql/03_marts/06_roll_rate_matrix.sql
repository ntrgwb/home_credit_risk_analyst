DROP TABLE IF EXISTS mart.roll_rate_matrix;
GO

WITH b AS (
    SELECT SK_ID_PREV, MONTHS_BALANCE, NAME_CONTRACT_STATUS,
        CASE
            WHEN SK_DPD_DEF = 0   THEN '0. Current'
            WHEN SK_DPD_DEF <= 30 THEN '1. DPD 1-30'
            WHEN SK_DPD_DEF <= 60 THEN '2. DPD 31-60'
            WHEN SK_DPD_DEF <= 90 THEN '3. DPD 61-90'
            ELSE '4. DPD 90+'
        END AS bucket
    FROM clean.pos_cash_balance
),
t AS (
    SELECT
        LAG(bucket) OVER (PARTITION BY SK_ID_PREV ORDER BY MONTHS_BALANCE) AS from_bucket,
        LAG(NAME_CONTRACT_STATUS) OVER (PARTITION BY SK_ID_PREV ORDER BY MONTHS_BALANCE) AS from_status,
        MONTHS_BALANCE - LAG(MONTHS_BALANCE) OVER (PARTITION BY SK_ID_PREV ORDER BY MONTHS_BALANCE) AS gap,
        CASE WHEN NAME_CONTRACT_STATUS = 'Completed' THEN '5. Closed' ELSE bucket END AS to_bucket
    FROM b
),
c AS (
    SELECT from_bucket, to_bucket, COUNT(*) AS n_transitions
    FROM t
    WHERE gap = 1 AND from_status = 'Active'
    GROUP BY from_bucket, to_bucket
)
SELECT
    from_bucket,
    to_bucket,
    n_transitions,
    CAST(100.0 * n_transitions / SUM(n_transitions) OVER (PARTITION BY from_bucket)
         AS DECIMAL(6,2)) AS roll_rate_pct
INTO mart.roll_rate_matrix
FROM c;
GO
