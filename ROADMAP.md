# GA4 Analytics Copilot — Self-Paced Roadmap

One flagship project, built in 5 modules. Each module is useful on its own,
adds one resume line, and is "done" only when all three boxes are ticked:

- **Build**: the code runs and is pushed to GitHub
- **Learn**: you can explain every concept without notes
- **Prove**: you answered the interview questions out loud

Go at your own speed. Never skip a box. Tick with `[x]`.

```
GA4 raw (BigQuery public) ──► dbt warehouse ──► Semantic layer ──► AI layer
   M0                           M1                M2                M3 digest + anomaly RCA → Slack
                                                                    M4 ask-your-data agent + evals
                                                                    M5 MCP server
```

---

## M0 — Setup (things only you can do)
- [ ] Add dbt to PATH: `echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc`
- [ ] Install VS Code (dmg in Downloads) + extensions: dbt Power User, SQLFluff
- [ ] Google Cloud: create project (e.g. `ga4-copilot`), open BigQuery, note the **project ID**
- [ ] Install gcloud CLI and run `gcloud auth application-default login`
- [ ] `export GCP_PROJECT=<your-project-id>` (add to ~/.zshrc)
- [ ] `cd dbt && dbt debug` → "All checks passed!"
- [ ] GitHub: create empty repo `ga4-analytics-copilot`, push this folder
- [ ] (for M3+) Anthropic API key in `.env` as `ANTHROPIC_API_KEY=` — never commit `.env`
- [ ] (for M3+) Slack: create a free workspace + Incoming Webhook, put URL in `.env` as `SLACK_WEBHOOK_URL=`

---

## M1 — dbt warehouse  → unlocks: *dbt, Data Modeling, Data Quality Testing*
**Build**
- [ ] `dbt deps` and `dbt build` succeed
- [ ] Staging: `stg_ga4__events` (incremental, partitioned, event params unnested via macro)
- [ ] Intermediate: `int_sessions`
- [ ] Marts: `fct_sessions`, `fct_purchases`, `dim_users`, `fct_daily_kpis`, `fct_weekly_retention`
- [x] 31 tests passing on BigQuery (incl. "table not empty" guard); break one on purpose, watch it fail, fix it
- [x] Export marts to local Parquet: `.venv/bin/python scripts/export_to_local.py`
- [x] DuckDB lab (`dbt_local/`): incremental `delete+insert` + SCD2 snapshot, replayed day by day: `scripts/replay_local.sh`
- [ ] Run the replay yourself and explain each column of its output
- [ ] `dbt docs generate && dbt docs serve` — screenshot lineage for README

**Why two projects?** The free BigQuery sandbox (1) deletes date partitions older than 60 days and
(2) blocks MERGE/INSERT/UPDATE. So BigQuery rebuilds full tables, and incremental + snapshots
are practised on DuckDB. Know this story; it's a strong interview answer about platform constraints.

**Learn** (explain each in 1 minute)
- [ ] source vs ref, and why ref builds the DAG
- [ ] view vs table vs incremental vs ephemeral — when to use each
- [ ] `is_incremental()`, insert_overwrite vs merge, why partition by date
- [ ] Grain of each mart; fact vs dimension; why staging is 1:1 with source
- [ ] Generic vs singular tests; dbt_utils / dbt_expectations
- [ ] Jinja + macros (read `macros/ga4_param.sql`)
- [ ] Snapshots / SCD Type 2

**Prove** — interview questions
- [ ] "Walk me through your project's layers and why."
- [ ] "A dashboard number is wrong. How do you debug it in dbt?"
- [ ] "Your incremental model has duplicates. Why, and how do you fix it?"
- [ ] "How would you organise 200 models across 5 teams?"
- [ ] "How do you control BigQuery cost in dbt?"

---

## M2 — Semantic layer, CI, orchestration → unlocks: *Semantic Layer / MetricFlow, GitHub Actions, Airflow+dbt*
**Build**
- [x] Semantic models on `fct_sessions`, `fct_purchases`, `dim_users` + daily time spine
- [x] 16 metrics: sessions, active users, new users, engagement / add-to-cart / conversion rates, orders, revenue, buyers, AOV, revenue per active user, cumulative revenue
- [x] Query metrics from CLI: `mf query --metrics revenue,orders --group-by metric_time__month`
- [x] `mf validate-configs` passes against BigQuery (0 errors)
- [x] GitHub Actions `validate` job: dbt parse + semantic validation on every push / PR
- [x] GitHub Actions `build` job on BigQuery: 34/34 pass, keyless auth via Workload Identity Federation
      (service account `github-dbt` has only BigQuery Job User + Data Editor; only this repo may use it)
