/* ============================================================================
   KOBOPAY DIGITAL PAYMENTS — STAR SCHEMA WAREHOUSE & FINTECH ANALYTICS (SQL)
   Database: PostgreSQL
   ============================================================================ */

-- ----------------------------------------------------------------------------
-- PART 1: STAR SCHEMA TABLE DEFINITIONS & INTEGRITY CONSTRAINTS
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dim_merchants (
    merchant_id VARCHAR(20) PRIMARY KEY,
    business_name VARCHAR(100) NOT NULL,
    city VARCHAR(50) NOT NULL,
    region VARCHAR(50) NOT NULL,
    merchant_tier VARCHAR(20) NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_channel_fees (
    channel VARCHAR(30) PRIMARY KEY,
    fee_rate_pct NUMERIC(6, 4) NOT NULL,
    nibss_switch_cost_ngn NUMERIC(10, 2) NOT NULL
);

CREATE TABLE IF NOT EXISTS fact_transactions (
    txn_id VARCHAR(20) PRIMARY KEY,
    txn_timestamp TIMESTAMP NOT NULL,
    merchant_id VARCHAR(20) NOT NULL REFERENCES dim_merchants(merchant_id),
    channel VARCHAR(30) NOT NULL REFERENCES dim_channel_fees(channel),
    txn_type VARCHAR(30) NOT NULL,
    amount_ngn NUMERIC(14, 2) NOT NULL CHECK (amount_ngn >= 0),
    status VARCHAR(20) NOT NULL,
    failure_reason VARCHAR(100) NOT NULL
);

-- ----------------------------------------------------------------------------
-- PART 2: DATA WAREHOUSE REFERENTIAL INTEGRITY AUDIT
-- ----------------------------------------------------------------------------
SELECT 
    (SELECT COUNT(*) FROM dim_merchants) AS total_merchants,
    (SELECT COUNT(*) FROM dim_channel_fees) AS total_channels,
    (SELECT COUNT(*) FROM fact_transactions) AS total_transactions,
    (SELECT COUNT(*) 
     FROM fact_transactions t
     JOIN dim_merchants m ON t.merchant_id = m.merchant_id
     JOIN dim_channel_fees c ON t.channel = c.channel) AS matched_join_rows;

-- ----------------------------------------------------------------------------
-- QUERY 1: CHANNEL PERFORMANCE, SUCCESS RATE & NET UNIT ECONOMICS
-- ----------------------------------------------------------------------------
SELECT 
    t.channel,
    COUNT(*) AS total_attempts,
    COUNT(CASE WHEN t.status = 'Success' THEN 1 END) AS successful_txns,
    COUNT(CASE WHEN t.status <> 'Success' THEN 1 END) AS unsuccessful_txns,
    ROUND(
        COUNT(CASE WHEN t.status = 'Success' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 
        2
    ) AS success_rate_pct,
    SUM(CASE WHEN t.status = 'Success' THEN t.amount_ngn ELSE 0 END) AS gtv_ngn,
    ROUND(
        SUM(CASE WHEN t.status = 'Success' THEN (t.amount_ngn * c.fee_rate_pct) ELSE 0 END), 
        2
    ) AS gross_fee_revenue_ngn,
    ROUND(
        SUM(CASE WHEN t.status = 'Success' THEN (t.amount_ngn * c.fee_rate_pct) - c.nibss_switch_cost_ngn ELSE 0 END), 
        2
    ) AS net_revenue_ngn
FROM fact_transactions t
JOIN dim_channel_fees c 
    ON t.channel = c.channel
GROUP BY t.channel
ORDER BY gtv_ngn DESC;

-- ----------------------------------------------------------------------------
-- QUERY 2: ROOT-CAUSE FAILURE ANALYSIS & LOST TRANSACTION VOLUME
-- ----------------------------------------------------------------------------
SELECT 
    channel,
    failure_reason,
    COUNT(*) AS failed_txn_count,
    SUM(amount_ngn) AS lost_gtv_ngn
FROM fact_transactions
WHERE status <> 'Success'
GROUP BY channel, failure_reason
ORDER BY lost_gtv_ngn DESC;

-- ----------------------------------------------------------------------------
-- QUERY 3: MERCHANT GTV LEADERBOARD, MARKET SHARE % & RANKING (CTE + WINDOW)
-- ----------------------------------------------------------------------------
WITH merchant_sales AS (
    SELECT 
        m.merchant_id,
        m.business_name,
        m.city,
        m.merchant_tier,
        COUNT(t.txn_id) AS successful_txns,
        SUM(t.amount_ngn) AS gtv_ngn
    FROM fact_transactions t
    JOIN dim_merchants m 
        ON t.merchant_id = m.merchant_id
    WHERE t.status = 'Success'
    GROUP BY m.merchant_id, m.business_name, m.city, m.merchant_tier
)
SELECT 
    RANK() OVER (ORDER BY gtv_ngn DESC) AS gtv_rank,
    merchant_id,
    business_name,
    city,
    merchant_tier,
    successful_txns,
    gtv_ngn,
    ROUND(gtv_ngn * 100.0 / SUM(gtv_ngn) OVER (), 2) AS gtv_share_pct
FROM merchant_sales
ORDER BY gtv_rank ASC;

-- ----------------------------------------------------------------------------
-- QUERY 4: DAILY GTV TREND & RUNNING CUMULATIVE GTV
-- ----------------------------------------------------------------------------
WITH daily_sales AS (
    SELECT 
        DATE(txn_timestamp) AS txn_date,
        COUNT(txn_id) AS successful_txns,
        SUM(amount_ngn) AS daily_gtv_ngn
    FROM fact_transactions
    WHERE status = 'Success'
    GROUP BY DATE(txn_timestamp)
)
SELECT 
    txn_date,
    successful_txns,
    daily_gtv_ngn,
    SUM(daily_gtv_ngn) OVER (ORDER BY txn_date ASC) AS cumulative_gtv_ngn
FROM daily_sales
ORDER BY txn_date ASC;
