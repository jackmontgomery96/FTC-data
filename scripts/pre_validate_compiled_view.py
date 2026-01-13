import os
import logging
import snowflake.connector
from snowflake_connection import get_snowflake_connection

logging.basicConfig(level=logging.INFO)

COMPILED_VIEW_PATH = (
    "snowflake-dbt/target/compiled/"
    "snowflake_dbt/models/views/"
    "ab_mpr_monthly_insightsreads_ltc_vw.sql"
)

def read_compiled_sql(path: str) -> str:
    if not os.path.exists(path):
        raise FileNotFoundError(f"Compiled SQL not found: {path}")

    with open(path, "r") as f:
        sql = f.read()

    return sql.strip().rstrip(";")

def validate_view():
    compiled_sql = read_compiled_sql(COMPILED_VIEW_PATH)

    conn = get_snowflake_connection()
    try:
        cur = conn.cursor()
        try:
            logging.info("Validating compiled view SQL in Snowflake...")
            cur.execute("BEGIN")
            cur.execute(f"""
                CREATE OR REPLACE VIEW TEMP_VALIDATE_VIEW AS
                {compiled_sql};
            """)
            cur.execute("ROLLBACK")
            logging.info("✅ View syntax is valid")
        except Exception as e:
            logging.error("❌ View syntax validation failed")
            raise
        finally:
            cur.close()
    finally:
        conn.close()

if __name__ == "__main__":
    validate_view()
