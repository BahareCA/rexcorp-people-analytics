-- =====================================================================
-- 00_schemas.sql  -  Warehouse layers (staging -> core -> mart)
-- =====================================================================
-- The warehouse is organised into three schemas that mirror the ETL flow:
--   staging : raw landing zone, 1:1 with generator output, permissive types
--   core    : the cleaned, conformed star schema (facts + dimensions + SCD2)
--   mart     : analytics-ready views the BI/NL-to-SQL layers read from
--
-- This pattern is portable: DuckDB and Postgres both support schemas, so the
-- exact same layout moves to Postgres without rework.
-- ---------------------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS core;
CREATE SCHEMA IF NOT EXISTS mart;
