# RexCorp People Analytics

**End-to-end people-analytics platform: a SQL warehouse + LLM text enrichment + Power BI + an attrition model with SHAP/LIME — on a realistic synthetic HR dataset.**

![status](https://img.shields.io/badge/status-built_in_phases-orange)
![Python](https://img.shields.io/badge/Python-3.11+-3776AB)
![DuckDB](https://img.shields.io/badge/Warehouse-DuckDB-FFF000)
![Power BI](https://img.shields.io/badge/BI-Power_BI-F2C811)
![LLM](https://img.shields.io/badge/LLM-provider--agnostic-7048E8)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

> 🚧 **Work in progress.** This is a flagship project built in phases. See **[SPEC.md](SPEC.md)** for the full architecture and roadmap. The checklist near the bottom shows what's live today.

---

## The case

RexCorp is a fictional ~5,000-employee company whose **Chief People Officer** has a problem: regretted attrition is rising, and nobody knows why. This project answers that question end to end — and is framed as a **consulting case study**, not just a dashboard, so it includes the business reasoning (insights, ROI, rollout) alongside the engineering.

## Why this project is different

The real reason people leave isn't in a tidy column — it's buried in **unstructured text**: exit interviews and open-ended survey comments. The core move here is using an **LLM as a data engineer**: it reads that text and turns it into structured fields (theme, sentiment, drivers) that a SQL warehouse can finally analyse. SQL can `GROUP BY` a column; it can't `GROUP BY` a paragraph. The LLM closes that gap.

In doing so, the project deliberately stacks four skills in one coherent system:

- **Data warehousing** — a star schema with a layered ETL and an SCD Type-2 dimension
- **LLM integration** — provider-agnostic enrichment with batching, caching, fallback, and an accuracy eval
- **BI** — Power BI dashboards, DAX, row-level security, and an LLM-written executive narrative
- **Data science** — an explainable attrition model (SHAP/LIME)

## Architecture

The full design — domain, star schema, the four build layers, tech choices, and repo structure — lives in **[SPEC.md](SPEC.md)**. In short, it's a pipeline:

```
synthetic data  →  warehouse + ETL  →  LLM enrichment  →  Power BI + narrative
                                                       →  NL-to-SQL + eval
                                                       →  ML attrition model
```

## Data

No real HR data is used (it's confidential, which is exactly why most portfolios reuse the same public CSVs). Instead the dataset is **synthesised** — a Python generator builds a structured backbone with *deliberately embedded patterns*, and an LLM writes the exit-interview and survey text seeded from each employee's record. Fully reproducible, no real PII.

## Tech stack

Python · SQL · DuckDB (portable to Postgres) · Faker · provider-agnostic LLM (Ollama / Gemini / OpenAI / Anthropic) · Power BI · scikit-learn + SHAP/LIME · FastAPI · Docker · pytest

## Repo structure

See [SPEC.md §8](SPEC.md) for the full tree. Top level: `src/` (generate, warehouse, enrich, narrative, nl2sql, ml), `powerbi/`, `eval/`, `tests/`, `slides/`.

## Running it

A one-command Docker setup lands with **Phase 1**. Until then, [SPEC.md](SPEC.md) is the place to understand the design.

## Roadmap & status

| Phase | Layer | Delivers | Status |
|---|---|---|---|
| 0 | Spec | Architecture & roadmap | ✅ Done |
| 1 | Warehouse + ETL | Star schema, synthetic data, SCD2, layered ETL | 🚧 Next up |
| 2 | A — LLM enrichment | Text → structured columns + accuracy eval | ⬜ Planned |
| 3 | C — BI + narrative | Power BI, DAX, RLS, LLM exec summary | ⬜ Planned |
| 4 | B — NL-to-SQL + eval | Semantic-layer guardrails + eval harness | ⬜ Planned |
| ★ | Bonus — ML | Attrition model + SHAP/LIME explainability | ⬜ Planned |

## License

[MIT](LICENSE) © 2026 Bahareh ChalayAmoly

---

<sub>Built by Bahareh ChalayAmoly · MSc Artificial Intelligence, FAU Erlangen-Nürnberg · [LinkedIn](https://www.linkedin.com/in/bahareh-chalay-amoly)</sub>
