-- Medium 006 (schema-driven): premise → customer → meter → AMI usage 30d
SELECT  c.customer_id,
        c.account_no,
        p.premise_id,
        p.address_line,
        m.meter_id,
        m.serial_no,
        SUM(a.kwh)                AS kwh_30d,
        MAX(a.kw)                 AS peak_kw,
        COUNT(DISTINCT CAST(a.read_ts AS DATE)) AS days_with_data
FROM    customer        c
JOIN    customer_premise cp ON cp.customer_id = c.customer_id AND cp.is_current = 1
JOIN    premise         p   ON p.premise_id   = cp.premise_id
JOIN    meter           m   ON m.premise_id   = p.premise_id
LEFT JOIN ami_read      a   ON a.meter_id     = m.meter_id
                            AND a.read_ts >= CURRENT_TIMESTAMP - INTERVAL '30' DAY
WHERE   c.status = 'ACTIVE'
  AND   m.is_active = 1
GROUP BY c.customer_id, c.account_no, p.premise_id, p.address_line, m.meter_id, m.serial_no
HAVING days_with_data >= 25
ORDER BY kwh_30d DESC;
