-- Q3 2026 PMPM by LOB. Incurred basis (line service_date Jul 1 - Sep 30 2026).
-- Rules:
--   member ID : old IDs replaced by new via id_crosswalk, on claims AND eligibility
--   versions  : per (claim_id, line_no) keep the latest received_date;
--               freq 7 replaces, freq 8 voids (latest = void -> line pays 0)
--   paid      : paid_amount of the surviving version; no billed_amt
--   LOB       : from the eligibility span covering the date of service
--   member mo : member eligible on the 1st of the month (valid spans only)

CREATE OR REPLACE TABLE xw AS SELECT old_member_id, new_member_id FROM id_crosswalk;

CREATE OR REPLACE TABLE elig AS
SELECT COALESCE(x.new_member_id, e.member_id) AS member_id, e.lob, e.eff_date, e.term_date
FROM eligibility e LEFT JOIN xw x ON x.old_member_id = e.member_id
WHERE e.term_date >= e.eff_date;                       -- drops inverted span (SYN-M-255778)

CREATE OR REPLACE TABLE claim_lines AS
WITH ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY claim_id, line_no
                               ORDER BY received_date DESC) AS rn
  FROM claims
)
SELECT r.claim_id, r.line_no, COALESCE(x.new_member_id, r.member_id) AS member_id,
       r.service_date, r.freq_code,
       CASE WHEN r.freq_code = 8 THEN 0 ELSE r.paid_amount END AS paid_amount
FROM ranked r LEFT JOIN xw x ON x.old_member_id = r.member_id
WHERE r.rn = 1;

CREATE OR REPLACE TABLE q3_lines AS
SELECT c.*, e.lob
FROM claim_lines c
LEFT JOIN elig e ON e.member_id = c.member_id
               AND c.service_date BETWEEN e.eff_date AND e.term_date
WHERE c.service_date BETWEEN DATE '2026-07-01' AND DATE '2026-09-30';

CREATE OR REPLACE TABLE pmpm AS
WITH mm AS (
  SELECT e.lob, COUNT(DISTINCT (e.member_id, m.m)) AS member_months
  FROM elig e
  JOIN (VALUES (DATE '2026-07-01'), (DATE '2026-08-01'), (DATE '2026-09-01')) m(m)
    ON m.m BETWEEN e.eff_date AND e.term_date
  GROUP BY e.lob
),
paid AS (
  SELECT lob, SUM(paid_amount) AS paid FROM q3_lines WHERE lob IS NOT NULL GROUP BY lob
)
SELECT mm.lob,
       ROUND(COALESCE(paid.paid, 0), 2)                         AS paid,
       mm.member_months,
       ROUND(COALESCE(paid.paid, 0) / mm.member_months, 2)      AS pmpm
FROM mm LEFT JOIN paid USING (lob)
UNION ALL
SELECT 'TOTAL', ROUND(SUM(paid), 2), SUM(member_months), ROUND(SUM(paid) / SUM(member_months), 2)
FROM (SELECT mm.lob, COALESCE(paid.paid, 0) AS paid, mm.member_months
      FROM mm LEFT JOIN paid USING (lob))
ORDER BY CASE WHEN lob = 'TOTAL' THEN 1 ELSE 0 END, lob;
