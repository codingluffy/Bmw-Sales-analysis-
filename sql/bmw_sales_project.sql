-- ============================================================
--  BMW SALES DATA (2010–2024) — END-TO-END MySQL PROJECT
--  Dataset : 50,000 records | 11 columns
--  Covers  : Schema design, data load, cleaning, KPI queries,
--             views, stored procedures, functions, triggers,
--             indexes, and window-function analytics
-- ============================================================


-- ============================================================
-- SECTION 1 : DATABASE SETUP
-- ============================================================

DROP DATABASE IF EXISTS bmw_sales_db;
CREATE DATABASE bmw_sales_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE bmw_sales_db;


-- ============================================================
-- SECTION 2 : RAW STAGING TABLE
-- ============================================================

DROP TABLE IF EXISTS bmw_sales_raw;

CREATE TABLE bmw_sales_raw (
    Model                VARCHAR(50),
    Year                 SMALLINT,
    Region               VARCHAR(50),
    Color                VARCHAR(30),
    Fuel_Type            VARCHAR(20),
    Transmission         VARCHAR(20),
    Engine_Size_L        DECIMAL(4,2),
    Mileage_KM           INT,
    Price_USD            INT,
    Sales_Volume         INT,
    Sales_Classification VARCHAR(10)
);

-- ── Load CSV ──────────────────────────────────────────────────
-- Adjust the file path to wherever your CSV lives.
-- Run this in MySQL shell or Workbench with LOCAL INFILE enabled.
--
LOAD DATA LOCAL INFILE '/path/to/BMW_sales_data__2010-2024_.csv'
INTO TABLE bmw_sales_raw
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(Model, Year, Region, Color, Fuel_Type, Transmission,
 Engine_Size_L, Mileage_KM, Price_USD, Sales_Volume, Sales_Classification);


-- ============================================================
-- SECTION 3 : NORMALISED SCHEMA (STAR SCHEMA)
-- ============================================================

