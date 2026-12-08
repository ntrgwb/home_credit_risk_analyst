-- Làm sạch bureau_balance (trạng thái hằng tháng của khoản vay bên ngoài)
-- Grain: 1 dòng = 1 khoản vay bên ngoài x 1 tháng
-- Loại các dòng mồ côi (SK_ID_BUREAU không có trong clean.bureau)
-- STATUS: 0 = không trễ, 1-5 = bucket DPD, C = đã đóng, X = không rõ

DROP TABLE IF EXISTS clean.bureau_balance;
GO

SELECT
    CAST(TRY_CAST(bb.SK_ID_BUREAU   AS FLOAT) AS INT) AS SK_ID_BUREAU,
    CAST(TRY_CAST(bb.MONTHS_BALANCE AS FLOAT) AS INT) AS MONTHS_BALANCE,
    CAST(bb.STATUS AS VARCHAR(1))                      AS STATUS
INTO clean.bureau_balance
FROM raw.bureau_balance bb
WHERE EXISTS (
    SELECT 1
    FROM clean.bureau b
    WHERE b.SK_ID_BUREAU = CAST(TRY_CAST(bb.SK_ID_BUREAU AS FLOAT) AS INT)
);
GO

ALTER TABLE clean.bureau_balance ALTER COLUMN SK_ID_BUREAU   INT NOT NULL;
ALTER TABLE clean.bureau_balance ALTER COLUMN MONTHS_BALANCE INT NOT NULL;
GO

ALTER TABLE clean.bureau_balance
ADD CONSTRAINT PK_clean_bureau_balance PRIMARY KEY (SK_ID_BUREAU, MONTHS_BALANCE);
GO

ALTER TABLE clean.bureau_balance
ADD CONSTRAINT FK_clean_bureau_balance_bureau
FOREIGN KEY (SK_ID_BUREAU) REFERENCES clean.bureau (SK_ID_BUREAU);
GO
