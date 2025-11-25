CREATE EXTERNAL TABLE dbo.payment_fact
WITH (
    LOCATION = 'payment_fact/',
    DATA_SOURCE = curated_data_source,
    FILE_FORMAT = SynapseDelimitedTextFormat
)
AS
SELECT
    payment_id,
    rider_id as rider_key, 
    date as payment_date_key, 
    amount
FROM dbo.payment_staging