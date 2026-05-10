-- Easy 004: invoice volume yesterday
SELECT  rate_class,
        COUNT(*)            AS invoices,
        SUM(amount_due)     AS amount_due,
        AVG(consumption_kwh) AS avg_kwh
FROM    invoice
WHERE   bill_dt = CURRENT_DATE - 1
GROUP BY rate_class
ORDER BY amount_due DESC;
