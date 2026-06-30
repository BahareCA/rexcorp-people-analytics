-- =====================================================================
-- 06_mart.sql  -  Analytics-ready views (the BI / NL-to-SQL surface)
-- =====================================================================
-- The mart layer is what Power BI (Phase 3) and NL-to-SQL (Phase 4) read.
-- These are CREATE OR REPLACE VIEW (idempotent re-runs) and are structurally
-- valid against the empty schema; they return rows once the ETL loads core.
-- ---------------------------------------------------------------------

-- Denormalised, one-row-per-employee analytic view ----------------------------
CREATE OR REPLACE VIEW mart.v_employee AS
SELECT
    f.employee_key,
    f.employee_id,
    d.division,
    d.name              AS department_name,
    r.title             AS job_title,
    r.level             AS job_level,
    r.family            AS job_family,
    l.city,
    l.country,
    l.region,
    l.site_type,
    hd.full_date        AS hire_date,
    ld.full_date        AS leave_date,
    f.salary,
    f.tenure_months,
    f.engagement_score,
    f.performance_rating,
    f.num_promotions,
    f.commute_distance_km,
    f.overtime_hours,
    f.training_hours,
    f.attrition_flag,
    f.attrition_type,
    t.theme_name        AS primary_attrition_theme,
    t.category          AS primary_attrition_category,
    f.sentiment_score,
    f.flight_risk_score
FROM core.fact_employee f
JOIN core.dim_department      d  ON f.department_key = d.department_key
JOIN core.dim_job_role        r  ON f.job_role_key   = r.job_role_key
JOIN core.dim_location        l  ON f.location_key   = l.location_key
JOIN core.dim_date            hd ON f.hire_date_key  = hd.date_key
LEFT JOIN core.dim_date       ld ON f.leave_date_key = ld.date_key
LEFT JOIN core.dim_attrition_theme t ON f.primary_attrition_theme_key = t.theme_key;

-- Attrition rate by department ------------------------------------------------
CREATE OR REPLACE VIEW mart.v_attrition_by_department AS
SELECT
    d.division,
    d.name                                                    AS department_name,
    COUNT(*)                                                  AS headcount,
    SUM(f.attrition_flag)                                     AS leavers,
    ROUND(AVG(CAST(f.attrition_flag AS DOUBLE)) * 100, 2)     AS attrition_rate_pct,
    SUM(CASE WHEN f.attrition_type = 'regretted' THEN 1 ELSE 0 END) AS regretted_leavers,
    ROUND(AVG(f.engagement_score), 2)                         AS avg_engagement
FROM core.fact_employee f
JOIN core.dim_department d ON f.department_key = d.department_key
GROUP BY d.division, d.name;

-- Driver contrast: leavers vs stayers -----------------------------------------
CREATE OR REPLACE VIEW mart.v_attrition_drivers AS
SELECT
    CASE WHEN f.attrition_flag = 1 THEN 'left' ELSE 'stayed' END AS cohort,
    COUNT(*)                                  AS employees,
    ROUND(AVG(f.engagement_score), 2)         AS avg_engagement,
    ROUND(AVG(f.commute_distance_km), 1)      AS avg_commute_km,
    ROUND(AVG(f.overtime_hours), 1)           AS avg_overtime_hours,
    ROUND(AVG(CAST(f.num_promotions AS DOUBLE)), 2) AS avg_promotions,
    ROUND(AVG(f.tenure_months), 1)            AS avg_tenure_months,
    ROUND(AVG(f.salary), 0)                   AS avg_salary
FROM core.fact_employee f
GROUP BY 1;
