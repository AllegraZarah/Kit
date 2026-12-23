"""Rebuild deal history from the sample daily extracts.

Runs `dbt snapshot` once per extract day, oldest first, the way a daily job
would have run in production. Takes a few minutes.

Usage: python scripts/replay_snapshots.py [--every N]
"""
import csv
import sys
from dbt.cli.main import dbtRunner

every = int(sys.argv[sys.argv.index("--every") + 1]) if "--every" in sys.argv else 1
with open("data/raw/hubspot_deals_daily_extract.csv") as f:
    days = sorted({row["extracted_on"] for row in csv.DictReader(f)})
days = days[::every] + ([days[-1]] if (len(days) - 1) % every else [])

runner = dbtRunner()
for i, day in enumerate(days, 1):
    res = runner.invoke(["snapshot", "--quiet", "--vars", f"{{extract_date: '{day}'}}"])
    if not res.success:
        sys.exit(f"snapshot failed on {day}")
    if i % 20 == 0 or i == len(days):
        print(f"{i}/{len(days)} days replayed ({day})")
