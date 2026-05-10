"""Compute monthly bills from AMI usage, applying tiered + TOU rate schedules."""
import datetime as dt
from dataclasses import dataclass
from decimal import Decimal
import teradatasql

@dataclass
class TouRate:
    period: str   # PEAK/MID/OFF
    start_hr: int
    end_hr: int
    rate: Decimal

def classify_period(ts: dt.datetime, schedule: list[TouRate]) -> TouRate:
    h = ts.hour
    for r in schedule:
        if r.start_hr <= h < r.end_hr:
            return r
    return schedule[0]

def compute_bill(meter_id: str, period_start: dt.date, period_end: dt.date,
                 rate_class: str, td_cur) -> Decimal:
    td_cur.execute(
        "SELECT period, start_hr, end_hr, rate "
        "FROM tou_rate WHERE rate_class=? ORDER BY start_hr", (rate_class,))
    schedule = [TouRate(*row) for row in td_cur.fetchall()]

    td_cur.execute("""
        SELECT read_ts, kwh
        FROM   ami_read
        WHERE  meter_id=?
          AND  read_ts >= ?
          AND  read_ts <  ?
          AND  kwh IS NOT NULL""",
        (meter_id, period_start, period_end))
    total = Decimal("0.00")
    for ts, kwh in td_cur.fetchall():
        rate = classify_period(ts, schedule)
        total += Decimal(str(kwh)) * rate.rate
    # Apply tiered surcharge over 800 kWh
    td_cur.execute("SELECT SUM(kwh) FROM ami_read WHERE meter_id=? "
                   "AND read_ts >= ? AND read_ts < ?",
                   (meter_id, period_start, period_end))
    consumption = Decimal(str(td_cur.fetchone()[0] or 0))
    if consumption > 800:
        total += (consumption - 800) * Decimal("0.0250")
    return total.quantize(Decimal("0.01"))
