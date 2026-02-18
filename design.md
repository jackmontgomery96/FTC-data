# Design — AIA Snowflake Infrastructure

## Architecture Overview

The repository implements a **model-as-code** pipeline: dbt models (tables and views) are compiled, validated, then deployed to Snowflake (UAT) via GitHub Actions. Validation runs before deployment to reduce runtime failures.

```
┌─────────────────┐     push to main      ┌──────────────────────┐
│  Git (main)     │ ───────────────────► │  GitHub Actions      │
│  tables/views   │   (path-filtered)     │  (views or tables)   │
└─────────────────┘                      └──────────┬───────────┘
                                                    │
                    ┌───────────────────────────────┼───────────────────────────────┐
                    ▼                               ▼                               ▼
            ┌───────────────┐               ┌───────────────┐               ┌───────────────┐
            │ Checkout      │               │ dbt compile   │               │ Pre-validate  │
            │ Set Python    │               │ (tables or    │               │ compiled SQL  │
            │ Install dbt   │               │  views)       │               │ (Python)      │
            │ Create key    │               │               │               │               │
            └───────────────┘               └───────────────┘               └───────┬───────┘
                    │                               │                               │
                    │                               ▼                               │
                    │                       └───────────────────────────────────────┘
                    │                                       │
                    │                                       ▼
                    │                               ┌───────────────┐
                    └──────────────────────────────►│ dbt run       │
                                                    │ (UAT)         │
                                                    └───────┬───────┘
                                                            ▼
                                                    ┌───────────────┐
                                                    │ Snowflake UAT │
                                                    │ tables/views  │
                                                    └───────────────┘
```

## Deployment Flow

1. **Trigger** — Push to `main` with changes in the relevant paths (see **structure.md**).
2. **Environment** — Job runs in the `uat` GitHub environment with Snowflake secrets.
3. **Setup** — Checkout repo, Python 3.11, install dbt-snowflake and python-dotenv, create private key file from secret.
4. **Compile** — `dbt clean` then `dbt compile --select path:models/tables` or `path:models/views` with `profiles-dir .` and `target $ENV`.
5. **Validate** — Python script (`pre_validate_compiled_tables.py` or `pre_validate_compiled_views.py`) runs:
   - Reads compiled SQL from `snowflake-dbt/target/compiled/.../tables` or `.../views`.
   - Enforces no trailing semicolon in compiled SQL.
   - Optionally validates in Snowflake via `EXPLAIN ... CREATE OR REPLACE TABLE/VIEW ... AS {compiled_sql}` (syntax and dependency errors surface here).
6. **Deploy** — `dbt run --select path:models/tables` or `path:models/views` against UAT.

Failure at compile or validate stops the pipeline; no deploy step runs.

## Validation Design

### Pre-validate scripts (views and tables)

- **Input:** Compiled SQL files under `snowflake-dbt/target/compiled/snowflake_dbt/models/{tables|views}/`.
- **Checks:**
  - **Trailing semicolon** — dbt expects models without trailing `;`; script raises if present.
  - **Snowflake validity** — For each compiled SQL, run `EXPLAIN USING TEXT CREATE OR REPLACE {VIEW|TABLE} TEMP_VALIDATE_* AS {compiled_sql}`. Syntax errors increment an error counter; "does not exist" / "not authorized" are treated as missing-dependency skips (warning, not hard fail).
- **Summary:** Script prints counts (total, syntax errors, trailing semicolons, skipped).

### Snowflake connection (scripts)

- **snowflake_connection.py** — Validates required env vars, loads private key from `SNOWFLAKE_PRIVATE_KEY` or `SNOWFLAKE_PRIVATE_KEY_PATH`, returns a Snowflake connector connection (key-pair auth). Used by both validation scripts and any local tooling that needs a connection.

## Model Design (dbt)

- **Tables** — `+materialized: incremental`, `+on_schema_change: append_new_columns`. Stored in `models/tables/`.
- **Views** — `+materialized: view`. Stored in `models/views/`.
- **Lineage** — Models can reference other models via `ref()`. The data catalog / lineage is described in `snowflake-dbt/test.md`; a helper script can generate Mermaid lineage from SQL.

## Security and Secrets

- Private key is injected in CI from GitHub Secrets; written to a file under `snowflake-dbt/` with restricted permissions (`chmod 600`) and used by dbt and (when run from repo root) by Python scripts via `SNOWFLAKE_PRIVATE_KEY_PATH`.
- No long-lived passwords in repo; key-pair auth only.

## Failure Modes and Behavior

- **Compile failure** — Workflow fails; no validation or deploy.
- **Trailing semicolon** — Validation script reports and increments counter; script may still continue for other models (implementation-dependent).
- **Snowflake syntax error** — Validation script increments error count; workflow should fail if any model has a real syntax error (script can exit non-zero when `*_with_errors > 0`).
- **Missing/unauthorized dependency** — Treated as skip (warning); useful when some refs are in another schema or not yet deployed.

## Possible Extensions

- **requirements.txt** — Pin dbt-snowflake, snowflake-connector-python, cryptography, pytest for reproducible builds.
- **Exit code** — Have pre-validate scripts exit with non-zero when `*_with_errors > 0` or `*_with_semicolon > 0` so CI fails explicitly.
- **Multiple environments** — Add workflow targets (e.g. prod) with separate secrets and dbt targets.
- **dbt test** — Run `dbt test` in CI after `dbt run` to enforce data quality.

## Related Docs

- **product.md** — Purpose and value.
- **tech.md** — Stack and config.
- **structure.md** — Repo layout and paths.
