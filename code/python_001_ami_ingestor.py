"""AMI head-end ingestor — pulls 15-min interval reads from MDMS API and bulk-loads
into Teradata via fastload-style stage table."""
import os
import logging
from datetime import datetime, timedelta
import httpx
import pandas as pd
import teradatasql

LOG = logging.getLogger(__name__)
HEADEND = os.environ["MDMS_URL"]
TOKEN   = os.environ["MDMS_TOKEN"]
TD_CONN = dict(host=os.environ["TD_HOST"], user=os.environ["TD_USER"],
               password=os.environ["TD_PWD"])

def fetch(window_start: datetime, window_end: datetime) -> pd.DataFrame:
    with httpx.Client(timeout=30.0, headers={"Authorization": f"Bearer {TOKEN}"}) as cli:
        r = cli.get(f"{HEADEND}/v2/intervals",
                    params={"start": window_start.isoformat(),
                            "end":   window_end.isoformat()})
        r.raise_for_status()
        df = pd.DataFrame(r.json()["intervals"])
    df["read_ts"] = pd.to_datetime(df["read_ts"], utc=True)
    df["kwh"] = pd.to_numeric(df["kwh"], errors="coerce")
    df["kw"]  = pd.to_numeric(df["kw"],  errors="coerce")
    return df.dropna(subset=["meter_id", "read_ts", "kwh"])

def load_stage(df: pd.DataFrame) -> int:
    if df.empty: return 0
    rows = list(df[["meter_id", "read_ts", "kwh", "kw", "quality_flag"]]
                .itertuples(index=False, name=None))
    with teradatasql.connect(**TD_CONN) as cn, cn.cursor() as cur:
        cur.execute("DELETE FROM stg.ami_read_in")
        cur.executemany(
            "INSERT INTO stg.ami_read_in(meter_id, read_ts, kwh, kw, quality_flag) "
            "VALUES (?, ?, ?, ?, ?)", rows)
        cur.execute("""
            INSERT INTO ami_read (meter_id, read_ts, kwh, kw, quality_flag, loaded_ts)
            SELECT s.meter_id, s.read_ts, s.kwh, s.kw, s.quality_flag, CURRENT_TIMESTAMP
            FROM   stg.ami_read_in s
            WHERE  NOT EXISTS (SELECT 1 FROM ami_read a
                               WHERE a.meter_id=s.meter_id AND a.read_ts=s.read_ts)""")
    return len(rows)

if __name__ == "__main__":
    end   = datetime.utcnow().replace(minute=0, second=0, microsecond=0)
    start = end - timedelta(hours=2)
    df    = fetch(start, end)
    n     = load_stage(df)
    LOG.info("Loaded %d AMI reads for window %s -> %s", n, start, end)
