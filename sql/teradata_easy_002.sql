-- Easy 002: meters with no AMI read in 24h
SELECT  m.meter_id, m.serial_no, m.last_seen_ts
FROM    meter m
WHERE   m.is_active = 1
  AND   m.last_seen_ts < CURRENT_TIMESTAMP - INTERVAL '24' HOUR
ORDER BY m.last_seen_ts;
