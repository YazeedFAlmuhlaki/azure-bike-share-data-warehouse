CREATE EXTERNAL TABLE dbo.trip_fact
WITH (
    LOCATION = 'trip_fact/',
    DATA_SOURCE = curated_data_source,
    FILE_FORMAT = SynapseDelimitedTextFormat
)
AS
SELECT 
    t.trip_id,
    r.rider_id as rider_key,
    t.start_at as start_date_key,
    t.ended_at as end_date_key,
    t.start_station_id as start_station_key,
    t.end_station_id as end_station_key,
    DATEDIFF(YEAR, r.birthday, t.start_at) 
        - CASE 
            WHEN DATEADD(YEAR, DATEDIFF(YEAR, r.birthday, t.start_at), r.birthday) > t.start_at 
            THEN 1 ELSE 0 
          END AS rider_age_at_trip,
    DATEDIFF(MINUTE, t.start_at, t.ended_at) AS trip_duration_min,
    rideable_type as ride_type
FROM dbo.trip_staging t
JOIN dbo.rider_staging r
    ON t.rider_id = r.rider_id
WHERE r.birthday IS NOT NULL 
  AND t.start_at IS NOT NULL 
  AND t.ended_at IS NOT NULL;
