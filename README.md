# Azure Bike Share Data Warehouse

A dimensional warehouse for bike-share trip and revenue analytics, built on Azure Data Lake Storage Gen2 and queried through a Synapse **serverless** SQL pool. Every table is an external table defined over files in the lake — there is no dedicated SQL pool, and no data is copied into a managed database.

The model is a galaxy schema: two fact tables (`trip_fact`, `payment_fact`) sharing conformed dimensions (`dim_date`, `dim_rider`, `dim_station`).

![Schema](images/final_star_schema.png)

---

## 1. Architecture

Data moves through two zones inside the `data` container of the storage account, addressed via `abfss://`.

**`landing/`** holds the raw CSV extracts from the operational system — `public.rider.csv`, `public.trip.csv`, `public.station.csv`, `public.payment.csv`. Four staging external tables are declared directly over these files with explicit column types. Nothing is transformed at this stage; the staging layer exists so the raw files can be queried with SQL types attached.

**`curated/`** holds the dimensional model. Four of the five objects are built with `CREATE EXTERNAL TABLE AS SELECT` (CETAS): the statement reads from staging, applies the transformation, and writes the result back into the lake as new files under `curated/<table_name>/`. The table definition and the physical output are created in the same step. `dim_date` is the exception and is loaded from a pre-generated file instead (§4).

---

## 2. Repository layout

```
sql/                       curated-layer DDL (CETAS)
  dim_date.sql
  dim_rider.sql
  dim_station.sql
  trip_fact.sql
  payment_fact.sql
proofs/                    staging-layer DDL and execution evidence
  rider_staging.txt        file format + data source + staging table
  trip_staging.txt
  station_staging.txt
  payment_staging.txt
  load_proof.png
images/
  final_star_schema.png    ERD
  proof_of_extract.png
docs/
  Bike_Share_Data_Warehouse_Project.pdf
  Acknowledgements.txt
```

The staging DDL lives under `proofs/` alongside the screenshots that show it running.

---

## 3. Data model

### 3.1 Fact tables

#### `trip_fact`

**Grain:** one row per completed trip where the rider's birth date and both trip timestamps are present. The build inner-joins `rider_staging` to derive rider age, and filters on `birthday`, `start_at`, and `ended_at` all being non-null, so trips belonging to riders with an unknown birth date or missing timestamps are not represented. Trip counts here are therefore lower than the raw trip extract.

| Column | Type | Notes |
|---|---|---|
| `trip_id` | nvarchar | business key from source |
| `rider_key` | bigint | → `dim_rider.rider_id` |
| `start_date_key` | datetime2(0) | trip start timestamp |
| `end_date_key` | datetime2(0) | trip end timestamp |
| `start_station_key` | nvarchar | → `dim_station.station_id` |
| `end_station_key` | nvarchar | → `dim_station.station_id` |
| `rider_age_at_trip` | int | derived; whole years at trip start, adjusted for whether the birthday had passed |
| `trip_duration_min` | int | derived; minute difference between start and end |
| `ride_type` | nvarchar | `rideable_type` from source |

`trip_duration_min` is the additive measure. `rider_age_at_trip` is a point-in-time attribute kept in the fact because it changes between one trip and the next. `ride_type` is a degenerate attribute carried on the fact rather than split into its own dimension, given it has a handful of values and no other properties.

#### `payment_fact`

**Grain:** one row per payment transaction.

| Column | Type | Notes |
|---|---|---|
| `payment_id` | bigint | business key from source |
| `rider_key` | bigint | → `dim_rider.rider_id` |
| `payment_date_key` | datetime2(0) | payment timestamp |
| `amount` | float | measure |

### 3.2 Dimensions

#### `dim_rider`

| Column | Type | Notes |
|---|---|---|
| `rider_id` | bigint | |
| `first_name` | nvarchar | from `first` |
| `last_name` | nvarchar | from `last` |
| `address` | nvarchar | |
| `birth_date` | datetime2(0) | from `birthday` |
| `is_member` | bit | |
| `membership_start_date` | datetime2(0) | from `account_start_date` |
| `membership_end_date` | datetime2(0) | from `account_end_date` |
| `is_active_member` | int | derived; 1 when the rider is a member and has no end date |

The source column names are renamed in the CETAS so the curated layer reads consistently — `first`/`last` in particular are reserved-word-adjacent and unclear as column names.

#### `dim_station`

| Column | Type |
|---|---|
| `station_id` | nvarchar |
| `name` | nvarchar |
| `latitude` | float |
| `longitude` | float |

Latitude and longitude support location-based analysis of start and end points.

#### `dim_date`

Declared with an explicit column list rather than derived from a source table: `date_key` (int, YYYYMMDD), `full_date` (date), `day_of_week_number`, `day_of_week_name`, `day_of_month`, `day_of_year`, `week_of_year`, `month_number`, `month_name`, `quarter_number`, `quarter_name`, `year`, `year_month`, `year_quarter`, `is_weekday_flag`, `is_weekend_flag`.

---

## 4. Why `dim_date` is loaded from a file

A serverless SQL pool has no way to generate a calendar table in place. Recursive CTEs are unsupported, and CETAS can only write out the result of a query over existing data, so there is nothing to generate rows from. The date range was built externally, written to `curated/dim_date.csv`, and exposed with a plain `CREATE EXTERNAL TABLE` and a full column list — the one object in the curated layer that is declared over a file rather than produced by a transformation.

---

## 5. Running this in a fresh environment

This needs an ADLS Gen2 account with a `data` container, a Synapse workspace with a serverless SQL pool, and the four source CSVs placed in `landing/`.

The files in `proofs/` create the delimited-text file format, the external data source pointing at the container, and the four staging tables. The scripts in `sql/` then reference a second external data source, `curated_data_source`, scoped to the curated path; that definition is not checked into this repository and has to be created in the workspace first. `dim_date.csv` also has to be placed in `curated/` before `sql/dim_date.sql` will resolve.

After that the five scripts in `sql/` can run in any order among the dimensions, since each fact reads from staging rather than from the dimension tables.

---

## 6. Design notes and scope

**Date joins require a conversion.** `dim_date.date_key` is an integer in YYYYMMDD form, while the date columns on both facts hold the original `datetime2(0)` values from source. Joining a fact to `dim_date` means converting the timestamp to its YYYYMMDD integer form in the query. Keeping the raw timestamp on the fact preserves time-of-day, which an integer date key discards.

**Keys are natural, not surrogate.** Columns suffixed `_key` carry the source system's own identifiers rather than warehouse-generated integers. The source keys are stable and unique, and the dataset is a fixed extract rather than a running feed, so the indirection of a surrogate key layer was not introduced.

**No slowly changing dimensions.** `dim_rider` and `dim_station` are current-state snapshots. A rider's membership status or address reflects the extract, not the state at the time of any given trip. `rider_age_at_trip` is the one historical attribute preserved, and it is stored on the fact for that reason.

**Scope.** This covers modeling and the load into the curated layer. There is no orchestration, no incremental refresh, and no BI layer on top.

---

## 7. Acknowledgements

Google Gemini was used for LaTeX formatting and refinement of the submission report in `docs/`. Schema design and analytical decisions are the author's own. See `docs/Acknowledgements.txt`.