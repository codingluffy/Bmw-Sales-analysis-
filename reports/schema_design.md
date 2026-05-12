# 🗄️ Schema Design — BMW Sales Star Schema

## Overview

The database follows a **Star Schema** — a single central fact table surrounded by denormalised dimension tables. This pattern is optimised for analytical (OLAP) workloads such as aggregations, GROUP BY, and window functions.

---

## Entity Relationship Diagram (Text)

```
┌─────────────────┐
│   dim_model     │
│─────────────────│
│ model_id   PK   │──────┐
│ model_name UNQ  │      │
└─────────────────┘      │
                         │
┌─────────────────┐      │      ┌─────────────────┐
│   dim_region    │      │      │   dim_fuel      │
│─────────────────│      │      │─────────────────│
│ region_id  PK   │──┐   │   ┌──│ fuel_id    PK   │
│ region_name UNQ │  │   │   │  │ fuel_type  UNQ  │
└─────────────────┘  │   │   │  └─────────────────┘
                     │   │   │
              ┌──────┴───┴───┴──────────────────┐
              │          fact_sales              │
              │──────────────────────────────────│
              │ sale_id          PK AUTO_INC     │
              │ model_id         FK → dim_model  │
              │ sale_year                        │
              │ region_id        FK → dim_region │
              │ color_id         FK → dim_color  │
              │ fuel_id          FK → dim_fuel   │
              │ transmission_id  FK → dim_trans  │
              │ engine_size_l                    │
              │ mileage_km                       │
              │ price_usd                        │
              │ sales_volume                     │
              │ sales_classification  ENUM       │
              │ revenue_usd      GENERATED STORED│
              └───────┬──────────────────┬───────┘
                      │                  │
       ┌──────────────┘                  └──────────────┐
       │                                                │
┌──────┴──────────┐                      ┌─────────────┴────┐
│   dim_color     │                      │ dim_transmission  │
│─────────────────│                      │──────────────────│
│ color_id   PK   │                      │ transmission_id PK│
│ color_name UNQ  │                      │ transmission_type │
└─────────────────┘                      └──────────────────┘

                          ┌──────────────┐
                          │  audit_log   │
                          │──────────────│
                          │ log_id   PK  │
                          │ action_type  │ ← INSERT / DELETE
                          │ sale_id      │
                          │ changed_at   │
                          │ note         │
                          └──────────────┘
                          Populated automatically
                          by AFTER INSERT / AFTER DELETE
                          triggers on fact_sales
```

---

## Table Specifications

### `fact_sales` (50,000 rows)

| Column | Type | Constraint |
|--------|------|------------|
| sale_id | INT UNSIGNED | PK, AUTO_INCREMENT |
| model_id | TINYINT UNSIGNED | FK → dim_model |
| sale_year | SMALLINT | NOT NULL |
| region_id | TINYINT UNSIGNED | FK → dim_region |
| color_id | TINYINT UNSIGNED | FK → dim_color |
| fuel_id | TINYINT UNSIGNED | FK → dim_fuel |
| transmission_id | TINYINT UNSIGNED | FK → dim_transmission |
| engine_size_l | DECIMAL(4,2) | NOT NULL |
| mileage_km | INT | NOT NULL |
| price_usd | INT | NOT NULL |
| sales_volume | INT | NOT NULL |
| sales_classification | ENUM('High','Low') | NOT NULL |
| revenue_usd | BIGINT | GENERATED ALWAYS AS (price_usd × sales_volume) STORED |

### Dimension Tables

| Table | Rows | Key Column |
|-------|------|------------|
| dim_model | 11 | model_name |
| dim_region | 6 | region_name |
| dim_color | 6 | color_name |
| dim_fuel | 4 | fuel_type |
| dim_transmission | 2 | transmission_type |

---

## Indexes

| Index Name | Table | Columns | Type |
|------------|-------|---------|------|
| PRIMARY | fact_sales | sale_id | Clustered |
| idx_fs_year | fact_sales | sale_year | B-Tree |
| idx_fs_model | fact_sales | model_id | B-Tree |
| idx_fs_region | fact_sales | region_id | B-Tree |
| idx_fs_fuel | fact_sales | fuel_id | B-Tree |
| idx_fs_year_model | fact_sales | sale_year, model_id | Composite B-Tree |
| idx_fs_classification | fact_sales | sales_classification | B-Tree |

---

## Design Rationale

**TINYINT UNSIGNED for FK columns** — dimension tables have < 256 rows each, so TINYINT (max 255) saves storage on the 50,000-row fact table.

**GENERATED STORED vs VIRTUAL** — STORED materialises the computed value on disk, enabling indexing and faster aggregation without recalculating on every read.

**ENUM for sales_classification** — enforces at DB level that only 'High' or 'Low' values are accepted, eliminating the need for application-level validation.

**Separate audit_log table** — decoupled from fact_sales so audit overhead doesn't slow down analytics queries.
