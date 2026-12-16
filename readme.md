# Q3 2026 PMPM by LOB

**Run:** `make` (creates a venv and installs DuckDB). Or: `pip install duckdb && python run.py`
**Output:** `output/pmpm_by_lob_q3_2026.csv` (LOB-level only). Set `finance_q3_paid` in `config.json` to produce `output/recon_check.csv`.

| LOB | Paid | Member months | PMPM |
|---|---|---|---|
| DSNP | 33,027.56 | 53 | 623.16 |
| MEDICAID | 18,843.85 | 37 | 509.29 |
| Total | 51,871.41 | 90 | 576.35 |

## Notes

**Mapping.** Old member IDs are mapped to new ones on both claims and eligibility. For each claim line, the latest version by `received_date` is kept. A replacement (code 7) supersedes the original, and a void (code 8) sets the line to $0. Paid means `paid_amount` for service dates in Q3.

**Reconciliation.** Paid steps from $59,071.66 raw to $51,871.41 final, against finance's $[FINANCE] ([±X%]).

**SQL review.** The teammate's draft counts members instead of member months, which inflates PMPM about 3×. It also lacks a Q3 filter and dated eligibility joins, ignores the ID crosswalk, and keeps originals alongside replacements.

**Go-live: conditional GO.** Key risk: nine spans start 2026-08-01, and one paid July claim has no coverage, so July member months may be missing. Engineer 1 handles eligibility and IDs, Engineer 2 handles claims and the pipeline, and the QA analyst runs the weekly finance check and UAT.

## AI usage

I used Claude to profile the data, draft DuckDB SQL and review the teammate's query. I rejected its first repo, which used an invented schema and synthetic data. I caught it by comparing it against the brief, which names `id_crosswalk.csv` and the teammate's SQL. I set the version and ID rules, checked the claim lines with versions against the raw file and made the go-live call.
