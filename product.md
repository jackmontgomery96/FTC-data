# Product Overview — AIA Snowflake Infrastructure

## Purpose

**aia-snowflake-infra** is the infrastructure repository for the **AIA (Analytics & Insights & AI) squad**. It hosts the source-of-truth definitions for Snowflake **tables** and **views** that power analytics, reporting, and downstream AI/ML and product workloads.

## What It Delivers

- **Data model as code** — Table and view definitions are version-controlled SQL (dbt models), enabling review, rollback, and audit.
- **Automated deployment** — Changes to tables or views on `main` trigger CI/CD workflows that validate and deploy to the **UAT** Snowflake environment.
- **Pre-deploy validation** — Compiled dbt SQL is validated (syntax, conventions, optional Snowflake dry-run) before deployment to catch errors early.

## Who It Serves

- **Data engineers** — Author and maintain dbt models (tables and views).
- **Analysts and product teams** — Consume the deployed tables and views in Snowflake for reporting and analytics.
- **Platform / DevOps** — Use the repo and workflows to manage Snowflake schema and object lifecycle.

## Value

- **Single source of truth** for AIA squad’s Snowflake table and view definitions.
- **Consistency** across environments via dbt and environment-specific profiles.
- **Quality gates** (e.g., no trailing semicolons, optional Snowflake validation) reduce production failures.
- **Traceability** through Git history and path-based workflow triggers (tables vs views).

## Scope

- **In scope:** dbt models for **tables** (incremental) and **views**, deployment to UAT, and validation scripts.
- **Out of scope (in this repo):** Raw data ingestion, orchestration/scheduling, and non-Snowflake systems unless referenced for context.

## Key Documents

- **tech.md** — Technology stack and tooling.
- **structure.md** — Repository layout and important paths.
- **design.md** — Architecture, deployment flow, and validation design.
