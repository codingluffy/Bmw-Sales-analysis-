# 📖 Data Dictionary — BMW Sales Dataset (2010–2024)

**File:** `BMW_sales_data_2010-2024.csv`
**Rows:** 50,000 | **Columns:** 11

---

## Raw Dataset Columns

| Column                 | Data Type | Range / Values                              | Description |
|------------------------|-----------|---------------------------------------------|-------------|
| `Model`                | String    | 3 Series, 5 Series, 7 Series, X1, X3, X5, X6, M3, M5, i3, i8 | BMW model name |
| `Year`                 | Integer   | 2010 – 2024                                 | Year of the sales record |
| `Region`               | String    | Asia, Europe, North America, South America, Middle East, Africa | Geographic market |
| `Color`                | String    | Red, Blue, Black, Silver, White, Grey       | Vehicle colour |
| `Fuel_Type`            | String    | Petrol, Diesel, Hybrid, Electric            | Fuel / powertrain type |
| `Transmission`         | String    | Manual, Automatic                           | Transmission type |
| `Engine_Size_L`        | Decimal   | 1.5 – 5.0                                   | Engine displacement in litres |
| `Mileage_KM`           | Integer   | 3 – 199,996                                 | Vehicle mileage in kilometres |
| `Price_USD`            | Integer   | 30,000 – 119,998                            | Vehicle price in USD |
| `Sales_Volume`         | Integer   | 100 – 9,999                                 | Number of units sold in this record |
| `Sales_Classification` | String    | High, Low                                   | Binary sales performance label |

---

## Derived / Computed Columns (added in database)

| Column          | Source               | Description |
|-----------------|----------------------|-------------|
| `revenue_usd`   | `price_usd × sales_volume` | Total revenue generated (GENERATED STORED column) |
| `text_len`      | `len(text)`          | Character count of tweet text (EDA notebook only) |

---

## Dimension Table Mappings

| Dimension Table    | Source Column  | Key Column     |
|--------------------|---------------|----------------|
| `dim_model`        | `Model`        | `model_id`     |
| `dim_region`       | `Region`       | `region_id`    |
| `dim_color`        | `Color`        | `color_id`     |
| `dim_fuel`         | `Fuel_Type`    | `fuel_id`      |
| `dim_transmission` | `Transmission` | `transmission_id` |

---

## Notes

- All string columns in the raw CSV were trimmed of whitespace before loading into dimension tables
- `Engine_Size_L` rounded to 2 decimal places (DECIMAL(4,2))
- `Sales_Classification` stored as ENUM('High','Low') in the fact table for data integrity
- No missing or null values exist in the raw dataset
