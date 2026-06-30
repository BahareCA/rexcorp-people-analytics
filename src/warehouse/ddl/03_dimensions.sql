-- =====================================================================
-- 03_dimensions.sql  -  Conformed dimensions + SCD2 employee history
-- =====================================================================
-- Surrogate keys are generated from sequences (portable to Postgres, which
-- also supports nextval()). Each dimension keeps its natural/business key
-- alongside the surrogate so the core load can match-and-resolve cleanly.
-- ---------------------------------------------------------------------

-- Surrogate-key sequences -----------------------------------------------------
CREATE SEQUENCE IF NOT EXISTS core.seq_department_key      START 1;
CREATE SEQUENCE IF NOT EXISTS core.seq_job_role_key        START 1;
CREATE SEQUENCE IF NOT EXISTS core.seq_location_key        START 1;
CREATE SEQUENCE IF NOT EXISTS core.seq_attrition_theme_key START 1;
CREATE SEQUENCE IF NOT EXISTS core.seq_employee_version_key START 1;

-- dim_department --------------------------------------------------------------
CREATE TABLE IF NOT EXISTS core.dim_department (
    department_key  INTEGER DEFAULT nextval('core.seq_department_key') PRIMARY KEY,
    department_id   VARCHAR NOT NULL UNIQUE,    -- natural key
    name            VARCHAR NOT NULL,
    division        VARCHAR,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

-- dim_job_role ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS core.dim_job_role (
    job_role_key    INTEGER DEFAULT nextval('core.seq_job_role_key') PRIMARY KEY,
    job_role_id     VARCHAR NOT NULL UNIQUE,    -- natural key
    title           VARCHAR NOT NULL,
    level           VARCHAR,                    -- e.g. IC1..IC6 / M1..M5
    family          VARCHAR                     -- e.g. Engineering, Sales
);

-- dim_location ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS core.dim_location (
    location_key    INTEGER DEFAULT nextval('core.seq_location_key') PRIMARY KEY,
    location_id     VARCHAR NOT NULL UNIQUE,    -- natural key
    city            VARCHAR,
    country         VARCHAR,
    region          VARCHAR,
    site_type       VARCHAR                     -- HQ / Office / Remote
);

-- dim_attrition_theme  --------------------------------------------------------
-- Created empty in Phase 1; POPULATED BY THE LLM in Phase 2 (enrichment).
CREATE TABLE IF NOT EXISTS core.dim_attrition_theme (
    theme_key       INTEGER DEFAULT nextval('core.seq_attrition_theme_key') PRIMARY KEY,
    theme_name      VARCHAR NOT NULL UNIQUE,    -- e.g. "Compensation", "Manager"
    category        VARCHAR,                    -- e.g. Pay / Growth / Culture
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp
);

-- dim_employee (SCD2) ---------------------------------------------------------
-- Senior-level showcase: tracks the HISTORY of attributes that change over
-- time (department, role, location, salary). One row per employee *version*.
--
-- Invariants (enforced by the SCD2 load logic in Step 3, not by the DB, since
-- neither DuckDB nor portable SQL gives us a simple "one current row per
-- business key" constraint):
--   * exactly one row per employee_id has is_current = TRUE
--   * the current row has valid_to = NULL (open interval)
--   * version intervals [valid_from, valid_to) do not overlap
-- dw_row_hash holds a hash of the tracked attributes for change detection.
CREATE TABLE IF NOT EXISTS core.dim_employee (
    employee_version_key INTEGER DEFAULT nextval('core.seq_employee_version_key') PRIMARY KEY,
    employee_id     VARCHAR NOT NULL,           -- business key (repeats across versions)
    department_key  INTEGER,
    job_role_key    INTEGER,
    location_key    INTEGER,
    salary          DECIMAL(12,2),
    valid_from      DATE    NOT NULL,
    valid_to        DATE,                        -- NULL = current/open
    is_current      BOOLEAN NOT NULL DEFAULT TRUE,
    dw_row_hash     VARCHAR,                      -- change-detection hash
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp,
    FOREIGN KEY (department_key) REFERENCES core.dim_department(department_key),
    FOREIGN KEY (job_role_key)   REFERENCES core.dim_job_role(job_role_key),
    FOREIGN KEY (location_key)   REFERENCES core.dim_location(location_key)
);
