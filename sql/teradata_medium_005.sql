-- Medium 005: hourly demand profile per substation last 7 days, with 24h moving avg
SEL substation_code,
    bucket_hr,
    SUM(kw)                                            AS kw_hr,
    AVG(SUM(kw)) OVER (PARTITION BY substation_code
                       ORDER BY bucket_hr
                       ROWS BETWEEN 23 PRECEDING AND CURRENT ROW) AS kw_24h_ma
FROM (
    SELECT  s.substation_code,
            CAST(r.read_ts AS DATE) || ' ' || EXTRACT(HOUR FROM r.read_ts) AS bucket_hr,
            r.kw
    FROM    ami_read r
    JOIN    meter   m ON m.meter_id   = r.meter_id
    JOIN    feeder  f ON f.feeder_id  = m.feeder_id
    JOIN    substation s ON s.substation_id = f.substation_id
    WHERE   r.read_ts >= CURRENT_TIMESTAMP - INTERVAL '7' DAY
) x
GROUP BY substation_code, bucket_hr
QUALIFY ROW_NUMBER() OVER (PARTITION BY substation_code ORDER BY bucket_hr DESC) <= 168;
