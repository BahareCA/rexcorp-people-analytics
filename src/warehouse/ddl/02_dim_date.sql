-- =====================================================================
-- 02_dim_date.sql  -  Conformed date dimension
-- =====================================================================
-- Role-played in fact_employee for BOTH hire_date_key and leave_date_key.
-- date_key uses the classic yyyymmdd integer surrogate (e.g. 20230115),
-- which is human-readable in the fact table and identical in Postgres.
--
-- Active employees have leave_date_key = NULL (no sentinel row), so a NULL
-- FK cleanly means "still employed".
-- ---------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS core.dim_date (
    date_key        INTEGER PRIMARY KEY,        -- yyyymmdd
    full_date       DATE     NOT NULL,
    year            SMALLINT NOT NULL,
    quarter         SMALLINT NOT NULL,          -- 1..4
    month           SMALLINT NOT NULL,          -- 1..12
    month_name      VARCHAR  NOT NULL,
    day_of_month    SMALLINT NOT NULL,          -- 1..31
    day_of_week     SMALLINT NOT NULL,          -- 1=Mon .. 7=Sun (ISO)
    day_name        VARCHAR  NOT NULL,
    week_of_year    SMALLINT NOT NULL,          -- 1..53 (ISO)
    is_weekend      BOOLEAN  NOT NULL,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);
