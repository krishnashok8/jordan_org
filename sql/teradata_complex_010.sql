-- Complex 010: demand response settlement — baseline kW vs actual during DR event
WITH dr_events AS (
    SELECT  d.dr_event_id, d.event_start, d.event_end, d.program_code
    FROM    dr_event d
    WHERE   d.event_start >= CURRENT_DATE - 30
),
baseline AS (
    SELECT  m.meter_id,
            d.dr_event_id,
            AVG(a.kw) AS baseline_kw
    FROM    dr_enrollment e
    JOIN    meter m ON m.meter_id = e.meter_id
    JOIN    dr_events d ON d.program_code = e.program_code
    JOIN    ami_read  a ON a.meter_id = m.meter_id
                       AND CAST(a.read_ts AS DATE)
                           BETWEEN CAST(d.event_start AS DATE) - 14
                           AND CAST(d.event_start AS DATE) - 1
                       AND EXTRACT(HOUR FROM a.read_ts) =
                           EXTRACT(HOUR FROM d.event_start)
                       AND EXTRACT(DOW  FROM a.read_ts) NOT IN (1,7)
    GROUP BY m.meter_id, d.dr_event_id
),
event_kw AS (
    SELECT  m.meter_id,
            d.dr_event_id,
            AVG(a.kw) AS event_kw
    FROM    dr_enrollment e
    JOIN    meter m ON m.meter_id = e.meter_id
    JOIN    dr_events d ON d.program_code = e.program_code
    JOIN    ami_read  a ON a.meter_id = m.meter_id
                       AND a.read_ts BETWEEN d.event_start AND d.event_end
    GROUP BY m.meter_id, d.dr_event_id
)
SELECT  b.meter_id,
        b.dr_event_id,
        b.baseline_kw,
        e.event_kw,
        b.baseline_kw - ZEROIFNULL(e.event_kw) AS reduction_kw,
        CASE WHEN b.baseline_kw > 0
             THEN (b.baseline_kw - ZEROIFNULL(e.event_kw))*100.0/b.baseline_kw
             END AS reduction_pct,
        (b.baseline_kw - ZEROIFNULL(e.event_kw)) * 0.50 AS settlement_amt
FROM    baseline b
LEFT JOIN event_kw e ON e.meter_id=b.meter_id AND e.dr_event_id=b.dr_event_id
QUALIFY reduction_pct >= 5
ORDER BY reduction_kw DESC;
