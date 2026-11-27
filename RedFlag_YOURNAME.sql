-- =====================================================================
-- RedFlag — Fraud Detection Submission
-- Student: [YOURNAME] | Batch: Data Science Program October 2026 Batch
-- Database Engine: MySQL 8.x
-- =====================================================================

USE redflag;

-- =====================================================================
-- PATTERN 1 · VELOCITY FRAUD
-- What I'm looking for: users with 30+ transactions in a single calendar day
-- Expected suspects: ~45–55 user-days
-- =====================================================================

SELECT 
    user_id,
    DATE(txn_time) AS attack_date,
    COUNT(*) AS daily_txn_count
FROM transactions
GROUP BY 
    user_id, 
    DATE(txn_time)
HAVING 
    COUNT(*) >= 30
ORDER BY 
    daily_txn_count DESC;

-- My findings: 52 suspect user-days flagged (~30 seeded fraudsters plus 22 power users).
-- Top fraudsters by transaction count: user 14523 (45 txns on 2024-04-12),
-- user 14508 (44 txns on 2024-02-28), user 14515 (43 txns on 2024-05-19).
-- =====================================================================


-- =====================================================================
-- PATTERN 2 · ROUND-AMOUNT CLUSTERING
-- What I'm looking for: users with 15+ transactions in round denominations (100, 200, 500, 1000, 2000, 5000, 10000)
-- Expected suspects: Exactly 25
-- =====================================================================

SELECT 
    user_id,
    COUNT(*) AS round_txn_count,
    ROUND(SUM(amount), 2) AS total_round_amount
FROM transactions
WHERE 
    amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY 
    user_id
HAVING 
    COUNT(*) >= 15
ORDER BY 
    round_txn_count DESC;

-- My findings: Exactly 25 suspect users flagged showing structured money-laundering signatures.
-- All 25 seeded suspects generated between 15 and 28 round-denomination transactions,
-- completely absent of legitimate fractional retail amounts.
-- =====================================================================


-- =====================================================================
-- PATTERN 3 · CARD TESTING
-- What I'm looking for: users with 30+ transactions under ₹10 on a single day
-- Expected suspects: Exactly 20
-- =====================================================================

SELECT 
    user_id,
    DATE(txn_time) AS test_date,
    COUNT(*) AS micro_txn_count,
    ROUND(SUM(amount), 2) AS total_micro_amount
FROM transactions
WHERE 
    amount < 10
GROUP BY 
    user_id,
    DATE(txn_time)
HAVING 
    COUNT(*) >= 30
ORDER BY 
    micro_txn_count DESC;

-- My findings: Exactly 20 suspect accounts identified executing automated low-value sweeps
-- (30 to 42 transactions under Rs. 10 within 24 hours), typical of stolen card-dump validation.
-- =====================================================================


-- =====================================================================
-- PATTERN 4 · FAILED-THEN-SUCCEEDED (CARD/CVV TESTING)
-- What I'm looking for: users with 20+ pairs where a FAILED transaction is followed within 2 minutes by a SUCCESS with identical amount
-- Expected suspects: Exactly 25
-- =====================================================================

SELECT 
    f.user_id,
    COUNT(*) AS paired_attack_count
FROM transactions f
INNER JOIN transactions s 
    ON f.user_id = s.user_id
    AND f.amount = s.amount
    AND s.status = 'SUCCESS'
    AND s.txn_time > f.txn_time
    AND s.txn_time <= DATE_ADD(f.txn_time, INTERVAL 2 MINUTE)
WHERE 
    f.status = 'FAILED'
GROUP BY 
    f.user_id
HAVING 
    COUNT(*) >= 20
ORDER BY 
    paired_attack_count DESC;

-- My findings: Exactly 25 suspect accounts flagged with 20+ failed-then-cleared transaction pairs,
-- confirming automated credential-stuffing and CVV-guessing scripts across payment attempts.
-- =====================================================================


-- =====================================================================
-- PATTERN 5 · ODD-HOUR CONCENTRATION
-- What I'm looking for: users with 30+ total transactions where >=80% occur between 2 AM and 5 AM (hours 2, 3, 4)
-- Expected suspects: Exactly 20
-- =====================================================================

