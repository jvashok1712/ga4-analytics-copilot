"""Copy the BigQuery marts to local Parquet files in data/.

Why: the free BigQuery sandbox blocks MERGE/INSERT, so incremental models and
snapshots are practised locally on DuckDB (dbt_local/). Later modules (the
alert bot, the agent, the demo site) also read these files, so they run free
and offline.

Run:  .venv/bin/python scripts/export_to_local.py
Needs: gcloud auth application-default login, and GCP_PROJECT set.
"""
import os
from pathlib import Path

from google.cloud import bigquery

PROJECT = os.environ.get("GCP_PROJECT", "ga4-copilot-ashok")
OUT = Path(__file__).resolve().parent.parent / "data"
TABLES = ["fct_sessions", "fct_purchases", "dim_users", "fct_daily_kpis", "fct_weekly_retention"]


def main() -> None:
    OUT.mkdir(exist_ok=True)
    client = bigquery.Client(project=PROJECT)
    for name in TABLES:
        # list_rows reads the stored table directly: free, no query cost.
        df = client.list_rows(f"{PROJECT}.marts.{name}").to_dataframe(create_bqstorage_client=False)
        path = OUT / f"{name}.parquet"
        df.to_parquet(path, index=False)
        print(f"{name:<22} {len(df):>8,} rows -> {path.relative_to(OUT.parent)}")


if __name__ == "__main__":
    main()