-- ── Dimension : Models ────────────────────────────────────────
DROP TABLE IF EXISTS dim_model;
CREATE TABLE dim_model (
    model_id   TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    model_name VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO dim_model (model_name)
SELECT DISTINCT TRIM(Model)
FROM bmw_sales_raw
ORDER BY Model;

-- ── Dimension : Regions ───────────────────────────────────────
DROP TABLE IF EXISTS dim_region;
CREATE TABLE dim_region (
    region_id   TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    region_name VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO dim_region (region_name)
SELECT DISTINCT TRIM(Region)
FROM bmw_sales_raw
ORDER BY Region;

-- ── Dimension : Fuel Types ────────────────────────────────────
DROP TABLE IF EXISTS dim_fuel;
CREATE TABLE dim_fuel (
    fuel_id   TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    fuel_type VARCHAR(20) NOT NULL UNIQUE
);

INSERT INTO dim_fuel (fuel_type)
SELECT DISTINCT TRIM(Fuel_Type)
FROM bmw_sales_raw
ORDER BY Fuel_Type;

-- ── Dimension : Transmissions ─────────────────────────────────
DROP TABLE IF EXISTS dim_transmission;
CREATE TABLE dim_transmission (
    transmission_id   TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    transmission_type VARCHAR(20) NOT NULL UNIQUE
);

INSERT INTO dim_transmission (transmission_type)
SELECT DISTINCT TRIM(Transmission)
FROM bmw_sales_raw
ORDER BY Transmission;

-- ── Dimension : Colors ────────────────────────────────────────
DROP TABLE IF EXISTS dim_color;
CREATE TABLE dim_color (
    color_id   TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    color_name VARCHAR(30) NOT NULL UNIQUE
);

INSERT INTO dim_color (color_name)
SELECT DISTINCT TRIM(Color)
FROM bmw_sales_raw
ORDER BY Color;

-- ── Fact Table : Sales ────────────────────────────────────────
DROP TABLE IF EXISTS fact_sales;
CREATE TABLE fact_sales (
    sale_id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    model_id             TINYINT UNSIGNED NOT NULL,
    sale_year            SMALLINT        NOT NULL,
    region_id            TINYINT UNSIGNED NOT NULL,
    color_id             TINYINT UNSIGNED NOT NULL,
    fuel_id              TINYINT UNSIGNED NOT NULL,
    transmission_id      TINYINT UNSIGNED NOT NULL,
    engine_size_l        DECIMAL(4,2)    NOT NULL,
    mileage_km           INT             NOT NULL,
    price_usd            INT             NOT NULL,
    sales_volume         INT             NOT NULL,
    sales_classification ENUM('High','Low') NOT NULL,
    revenue_usd          BIGINT          GENERATED ALWAYS AS (price_usd * sales_volume) STORED,
    FOREIGN KEY (model_id)        REFERENCES dim_model(model_id),
    FOREIGN KEY (region_id)       REFERENCES dim_region(region_id),
    FOREIGN KEY (color_id)        REFERENCES dim_color(color_id),
    FOREIGN KEY (fuel_id)         REFERENCES dim_fuel(fuel_id),
    FOREIGN KEY (transmission_id) REFERENCES dim_transmission(transmission_id)
);

INSERT INTO fact_sales
    (model_id, sale_year, region_id, color_id, fuel_id,
     transmission_id, engine_size_l, mileage_km, price_usd,
     sales_volume, sales_classification)
SELECT
    dm.model_id,
    r.Year,
    dr.region_id,
    dc.color_id,
    df.fuel_id,
    dt.transmission_id,
    r.Engine_Size_L,
    r.Mileage_KM,
    r.Price_USD,
    r.Sales_Volume,
    r.Sales_Classification
FROM bmw_sales_raw r
JOIN dim_model        dm ON dm.model_name        = TRIM(r.Model)
JOIN dim_region       dr ON dr.region_name       = TRIM(r.Region)
JOIN dim_color        dc ON dc.color_name        = TRIM(r.Color)
JOIN dim_fuel         df ON df.fuel_type         = TRIM(r.Fuel_Type)
JOIN dim_transmission dt ON dt.transmission_type = TRIM(r.Transmission);


-- ============================================================
-- SECTION 4 : INDEXES FOR PERFORMANCE
-- ============================================================

CREATE INDEX idx_fs_year        ON fact_sales (sale_year);
CREATE INDEX idx_fs_model       ON fact_sales (model_id);
CREATE INDEX idx_fs_region      ON fact_sales (region_id);
CREATE INDEX idx_fs_fuel        ON fact_sales (fuel_id);
CREATE INDEX idx_fs_year_model  ON fact_sales (sale_year, model_id);
CREATE INDEX idx_fs_classification ON fact_sales (sales_classification);


-- ============================================================
-- SECTION 5 : DATA QUALITY CHECKS
-- ============================================================

-- 5.1 Total records loaded
SELECT COUNT(*) AS total_records FROM fact_sales;

-- 5.2 Null check (should all be 0)
SELECT
    SUM(model_id IS NULL)        AS null_model,
    SUM(sale_year IS NULL)       AS null_year,
    SUM(price_usd IS NULL)       AS null_price,
    SUM(sales_volume IS NULL)    AS null_volume
FROM fact_sales;

-- 5.3 Price sanity check (no negatives or zeros)
SELECT COUNT(*) AS invalid_prices
FROM fact_sales
WHERE price_usd <= 0;

-- 5.4 Year range
SELECT MIN(sale_year) AS earliest, MAX(sale_year) AS latest FROM fact_sales;

-- 5.5 Duplicate check on raw
SELECT Model, Year, Region, Color, Fuel_Type, Transmission,
       Engine_Size_L, Mileage_KM, Price_USD, Sales_Volume,
       COUNT(*) AS cnt
FROM bmw_sales_raw
GROUP BY Model, Year, Region, Color, Fuel_Type, Transmission,
         Engine_Size_L, Mileage_KM, Price_USD, Sales_Volume
HAVING cnt > 1
LIMIT 20;


-- ============================================================
-- SECTION 6 : EXPLORATORY KPI QUERIES
-- ============================================================

-- 6.1 Overall business summary
SELECT
    COUNT(*)                              AS total_transactions,
    SUM(sales_volume)                     AS total_units_sold,
    SUM(revenue_usd)                      AS total_revenue_usd,
    ROUND(AVG(price_usd), 2)             AS avg_price_usd,
    ROUND(AVG(sales_volume), 2)          AS avg_units_per_transaction,
    MIN(sale_year)                        AS first_year,
    MAX(sale_year)                        AS last_year
FROM fact_sales;

-- 6.2 Revenue & volume by model
SELECT
    dm.model_name,
    SUM(fs.sales_volume)              AS total_units,
    SUM(fs.revenue_usd)               AS total_revenue,
    ROUND(AVG(fs.price_usd), 2)       AS avg_price,
    ROUND(AVG(fs.sales_volume), 2)    AS avg_units_per_txn
FROM fact_sales fs
JOIN dim_model dm USING (model_id)
GROUP BY dm.model_name
ORDER BY total_revenue DESC;

-- 6.3 Revenue by region
SELECT
    dr.region_name,
    SUM(fs.sales_volume)           AS total_units,
    SUM(fs.revenue_usd)            AS total_revenue,
    ROUND(AVG(fs.price_usd), 2)    AS avg_price
FROM fact_sales fs
JOIN dim_region dr USING (region_id)
GROUP BY dr.region_name
ORDER BY total_revenue DESC;

-- 6.4 Year-over-year revenue
SELECT
    sale_year,
    SUM(sales_volume)   AS total_units,
    SUM(revenue_usd)    AS total_revenue
FROM fact_sales
GROUP BY sale_year
ORDER BY sale_year;

-- 6.5 Fuel type popularity
SELECT
    df.fuel_type,
    COUNT(*)                          AS transactions,
    SUM(fs.sales_volume)             AS total_units,
    ROUND(SUM(fs.sales_volume) * 100.0
          / SUM(SUM(fs.sales_volume)) OVER(), 2) AS pct_of_total
FROM fact_sales fs
JOIN dim_fuel df USING (fuel_id)
GROUP BY df.fuel_type
ORDER BY total_units DESC;

-- 6.6 Transmission split
SELECT
    dt.transmission_type,
    SUM(fs.sales_volume)   AS total_units,
    SUM(fs.revenue_usd)    AS total_revenue
FROM fact_sales fs
JOIN dim_transmission dt USING (transmission_id)
GROUP BY dt.transmission_type
ORDER BY total_units DESC;

-- 6.7 Most popular colors
SELECT
    dc.color_name,
    SUM(fs.sales_volume)              AS total_units,
    ROUND(AVG(fs.price_usd), 2)       AS avg_price
FROM fact_sales fs
JOIN dim_color dc USING (color_id)
GROUP BY dc.color_name
ORDER BY total_units DESC;

-- 6.8 High vs Low classification breakdown
SELECT
    sales_classification,
    COUNT(*)                AS transactions,
    SUM(sales_volume)       AS total_units,
    SUM(revenue_usd)        AS total_revenue,
    ROUND(AVG(price_usd),2) AS avg_price
FROM fact_sales
GROUP BY sales_classification;

-- 6.9 Engine size segments
SELECT
    CASE
        WHEN engine_size_l < 2.0 THEN '< 2.0 L'
        WHEN engine_size_l < 3.0 THEN '2.0–2.9 L'
        WHEN engine_size_l < 4.0 THEN '3.0–3.9 L'
        ELSE '>= 4.0 L'
    END AS engine_segment,
    COUNT(*)                AS transactions,
    SUM(sales_volume)       AS total_units,
    ROUND(AVG(price_usd),2) AS avg_price
FROM fact_sales
GROUP BY engine_segment
ORDER BY avg_price;

-- 6.10 Top 5 model-region combinations by revenue
SELECT
    dm.model_name,
    dr.region_name,
    SUM(fs.revenue_usd) AS total_revenue
FROM fact_sales fs
JOIN dim_model  dm USING (model_id)
JOIN dim_region dr USING (region_id)
GROUP BY dm.model_name, dr.region_name
ORDER BY total_revenue DESC
LIMIT 10;


-- ============================================================
-- SECTION 7 : VIEWS
-- ============================================================

-- 7.1 Full denormalised view (easy reporting layer)
CREATE OR REPLACE VIEW vw_sales_full AS
SELECT
    fs.sale_id,
    dm.model_name,
    fs.sale_year,
    dr.region_name,
    dc.color_name,
    df.fuel_type,
    dt.transmission_type,
    fs.engine_size_l,
    fs.mileage_km,
    fs.price_usd,
    fs.sales_volume,
    fs.revenue_usd,
    fs.sales_classification
FROM fact_sales fs
JOIN dim_model        dm USING (model_id)
JOIN dim_region       dr USING (region_id)
JOIN dim_color        dc USING (color_id)
JOIN dim_fuel         df USING (fuel_id)
JOIN dim_transmission dt USING (transmission_id);

-- 7.2 Annual KPI summary view
CREATE OR REPLACE VIEW vw_annual_kpi AS
SELECT
    sale_year,
    COUNT(*)              AS transactions,
    SUM(sales_volume)     AS total_units,
    SUM(revenue_usd)      AS total_revenue,
    ROUND(AVG(price_usd), 2) AS avg_price
FROM fact_sales
GROUP BY sale_year;

-- 7.3 Model performance view
CREATE OR REPLACE VIEW vw_model_performance AS
SELECT
    dm.model_name,
    COUNT(*)                          AS transactions,
    SUM(fs.sales_volume)              AS total_units,
    SUM(fs.revenue_usd)               AS total_revenue,
    ROUND(AVG(fs.price_usd),2)        AS avg_price,
    ROUND(AVG(fs.engine_size_l),2)    AS avg_engine_size,
    ROUND(AVG(fs.mileage_km),0)       AS avg_mileage
FROM fact_sales fs
JOIN dim_model dm USING (model_id)
GROUP BY dm.model_name;

-- 7.4 Region performance view
CREATE OR REPLACE VIEW vw_region_performance AS
SELECT
    dr.region_name,
    dm.model_name,
    df.fuel_type,
    SUM(fs.sales_volume)   AS total_units,
    SUM(fs.revenue_usd)    AS total_revenue
FROM fact_sales fs
JOIN dim_region dr USING (region_id)
JOIN dim_model  dm USING (model_id)
JOIN dim_fuel   df USING (fuel_id)
GROUP BY dr.region_name, dm.model_name, df.fuel_type;


-- ============================================================
-- SECTION 8 : USER-DEFINED FUNCTIONS
-- ============================================================

DELIMITER $$

-- 8.1 Revenue tier label
DROP FUNCTION IF EXISTS fn_revenue_tier$$
CREATE FUNCTION fn_revenue_tier(revenue BIGINT)
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    RETURN CASE
        WHEN revenue >= 1000000000 THEN 'Platinum'
        WHEN revenue >=  500000000 THEN 'Gold'
        WHEN revenue >=  100000000 THEN 'Silver'
        ELSE 'Bronze'
    END;
END$$

-- 8.2 Mileage category
DROP FUNCTION IF EXISTS fn_mileage_category$$
CREATE FUNCTION fn_mileage_category(km INT)
RETURNS VARCHAR(15)
DETERMINISTIC
BEGIN
    RETURN CASE
        WHEN km < 20000  THEN 'Very Low'
        WHEN km < 60000  THEN 'Low'
        WHEN km < 120000 THEN 'Medium'
        WHEN km < 170000 THEN 'High'
        ELSE 'Very High'
    END;
END$$

DELIMITER ;

-- Test functions
SELECT
    model_name,
    total_revenue,
    fn_revenue_tier(total_revenue) AS tier
FROM vw_model_performance
ORDER BY total_revenue DESC;


-- ============================================================
-- SECTION 9 : STORED PROCEDURES
-- ============================================================

DELIMITER $$

-- 9.1 Sales report by year and optional model
DROP PROCEDURE IF EXISTS sp_sales_report$$
CREATE PROCEDURE sp_sales_report(
    IN p_year     SMALLINT,
    IN p_model    VARCHAR(50)   -- pass NULL to get all models
)
BEGIN
    SELECT
        dm.model_name,
        dr.region_name,
        df.fuel_type,
        SUM(fs.sales_volume)   AS total_units,
        SUM(fs.revenue_usd)    AS total_revenue,
        ROUND(AVG(fs.price_usd),2) AS avg_price
    FROM fact_sales fs
    JOIN dim_model  dm USING (model_id)
    JOIN dim_region dr USING (region_id)
    JOIN dim_fuel   df USING (fuel_id)
    WHERE fs.sale_year = p_year
      AND (p_model IS NULL OR dm.model_name = p_model)
    GROUP BY dm.model_name, dr.region_name, df.fuel_type
    ORDER BY total_revenue DESC;
END$$

-- 9.2 Year-over-year growth for a model
DROP PROCEDURE IF EXISTS sp_yoy_growth$$
CREATE PROCEDURE sp_yoy_growth(IN p_model VARCHAR(50))
BEGIN
    SELECT
        sale_year,
        SUM(sales_volume)  AS units,
        SUM(revenue_usd)   AS revenue,
        LAG(SUM(revenue_usd)) OVER (ORDER BY sale_year) AS prev_revenue,
        ROUND(
            (SUM(revenue_usd) - LAG(SUM(revenue_usd)) OVER (ORDER BY sale_year))
            / NULLIF(LAG(SUM(revenue_usd)) OVER (ORDER BY sale_year), 0) * 100
        , 2) AS yoy_growth_pct
    FROM fact_sales fs
    JOIN dim_model dm USING (model_id)
    WHERE dm.model_name = p_model
    GROUP BY sale_year
    ORDER BY sale_year;
END$$

-- 9.3 Top N models by revenue in a given year
DROP PROCEDURE IF EXISTS sp_top_models$$
CREATE PROCEDURE sp_top_models(
    IN p_year SMALLINT,
    IN p_top  INT
)
BEGIN
    SELECT
        dm.model_name,
        SUM(fs.sales_volume)  AS total_units,
        SUM(fs.revenue_usd)   AS total_revenue
    FROM fact_sales fs
    JOIN dim_model dm USING (model_id)
    WHERE fs.sale_year = p_year
    GROUP BY dm.model_name
    ORDER BY total_revenue DESC
    LIMIT p_top;
END$$

DELIMITER ;

-- Test procedures
CALL sp_sales_report(2022, NULL);
CALL sp_yoy_growth('X5');
CALL sp_top_models(2023, 5);


-- ============================================================
-- SECTION 10 : AUDIT LOG & TRIGGER
-- ============================================================

DROP TABLE IF EXISTS audit_log;
CREATE TABLE audit_log (
    log_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    action_type VARCHAR(10)  NOT NULL,
    sale_id     INT UNSIGNED,
    changed_at  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    note        VARCHAR(255)
);

DELIMITER $$

DROP TRIGGER IF EXISTS trg_after_insert_sale$$
CREATE TRIGGER trg_after_insert_sale
AFTER INSERT ON fact_sales
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (action_type, sale_id, note)
    VALUES ('INSERT', NEW.sale_id,
            CONCAT('New sale added: model_id=', NEW.model_id,
                   ', year=', NEW.sale_year,
                   ', revenue=', NEW.revenue_usd));
END$$

DROP TRIGGER IF EXISTS trg_after_delete_sale$$
CREATE TRIGGER trg_after_delete_sale
AFTER DELETE ON fact_sales
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (action_type, sale_id, note)
    VALUES ('DELETE', OLD.sale_id,
            CONCAT('Sale deleted: model_id=', OLD.model_id,
                   ', year=', OLD.sale_year));
END$$

DELIMITER ;


-- ============================================================
-- SECTION 11 : ADVANCED ANALYTICS (WINDOW FUNCTIONS)
-- ============================================================

-- 11.1 Running revenue total per year
SELECT
    sale_year,
    SUM(revenue_usd)                                    AS annual_revenue,
    SUM(SUM(revenue_usd)) OVER (ORDER BY sale_year)     AS cumulative_revenue
FROM fact_sales
GROUP BY sale_year
ORDER BY sale_year;

-- 11.2 Model revenue rank per year
SELECT
    sale_year,
    model_name,
    total_revenue,
    RANK() OVER (PARTITION BY sale_year ORDER BY total_revenue DESC) AS revenue_rank
FROM (
    SELECT
        fs.sale_year,
        dm.model_name,
        SUM(fs.revenue_usd) AS total_revenue
    FROM fact_sales fs
    JOIN dim_model dm USING (model_id)
    GROUP BY fs.sale_year, dm.model_name
) ranked
ORDER BY sale_year, revenue_rank;

-- 11.3 3-year moving average revenue by model
SELECT
    sale_year,
    model_name,
    SUM(revenue_usd)  AS annual_revenue,
    ROUND(AVG(SUM(revenue_usd))
          OVER (PARTITION BY model_name
                ORDER BY sale_year
                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS moving_avg_3yr
FROM fact_sales fs
JOIN dim_model dm USING (model_id)
GROUP BY sale_year, model_name
ORDER BY model_name, sale_year;

-- 11.4 Price percentile per model
SELECT
    dm.model_name,
    fs.price_usd,
    NTILE(4) OVER (PARTITION BY dm.model_name ORDER BY fs.price_usd) AS price_quartile
FROM fact_sales fs
JOIN dim_model dm USING (model_id)
LIMIT 200;

-- 11.5 Region market share by fuel type (per year)
SELECT
    sale_year,
    region_name,
    fuel_type,
    total_units,
    ROUND(total_units * 100.0
          / SUM(total_units) OVER (PARTITION BY sale_year, region_name), 2) AS fuel_share_pct
FROM (
    SELECT
        fs.sale_year,
        dr.region_name,
        df.fuel_type,
        SUM(fs.sales_volume) AS total_units
    FROM fact_sales fs
    JOIN dim_region dr USING (region_id)
    JOIN dim_fuel   df USING (fuel_id)
    GROUP BY fs.sale_year, dr.region_name, df.fuel_type
) t
ORDER BY sale_year, region_name, fuel_share_pct DESC;

-- 11.6 Month-on-month lag comparison (year level)
SELECT
    sale_year,
    SUM(revenue_usd)                                            AS revenue,
    LAG(SUM(revenue_usd), 1) OVER (ORDER BY sale_year)         AS prev_year_revenue,
    SUM(revenue_usd) - LAG(SUM(revenue_usd),1)
        OVER (ORDER BY sale_year)                               AS revenue_delta,
    ROUND(
        (SUM(revenue_usd) - LAG(SUM(revenue_usd),1)
             OVER (ORDER BY sale_year))
        / NULLIF(LAG(SUM(revenue_usd),1) OVER (ORDER BY sale_year),0) * 100
    , 2)                                                        AS yoy_pct_change
FROM fact_sales
GROUP BY sale_year
ORDER BY sale_year;

-- 11.7 Top model per region (dense rank)
SELECT *
FROM (
    SELECT
        dr.region_name,
        dm.model_name,
        SUM(fs.sales_volume) AS total_units,
        DENSE_RANK() OVER (PARTITION BY dr.region_name
                           ORDER BY SUM(fs.sales_volume) DESC) AS rnk
    FROM fact_sales fs
    JOIN dim_model  dm USING (model_id)
    JOIN dim_region dr USING (region_id)
    GROUP BY dr.region_name, dm.model_name
) t
WHERE rnk = 1
ORDER BY region_name;


-- ============================================================
-- SECTION 12 : BUSINESS INSIGHT QUERIES
-- ============================================================

-- 12.1 Electric vehicle adoption trend
SELECT
    fs.sale_year,
    SUM(CASE WHEN df.fuel_type = 'Electric' THEN fs.sales_volume ELSE 0 END) AS ev_units,
    SUM(fs.sales_volume)                                                        AS total_units,
    ROUND(SUM(CASE WHEN df.fuel_type = 'Electric'
                   THEN fs.sales_volume ELSE 0 END)
          * 100.0 / SUM(fs.sales_volume), 2)                                   AS ev_pct
FROM fact_sales fs
JOIN dim_fuel df USING (fuel_id)
GROUP BY fs.sale_year
ORDER BY fs.sale_year;

-- 12.2 Avg price trend per model over years
SELECT
    dm.model_name,
    fs.sale_year,
    ROUND(AVG(fs.price_usd), 2) AS avg_price
FROM fact_sales fs
JOIN dim_model dm USING (model_id)
GROUP BY dm.model_name, fs.sale_year
ORDER BY dm.model_name, fs.sale_year;

-- 12.3 High-sales models by region
SELECT
    dr.region_name,
    dm.model_name,
    COUNT(*) AS high_txns,
    SUM(fs.sales_volume) AS high_units
FROM fact_sales fs
JOIN dim_model  dm USING (model_id)
JOIN dim_region dr USING (region_id)
WHERE fs.sales_classification = 'High'
GROUP BY dr.region_name, dm.model_name
ORDER BY dr.region_name, high_units DESC;

-- 12.4 Revenue contribution of top 3 models each year
SELECT sale_year, model_name, total_revenue, revenue_rank
FROM (
    SELECT
        fs.sale_year,
        dm.model_name,
        SUM(fs.revenue_usd) AS total_revenue,
        RANK() OVER (PARTITION BY fs.sale_year ORDER BY SUM(fs.revenue_usd) DESC) AS revenue_rank
    FROM fact_sales fs
    JOIN dim_model dm USING (model_id)
    GROUP BY fs.sale_year, dm.model_name
) t
WHERE revenue_rank <= 3
ORDER BY sale_year, revenue_rank;

-- 12.5 Mileage vs price correlation proxy
SELECT
    fn_mileage_category(mileage_km) AS mileage_band,
    COUNT(*)                        AS transactions,
    ROUND(AVG(price_usd),2)         AS avg_price,
    ROUND(AVG(sales_volume),2)      AS avg_volume
FROM fact_sales
GROUP BY mileage_band
ORDER BY avg_price DESC;

-- 12.6 Manual vs Automatic performance by fuel type
SELECT
    df.fuel_type,
    dt.transmission_type,
    SUM(fs.sales_volume)    AS total_units,
    ROUND(AVG(fs.price_usd),2) AS avg_price
FROM fact_sales fs
JOIN dim_fuel         df USING (fuel_id)
JOIN dim_transmission dt USING (transmission_id)
GROUP BY df.fuel_type, dt.transmission_type
ORDER BY df.fuel_type, total_units DESC;


-- ============================================================
-- SECTION 13 : QUICK VALIDATION REPORT
-- ============================================================

SELECT 'fact_sales rows'  AS metric, COUNT(*) AS value FROM fact_sales
UNION ALL
SELECT 'dim_model rows',     COUNT(*) FROM dim_model
UNION ALL
SELECT 'dim_region rows',    COUNT(*) FROM dim_region
UNION ALL
SELECT 'dim_fuel rows',      COUNT(*) FROM dim_fuel
UNION ALL
SELECT 'dim_color rows',     COUNT(*) FROM dim_color
UNION ALL
SELECT 'dim_transmission rows', COUNT(*) FROM dim_transmission
UNION ALL
SELECT 'audit_log rows',     COUNT(*) FROM audit_log;

-- ============================================================
-- END OF PROJECT
-- ============================================================
