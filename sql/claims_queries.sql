-- Auto Claims Analysis: profiling queries
-- Written for DuckDB, runs with minor changes in PostgreSQL or SQL Server.
-- Table: claims (the cleaned file, data/insurance_claims_clean.csv)

-- Load the cleaned file (DuckDB)
CREATE OR REPLACE TABLE claims AS
SELECT * FROM read_csv_auto('data/insurance_claims_clean.csv');

-- 1. Book overview: how many claims, how much paid, how much tied to fraud
SELECT COUNT(*)                                                   AS claims,
       ROUND(AVG(fraud) * 100, 1)                                 AS fraud_rate_pct,
       ROUND(SUM(total_claim_amount) / 1e6, 1)                    AS total_paid_millions,
       ROUND(SUM(CASE WHEN fraud = 1 THEN total_claim_amount END) / 1e6, 1) AS fraud_dollars_millions
FROM claims;

-- 2. Fraud rate and severity of loss by damage level
SELECT incident_severity,
       COUNT(*)                         AS claims,
       ROUND(AVG(fraud) * 100, 1)       AS fraud_rate_pct,
       ROUND(AVG(total_claim_amount))   AS avg_claim
FROM claims
GROUP BY incident_severity
ORDER BY fraud_rate_pct DESC;

-- 3. Claim size by incident type (median, since claim amounts are skewed)
SELECT incident_type,
       COUNT(*)                           AS claims,
       ROUND(AVG(fraud) * 100, 1)         AS fraud_rate_pct,
       ROUND(MEDIAN(total_claim_amount))  AS median_claim
FROM claims
GROUP BY incident_type
ORDER BY median_claim DESC;

-- 4. Collision claims: who was called and was there a police report?
SELECT authorities_contacted,
       police_report_available,
       COUNT(*)                     AS claims,
       ROUND(AVG(fraud) * 100, 1)   AS fraud_rate_pct
FROM claims
WHERE incident_type IN ('Single Vehicle Collision', 'Multi-vehicle Collision')
GROUP BY 1, 2
HAVING COUNT(*) >= 20
ORDER BY fraud_rate_pct DESC;

-- 5. Where does the claim dollar go? Share of each payout component
SELECT incident_type,
       ROUND(SUM(injury_claim)   * 100.0 / SUM(total_claim_amount), 1) AS injury_pct,
       ROUND(SUM(property_claim) * 100.0 / SUM(total_claim_amount), 1) AS property_pct,
       ROUND(SUM(vehicle_claim)  * 100.0 / SUM(total_claim_amount), 1) AS vehicle_pct
FROM claims
GROUP BY incident_type;

-- 6. Data quality check: claim components should add up to the total
SELECT COUNT(*) AS mismatched_rows
FROM claims
WHERE total_claim_amount <> injury_claim + property_claim + vehicle_claim;

-- 7. Policy state view, ranked with a window function
SELECT policy_state,
       COUNT(*)                                          AS claims,
       ROUND(AVG(total_claim_amount))                    AS avg_claim,
       RANK() OVER (ORDER BY AVG(total_claim_amount) DESC) AS severity_rank
FROM claims
GROUP BY policy_state;
