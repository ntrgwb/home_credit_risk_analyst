-- Khối ①: mart.installment_level
-- Grain: 1 dòng = 1 kỳ trả góp (gom các lần thanh toán của cùng 1 kỳ)
-- DPD của kỳ:
--   - Đã trả: ngày trả cuối cùng - ngày đến hạn (âm → 0)
--   - Chưa trả (không có tiền trả): 0 - ngày đến hạn (quá hạn tính đến ngày nộp hồ sơ hiện tại)
-- Trả thiếu: số đã trả < 99% số phải trả

DROP TABLE IF EXISTS mart.installment_level;
GO

WITH ky AS (
    SELECT
        SK_ID_PREV,
        SK_ID_CURR,
        NUM_INSTALMENT_VERSION,
        NUM_INSTALMENT_NUMBER,
        MAX(DAYS_INSTALMENT)          AS DAYS_DUE,
        MAX(AMT_INSTALMENT)           AS AMT_DUE,
        SUM(ISNULL(AMT_PAYMENT, 0))   AS AMT_PAID,
        MAX(DAYS_ENTRY_PAYMENT)       AS DAYS_LAST_PAYMENT,
        COUNT(*)                      AS SO_LAN_TRA
    FROM clean.installments_payments
    GROUP BY SK_ID_PREV, SK_ID_CURR, NUM_INSTALMENT_VERSION, NUM_INSTALMENT_NUMBER
),
ky_dpd AS (
    SELECT
        *,
        CASE WHEN AMT_PAID = 0 THEN 1 ELSE 0 END AS IS_UNPAID,
        CASE WHEN AMT_DUE  = 0 THEN 1 ELSE 0 END AS IS_ZERO_DUE,
        CASE
            WHEN AMT_PAID = 0                    THEN 0 - DAYS_DUE                 -- chưa trả
            WHEN DAYS_LAST_PAYMENT > DAYS_DUE    THEN DAYS_LAST_PAYMENT - DAYS_DUE -- trả trễ
            ELSE 0                                                                 -- đúng hạn / sớm
        END AS DPD
    FROM ky
)
SELECT
    *,
    CASE WHEN AMT_DUE > 0 AND AMT_PAID < AMT_DUE * 0.99 THEN 1 ELSE 0 END AS IS_UNDERPAID,
    CASE
        WHEN DPD = 0   THEN '0. Current'
        WHEN DPD <= 30 THEN '1. 1-30'
        WHEN DPD <= 60 THEN '2. 31-60'
        WHEN DPD <= 90 THEN '3. 61-90'
        ELSE                '4. 90+'
    END AS DPD_BUCKET
INTO mart.installment_level
FROM ky_dpd;
GO

CREATE INDEX IX_mart_installment_level_curr ON mart.installment_level (SK_ID_CURR);
GO
