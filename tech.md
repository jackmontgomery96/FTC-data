# Technology Stack — AIA Snowflake Infrastructure

## Core Technologies

| Layer | Technology | Purpose |
|-------|------------|--------|
| **Data warehouse** | Snowflake | Host for tables and views; target for dbt runs |
| **Transformation / modeling** | dbt (Data Build Tool) | Define tables and views as code; compile and run against Snowflake |
| **Adapter** | dbt-snowflake | Connects dbt to Snowflake (profiles, execution) |
| **CI/CD** | GitHub Actions | Run validation and deployment on push to `main` |
| **Scripting** | Python 3.11 | Validation scripts and Snowflake connectivity |

## Key Dependencies

- **dbt-snowflake** — dbt adapter for Snowflake (installed in CI via `pip install dbt-snowflake`).
- **python-dotenv** — Load `.env` for local development (used by `snowflake_connection.py`).
- **snowflake-connector-python** — Connect to Snowflake from Python (key-pair auth).
- **cryptography** — Load and serialize PEM private keys for Snowflake key-pair authentication.
- **pytest** — Unit tests for validation scripts (e.g. `test_pre_validate_compiled_view.py`).

## Authentication

- **Snowflake:** Key-pair authentication.
  - Private key provided via GitHub Secrets (`SNOWFLAKE_PRIVATE_KEY`) or file (`SNOWFLAKE_PRIVATE_KEY_PATH`, e.g. `private_key.p8`).
  - dbt uses `profiles.yml` with `private_key_path`; Python scripts use `snowflake_connection.py` (env or file).
- **GitHub:** Workflows use repository secrets for `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, `SNOWFLAKE_ROLE`, `SNOWFLAKE_DATABASE`, `SNOWFLAKE_WAREHOUSE`, `SNOWFLAKE_SCHEMA`, `SNOWFLAKE_PRIVATE_KEY`.

## Environments

- **UAT** — Default target in `profiles.yml`; workflows deploy to the `uat` GitHub environment using the above secrets.

## Configuration Files

- **snowflake-dbt/dbt_project.yml** — dbt project name, paths, and model settings (tables: incremental, views: view, `on_schema_change: append_new_columns`).
- **snowflake-dbt/profiles.yml** — Snowflake connection (account, user, role, database, warehouse, schema, `authenticator: snowflake`, `private_key_path` from env).

## Tool Versions (CI)

- **Python:** 3.11 (`actions/setup-python@v4`).
- **Checkout:** `actions/checkout@v4`.
- **dbt:** Installed via pip in workflow (no pinned version in repo; consider adding `requirements.txt` or workflow pin for reproducibility).

## Related Docs

- **structure.md** — Where configs and scripts live.
- **design.md** — How validation and deployment use this stack.
