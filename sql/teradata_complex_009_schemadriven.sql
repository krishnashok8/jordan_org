-- Complex 009 (schema-driven): non-technical loss (NTL) suspect score
-- joins meter + customer + ami_read + outage_ticket + tampering_event over 90d
WITH usage_drop AS (
    SELECT  m.meter_id,
            AVG(CASE WHEN a.read_ts >= CURRENT_TIMESTAMP - INTERVAL '30' DAY
                     THEN a.kwh END) AS avg_30d,
            AVG(CASE WHEN a.read_ts <  CURRENT_TIMESTAMP - INTERVAL '30' DAY
                       AND a.read_ts >= CURRENT_TIMESTAMP - INTERVAL '90' DAY
                     THEN a.kwh END) AS avg_60d_prior
    FROM    meter m
    LEFT JOIN ami_read a ON a.meter_id = m.meter_id
                         AND a.read_ts >= CURRENT_TIMESTAMP - INTERVAL '90' DAY
    WHERE   m.is_active = 1
    GROUP BY m.meter_id
),
tamper AS (
    SELECT  meter_id, COUNT(*) AS tamper_events_90d
    FROM    tampering_event
    WHERE   event_ts >= CURRENT_TIMESTAMP - INTERVAL '90' DAY
    GROUP BY meter_id
),
outage_local AS (
    SELECT  m.meter_id, COUNT(*) AS outages_90d
    FROM    meter m
    JOIN    outage_ticket o ON o.feeder_code = m.feeder_code
                            AND o.opened_ts >= CURRENT_TIMESTAMP - INTERVAL '90' DAY
    GROUP BY m.meter_id
)
SELECT  m.meter_id,
        c.account_no,
        c.rate_class,
        u.avg_30d,
        u.avg_60d_prior,
        ZEROIFNULL(t.tamper_events_90d) AS tamper_events,
        ZEROIFNULL(ol.outages_90d)      AS local_outages,
        CASE
            WHEN u.avg_60d_prior IS NULL OR u.avg_60d_prior = 0 THEN NULL
            ELSE (u.avg_60d_prior - u.avg_30d) * 100.0 / u.avg_60d_prior
        END AS pct_drop,
        CASE
            WHEN ZEROIFNULL(t.tamper_events_90d) > 0
              OR (u.avg_60d_prior IS NOT NULL
                  AND u.avg_60d_prior > 100
                  AND (u.avg_60d_prior - u.avg_30d)/u.avg_60d_prior > 0.5
                  AND ZEROIFNULL(ol.outages_90d) = 0)
            THEN 'INVESTIGATE'
            ELSE 'OK'
        END AS ntl_flag
FROM    meter         m
JOIN    premise       p ON p.premise_id  = m.premise_id
JOIN    customer_premise cp ON cp.premise_id = p.premise_id AND cp.is_current = 1
JOIN    customer      c ON c.customer_id = cp.customer_id
LEFT JOIN usage_drop  u ON u.meter_id    = m.meter_id
LEFT JOIN tamper      t ON t.meter_id    = m.meter_id
LEFT JOIN outage_local ol ON ol.meter_id = m.meter_id
QUALIFY ntl_flag = 'INVESTIGATE'
ORDER BY pct_drop DESC NULLS LAST;
