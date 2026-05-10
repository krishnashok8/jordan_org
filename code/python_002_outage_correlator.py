"""Correlate AMI 'last gasp' messages into outage tickets at the feeder level."""
import os
import time
from collections import defaultdict, deque
from datetime import datetime, timedelta
import psycopg2  # outage app side
import teradatasql
import redis

WINDOW_SEC = 60 * 5
THRESHOLD  = 5

class FeederWindow:
    def __init__(self, span: int):
        self.span = span
        self.events: deque = deque()
    def add(self, ts: datetime, meter_id: str):
        self.events.append((ts, meter_id))
        cutoff = ts - timedelta(seconds=self.span)
        while self.events and self.events[0][0] < cutoff:
            self.events.popleft()
    def count(self): return len(self.events)
    def meters(self): return {m for _, m in self.events}

def stream_last_gasps():
    rcli = redis.Redis(host=os.environ["REDIS_HOST"])
    while True:
        msgs = rcli.xreadgroup("outage-grp", "worker-1",
                               {"ami:last_gasp": ">"}, count=200, block=2000)
        if not msgs: continue
        for _, items in msgs:
            for msg_id, data in items:
                yield msg_id, {k.decode(): v.decode() for k, v in data.items()}

def main():
    feeders: dict[str, FeederWindow] = defaultdict(lambda: FeederWindow(WINDOW_SEC))
    seen_tickets: set[str] = set()
    td = teradatasql.connect(host=os.environ["TD_HOST"],
                             user=os.environ["TD_USER"],
                             password=os.environ["TD_PWD"])
    for _msg_id, ev in stream_last_gasps():
        feeder = ev["feeder_code"]
        ts     = datetime.fromisoformat(ev["ts"])
        feeders[feeder].add(ts, ev["meter_id"])
        if feeders[feeder].count() >= THRESHOLD and feeder not in seen_tickets:
            with td.cursor() as cur:
                cur.execute("""
                    INSERT INTO outage_ticket (feeder_code, opened_ts, status, meter_count)
                    VALUES (?, ?, 'OPEN', ?)""",
                    (feeder, ts, len(feeders[feeder].meters())))
            seen_tickets.add(feeder)

if __name__ == "__main__":
    main()
