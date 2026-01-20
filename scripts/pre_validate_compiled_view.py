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

def get_view_name(path: str) -> str:
    """Extract view name from file path (filename without .sql extension)"""
    filename = os.path.basename(path)
    return os.path.splitext(filename)[0]

def validate_compiled_sql(compiled_sql: str, view_name: str) -> None:
    if compiled_sql.endswith(";"):
        raise ValueError(
            f"❌ Trailing semicolon detected in view '{view_name}'. "
            "dbt models must not end with ';'"
        )
    else:
        logging.info(f"✅ No trailing semicolon detected for view '{view_name}'")

def validate_view():
    view_name = get_view_name(COMPILED_VIEW_PATH)
    compiled_sql = read_compiled_sql(COMPILED_VIEW_PATH)
    validate_compiled_sql(compiled_sql, view_name)

    conn = get_snowflake_connection()
    try:
        try:
            logging.info(f"Validating compiled view SQL in Snowflake for view '{view_name}'...")
            conn.execute_string(f"""
            BEGIN;
            CREATE OR REPLACE VIEW TEMP_VALIDATE_VIEW AS
            {compiled_sql}
            ROLLBACK;
            """)
            logging.info(f"✅ View syntax is valid for view '{view_name}'")
        except Exception as e:
            logging.error(f"❌ View syntax validation failed for view '{view_name}'")
            logging.error(f"Error details: {str(e)}")
            raise
    finally:
        conn.close()

if __name__ == "__main__":
    validate_view()
