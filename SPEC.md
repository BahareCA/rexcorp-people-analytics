# RexCorp People Analytics — Architecture Spec (source of truth)

> **How to use this doc:** This is the single source of truth for the project. At the start of each new phase chat, paste or attach this file first, say which phase you're on, and share the GitHub repo link once it exists. Everything below is intentionally decided so each phase builds consistently.

---

## 1. What this project is

A portfolio flagship that demonstrates an end-to-end analytics system on a **universal business process — people analytics (employee attrition & engagement)** — framed as a **consulting case study**. It deliberately stacks four skills in one coherent repo: SQL/data warehousing, LLM integration, BI/Power BI, and ML with explainability.

**The differentiator:** the real "why" behind attrition lives in *unstructured text* (exit interviews, open survey comments). An LLM reads that text and turns it into structured columns the warehouse can analyse — work that plain SQL cannot do.

**Target roles:** AI / LLM / Data Science / ML.

## 2. The business case (the framing)

- **Company:** RexCorp, a fictional ~5,000-employee firm.
- **Decision-maker:** the Chief People Officer (CPO).
- **The question:** "Regretted attrition is rising. *Why*, and which teams/drivers are responsible — and what should we do?"
- **Consulting deliverables** (these are what make it a case study, not a demo): an insights story, an ROI / "return calculation", a rollout plan, and a short slide deck.

## 3. Domain & grain

- **Grain of the core fact table:** one row per employee.
- Every measure and dimension must make sense at that grain.
- Some attributes change over time (department, role, salary) → handled with a **Slowly Changing Dimension (SCD) Type 2**, included deliberately as a senior-level showcase.

## 4. Data model (star schema)

**Fact table — `fact_employee`** (grain: one employee)
- Keys: `employee_key` (surrogate PK), `employee_id` (natural), `department_key`, `job_role_key`, `location_key`, `hire_date_key`, `leave_date_key` (nullable), `manager_key`
- Measures: `salary`, `tenure_months`, `engagement_score`, `performance_rating`, `num_promotions`, `commute_distance_km`, `overtime_hours`, `training_hours`
- Attrition: `attrition_flag` (0/1), `attrition_type` (voluntary / involuntary / regretted)
- Enriched later (Phase 2 / Bonus): `primary_attrition_theme_key`, `sentiment_score`, `flight_risk_score`

**Dimensions**
- `dim_department` (department_key, name, division)
- `dim_job_role` (job_role_key, title, level, family)
- `dim_location` (location_key, city, country, region, site_type)
- `dim_date` (date_key, date, year, quarter, month, …) — role-played for hire date and leave date
- `dim_attrition_theme` (theme_key, theme_name, category) — **populated by the LLM in Phase 2**
- `dim_employee` (SCD2) — tracks attribute history (department/role/salary) with `valid_from`, `valid_to`, `is_current`

**Text artifacts (raw, unstructured)**
- `exit_interview` (employee_id, narrative) — for leavers
- `engagement_comment` (employee_id, survey_comment) — for a sample of all employees

## 5. Synthetic data plan

No real data is uploaded — we generate it, and doing so well is part of the showcase.
1. **Structured backbone** — a Python generator (`Faker` + encoded business rules) creates employees, departments, dates, and attrition outcomes with **deliberately embedded patterns** (e.g. low engagement + long commute + no recent promotion ⇒ higher attrition). The analysis must have something real to find.
2. **Messy text** — an LLM *writes* the exit interviews and survey comments, **seeded from each employee's row** so the text is consistent with their situation (a leaver who was underpaid writes about compensation).
3. Everything is scripted and reproducible (a reviewer can regenerate the dataset from scratch).

## 6. The four layers (phases)

**Phase 1 — Warehouse + ETL.** Build the star schema and a layered ETL (staging → core → mart) with idempotent loads, plus the SCD2 dimension. Load into the database. *Deliverables:* schema DDL, data generator (structured), ETL scripts, populated DB.

