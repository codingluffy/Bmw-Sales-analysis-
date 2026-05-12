# 🚗 BMW Sales Data (2010–2024) — End-to-End MySQL Project

![MySQL](https://img.shields.io/badge/MySQL-8.0+-4479A1?logo=mysql&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-Advanced-orange)
![Records](https://img.shields.io/badge/Records-50%2C000-blueviolet)
![License](https://img.shields.io/badge/License-MIT-green)

> A production-style, end-to-end MySQL project built on 50,000 BMW sales records (2010–2024). Covers schema design, ETL, data quality, KPI queries, views, stored procedures, UDFs, triggers, and advanced window-function analytics.

---

## 📁 Project Structure

```
bmw-sales-sql/
│
├── BMW_sales_data_2010-2024.csv     # Raw dataset (50,000 records)
│
├── sql/
│   └── bmw_sales_project.sql        # Full SQL project (13 sections)
│
├── reports/
│   ├── Project_Report.md            # Business findings & SQL design notes
│   ├── data_dictionary.md           # Column descriptions
│   └── schema_design.md             # Star schema ERD description
│
└── README.md
```

---

## 📋 Dataset Overview

| Attribute       | Details                                              |
|-----------------|------------------------------------------------------|
| **Records**     | 50,000 rows                                          |
| **Columns**     | 11                                                   |
| **Period**      | 2010 – 2024                                          |
| **Models**      | 3 Series, 5 Series, 7 Series, X1, X3, X5, X6, M3, M5, i3, i8 |
| **Regions**     | Asia, Europe, North America, South America, Middle East, Africa |
| **Fuel Types**  | Petrol, Diesel, Hybrid, Electric                     |
| **Missing Data**| None                                                 |

---

## 🗄️ Database Schema (Star Schema)

```
                    ┌─────────────┐
                    │  dim_model  │
                    └──────┬──────┘
                           │
┌──────────────┐    ┌──────┴──────┐    ┌──────────────────┐
│  dim_region  ├────┤  fact_sales ├────┤  dim_fuel        │
└──────────────┘    └──────┬──────┘    └──────────────────┘
                           │
         ┌─────────────────┼─────────────────┐
         │                 │                 │
  ┌──────┴──────┐  ┌───────┴──────┐  ┌──────┴───────────┐
  │  dim_color  │  │ dim_transmit │  │   audit_log      │
  └─────────────┘  └──────────────┘  └──────────────────┘
```

**Fact table computed column:** `revenue_usd = price_usd × sales_volume` (GENERATED STORED)

---

## 🧩 Project Sections

| # | Section | Highlights |
|---|---------|------------|
| 1 | Database Setup | `CREATE DATABASE`, charset, collation |
| 2 | Raw Staging Table | `LOAD DATA LOCAL INFILE` |
| 3 | Star Schema | 5 dimension tables + fact table with FK constraints |
| 4 | Indexes | Composite & single-column indexes for performance |
| 5 | Data Quality | Null checks, price sanity, duplicate detection |
| 6 | KPI Queries | 10 business queries (revenue, volume, region, model) |
| 7 | Views | 4 reusable views for reporting layer |
| 8 | User-Defined Functions | `fn_revenue_tier()`, `fn_mileage_category()` |
| 9 | Stored Procedures | `sp_sales_report()`, `sp_yoy_growth()`, `sp_top_models()` |
| 10 | Triggers & Audit Log | Auto-logs INSERT and DELETE events |
| 11 | Window Functions | Running totals, rank, moving avg, NTILE, LAG, market share |
| 12 | Business Insights | EV adoption, price trends, high-sales analysis |
| 13 | Validation Report | Row counts across all tables |

---

## 🚀 How to Run

### Prerequisites
- MySQL 8.0+
- `LOCAL INFILE` enabled: add `local_infile=1` to `my.cnf` or pass `--local-infile=1` flag

```bash
# Connect to MySQL
mysql -u root -p --local-infile=1

# Run the project
source /path/to/bmw-sales-sql/sql/bmw_sales_project.sql
```

Or import via MySQL Workbench:
1. Open Workbench → File → Run SQL Script
2. Select `sql/bmw_sales_project.sql`
3. Update the CSV path in Section 2 before running

> **Important:** Update the file path in `LOAD DATA LOCAL INFILE '/path/to/BMW_sales_data_2010-2024.csv'` to match your local path.

---

## 📊 Key Business Insights

- **X5 and 5 Series** consistently rank as top revenue generators across all regions
- **Europe and Asia** are the largest markets by sales volume
- **Electric vehicle share** has grown from near 0% in 2010 to a measurable percentage by 2024
- **Automatic transmission** outsells Manual across all fuel types
- **Black and White** are the most popular colors globally
- Revenue classification splits nearly 50/50 between High and Low categories

---

## 🛠 Tech Stack

- **MySQL 8.0** — relational database engine
- **SQL** — DDL, DML, DCL, window functions, stored routines
- **Star Schema** — dimensional modelling for analytics

---

## 📄 License

This project is licensed under the MIT License.
