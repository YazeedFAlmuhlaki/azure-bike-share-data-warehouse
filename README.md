# Data Warehouse Schema Design: Bike Share Analytics

This repository contains the schema design and implementation scripts for a **Bike Share Analytics Data Warehouse**.  
The warehouse is modeled using a **Galaxy Schema (Fact Constellation)** that supports analytical reporting on two core business processes:

- **Bike trips** (usage analytics)
- **Payments** (revenue analytics)

The project is designed as an educational / portfolio example of dimensional modeling and star/galaxy schema design for a modern analytics environment (e.g., Azure Synapse Analytics or SQL Server).

---

## 1. Project Overview

A bike-sharing company generates large amounts of operational data:

- Trip records (who rode, when, from where to where, for how long)
- Rider/customer profiles
- Station locations
- Payment transactions

Operational (OLTP) systems are not optimized for complex analytical queries.  
This project defines a **dimensional data warehouse schema** to answer business questions such as:

- How many trips are taken per **day / week / month**?
- Which **stations** are the most and least used?
- What is the **average trip duration** for different **age groups** or **rider types**?
- What is the **revenue trend** over time, and which riders or stations contribute most?
- How do **usage patterns** vary by **day of week** or **season**?

The schema is implemented as a Galaxy Schema with separate fact tables for **trips** and **payments**, sharing **conformed dimensions**.

---

## 2. Data Model

### 2.1 Galaxy Schema Overview

The warehouse consists of:

- **Fact Tables**
  - `trip_fact` – bike usage & trip behavior
  - `payment_fact` – financial transactions & revenue

- **Conformed Dimensions**
  - `dim_date` – calendar attributes for all time-based analysis
  - `dim_rider` – rider demographics & attributes
  - `dim_station` – bike station metadata (location, name, etc.)

Both fact tables connect to the shared dimensions, forming a **Fact Constellation** that enables consistent analysis of trips and payments across the same business entities (date, rider, station).

The full ERD is included as:

- `images/final_star_schema.png`

---

### 2.2 Fact Tables

#### `trip_fact`

**Grain:**  
One row per **completed trip**.

**Typical content (conceptual):**

- **Keys**
  - `trip_id` (surrogate/business key)
  - `start_date_key`, `end_date_key` → `dim_date`
  - `rider_id` / `rider_key` → `dim_rider`
  - `start_station_id` / `start_station_key` → `dim_station`
  - `end_station_id` / `end_station_key` → `dim_station`

- **Measures / Attributes**
  - `trip_duration_min`
  - `rider_age_at_trip`
  - `ride_type` (e.g., classic, electric, docked)
  - Other trip-related attributes brought from curated/staging data

This table is designed to support questions like:

- What is the **average trip duration** by **age group** or **station**?
- How many trips occur per **hour / day / month**?
- Which **routes** (start → end station) are most popular?

---

#### `payment_fact`

**Grain:**  
One row per **payment transaction**.

**Typical content (conceptual):**

- **Keys**
  - `payment_id` (transaction identifier)
  - `rider_id` / `rider_key` → `dim_rider`
  - `payment_date_key` → `dim_date`

- **Measures / Attributes**
  - `amount`
  - `payment_method`
  - Optional discount, tax, or fee attributes (depending on source)

This table is used for revenue analytics:

- Total revenue per **time period**
- Revenue by **rider segments**
- Payment behavior over time

---

### 2.3 Dimension Tables

#### `dim_date`

Pre-populated calendar dimension used by **all** time-based analysis.

Typical attributes:

- `date_key` (surrogate key, e.g., `YYYYMMDD`)
- `full_date`
- `day_of_week_number`, `day_of_week_name`
- `day_of_month`, `day_of_year`
- `week_of_year`
- `month_number`, `month_name`
- `quarter_number`, `quarter_name`
- (Optionally) `is_weekend`, `is_holiday`, etc.

This enables flexible grouping and filtering by any calendar level.

---

#### `dim_rider`

Describes the **customer/rider**.

Typical attributes:

- `rider_id` (key)
- Demographics (e.g., birthday, gender, age group)
- Rider type (e.g., subscriber vs. casual)
- Other attributes depending on the source system

Used by both `trip_fact` and `payment_fact` to slice data by customer segments.

---

#### `dim_station`

Describes **bike stations**.

Typical attributes:

- `station_id` / `station_key`
- `station_name`
- `region` / `city`
- `latitude`, `longitude`
- Status or capacity-related attributes (if available)

Enables analysis of spatial and location-related patterns.



