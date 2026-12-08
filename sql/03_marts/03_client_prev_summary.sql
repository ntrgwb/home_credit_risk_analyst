-- Khối ③: mart.client_prev_summary
-- Grain: 1 dòng = 1 khách (SK_ID_CURR)
-- Tỷ lệ duyệt = Approved / (Approved + Refused) (bỏ Canceled, Unused offer khỏi mẫu số)

DROP TABLE IF EXISTS mart.client_prev_summary;
GO

SELECT
    SK_ID_CURR,
    COUNT(*)                                                                    AS PREV_N_APPS,
    SUM(CASE WHEN NAME_CONTRACT_STATUS = 'Approved' THEN 1 ELSE 0 END)          AS PREV_N_APPROVED,
    SUM(CASE WHEN NAME_CONTRACT_STATUS = 'Refused'  THEN 1 ELSE 0 END)          AS PREV_N_REFUSED,
    SUM(CASE WHEN NAME_CONTRACT_STATUS = 'Refused'
              AND DAYS_DECISION >= -365 THEN 1 ELSE 0 END)                      AS PREV_N_REFUSED_12M,
    CAST(
        SUM(CASE WHEN NAME_CONTRACT_STATUS = 'Approved' THEN 1.0 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN NAME_CONTRACT_STATUS IN ('Approved', 'Refused')
                          THEN 1 ELSE 0 END), 0)
    AS DECIMAL(6,4))                                                            AS PREV_APPROVAL_RATE,
    SUM(CASE WHEN NAME_CONTRACT_STATUS = 'Approved'
              AND IS_NOT_TERMINATED = 1 THEN 1 ELSE 0 END)                      AS PREV_N_ACTIVE,
    SUM(CASE WHEN NAME_CONTRACT_STATUS = 'Approved' THEN AMT_CREDIT ELSE 0 END) AS PREV_AMT_APPROVED,
    MAX(DAYS_DECISION)                                                          AS PREV_DAYS_LAST_DECISION
INTO mart.client_prev_summary
FROM clean.previous_application
GROUP BY SK_ID_CURR;
GO

ALTER TABLE mart.client_prev_summary ALTER COLUMN SK_ID_CURR INT NOT NULL;
GO
ALTER TABLE mart.client_prev_summary
ADD CONSTRAINT PK_mart_client_prev_summary PRIMARY KEY (SK_ID_CURR);
GO
