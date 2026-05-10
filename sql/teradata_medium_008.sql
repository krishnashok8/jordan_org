-- Medium 008: SCD2 MERGE for dim_customer
MERGE INTO dim_customer AS t
USING (
    SELECT  c.customer_id, c.account_no, c.first_name, c.last_name,
            c.email, c.phone, c.rate_class, c.status,
            CURRENT_DATE AS eff_dt
    FROM    customer c
    WHERE   c.last_modified_ts >= CURRENT_TIMESTAMP - INTERVAL '1' DAY
) AS s
ON (t.customer_id = s.customer_id AND t.is_current = 1)
WHEN MATCHED AND (t.rate_class <> s.rate_class OR t.status <> s.status) THEN
    UPDATE SET t.is_current = 0, t.end_dt = s.eff_dt - 1;

INSERT INTO dim_customer (customer_id, account_no, first_name, last_name, email,
                          phone, rate_class, status, start_dt, end_dt, is_current)
SELECT c.customer_id, c.account_no, c.first_name, c.last_name, c.email,
       c.phone, c.rate_class, c.status, CURRENT_DATE, DATE '9999-12-31', 1
FROM   customer c
WHERE  NOT EXISTS (SELECT 1 FROM dim_customer d
                   WHERE d.customer_id = c.customer_id AND d.is_current = 1);
