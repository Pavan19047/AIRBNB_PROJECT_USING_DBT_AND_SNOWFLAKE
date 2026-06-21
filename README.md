# 🏠 Airbnb Analytics — dbt + Snowflake Data Platform

> A production-grade, layered data transformation project built with **dbt-core** on **Snowflake**, modelling Airbnb listings, hosts, and bookings from raw staging data all the way to business-ready Gold analytics tables.

---

## 📐 Architecture Overview

This project follows a **Medallion Architecture** (Bronze → Silver → Gold), implemented entirely with dbt models, macros, snapshots, seeds, and custom tests.

```
AIRBNB (Snowflake Database)
│
├── STAGING          ← Raw source tables (Listings, Bookings, Hosts)
│
├── BRONZE           ← Incremental ingestion layer (1:1 with source, no transforms)
│   ├── bronze_listings
│   ├── bronze_bookings
│   └── bronze_hosts
│
├── SILVER           ← Cleaned & enriched layer (business logic, derived fields)
│   ├── silver_listings   (price category tagging, host linkage)
│   ├── silver_bookings   (total booking amount calculation)
│   └── silver_hosts      (response rate quality banding)
│
└── GOLD             ← Business-ready analytical layer
    ├── obt               (One Big Table — denormalized join of all silver tables)
    ├── fact              (Fact table joining OBT with SCD2 dimensions)
    ├── DIM_LISTINGS      (SCD Type 2 Snapshot)
    ├── DIM_HOSTS         (SCD Type 2 Snapshot)
    └── DIM_BOOKINGS      (SCD Type 2 Snapshot)
```

---

## 🗂️ Project Structure

```
airbnb/
├── models/
│   ├── sources/
│   │   └── sources.yml          # Source definitions (STAGING schema)
│   ├── bronze/                  # Raw ingestion models (incremental)
│   ├── silver/                  # Cleaned & transformed models (incremental)
│   └── gold/
│       ├── obt.sql              # One Big Table (Jinja loop-driven joins)
│       ├── fact.sql             # Fact table with dimension joins
│       └── ephemeral/           # Ephemeral CTEs for snapshot inputs
│           ├── listings.sql
│           ├── bookings.sql
│           └── hosts.sql
├── macros/
│   ├── multiply.sql             # Precision multiplication helper
│   ├── tag.sql                  # Price category tagger (low/medium/high/very high)
│   ├── trimmer.sql              # String trimming/uppercasing utility
│   └── generate_schema_name.sql # Custom schema name override
├── snapshots/
│   ├── dim_listings.yml         # SCD2 snapshot on listings
│   ├── dim_hosts.yml            # SCD2 snapshot on hosts
│   └── dim_bookings.yml         # SCD2 snapshot on bookings
├── seeds/
│   ├── raw_customers.csv
│   ├── raw_items.csv
│   ├── raw_orders.csv
│   ├── raw_products.csv
│   ├── raw_stores.csv
│   └── raw_supplies.csv
├── analyses/
│   ├── explore.sql
│   ├── loops.sql                # Jinja for-loop example
│   └── if_else.sql              # Jinja if/else example
├── tests/
│   └── source_tests.sql         # Custom singular test on source data
├── packages.yml                 # dbt-utils dependency
└── dbt_project.yml
```

---

## ⚙️ Tech Stack

| Tool | Purpose |
|---|---|
| **dbt-core / dbt-fusion** | Data transformation & orchestration |
| **Snowflake** | Cloud data warehouse |
| **dbt-utils** | Helper macros (`>=1.3.0`) |
| **Jinja2** | Templating for dynamic SQL generation |
| **Python 3.12 + uv** | Environment & dependency management |

---

## 🔑 Key Features

### 🔄 Incremental Models
Bronze and Silver models use **incremental materialisation** to efficiently process only new records on each run, using `CREATED_AT` as the watermark column.

```sql
{%if is_incremental()%}
    WHERE CREATED_AT > (SELECT COALESCE(MAX(CREATED_AT),'1900-01-01') FROM {{this}})
{%endif%}
```

