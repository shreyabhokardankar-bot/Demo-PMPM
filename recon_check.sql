-- One check: our Q3 paid total vs the finance figure from kickoff ($finance_paid),
-- with a bridge from the raw file so any gap is explained. Aggregates only.
CREATE OR REPLACE TABLE recon AS
SELECT 1 AS step, 'Raw claims file, all lines and versions' AS item, ROUND(SUM(paid_amount), 2) AS paid FROM claims
UNION ALL SELECT 2, 'Latest version per claim line (voids = 0)', ROUND(SUM(paid_amount), 2) FROM claim_lines
UNION ALL SELECT 3, 'Q3 2026 service dates only', ROUND(SUM(paid_amount), 2) FROM q3_lines
UNION ALL SELECT 4, 'Eligible on date of service = PMPM paid', ROUND(SUM(paid_amount), 2) FROM q3_lines WHERE lob IS NOT NULL
UNION ALL SELECT 5, 'Finance Q3 paid (kickoff)', $finance_paid
UNION ALL SELECT 6, 'Variance: PMPM paid minus finance',
  ROUND((SELECT SUM(paid_amount) FROM q3_lines WHERE lob IS NOT NULL) - $finance_paid, 2)
ORDER BY step;
