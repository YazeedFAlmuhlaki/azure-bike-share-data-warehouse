-- This table reads from: curated/dim_date.csv
-- File was manually uploaded to that location.

CREATE EXTERNAL TABLE dbo.dim_date (
    date_key INT,
    full_date DATE,
    day_of_week_number INT,
    day_of_week_name VARCHAR(20),
    day_of_month INT,
    day_of_year INT,
    week_of_year INT,
    month_number INT,
    month_name VARCHAR(20),
    quarter_number INT,
    quarter_name VARCHAR(10),
    year INT,
    year_month VARCHAR(7),
    year_quarter VARCHAR(10),
    is_weekday_flag BIT,
    is_weekend_flag BIT
)
WITH (
    LOCATION = 'dim_date.csv',
    DATA_SOURCE = curated_data_source,
    FILE_FORMAT = SynapseDelimitedTextFormat
);

-- NOTE:
-- This table was created using a pre-generated CSV file named dim_date.csv,
-- which was manually uploaded to Azure Data Lake at: /curated/dim_date.csv
-- Recursive CTE or CETAS generation is not supported in Serverless SQL,
-- so the file was prepared externally and loaded via CREATE EXTERNAL TABLE.