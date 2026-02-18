# Repository Structure — AIA Snowflake Infrastructure

## Top-Level Layout

```
aia-snowflake-infra/
├── .github/
│   └── workflows/
│       ├── deploy-snowflake-models-views.yml   # Deploy views on push (views path)
│       └── deploy-snowflake-models-tables.yml  # Deploy tables on push (tables path)
├── scripts/
│   ├── snowflake_connection.py                  # Snowflake connection (key-pair auth)
│   ├── pre_validate_compiled_views.py          # Validate compiled view SQL before deploy
│   └── pre_validate_compiled_tables.py          # Validate compiled table SQL before deploy
├── snowflake-dbt/                               # dbt project root
│   ├── dbt_project.yml                          # Project config, model paths, materializations
│   ├── profiles.yml                             # Snowflake connection (env vars)
│   ├── models/
│   │   ├── tables/                              # Incremental table models (*.sql)
│   │   └── views/                               # View models (*.sql)
│   ├── target/                                  # dbt compile/run output (e.g. compiled SQL)
│   ├── analysis/, macros/, seeds/, tests/        # Standard dbt dirs
│   └── test.md                                  # Data catalog / lineage notes
├── test_cases/
│   └── test_pre_validate_compiled_view.py       # Pytest tests for view validation script
├── README.md
├── product.md                                   # Product overview
├── tech.md                                      # Technology stack
├── structure.md                                 # This file
└── design.md                                    # Architecture and design
```

## Key Paths

| Path | Description |
|------|-------------|
| `snowflake-dbt/models/tables/` | dbt models materialized as **incremental tables** |
| `snowflake-dbt/models/views/` | dbt models materialized as **views** |
| `snowflake-dbt/target/compiled/snowflake_dbt/models/` | Compiled SQL produced by `dbt compile` (used by validation scripts) |
| `scripts/` | Python scripts for Snowflake connection and pre-deploy validation |
| `test_cases/` | Pytest tests for validation logic |
| `.github/workflows/` | GitHub Actions workflows (path-based triggers for tables vs views) |

## Workflow Triggers (Paths)

- **Deploy views:** Changes under `snowflake-dbt/models/views/**`, `dbt_project.yml`, `profiles.yml`, views workflow file, `scripts/pre_validate_compiled_views.py`.
- **Deploy tables:** Changes under `snowflake-dbt/models/tables/**`, `dbt_project.yml`, `profiles.yml`, tables workflow file, `scripts/pre_validate_compiled_tables.py`.

## Important Files

- **snowflake_connection.py** — Central Snowflake connection helper; requires `SNOWFLAKE_*` env vars and key-pair (env or file).
- **pre_validate_compiled_views.py** — Reads compiled view SQL from `snowflake-dbt/target/compiled/.../views`, checks trailing semicolons, optionally validates in Snowflake via `EXPLAIN`.
- **pre_validate_compiled_tables.py** — Same pattern for compiled table SQL.
- **dbt_project.yml** — Defines `tables` (incremental) and `views` (view), plus `on_schema_change: append_new_columns`.

## Related Docs

- **product.md** — What the repo delivers.
- **tech.md** — Technologies and config files.
- **design.md** — Deployment and validation flow.
