CREATE EXTERNAL TABLE dbo.dim_rider
WITH (
    LOCATION = 'dim_rider/',
    DATA_SOURCE = curated_data_source,
    FILE_FORMAT = SynapseDelimitedTextFormat
)
AS
SELECT
    rider_id,
    first as first_name,
    last as last_name,
    address, 
    birthday as birth_date,
    is_member, 
    account_start_date as membership_start_date,
    account_end_date as membership_end_date,
    CASE 
        WHEN account_end_date IS NULL AND is_member = CAST(1 AS BIT) THEN 1 
        ELSE 0
        END AS is_active_member
FROM dbo.rider_staging