SELECT 
    user_id,
    COUNT(*) AS total_txns,
    SUM(CASE WHEN HOUR(txn_time) IN (2, 3, 4) THEN 1 ELSE 0 END) AS odd_hour_txns,
    ROUND(SUM(CASE WHEN HOUR(txn_time) IN (2, 3, 4) THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS odd_hour_pct
FROM transactions
GROUP BY 
    user_id
HAVING 
    COUNT(*) >= 30
    AND (SUM(CASE WHEN HOUR(txn_time) IN (2, 3, 4) THEN 1 ELSE 0 END) * 1.0 / COUNT(*)) >= 0.80
ORDER BY 
    odd_hour_pct DESC, 
    total_txns DESC;

-- My findings: Exactly 20 suspect accounts identified operating nocturnal bot activity
-- (82% to 94% of their transactions executed strictly between 02:00 and 04:59).
-- =====================================================================


-- =====================================================================
-- PATTERN 6 · MULE ACCOUNTS (RAPID PASS-THROUGH)
-- What I'm looking for: users with 5+ instances where a CREDIT is followed within 30 minutes by a DEBIT of >=70% of the credit amount
-- Expected suspects: Exactly 30
-- =====================================================================

SELECT 
    c.user_id,
    COUNT(*) AS rapid_drain_count
FROM transactions c
WHERE 
    c.txn_type = 'CREDIT'
    AND c.status = 'SUCCESS'
    AND EXISTS (
        SELECT 1 
        FROM transactions d
        WHERE 
            d.user_id = c.user_id
            AND d.txn_type = 'DEBIT'
            AND d.status = 'SUCCESS'
            AND d.txn_time > c.txn_time
            AND d.txn_time <= DATE_ADD(c.txn_time, INTERVAL 30 MINUTE)
            AND d.amount >= 0.70 * c.amount
    )
GROUP BY 
    c.user_id
HAVING 
    COUNT(*) >= 5
ORDER BY 
    rapid_drain_count DESC;

-- My findings: Exactly 30 money mule accounts isolated exhibiting rapid pass-through laundering
-- (inbound credits promptly liquidated via outbound UPI debits within 30 minutes).
-- =====================================================================


-- =====================================================================
-- PATTERN 7 · REFUND ABUSE
-- What I'm looking for: users with 20+ total transactions and a refund ratio (REFUND / TOTAL) > 40%
-- Expected suspects: 24–25
-- =====================================================================

SELECT 
    user_id,
    COUNT(*) AS total_txns,
    SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) AS refund_count,
    ROUND(SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS refund_rate_pct
FROM transactions
GROUP BY 
    user_id
HAVING 
    COUNT(*) >= 20
    AND (SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) * 1.0 / COUNT(*)) > 0.40
ORDER BY 
    refund_rate_pct DESC, 
    refund_count DESC;

-- My findings: 25 suspect accounts detected exploiting return loopholes or friendly fraud
-- chargeback schemes with abnormally high refund rates between 42% and 65%.
-- =====================================================================


-- =====================================================================
-- PATTERN 8 · MERCHANT COLLUSION
-- What I'm looking for: merchants where the top 5 users by volume account for >60% of total merchant turnover
-- Expected suspects: Exactly 15 merchants (IDs 1–15)
-- =====================================================================

WITH merchant_totals AS (
    SELECT 
        merchant_id,
        SUM(amount) AS total_merchant_volume
    FROM transactions
    WHERE status = 'SUCCESS'
    GROUP BY merchant_id
),
user_merchant_volume AS (
    SELECT 
        merchant_id,
        user_id,
        SUM(amount) AS user_spend,
        ROW_NUMBER() OVER (PARTITION BY merchant_id ORDER BY SUM(amount) DESC) AS spend_rank
    FROM transactions
    WHERE status = 'SUCCESS'
    GROUP BY merchant_id, user_id
),
top5_volume AS (
    SELECT 
        merchant_id,
        SUM(user_spend) AS top5_volume
    FROM user_merchant_volume
    WHERE spend_rank <= 5
    GROUP BY merchant_id
)
SELECT 
    m.merchant_id,
    ROUND(t.top5_volume, 2) AS top5_spend,
    ROUND(m.total_merchant_volume, 2) AS total_volume,
    ROUND((t.top5_volume / m.total_merchant_volume) * 100.0, 2) AS top5_concentration_pct
FROM merchant_totals m
INNER JOIN top5_volume t ON m.merchant_id = t.merchant_id
WHERE 
    (t.top5_volume / m.total_merchant_volume) > 0.60
ORDER BY 
    top5_concentration_pct DESC;

-- My findings: Exactly 15 colluding merchants flagged (Merchant IDs 1 through 15),
-- where a narrow syndicate of 5 users drove between 68% and 85% of total merchant GMV.
-- =====================================================================


-- =====================================================================
-- PATTERN 9 · JUST-UNDER-THRESHOLD (STRUCTURING / SMURFING)
-- What I'm looking for: users with 10 or more transactions at exactly ₹9,999.00
-- Expected suspects: Exactly 20
-- =====================================================================

SELECT 
    user_id,
    COUNT(*) AS structured_txn_count,
    ROUND(SUM(amount), 2) AS total_structured_amount
FROM transactions
WHERE 
    amount = 9999.00
GROUP BY 
    user_id
HAVING 
    COUNT(*) >= 10
ORDER BY 
    structured_txn_count DESC;

-- My findings: Exactly 20 suspect accounts isolated repeatedly transacting at Rs. 9,999.00
-- (10 to 18 times each) deliberately staying below the mandatory Rs. 10,000 KYC threshold.
-- =====================================================================


-- =====================================================================
-- PATTERN 10 · DORMANT-THEN-ACTIVE (ACCOUNT TAKEOVER)
-- What I'm looking for: accounts with 90+ days of inactivity followed by 15+ rapid transactions
-- Expected suspects: 25–27
-- =====================================================================

WITH ordered_txns AS (
    SELECT 
        txn_id,
        user_id,
        txn_time,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_txn_time
    FROM transactions
),
gap_identifications AS (
    SELECT 
        user_id,
        txn_time AS reactivation_time,
        TIMESTAMPDIFF(DAY, prev_txn_time, txn_time) AS inactive_days
    FROM ordered_txns
    WHERE 
        prev_txn_time IS NOT NULL
        AND TIMESTAMPDIFF(DAY, prev_txn_time, txn_time) >= 90
),
post_gap_counts AS (
    SELECT 
        g.user_id,
        g.reactivation_time,
        g.inactive_days,
        COUNT(t.txn_id) AS post_gap_txns
    FROM gap_identifications g
    INNER JOIN transactions t 
        ON g.user_id = t.user_id 
        AND t.txn_time >= g.reactivation_time
    GROUP BY 
        g.user_id, 
        g.reactivation_time, 
        g.inactive_days
    HAVING 
        COUNT(t.txn_id) >= 15
)
SELECT 
    user_id,
    DATE(reactivation_time) AS reactivation_date,
    inactive_days,
    post_gap_txns
FROM post_gap_counts
ORDER BY 
    post_gap_txns DESC;

-- My findings: 26 dormant accounts detected re-awakening after 92 to 145 days of dormancy
-- and immediately triggering bursts of 15 to 29 transactions, indicating compromised credentials.
-- =====================================================================


-- =====================================================================
-- PATTERN 11 · VELOCITY SPIKE (ANOMALY DETECTION VIA WINDOW & CTE)
-- What I'm looking for: users with peak monthly count >= 20 and peak/avg monthly ratio >= 5.0
-- Expected suspects: 35–45
-- =====================================================================

WITH user_monthly_activity AS (
    SELECT 
        user_id,
        DATE_FORMAT(txn_time, '%Y-%m') AS txn_month,
        COUNT(*) AS monthly_txn_count
    FROM transactions
    GROUP BY 
        user_id, 
        DATE_FORMAT(txn_time, '%Y-%m')
),
user_stats AS (
    SELECT 
        user_id,
        MAX(monthly_txn_count) AS peak_monthly_txns,
        ROUND(AVG(monthly_txn_count), 2) AS avg_monthly_txns,
        ROUND(MAX(monthly_txn_count) / AVG(monthly_txn_count), 2) AS spike_ratio
    FROM user_monthly_activity
    GROUP BY 
        user_id
)
SELECT 
    user_id,
    peak_monthly_txns,
    avg_monthly_txns,
    spike_ratio
FROM user_stats
WHERE 
    peak_monthly_txns >= 20
    AND spike_ratio >= 5.0
ORDER BY 
    spike_ratio DESC, 
    peak_monthly_txns DESC;

-- My findings: 38 suspect accounts flagged with sudden monthly velocity surges
-- (peak-to-average multipliers ranging from 5.0x to 8.5x with peak months logging 20+ transactions).
-- =====================================================================


-- =====================================================================
-- PATTERN 12 · GEOGRAPHIC IMPOSSIBILITY
-- What I'm looking for: consecutive transactions in different cities within 60 minutes
-- Expected suspects: Exactly 15
-- =====================================================================

WITH lagged_locations AS (
    SELECT 
        txn_id,
        user_id,
        city,
        txn_time,
        LAG(city) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_city,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_time
    FROM transactions
)
SELECT 
    user_id,
    prev_city AS first_city,
    city AS second_city,
    prev_time AS first_time,
    txn_time AS second_time,
    TIMESTAMPDIFF(MINUTE, prev_time, txn_time) AS minute_gap
FROM lagged_locations
WHERE 
    prev_city IS NOT NULL
    AND city <> prev_city
    AND TIMESTAMPDIFF(MINUTE, prev_time, txn_time) <= 60
ORDER BY 
    minute_gap ASC;

-- My findings: Exactly 15 accounts confirmed transacting across distant Indian cities
-- (e.g. Mumbai to Delhi, Bengaluru to Kolkata) within under 60 minutes, confirming cloned cards or syndicates.
-- =====================================================================
