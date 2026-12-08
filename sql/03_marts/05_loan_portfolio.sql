-- Khối ⑤: mart.loan_portfolio
-- Grain: 1 dòng = 1 khoản vay hiện tại (SK_ID_CURR)
-- Ghép: clean.application_train + 3 bảng tổng hợp theo khách
-- Giả định: AMT_ANNUITY là tiền trả mỗi tháng; AMT_INCOME_TOTAL cùng kỳ (tháng)

DROP TABLE IF EXISTS mart.loan_portfolio;
GO

WITH base AS (
    SELECT
        a.*,
        -- Chỉ số tài chính
        a.AMT_ANNUITY / NULLIF(a.AMT_INCOME_TOTAL, 0) AS PTI,
        a.AMT_CREDIT  / NULLIF(a.AMT_INCOME_TOTAL, 0) AS CREDIT_TO_INCOME,
        a.AMT_CREDIT  / NULLIF(a.AMT_GOODS_PRICE, 0)  AS CREDIT_TO_GOODS,
        -- Điểm tín dụng bên ngoài: trung bình các điểm có sẵn
        (ISNULL(a.EXT_SOURCE_1, 0) + ISNULL(a.EXT_SOURCE_2, 0) + ISNULL(a.EXT_SOURCE_3, 0))
        / NULLIF(  CASE WHEN a.EXT_SOURCE_1 IS NULL THEN 0 ELSE 1 END
                 + CASE WHEN a.EXT_SOURCE_2 IS NULL THEN 0 ELSE 1 END
                 + CASE WHEN a.EXT_SOURCE_3 IS NULL THEN 0 ELSE 1 END, 0) AS EXT_SCORE_AVG
    FROM clean.application_train a
),
ranked AS (
    SELECT
        b.*,
        -- Decile điểm (1 = điểm thấp nhất). Khách không có điểm được tách riêng.
        CASE WHEN EXT_SCORE_AVG IS NULL THEN NULL
             ELSE NTILE(10) OVER (PARTITION BY CASE WHEN EXT_SCORE_AVG IS NULL THEN 0 ELSE 1 END
                                  ORDER BY EXT_SCORE_AVG) END AS SCORE_DECILE,
        -- Nhóm thu nhập theo 5 phần bằng nhau (1 = thấp nhất)
        CASE WHEN AMT_INCOME_TOTAL IS NULL THEN NULL
             ELSE NTILE(5) OVER (PARTITION BY CASE WHEN AMT_INCOME_TOTAL IS NULL THEN 0 ELSE 1 END
                                 ORDER BY AMT_INCOME_TOTAL) END AS INCOME_QUINTILE
    FROM base b
)
SELECT
    r.SK_ID_CURR,
    r.TARGET,
    -- Khoản vay
    r.NAME_CONTRACT_TYPE, r.AMT_CREDIT, r.AMT_ANNUITY, r.AMT_GOODS_PRICE,
    -- Khách hàng
    r.AMT_INCOME_TOTAL, r.CODE_GENDER, r.AGE_YEARS, r.YEARS_EMPLOYED, r.IS_NOT_EMPLOYED,
    r.NAME_INCOME_TYPE, r.NAME_EDUCATION_TYPE, r.NAME_FAMILY_STATUS,
    r.OCCUPATION_TYPE, r.ORGANIZATION_TYPE, r.CNT_CHILDREN,
    r.FLAG_OWN_CAR, r.FLAG_OWN_REALTY, r.REGION_RATING_CLIENT,
    r.EXT_SOURCE_1, r.EXT_SOURCE_2, r.EXT_SOURCE_3, r.EXT_SCORE_AVG,
    -- Chỉ số tài chính
    r.PTI, r.CREDIT_TO_INCOME, r.CREDIT_TO_GOODS,
    -- Nhóm phân khúc (nhãn tiếng Anh, đánh số để sắp xếp đúng thứ tự)
    CASE WHEN r.AGE_YEARS < 25 THEN '1. <25'
         WHEN r.AGE_YEARS < 35 THEN '2. 25-34'
         WHEN r.AGE_YEARS < 45 THEN '3. 35-44'
         WHEN r.AGE_YEARS < 55 THEN '4. 45-54'
         ELSE                       '5. 55+' END                         AS AGE_BAND,
    CASE WHEN r.INCOME_QUINTILE IS NULL THEN '0. Unknown'
         ELSE 'Q' + CAST(r.INCOME_QUINTILE AS VARCHAR(1)) END           AS INCOME_BAND,
    CASE WHEN r.PTI IS NULL  THEN '0. Unknown'
         WHEN r.PTI < 0.10   THEN '1. <10%'
         WHEN r.PTI < 0.20   THEN '2. 10-20%'
         WHEN r.PTI < 0.30   THEN '3. 20-30%'
         WHEN r.PTI < 0.40   THEN '4. 30-40%'
         ELSE                     '5. 40%+' END                          AS PTI_BAND,
    r.SCORE_DECILE,
    CASE WHEN r.SCORE_DECILE IS NULL THEN 'No score'
         ELSE 'D' + RIGHT('0' + CAST(r.SCORE_DECILE AS VARCHAR(2)), 2) END AS SCORE_BAND,
    -- Lịch sử trả góp (khối ②)
    CASE WHEN i.SK_ID_CURR IS NULL THEN 0 ELSE 1 END AS HAS_INST_HISTORY,
    ISNULL(i.INST_N, 0)           AS INST_N,
    ISNULL(i.INST_N_LATE, 0)      AS INST_N_LATE,
    ISNULL(i.INST_N_DPD30, 0)     AS INST_N_DPD30,
    i.INST_LATE_RATE,
    i.INST_MAX_DPD,
    ISNULL(i.INST_N_LATE_12M, 0)  AS INST_N_LATE_12M,
    CASE WHEN i.SK_ID_CURR IS NULL THEN '0. No installment history'
         WHEN i.INST_N_DPD30 > 0   THEN '3. Ever late >30 days'
         WHEN i.INST_N_LATE  > 0   THEN '2. Ever late 1-30 days'
         ELSE                           '1. Always on time' END          AS INST_HISTORY_GROUP,
    -- Hồ sơ vay cũ (khối ③)
    CASE WHEN p.SK_ID_CURR IS NULL THEN 0 ELSE 1 END AS HAS_PREV_APP,
    ISNULL(p.PREV_N_APPS, 0)          AS PREV_N_APPS,
    ISNULL(p.PREV_N_REFUSED, 0)       AS PREV_N_REFUSED,
    ISNULL(p.PREV_N_REFUSED_12M, 0)   AS PREV_N_REFUSED_12M,
    p.PREV_APPROVAL_RATE,
    ISNULL(p.PREV_N_ACTIVE, 0)        AS PREV_N_ACTIVE,
    CASE WHEN p.SK_ID_CURR IS NULL      THEN '0. No previous application'
         WHEN p.PREV_N_REFUSED_12M = 0  THEN '1. No refusal in last 12M'
         WHEN p.PREV_N_REFUSED_12M = 1  THEN '2. 1 refusal in last 12M'
         WHEN p.PREV_N_REFUSED_12M <= 3 THEN '3. 2-3 refusals in last 12M'
         ELSE                                '4. 4+ refusals in last 12M' END AS REFUSAL_GROUP,
    -- Nợ bên ngoài (khối ④)
    CASE WHEN bu.SK_ID_CURR IS NULL THEN 0 ELSE 1 END AS HAS_BUREAU,
    ISNULL(bu.BUR_N_ACTIVE, 0)        AS BUR_N_ACTIVE,
    ISNULL(bu.BUR_N_NEW_12M, 0)       AS BUR_N_NEW_12M,
    ISNULL(bu.BUR_N_SOLD_BAD, 0)      AS BUR_N_SOLD_BAD,
    ISNULL(bu.BUR_N_OVERDUE_NOW, 0)   AS BUR_N_OVERDUE_NOW,
    ISNULL(bu.BUR_ACTIVE_DEBT, 0)     AS BUR_ACTIVE_DEBT,
    CASE WHEN bu.SK_ID_CURR IS NULL                              THEN '0. No bureau record'
         WHEN bu.BUR_N_SOLD_BAD > 0 OR bu.BUR_N_OVERDUE_NOW > 0  THEN '4. Sold/bad debt or overdue now'
         WHEN bu.BUR_N_NEW_12M >= 3                              THEN '3. 3+ new loans in last 12M'
         WHEN bu.BUR_N_ACTIVE = 0                                THEN '1. No active external loan'
         ELSE                                                         '2. Has active external loan' END AS BUREAU_GROUP
INTO mart.loan_portfolio
FROM ranked r
LEFT JOIN mart.client_installment_summary i  ON r.SK_ID_CURR = i.SK_ID_CURR
LEFT JOIN mart.client_prev_summary        p  ON r.SK_ID_CURR = p.SK_ID_CURR
LEFT JOIN mart.client_bureau_summary      bu ON r.SK_ID_CURR = bu.SK_ID_CURR;
GO

ALTER TABLE mart.loan_portfolio ALTER COLUMN SK_ID_CURR INT NOT NULL;
GO
ALTER TABLE mart.loan_portfolio
ADD CONSTRAINT PK_mart_loan_portfolio PRIMARY KEY (SK_ID_CURR);
GO
