-- Medium 007: bill-to-meter reconciliation gap detection (RESET WHEN streak)
SELECT  meter_id,
        invoice_id,
        bill_dt,
        consumption_kwh,
        ami_kwh,
        gap_pct,
        SUM(CASE WHEN gap_pct > 5.0 THEN 1 ELSE 0 END)
            OVER (PARTITION BY meter_id ORDER BY bill_dt
                  RESET WHEN gap_pct <= 5.0
                  ROWS UNBOUNDED PRECEDING) AS gap_streak
FROM (
    SELECT  i.meter_id,
            i.invoice_id,
            i.bill_dt,
            i.consumption_kwh,
            ZEROIFNULL(SUM(a.kwh)) AS ami_kwh,
            CASE WHEN i.consumption_kwh = 0 THEN 0
                 ELSE ABS(i.consumption_kwh - ZEROIFNULL(SUM(a.kwh)))
                      *100.0/i.consumption_kwh END AS gap_pct
    FROM    invoice  i
    LEFT JOIN ami_read a ON a.meter_id = i.meter_id
                         AND a.read_ts BETWEEN i.period_start AND i.period_end
    WHERE   i.bill_dt >= CURRENT_DATE - 90
    GROUP BY i.meter_id, i.invoice_id, i.bill_dt, i.consumption_kwh
) x;
