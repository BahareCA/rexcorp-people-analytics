-- =====================================================================
-- 05_text_and_bridge.sql  -  Unstructured text + multi-theme bridge
-- =====================================================================
-- The text artifacts are the whole point of the project: the "why" behind
-- attrition lives here, and the Phase 2 LLM reads these tables to produce the
-- structured enrichment columns in fact_employee / dim_attrition_theme.
--
-- These live in `core` (not staging) because they are conformed, employee-
-- keyed, and queried directly by the enrichment pipeline.
-- ---------------------------------------------------------------------

CREATE SEQUENCE IF NOT EXISTS core.seq_engagement_comment_id START 1;

-- One exit interview per leaver -----------------------------------------------
CREATE TABLE IF NOT EXISTS core.exit_interview (
    employee_id     VARCHAR PRIMARY KEY,
    narrative       VARCHAR NOT NULL,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp,
    FOREIGN KEY (employee_id) REFERENCES core.fact_employee(employee_id)
);

-- Engagement comments: a sample of all employees (allow >1 per employee) ------
CREATE TABLE IF NOT EXISTS core.engagement_comment (
    comment_id      INTEGER DEFAULT nextval('core.seq_engagement_comment_id') PRIMARY KEY,
    employee_id     VARCHAR NOT NULL,
    survey_comment  VARCHAR NOT NULL,
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp,
    FOREIGN KEY (employee_id) REFERENCES core.fact_employee(employee_id)
);

-- Bridge: employee <-> attrition theme (many-to-many) -------------------------
-- fact_employee.primary_attrition_theme_key holds the single PRIMARY theme;
-- this bridge captures the full set when the LLM extracts multiple themes
-- from one narrative ("theme(s)" in the Phase 2 spec). Populated in Phase 2.
CREATE TABLE IF NOT EXISTS core.bridge_employee_theme (
    employee_id     VARCHAR NOT NULL,
    theme_key       INTEGER NOT NULL,
    weight          DECIMAL(4,3),               -- optional relevance / confidence 0..1
    dw_loaded_at    TIMESTAMP DEFAULT current_timestamp,
    PRIMARY KEY (employee_id, theme_key),
    FOREIGN KEY (employee_id) REFERENCES core.fact_employee(employee_id),
    FOREIGN KEY (theme_key)   REFERENCES core.dim_attrition_theme(theme_key)
);
