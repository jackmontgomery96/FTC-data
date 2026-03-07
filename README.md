# aia-snowflake-infra

Infrastructure repository for the **AIA squad**, containing Snowflake **table** and **view** definitions (dbt models). Changes to `main` trigger CI/CD workflows that validate and deploy to UAT.

## Documentation

| Document   | Description |
|-----------|-------------|
| [product.md](product.md)   | Purpose, scope, and value |
| [tech.md](tech.md)         | Technology stack and configuration |
| [structure.md](structure.md) | Repository layout and key paths |
| [design.md](design.md)     | Architecture, deployment, and validation |

## Setup

**Prerequisites:** Python 3.11+, Snowflake account with key-pair auth

1. **Clone and create virtual environment**
   ```powershell
   git clone <repo-url>
   cd aia-snowflake-infra
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1   # Windows
   # source .venv/bin/activate     # macOS/Linux
   ```

2. **Install dependencies**
   ```powershell
   pip install -r requirements.txt
   ```

3. **Configure Snowflake (local development)**
   - Copy `.env.example` to `scripts/.env`
   - Fill in your Snowflake account, user, role, warehouse, database, schema
   - Set `SNOWFLAKE_PRIVATE_KEY` or `SNOWFLAKE_PRIVATE_KEY_PATH` for key-pair auth
   - Ensure `snowflake-dbt/profiles.yml` targets your environment

4. **Run dbt**
   ```powershell
   cd snowflake-dbt
   dbt compile --profiles-dir . --target uat
   dbt run --profiles-dir . --target uat
   ```

5. **Run tests**
   ```powershell
   pytest test_cases/ -v
   ```

## Quick start

- **dbt project:** `snowflake-dbt/` — run `dbt compile` / `dbt run` from there with `--profiles-dir .` and target (e.g. `uat`).
- **Validation scripts:** `scripts/` — pre-deploy validation for compiled views and tables (see [design.md](design.md)).
