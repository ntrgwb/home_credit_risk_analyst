-- Làm sạch installments_payments
-- Grain: 1 dòng = 1 lần thanh toán (một kỳ có thể được trả nhiều lần)
-- Giữ nguyên dòng thiếu DAYS_ENTRY_PAYMENT / AMT_PAYMENT (kỳ chưa trả)

DROP TABLE IF EXISTS clean.installments_payments;
GO

SELECT
    CAST(TRY_CAST(SK_ID_PREV             AS FLOAT) AS INT) AS SK_ID_PREV,
    CAST(TRY_CAST(SK_ID_CURR             AS FLOAT) AS INT) AS SK_ID_CURR,
    CAST(TRY_CAST(NUM_INSTALMENT_VERSION AS FLOAT) AS INT) AS NUM_INSTALMENT_VERSION,
    CAST(TRY_CAST(NUM_INSTALMENT_NUMBER  AS FLOAT) AS INT) AS NUM_INSTALMENT_NUMBER,
    CAST(TRY_CAST(DAYS_INSTALMENT        AS FLOAT) AS INT) AS DAYS_INSTALMENT,
    CAST(TRY_CAST(DAYS_ENTRY_PAYMENT     AS FLOAT) AS INT) AS DAYS_ENTRY_PAYMENT,
    TRY_CAST(AMT_INSTALMENT AS FLOAT)                      AS AMT_INSTALMENT,
    TRY_CAST(AMT_PAYMENT    AS FLOAT)                      AS AMT_PAYMENT
INTO clean.installments_payments
FROM raw.installments_payments;
GO

CREATE INDEX IX_clean_installments_prev
ON clean.installments_payments (SK_ID_PREV, NUM_INSTALMENT_VERSION, NUM_INSTALMENT_NUMBER);
GO