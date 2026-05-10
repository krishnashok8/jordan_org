-- Easy 003: open outage tickets by feeder
SELECT  feeder_code,
        COUNT(*) AS open_tickets,
        MIN(opened_ts) AS oldest_ts
FROM    outage_ticket
WHERE   status IN ('OPEN','IN_PROGRESS')
GROUP BY feeder_code
ORDER BY open_tickets DESC;
