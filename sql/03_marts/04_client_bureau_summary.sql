-- Khối ④: mart.client_bureau_summary
-- Grain: 1 dòng = 1 khách (SK_ID_CURR)
-- Dư nợ: chỉ cộng khoản Active, currency 1; chặn trên (winsorize) ở phân vị 99,9%

DROP TABLE IF EXISTS mart.client_bureau_summary;
GO

WITH cap AS (
    -- Ngưỡng phân vị 99,9% của dư nợ các khoản đang hoạt động (currency 1)
    SELECT DISTINCT
        PERCENTILE_CONT(0.999) WITHIN GROUP (ORDER BY AMT_CREDIT_SUM_DEBT) OVER () AS DEBT_CAP
    FROM clean.bureau
    WHERE IS_MAIN_CURRENCY = 1
      AND CREDIT_ACTIVE = 'Active'
      AND AMT_CREDIT_SUM_DEBT IS NOT NULL
),
b AS (
    SELECT
        bu.*,
        CASE
            WHEN bu.IS_MAIN_CURRENCY = 1 AND bu.CREDIT_ACTIVE = 'Active' THEN
                CASE WHEN bu.AMT_CREDIT_SUM_DEBT > c.DEBT_CAP THEN c.DEBT_CAP
                     ELSE bu.AMT_CREDIT_SUM_DEBT END
        END AS DEBT_ACTIVE_CAPPED
    FROM clean.bureau bu
    CROSS JOIN cap c
)
SELECT
    SK_ID_CURR,
    COUNT(*)                                                                    AS BUR_N_LOANS,
    SUM(CASE WHEN CREDIT_ACTIVE = 'Active' THEN 1 ELSE 0 END)                   AS BUR_N_ACTIVE,
    SUM(CASE WHEN DAYS_CREDIT >= -365 THEN 1 ELSE 0 END)                        AS BUR_N_NEW_12M,
    SUM(CASE WHEN CREDIT_ACTIVE IN ('Sold', 'Bad debt') THEN 1 ELSE 0 END)      AS BUR_N_SOLD_BAD,
    SUM(CASE WHEN CREDIT_DAY_OVERDUE > 0 THEN 1 ELSE 0 END)                     AS BUR_N_OVERDUE_NOW,
    SUM(CASE WHEN CREDIT_TYPE = 'Microloan' THEN 1 ELSE 0 END)                  AS BUR_N_MICROLOAN,
    SUM(ISNULL(DEBT_ACTIVE_CAPPED, 0))                                          AS BUR_ACTIVE_DEBT
INTO mart.client_bureau_summary
FROM b
GROUP BY SK_ID_CURR;
GO

ALTER TABLE mart.client_bureau_summary ALTER COLUMN SK_ID_CURR INT NOT NULL;
GO
ALTER TABLE mart.client_bureau_summary
ADD CONSTRAINT PK_mart_client_bureau_summary PRIMARY KEY (SK_ID_CURR);
GO
