-- Khối ②: mart.client_installment_summary
-- Grain: 1 dòng = 1 khách (SK_ID_CURR)
-- Nguồn: mart.installment_level (bỏ các kỳ có số tiền phải trả = 0)

DROP TABLE IF EXISTS mart.client_installment_summary;
GO

SELECT
    SK_ID_CURR,
    COUNT(*)                                             AS INST_N,
    COUNT(DISTINCT SK_ID_PREV)                           AS INST_N_LOANS,
    SUM(CASE WHEN DPD > 0  THEN 1 ELSE 0 END)            AS INST_N_LATE,
    CAST(AVG(CASE WHEN DPD > 0 THEN 1.0 ELSE 0 END) AS DECIMAL(6,4)) AS INST_LATE_RATE,
    SUM(CASE WHEN DPD > 30 THEN 1 ELSE 0 END)            AS INST_N_DPD30,
    MAX(DPD)                                             AS INST_MAX_DPD,
    SUM(IS_UNPAID)                                       AS INST_N_UNPAID,
    SUM(IS_UNDERPAID)                                    AS INST_N_UNDERPAID,
    -- Hành vi 12 tháng gần nhất trước khi nộp hồ sơ hiện tại
    SUM(CASE WHEN DAYS_DUE >= -365 THEN 1 ELSE 0 END)                AS INST_N_12M,
    SUM(CASE WHEN DAYS_DUE >= -365 AND DPD > 0 THEN 1 ELSE 0 END)    AS INST_N_LATE_12M
INTO mart.client_installment_summary
FROM mart.installment_level
WHERE IS_ZERO_DUE = 0
GROUP BY SK_ID_CURR;
GO

ALTER TABLE mart.client_installment_summary ALTER COLUMN SK_ID_CURR INT NOT NULL;
GO
ALTER TABLE mart.client_installment_summary
ADD CONSTRAINT PK_mart_client_installment_summary PRIMARY KEY (SK_ID_CURR);
GO
