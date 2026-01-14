import os
import logging
import snowflake.connector
from snowflake_connection import get_snowflake_connection

logging.basicConfig(level=logging.INFO)

COMPILED_VIEW_PATH = (
    "snowflake-dbt/target/compiled/"
    "snowflake_dbt/models/views/"
    "ab_mpr_semi_monthly_insightsreads_ltc_vw.sql"
)

def read_compiled_sql(path: str) -> str:
    if not os.path.exists(path):
        raise FileNotFoundError(f"Compiled SQL not found: {path}")

    with open(path, "r") as f:
        sql = f.read()

    return sql.strip()

def validate_compiled_sql(compiled_sql: str) -> None:
    if compiled_sql.endswith(";"):
        raise ValueError(
        "❌ Trailing semicolon detected. "
        "dbt models must not end with ';'"
    )
    else:
        logging.info("✅ No trailing semicolon detected")

def validate_view():
    compiled_sql = read_compiled_sql(COMPILED_VIEW_PATH)
    validate_compiled_sql(compiled_sql)

    conn = get_snowflake_connection()
    try:
        try:
            logging.info("Validating compiled view SQL in Snowflake...")
            conn.execute_string(f"""
            BEGIN;
            CREATE OR REPLACE VIEW TEMP_VALIDATE_VIEW AS
            {compiled_sql}
            ROLLBACK;
            """)
            logging.info("✅ View syntax is valid")
        except Exception as e:
            logging.error("❌ View syntax validation failed")
            raise
    finally:
        conn.close()

if __name__ == "__main__":
    validate_view()