### 🧩 Dynamic SQL with Jinja
The `obt.sql` and `fact.sql` Gold models use **Jinja dictionaries and for-loops** to dynamically construct multi-table joins without repeating boilerplate SQL — making the pipeline easy to extend.

### 🏷️ Custom Macros
- **`tag(col)`** — Classifies a price column into `low / medium / high / very high` buckets using a CASE statement.
- **`multiply(x, y, precision)`** — Calculates `TOTAL_BOOKING_AMOUNT = NIGHTS_BOOKED * BOOKING_AMOUNT` with configurable precision.
- **`generate_schema_name`** — Overrides dbt's default schema naming to write models to their configured schema directly (without prefixing the target schema).

### 📸 SCD Type 2 Snapshots
Slowly Changing Dimension tables for `DIM_LISTINGS`, `DIM_HOSTS`, and `DIM_BOOKINGS` capture full historical changes with `dbt_valid_from` / `dbt_valid_to` columns. Open-ended records use `9999-12-31` as the sentinel end date.

### 🧪 Custom Tests
A singular test in `tests/source_tests.sql` validates source data quality at the `STAGING.BOOKINGS` level with `severity: error`.

---

## 🚀 Getting Started

### Prerequisites
- Snowflake account with a `STAGING` schema containing `LISTINGS`, `BOOKINGS`, and `HOSTS` tables
- Python 3.12+
- [`uv`](https://docs.astral.sh/uv/) package manager

### Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd AIRBNB

# Create and activate virtual environment
uv venv
source .venv/bin/activate

# Install dbt
uv pip install dbt-snowflake

# Configure your Snowflake connection
cp airbnb/profiles.yml.example ~/.dbt/profiles.yml
# Edit profiles.yml with your Snowflake credentials

# Navigate to the dbt project
cd airbnb

# Install dbt packages
dbt deps

# Seed reference data
dbt seed

# Run all models
dbt run

# Run snapshots
dbt snapshot

# Execute tests
dbt test
```

### Full build (recommended for first run)

```bash
dbt build --full-refresh
dbt snapshot
```

---

## 📊 Data Model

### Bronze Layer
| Model | Source | Materialisation |
|---|---|---|
| `bronze_listings` | `STAGING.LISTINGS` | Incremental |
| `bronze_bookings` | `STAGING.BOOKINGS` | Incremental |
| `bronze_hosts` | `STAGING.HOSTS` | Incremental |

### Silver Layer
| Model | Key Transformations | Materialisation |
|---|---|---|
| `silver_listings` | Price category tagging via `tag()` macro | Incremental |
| `silver_bookings` | `TOTAL_BOOKING_AMOUNT` via `multiply()` macro | Incremental |
| `silver_hosts` | Response rate quality banding (CASE) | Incremental |

### Gold Layer
| Model | Description | Materialisation |
|---|---|---|
| `obt` | One Big Table joining all 3 silver models | Table |
| `fact` | Fact table joining OBT with SCD2 dims | Table |
| `DIM_LISTINGS` | SCD2 snapshot of listing attributes | Snapshot |
| `DIM_HOSTS` | SCD2 snapshot of host attributes | Snapshot |
| `DIM_BOOKINGS` | SCD2 snapshot of booking history | Snapshot |

---

## 🛡️ Important Notes

- **`profiles.yml` is gitignored** — never commit your Snowflake credentials. Each developer should maintain their own `~/.dbt/profiles.yml`.
- When **adding new columns to incremental models**, always run with `--full-refresh` to rebuild the table schema:
  ```bash
  dbt run --select <model_name> --full-refresh
  ```
- **Snapshots ignore `--full-refresh`** by design (to protect historical data). To reset a snapshot, manually `DROP TABLE` it in Snowflake first, then re-run `dbt snapshot`.

---

## 👤 Author

**Pavan** — `PAVAN2004`  
Snowflake Account: `PWYBVQX-RA82457`

---

*Built with ❤️ using dbt + Snowflake*
