import logging
import os
import sys

# Ensure parent folder is in sys.path to import snowflake_connection
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from snowflake_connection import get_snowflake_connection

logging.basicConfig(level=logging.INFO)

# ✅ Hardcode the view name for now
VIEW_FILE = "snowflake-dbt/models/views/ab_mpr_monthly_insightsreads_ltc_vw.sql"

def read_view_sql(file_path: str) -> str:
    if not os.path.exists(file_path):
        raise FileNotFoundError(f"View SQL file not found: {file_path}")
    with open(file_path, "r") as f:
        sql = f.read()
    return sql

def validate_view(view_name: str, sql: str):
    conn = get_snowflake_connection()
    try:
        cur = conn.cursor()
        try:
            logging.info(f"Validating view {view_name}...")
            # Wrap in transaction + rollback to check syntax
            cur.execute(f"BEGIN; CREATE OR REPLACE VIEW TEMP_VALIDATE AS {sql}; ROLLBACK;")
            logging.info(f"✅ Syntax OK for view {view_name}")
        except Exception as e:
            logging.error(f"❌ Syntax error in view {view_name}: {e}")
            raise
        finally:
            cur.close()
    finally:
        conn.close()

if __name__ == "__main__":
    view_name = os.path.splitext(os.path.basename(VIEW_FILE))[0]
    view_sql = read_view_sql(VIEW_FILE)
    validate_view(VIEW_NAME, VIEW_SQL)
