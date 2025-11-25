CREATE EXTERNAL TABLE dbo.dim_station
WITH (
    LOCATION = 'dim_station/',
    DATA_SOURCE = curated_data_source,
    FILE_FORMAT = SynapseDelimitedTextFormat
)
AS
SELECT 
    station_id,
    name, 
    latitude, 
    longitude
FROM dbo.station_staging;
