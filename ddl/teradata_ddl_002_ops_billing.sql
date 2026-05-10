-- Operations + billing + DR + dim tables

CREATE MULTISET TABLE outage_ticket (
    ticket_id        BIGINT NOT NULL,
    feeder_code      VARCHAR(20) NOT NULL,
    opened_ts        TIMESTAMP(0) NOT NULL,
    resolved_ts      TIMESTAMP(0),
    status           VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    meter_count      INTEGER,
    weather_severity INTEGER
)
PRIMARY INDEX (ticket_id)
PARTITION BY RANGE_N(opened_ts BETWEEN TIMESTAMP '2024-01-01 00:00:00'
                     AND       TIMESTAMP '2027-12-31 23:59:59'
                     EACH INTERVAL '1' MONTH);

CREATE MULTISET TABLE tampering_event (
    event_id    BIGINT NOT NULL,
    meter_id    VARCHAR(40) NOT NULL,
    event_type  VARCHAR(40) NOT NULL,
    event_ts    TIMESTAMP(0) NOT NULL,
    severity    VARCHAR(10),
    notes       VARCHAR(400)
)
PRIMARY INDEX (meter_id);

CREATE MULTISET TABLE invoice (
    invoice_id      BIGINT NOT NULL,
    meter_id        VARCHAR(40) NOT NULL,
    customer_id     BIGINT NOT NULL,
    rate_class      VARCHAR(20),
    bill_dt         DATE NOT NULL,
    period_start    DATE NOT NULL,
    period_end      DATE NOT NULL,
    consumption_kwh DECIMAL(14,4),
    amount_due      DECIMAL(12,2),
    status          VARCHAR(20)
)
PRIMARY INDEX (invoice_id);

CREATE MULTISET TABLE dr_event (
    dr_event_id   BIGINT NOT NULL,
    program_code  VARCHAR(20) NOT NULL,
    event_start   TIMESTAMP(0) NOT NULL,
    event_end     TIMESTAMP(0) NOT NULL,
    target_mw     DECIMAL(9,2)
)
PRIMARY INDEX (dr_event_id);

CREATE MULTISET TABLE dr_enrollment (
    enrollment_id BIGINT NOT NULL,
    meter_id      VARCHAR(40) NOT NULL,
    program_code  VARCHAR(20) NOT NULL,
    enrolled_dt   DATE
)
PRIMARY INDEX (meter_id);

CREATE MULTISET TABLE substation_hourly_kw (
    substation_code VARCHAR(20) NOT NULL,
    bucket_hr       TIMESTAMP(0) NOT NULL,
    kw_hr           DECIMAL(15,4) NOT NULL
)
PRIMARY INDEX (substation_code, bucket_hr);

CREATE MULTISET TABLE forecast_load (
    substation_code VARCHAR(20) NOT NULL,
    forecast_dt     DATE NOT NULL DEFAULT CURRENT_DATE,
    forecast_ts     TIMESTAMP(0) NOT NULL,
    kw_hat          DECIMAL(15,4) NOT NULL,
    kw_low          DECIMAL(15,4),
    kw_high         DECIMAL(15,4)
)
PRIMARY INDEX (substation_code, forecast_ts);

CREATE MULTISET TABLE dim_customer (
    customer_id   BIGINT NOT NULL,
    account_no    VARCHAR(30) NOT NULL,
    first_name    VARCHAR(60),
    last_name     VARCHAR(60),
    email         VARCHAR(120),
    phone         VARCHAR(20),
    rate_class    VARCHAR(20),
    status        VARCHAR(20),
    start_dt      DATE NOT NULL,
    end_dt        DATE NOT NULL,
    is_current    BYTEINT NOT NULL
)
PRIMARY INDEX (customer_id);

CREATE MULTISET TABLE tou_rate (
    rate_class VARCHAR(20) NOT NULL,
    period     VARCHAR(10) NOT NULL,
    start_hr   INTEGER NOT NULL,
    end_hr     INTEGER NOT NULL,
    rate       DECIMAL(8,5) NOT NULL
)
PRIMARY INDEX (rate_class);
