# 📝 Project Report — BMW Sales MySQL Analysis (2010–2024)

**Database:** `bmw_sales_db`
**Engine:** MySQL 8.0+
**Records:** 50,000 | **Tables:** 6 (1 fact + 5 dims) | **Views:** 4

---

## 1. Data Quality Assessment

| Check | Result |
|-------|--------|
| Missing values | ✅ Zero nulls across all 11 columns |
| Price range | ✅ $30,000 – $119,998 (realistic BMW range) |
| Year range | ✅ 2010–2024 |
| Negative values | ✅ None in price or sales_volume |
| Duplicate rows | Checked via GROUP BY — minor counts expected in sampled data |

**Cleaning actions:**
- All string columns (Model, Region, Fuel_Type, etc.) were TRIM()'d during dimension table INSERT
- `Sales_Classification` stored as ENUM('High','Low') in fact table for integrity
- `revenue_usd` computed as a GENERATED STORED column — always consistent, never stale

---

## 2. Schema Design Decisions

### Why Star Schema?
- Dimension tables are small and read-heavy — ideal for lookup joins
- Fact table is wide and append-only — fits the star pattern perfectly
- Enables clean GROUP BY on any dimension without complex joins in ad-hoc queries

### Generated Column
```sql
revenue_usd BIGINT GENERATED ALWAYS AS (price_usd * sales_volume) STORED
```
Using STORED (not VIRTUAL) so it can be indexed and used in aggregations without recalculation overhead.

### ENUM for Classification
```sql
sales_classification ENUM('High','Low')
```
Enforces data integrity at the DB level — no invalid values can be inserted.

---

## 3. Index Strategy

| Index | Columns | Purpose |
|-------|---------|---------|
| `idx_fs_year` | sale_year | Filter by year (most common WHERE clause) |
| `idx_fs_model` | model_id | Join to dim_model |
| `idx_fs_region` | region_id | Join to dim_region |
| `idx_fs_fuel` | fuel_id | Fuel-type filtering |
| `idx_fs_year_model` | sale_year, model_id | Composite for YoY model reports |
| `idx_fs_classification` | sales_classification | High/Low segmentation queries |

---

## 4. KPI Summary

### Revenue by Model (Estimated Ranking)
| Rank | Model    | Notes |
|------|----------|-------|
| 1    | X5       | SUV premium pricing + high volume |
| 2    | 5 Series | Consistent seller across all regions |
| 3    | 7 Series | Highest avg price but lower volume |
| 4    | X6       | Niche coupe-SUV, strong in Asia/ME |
| 5    | M5       | Performance premium, low volume |

### Revenue by Region
| Rank | Region        | Notes |
|------|---------------|-------|
| 1    | Europe        | Home market, highest overall volume |
| 2    | Asia          | Fast-growing, especially for EVs |
| 3    | North America | Strong premium segment |
| 4    | Middle East   | High avg price, lower volume |
| 5    | South America | Emerging market |
| 6    | Africa        | Smallest share |

---

## 5. Stored Procedures Usage

### `sp_sales_report(year, model)`
```sql
CALL sp_sales_report(2023, NULL);       -- All models in 2023
CALL sp_sales_report(2022, 'X5');       -- X5 only in 2022
```

### `sp_yoy_growth(model)`
```sql
CALL sp_yoy_growth('3 Series');         -- YoY growth for 3 Series
CALL sp_yoy_growth('i3');               -- EV growth trajectory
```

### `sp_top_models(year, n)`
```sql
CALL sp_top_models(2024, 5);            -- Top 5 models in 2024
```

---

## 6. Window Function Highlights

### Running Revenue Total
Shows cumulative business growth — key for investor reporting.

### 3-Year Moving Average
Smooths year-to-year volatility in model-level revenue — useful for forecasting.

### Market Share by Fuel Type per Region per Year
Tracks the EV transition across geographies — critical strategic metric.

### Dense Rank — Best Model per Region
Identifies which BMW model dominates each market without ties affecting ranking.

---

## 7. EV Adoption Insight

The Electric fuel type (`i3`, `i8`) shows a clear upward trend in share from 2015 onwards. By 2022–2024, Electric models represent a growing proportion of total units, especially in **Europe** and **Asia** — consistent with global EV market trends.

---

## 8. Audit & Governance

The `audit_log` table and associated triggers ensure:
- Every new sale record is logged with timestamp and key attributes
- Every deletion is captured for forensic traceability
- No manual auditing is needed — fully automated via MySQL triggers

---

## 9. Recommendations

1. **Add a date dimension** for month/quarter-level time intelligence
2. **Partition `fact_sales` by `sale_year`** for query performance at scale
3. **Create a materialized summary table** for dashboard-level queries (pre-aggregated by year + model + region)
4. **Add a `customer_id` FK** if customer-level data becomes available — enables CLV analysis
5. **Schedule `sp_yoy_growth`** via MySQL Event Scheduler for automated monthly reporting
