-- =====================================================================
-- 04_fact.sql  -  fact_employee  (grain: one row per employee)
-- =====================================================================
-- The analytic backbone. Every measure and dimension below makes sense at
-- the declared grain of one row per employee. This is a snapshot-style fact:
-- it carries the employee's *current* conformed keys and measures, while the
-- SCD2 dim_employee carries their full attribute history.
--
-- Link between the two: fact_employee.employee_id == dim_employee.employee_id.
-- Join to the current attributes via dim_employee.is_current = TRUE.
--
-- Enrichment columns (primary_attrition_theme_key, sentiment_score,
-- flight_risk_score) are created now but stay NULL until Phase 2 (LLM) and
-- the Bonus (ML) populate them.
-- ---------------------------------------------------------------------

CREATE SEQUENCE IF NOT EXISTS core.seq_employee_key START 1;

CREATE TABLE IF NOT EXISTS core.fact_employee (
    employee_key    INTEGER DEFAULT nextval('core.seq_employee_key') PRIMARY KEY,
    employee_id     VARCHAR NOT NULL UNIQUE,    -- natural key (enforces the grain)

    -- Conformed dimension keys ------------------------------------------------
    department_key  INTEGER NOT NULL,
    job_role_key    INTEGER NOT NULL,
    location_key    INTEGER NOT NULL,
    hire_date_key   INTEGER NOT NULL,           -- role-played dim_date
    leave_date_key  INTEGER,                    -- role-played dim_date; NULL = active
    manager_key     INTEGER,                    -- logical self-ref to employee_key
                                                -- (not DB-enforced: avoids self-FK
                                                --  create-order issues; checked in ETL)

    -- Measures ----------------------------------------------------------------
    salary              DECIMAL(12,2),
    tenure_months       INTEGER,
    engagement_score    DECIMAL(4,2),           -- survey scale, e.g. 1.00..5.00
    performance_rating  SMALLINT,               -- 1..5
    num_promotions      SMALLINT,
    commute_distance_km DECIMAL(6,2),
    overtime_hours      DECIMAL(7,2),
    training_hours      DECIMAL(7,2),

    -- Attrition ---------------------------------------------------------------
    attrition_flag  SMALLINT NOT NULL DEFAULT 0,    -- 0 / 1
    attrition_type  VARCHAR,                        -- voluntary / involuntary / regretted

    -- Enrichment (Phase 2 LLM + Bonus ML) -------------------------------------
    primary_attrition_theme_key INTEGER,           -- FK dim_attrition_theme
    sentiment_score             DECIMAL(4,3),      -- -1.000 .. 1.000
    flight_risk_score           DECIMAL(5,4),      -- 0.0000 .. 1.0000

    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp,

    FOREIGN KEY (department_key)              REFERENCES core.dim_department(department_key),
    FOREIGN KEY (job_role_key)               REFERENCES core.dim_job_role(job_role_key),
    FOREIGN KEY (location_key)               REFERENCES core.dim_location(location_key),
    FOREIGN KEY (hire_date_key)              REFERENCES core.dim_date(date_key),
    FOREIGN KEY (leave_date_key)             REFERENCES core.dim_date(date_key),
    FOREIGN KEY (primary_attrition_theme_key) REFERENCES core.dim_attrition_theme(theme_key),

    CONSTRAINT chk_attrition_flag CHECK (attrition_flag IN (0, 1)),
    CONSTRAINT chk_attrition_type CHECK (
        attrition_type IS NULL
        OR attrition_type IN ('voluntary', 'involuntary', 'regretted')
    )
);
