-- =====================================================================
-- 01_staging.sql  -  Raw landing zone
-- =====================================================================
-- Staging tables are a faithful, permissive mirror of what the synthetic
-- data generator (Phase 1, Step 2) emits. No constraints, no surrogate
-- keys, no foreign keys: the job here is only to land raw rows so the
-- core load can be re-run idempotently from a stable source.
--
-- Every staging table carries dw_loaded_at for basic load lineage.
-- ---------------------------------------------------------------------

-- Reference / lookup sources --------------------------------------------------

CREATE TABLE IF NOT EXISTS staging.stg_department (
    department_id   VARCHAR,
    name            VARCHAR,
    division        VARCHAR,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

CREATE TABLE IF NOT EXISTS staging.stg_job_role (
    job_role_id     VARCHAR,
    title           VARCHAR,
    level           VARCHAR,
    family          VARCHAR,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

CREATE TABLE IF NOT EXISTS staging.stg_location (
    location_id     VARCHAR,
    city            VARCHAR,
    country         VARCHAR,
    region          VARCHAR,
    site_type       VARCHAR,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

-- Employee snapshot (grain: one current row per employee) ---------------------

CREATE TABLE IF NOT EXISTS staging.stg_employee (
    employee_id         VARCHAR,
    department_id       VARCHAR,
    job_role_id         VARCHAR,
    location_id         VARCHAR,
    manager_employee_id VARCHAR,
    hire_date           DATE,
    leave_date          DATE,           -- NULL = still employed
    salary              DECIMAL(12,2),
    tenure_months       INTEGER,
    engagement_score    DECIMAL(4,2),
    performance_rating  SMALLINT,
    num_promotions      SMALLINT,
    commute_distance_km DECIMAL(6,2),
    overtime_hours      DECIMAL(7,2),
    training_hours      DECIMAL(7,2),
    attrition_flag      SMALLINT,
    attrition_type      VARCHAR,
    dw_loaded_at        TIMESTAMP DEFAULT current_timestamp
);

-- Employee attribute history (feeds the SCD2 dimension) -----------------------
-- One row per (employee, change). The generator may emit multiple rows per
-- employee_id when department/role/salary changed over time; the core load
-- turns these into versioned SCD2 records.

CREATE TABLE IF NOT EXISTS staging.stg_employee_history (
    employee_id     VARCHAR,
    department_id   VARCHAR,
    job_role_id     VARCHAR,
    location_id     VARCHAR,
    salary          DECIMAL(12,2),
    valid_from      DATE,
    valid_to        DATE,               -- NULL = current version
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

-- Unstructured text artifacts -------------------------------------------------

CREATE TABLE IF NOT EXISTS staging.stg_exit_interview (
    employee_id     VARCHAR,
    narrative       VARCHAR,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

CREATE TABLE IF NOT EXISTS staging.stg_engagement_comment (
    employee_id     VARCHAR,
    survey_comment  VARCHAR,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);
