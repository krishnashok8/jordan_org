-- Utility / metering core schema (Teradata 17)

CREATE MULTISET TABLE customer (
    customer_id      BIGINT NOT NULL,
    account_no       VARCHAR(30) NOT NULL,
    first_name       VARCHAR(60),
    last_name        VARCHAR(60),
    email            VARCHAR(120),
    phone            VARCHAR(20),
    rate_class       VARCHAR(20) NOT NULL,
    status           VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    created_ts       TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP,
    last_modified_ts TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP
)
PRIMARY INDEX (customer_id);

CREATE MULTISET TABLE premise (
    premise_id     BIGINT NOT NULL,
    address_line   VARCHAR(200) NOT NULL,
    city           VARCHAR(60),
    state_code     CHAR(2),
    zip            VARCHAR(10),
    region_code    VARCHAR(10),
    feeder_code    VARCHAR(20),
    geocode_lat    DECIMAL(9,6),
    geocode_lon    DECIMAL(9,6)
)
PRIMARY INDEX (premise_id);

CREATE MULTISET TABLE customer_premise (
    customer_id  BIGINT NOT NULL,
    premise_id   BIGINT NOT NULL,
    start_dt     DATE   NOT NULL,
    end_dt       DATE,
    is_current   BYTEINT NOT NULL DEFAULT 1
)
PRIMARY INDEX (customer_id, premise_id);

CREATE MULTISET TABLE meter (
    meter_id        VARCHAR(40) NOT NULL,
    serial_no       VARCHAR(40) NOT NULL,
    model           VARCHAR(40),
    hes_device_id   VARCHAR(60),
    premise_id      BIGINT NOT NULL,
    feeder_id       BIGINT,
    feeder_code     VARCHAR(20),
    install_dt      DATE,
    is_active       BYTEINT NOT NULL DEFAULT 1,
    last_seen_ts    TIMESTAMP(0)
)
PRIMARY INDEX (meter_id);

CREATE MULTISET TABLE service_point (
    service_point_id BIGINT NOT NULL,
    meter_id         VARCHAR(40) NOT NULL,
    premise_id       BIGINT NOT NULL,
    region_code      VARCHAR(10) NOT NULL,
    service_class    VARCHAR(20) NOT NULL,
    status           VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
)
PRIMARY INDEX (service_point_id);

CREATE MULTISET TABLE substation (
    substation_id    BIGINT NOT NULL,
    substation_code  VARCHAR(20) NOT NULL,
    region_code      VARCHAR(10),
    nameplate_mva    DECIMAL(9,2)
)
PRIMARY INDEX (substation_id);

CREATE MULTISET TABLE feeder (
    feeder_id         BIGINT NOT NULL,
    feeder_code       VARCHAR(20) NOT NULL,
    substation_id     BIGINT NOT NULL,
    is_urban          BYTEINT NOT NULL DEFAULT 1,
    feeder_age_yrs    INTEGER,
    last_inspect_yrs  INTEGER
)
PRIMARY INDEX (feeder_id);

-- AMI read partitioned by read_ts (monthly)
CREATE MULTISET TABLE ami_read (
    meter_id      VARCHAR(40) NOT NULL,
    read_ts       TIMESTAMP(0) NOT NULL,
    kwh           DECIMAL(12,4),
    kw            DECIMAL(12,4),
    quality_flag  VARCHAR(10),
    loaded_ts     TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP
)
PRIMARY INDEX (meter_id, read_ts)
PARTITION BY RANGE_N(read_ts BETWEEN TIMESTAMP '2024-01-01 00:00:00'
                     AND       TIMESTAMP '2027-12-31 23:59:59'
                     EACH INTERVAL '1' MONTH);
