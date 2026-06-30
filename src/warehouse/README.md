# Warehouse (Phase 1)

The RexCorp warehouse skeleton: a layered `staging → core → mart` star schema
with an SCD2 employee dimension. Built for **DuckDB** (zero-setup, reproducible)
and written to stay **portable to Postgres**.

This directory is **Step 1 of Phase 1** — the schema only. The structured data
generator (Step 2) and the staging→core→mart ETL (Step 3) populate it next.

## Build it

```bash
pip install -r requirements.txt
python src/warehouse/build_db.py            # creates ./data/rexcorp.duckdb
python src/warehouse/build_db.py --reset    # clean rebuild from scratch
```

The DDL is idempotent (`CREATE ... IF NOT EXISTS`, `CREATE OR REPLACE VIEW`),
so re-running never errors or duplicates objects.

## Layers

| Schema    | Purpose                                                             |
|-----------|--------------------------------------------------------------------|
| `staging` | Raw landing zone, 1:1 with generator output. No keys/constraints.  |
| `core`    | Conformed star schema: facts + dimensions + SCD2 history.          |
| `mart`    | Analytics-ready views read by Power BI (Phase 3) and NL-to-SQL (4).|

## Core star schema

```
                    dim_date  ── (role-played: hire_date_key, leave_date_key)
                       │
 dim_department ───┐   │   ┌─── dim_job_role
                   ▼   ▼   ▼
                 ┌─────────────────┐
 dim_location ──►│  fact_employee  │◄── dim_attrition_theme (filled by LLM, Phase 2)
                 │ 1 row / employee│
                 └─────────────────┘
                       │  employee_id
            ┌──────────┼───────────────┐
            ▼          ▼               ▼
   exit_interview  engagement_   bridge_employee_theme
                   comment       (multi-theme, Phase 2)

   dim_employee (SCD2)  ── attribute history, linked by employee_id
```

### Tables

- **`fact_employee`** — grain: one row per employee. Carries conformed keys,
  all measures (salary, tenure, engagement, overtime, …), and attrition
  (`attrition_flag`, `attrition_type`). Surrogate `employee_key` from a
  sequence; natural `employee_id` is `UNIQUE` to enforce the grain. `CHECK`
  constraints guard `attrition_flag` and `attrition_type`. The enrichment
  columns (`primary_attrition_theme_key`, `sentiment_score`,
  `flight_risk_score`) exist now but stay `NULL` until Phase 2 / Bonus.
- **`dim_department`, `dim_job_role`, `dim_location`** — conformed dimensions,
  each with a surrogate key + natural key.
- **`dim_date`** — `yyyymmdd` integer key, role-played for hire and leave dates.
  Active employees have `leave_date_key = NULL`.
- **`dim_attrition_theme`** — created empty; **populated by the LLM in Phase 2.**
- **`dim_employee` (SCD2)** — full attribute history (department/role/location/
  salary) with `valid_from` / `valid_to` / `is_current` and a `dw_row_hash` for
  change detection. The "one current row per employee" invariant is enforced by
  the SCD2 load logic in Step 3 (no portable single-column DB constraint fits).
- **`exit_interview`, `engagement_comment`** — the unstructured text the project
  is built around; the Phase 2 LLM reads these.
- **`bridge_employee_theme`** — many-to-many employee↔theme, for when a narrative
  yields multiple themes (the singular *primary* theme also lives on the fact).

### Mart views

- `mart.v_employee` — denormalised one-row-per-employee analytic view.
- `mart.v_attrition_by_department` — headcount, leavers, attrition rate, avg engagement.
- `mart.v_attrition_drivers` — leavers-vs-stayers contrast across key measures.

## Design notes

- **Surrogate keys** come from `core.seq_*` sequences (`nextval()` works in both
  DuckDB and Postgres). Natural keys are retained for ETL matching.
- **FKs and CHECKs are enforced** to demonstrate referential + data-quality
  rigor. Consequence for Step 3: the ETL must load parents before children
  (dims → fact → text/bridge) and delete child-first on reload.
- **`manager_key`** is a logical self-reference to `fact_employee.employee_key`,
  left DB-unenforced to avoid self-FK create-order issues; validated in ETL.
- **Portability:** only standard types/constraints are used (`SMALLINT`,
  `DECIMAL`, `DATE`, sequences, `CHECK`, `FOREIGN KEY`), so the same DDL moves
  to Postgres with minimal change.
