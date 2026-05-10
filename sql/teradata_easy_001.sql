-- Easy 001: active service points by region
SELECT  region_code,
        service_class,
        COUNT(*) AS active_meters
FROM    service_point
WHERE   status = 'ACTIVE'
GROUP BY region_code, service_class
ORDER BY active_meters DESC;
