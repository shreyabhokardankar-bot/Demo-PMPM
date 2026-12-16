"""One run command: python run.py
Writes output/pmpm_by_lob_q3_2026.csv and output/recon_check.csv (LOB-level only)."""
import json
from pathlib import Path
import duckdb

ROOT = Path(__file__).resolve().parent
cfg = json.loads((ROOT / "config.json").read_text())
out = ROOT / "output"
out.mkdir(exist_ok=True)

con = duckdb.connect()
for t in ("claims", "eligibility", "id_crosswalk"):
    con.execute(f"CREATE TABLE {t} AS SELECT * FROM read_csv_auto('{ROOT / 'data' / (t + '.csv')}')")
con.execute((ROOT / "sql" / "pmpm.sql").read_text())
con.execute(f"COPY pmpm TO '{out / 'pmpm_by_lob_q3_2026.csv'}' (HEADER)")
print(con.sql("SELECT * FROM pmpm"))

fin = cfg["finance_q3_paid"]
if fin is None:
    print("Reconciliation: finance_q3_paid not set in config.json - check skipped.")
else:
    con.execute((ROOT / "sql" / "recon_check.sql").read_text().replace("$finance_paid", str(float(fin))))
    con.execute(f"COPY recon TO '{out / 'recon_check.csv'}' (HEADER)")
    print(con.sql("SELECT * FROM recon"))
    ours = con.execute("SELECT paid FROM recon WHERE step = 4").fetchall()[0][0]
    var_pct = 100 * (ours - fin) / fin
    print(f"Reconciliation: {'PASS' if abs(var_pct) <= cfg['tolerance_pct'] else 'FAIL'} "
          f"({var_pct:+.2f}% vs finance, tolerance ±{cfg['tolerance_pct']}%)")
