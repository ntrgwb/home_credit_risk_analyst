-- Làm sạch POS_CASH_balance
-- Grain: 1 dòng = 1 khoản vay cũ x 1 tháng (MONTHS_BALANCE: -1 = tháng gần nhất)
-- Dùng SK_DPD_DEF (có dung sai) cho phân tích rủi ro; vẫn giữ SK_DPD để đối chiếu

DROP TABLE IF EXISTS clean.pos_cash_balance;
GO

SELECT
    CAST(TRY_CAST(SK_ID_PREV            AS FLOAT) AS INT) AS SK_ID_PREV,
    CAST(TRY_CAST(SK_ID_CURR            AS FLOAT) AS INT) AS SK_ID_CURR,
    CAST(TRY_CAST(MONTHS_BALANCE        AS FLOAT) AS INT) AS MONTHS_BALANCE,
    CAST(TRY_CAST(CNT_INSTALMENT        AS FLOAT) AS INT) AS CNT_INSTALMENT,
    CAST(TRY_CAST(CNT_INSTALMENT_FUTURE AS FLOAT) AS INT) AS CNT_INSTALMENT_FUTURE,
    CASE WHEN NAME_CONTRACT_STATUS = 'XNA' THEN 'Unknown'
         ELSE NAME_CONTRACT_STATUS END                    AS NAME_CONTRACT_STATUS,
    CAST(TRY_CAST(SK_DPD                AS FLOAT) AS INT) AS SK_DPD,
    CAST(TRY_CAST(SK_DPD_DEF            AS FLOAT) AS INT) AS SK_DPD_DEF
INTO clean.pos_cash_balance
FROM raw.POS_CASH_balance;
GO

ALTER TABLE clean.pos_cash_balance ALTER COLUMN SK_ID_PREV     INT NOT NULL;
ALTER TABLE clean.pos_cash_balance ALTER COLUMN MONTHS_BALANCE INT NOT NULL;
GO

ALTER TABLE clean.pos_cash_balance
ADD CONSTRAINT PK_clean_pos_cash_balance PRIMARY KEY (SK_ID_PREV, MONTHS_BALANCE);
GO