- [x] Daily schedule: same workflow, cron 07:00 IST
- [ ] Learn: explain Workload Identity Federation vs a downloaded JSON key (why keyless is safer)
- [ ] D7 retention as a metric (stretch: conversion metric type) — today it lives in `fct_weekly_retention`

**Try:** `mf query --metrics revenue,average_order_value --group-by purchase__order_device_category`
and explain why `purchase__` is in the name (entity prefix: which semantic model the dimension comes from).

**Learn**
- [ ] Entities, dimensions, measures; simple vs ratio vs cumulative vs derived metrics
- [ ] Why AI agents should query metrics, not raw tables
- [ ] Slim CI (`state:modified+`), defer
- [ ] dbt v1 vs v2 (Fusion) — what changed

**Prove**
- [ ] "Two teams report different revenue. How does a semantic layer fix it?"
- [ ] "What runs in your CI and why?"

---

## M3 — AI digest + anomaly RCA in Slack → unlocks: *Claude API, AI-powered alerting*
**Build**
- [ ] Python: read `fct_daily_kpis`, detect anomalies (z-score + week-over-week)
- [ ] On anomaly: auto-slice by device / country / source to find the driver
- [ ] Claude API turns the numbers into a short, plain-English RCA
- [ ] Post daily digest + alerts to Slack
- [ ] Guardrails: Claude only explains numbers it was given; numbers are never generated

**Learn**
- [ ] Messages API, system prompts, structured (JSON) output
- [ ] Token cost; which model for which job
- [ ] Why the stats do detection and the LLM only explains

**Prove**
- [ ] "How do you stop the LLM from inventing numbers?"
- [ ] "How do you avoid alert fatigue?"

---

## M4 — Ask-your-data agent + evals → unlocks: *LLM agents, tool use, evals*
**Build**
- [ ] Agent with tools: `list_metrics`, `query_metric`, `run_readonly_sql`
- [ ] Prefers semantic-layer metrics; SQL only as fallback, read-only, row-limited
- [ ] Eval set: 30 business questions + expected answers
- [ ] Score accuracy; write it in README (this number goes on the resume)
- [ ] Slack or CLI interface

**Learn**
- [ ] Tool use / agent loop
- [ ] Text-to-SQL failure modes; why metrics layer improves accuracy
- [ ] How to design and score evals

**Prove**
- [ ] "How do you know your agent is right?"
- [ ] "What happens when a user asks something the data can't answer?"

---

## M5 — MCP server → unlocks: *MCP, Claude Code*
**Build**
- [ ] Python MCP server exposing `list_metrics`, `query_metric`, `explain_drop`
- [ ] Connect it to Claude (Desktop / Code) and demo a question end to end
- [ ] Try the official dbt MCP server against this project and compare

**Learn**
- [ ] MCP: servers, tools, resources, transports
- [ ] MCP vs plain tool use in the API

**Prove**
- [ ] "What is MCP and why does it matter for analytics teams?"

---

## M6 — Ship it
- [ ] README: problem, architecture diagram, lineage screenshot, results, how to run
- [ ] 2-minute demo video / GIF
- [ ] Fill real numbers into the resume line (models, tests, eval accuracy)
- [ ] LinkedIn post
- [ ] Full mock interview: SQL + dbt + project walkthrough

### Resume line (fill the [X] after building)
> **GA4 Analytics Copilot**: Built a production-style dbt project on BigQuery ([X] models, [X] tests, incremental models, snapshots, semantic-layer metrics, CI on GitHub Actions), with Claude-powered anomaly RCA alerts in Slack and an ask-your-data agent exposed over MCP, scoring [X]/30 on an evaluation set.

---

## Parallel prep (every day, ~1.5 hrs)
- [ ] 5 SQL problems (window functions, CTEs, funnels, retention)
- [ ] 1 product/analytics case (metric drop, A/B test, sizing)
- [ ] 2 jobs bookmarked for Jan 1 with JD notes