**Phase 2 — Layer A: LLM enrichment.** A provider-agnostic `LLMClient` (one interface, swappable backends) reads each text artifact and emits **strict-schema JSON**: attrition theme(s), sentiment, and driver flags → written back into `fact_employee` and `dim_attrition_theme`. Includes **batching, response caching (cost control), a fallback, and an accuracy eval against a hand-labelled sample**. *Deliverables:* the generator's text step, the enrichment pipeline, the eval.

**Phase 3 — Layer C: Power BI + narrative.** DAX measures and an attrition dashboard (drivers, trends, by team/tenure), **row-level security** for multi-department separation, plus an **LLM narrative layer** that reads the KPIs and writes the "what changed and why" executive summary and anomaly explanations. *Deliverables:* `.pbix` (built by you in Power BI Desktop from data + spec we produce together), DAX measures, narrative generator.

**Phase 4 — Layer B: NL-to-SQL + eval.** A natural-language question → SQL over a **semantic/metrics layer** the model is constrained to (so it can't hallucinate columns), run against the warehouse. Backed by an **eval harness** scoring generated SQL against a gold set of question→query pairs. *Deliverables:* semantic layer, NL-to-SQL service, eval harness.

**Bonus — ML + explainability.** A `scikit-learn` attrition model producing `flight_risk_score`, with **SHAP/LIME** explanations of the drivers (ties to your CV; rare in portfolios). *Deliverables:* training script, model, explainability notebook/report.

## 7. Tech stack (decided)

- **Language:** Python 3.11+, SQL
- **Database:** DuckDB for local/reproducible (zero-setup); design portable to Postgres
- **Synthetic data:** Faker + custom rule engine
- **LLM:** provider-agnostic interface. **Default = Ollama (local, $0, fully reproducible)**; **fast option = Gemini free tier** (synthetic data, so the free-tier training caveat is irrelevant); swappable to OpenAI / Anthropic via config. Cost levers documented: batch (−50%), prompt caching (−~90%).
- **BI:** Power BI (Desktop, free) for dashboards + DAX
- **ML:** scikit-learn + SHAP/LIME
- **Serving/demo (Phase 4 + hosted demo):** FastAPI
- **Ops:** Docker, Git-based CI/CD, pytest

## 8. Repo structure (target)

```
rexcorp-people-analytics/
├── README.md                  # the case study write-up (the story)
├── SPEC.md                    # this document
├── LICENSE
├── docker-compose.yml
├── requirements.txt
├── data/                      # generated artifacts (git-ignored or sampled)
├── src/
│   ├── generate/              # Phase 1+2: synthetic data (structured + text)
│   ├── warehouse/             # Phase 1: schema DDL, ETL (staging→core→mart), SCD2
│   ├── enrich/                # Phase 2: LLMClient, enrichment pipeline, eval
│   ├── narrative/             # Phase 3: LLM KPI narrative + anomaly explainers
│   ├── nl2sql/                # Phase 4: semantic layer, NL→SQL, eval harness
│   └── ml/                    # Bonus: attrition model + SHAP/LIME
├── powerbi/                   # .pbix + DAX measures + dashboard spec
├── eval/                      # gold sets + results
├── tests/
└── slides/                    # the consulting case-study deck
```

## 9. Professional-polish checklist (per the portfolio plan)

- Clear README: problem, approach, how to run, screenshots/demo
- About description + topic tags; pinned on profile
- `requirements.txt` / Docker so it runs; synthetic data reproducible
- Tests in at least the warehouse + enrichment layers
- A hosted/runnable demo (FastAPI) where feasible
- `LICENSE`; meaningful, phase-by-phase commit history

## 10. The phased workflow

1. **(this chat)** Architecture spec — *this document*. ✅
2. **Phase 1 (new chat):** paste this spec → build schema + structured generator + ETL → you run it and push to GitHub.
3. **Phase 2 (new chat):** spec + repo link → build the text generator + LLM enrichment + eval.
4. **Phase 3 (new chat):** spec + repo → Power BI dashboards/DAX + narrative layer.
5. **Phase 4 (new chat):** spec + repo → NL-to-SQL + eval harness.
6. **Bonus + polish:** ML/SHAP, then the slide deck and case-study README.

> Each phase should be genuinely committed to Git before starting the next, so every handoff is a real artifact, not a memory.
