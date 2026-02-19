# aia-snowflake-infra

Infrastructure repository for the **AIA squad**, containing Snowflake **table** and **view** definitions (dbt models). Changes to `main` trigger CI/CD workflows that validate and deploy to UAT.

## Documentation

| Document   | Description |
|-----------|-------------|
| [product.md](product.md)   | Purpose, scope, and value |
| [tech.md](tech.md)         | Technology stack and configuration |
| [structure.md](structure.md) | Repository layout and key paths |
| [design.md](design.md)     | Architecture, deployment, and validation |

## Quick start

- **dbt project:** `snowflake-dbt/` — run `dbt compile` / `dbt run` from there with `--profiles-dir .` and target (e.g. `uat`).
- **Validation scripts:** `scripts/` — pre-deploy validation for compiled views and tables (see [design.md](design.md)).
