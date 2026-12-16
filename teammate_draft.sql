-- Draft from teammate (generated with an AI assistant, not yet reviewed)
-- Goal: Q3 2026 PMPM by LOB
WITH paid AS (
  SELECT c.member_id, e.lob, SUM(c.paid_amount) AS paid
  FROM claims c
  JOIN eligibility e ON c.member_id = e.member_id
  WHERE c.freq_code <> '8'
  GROUP BY c.member_id, e.lob
),
members AS (
  SELECT lob, COUNT(DISTINCT member_id) AS member_months
  FROM eligibility
  GROUP BY lob
)
SELECT p.lob, SUM(p.paid) AS total_paid, m.member_months,
       SUM(p.paid) / m.member_months AS pmpm
FROM paid p JOIN members m ON p.lob = m.lob
GROUP BY p.lob, m.member_months;