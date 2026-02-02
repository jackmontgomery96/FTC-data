import os
import logging
from snowflake.connector import SnowflakeConnection
from snowflake_connection import get_snowflake_connection

logging.basicConfig(level=logging.INFO)

total_views = 0
view_with_errors = 0
view_with_semicolon = 0

COMPILED_VIEW_PATH = (
    "snowflake-dbt/target/compiled/"
    "snowflake_dbt/models/views"
)

def read_compiled_sql(path: str) -> str:
    if not os.path.exists(path):
        raise FileNotFoundError(f"Compiled SQL not found: {path}")

    with open(path, "r") as f:
        sql = f.read()

    sql = sql.strip()
    if sql.endswith(';'):
        sql = sql[:-1].rstrip()
    return sql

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

def validate_view(view_path: str, conn: SnowflakeConnection) -> None:
    view_name = get_view_name(view_path)
    compiled_sql = read_compiled_sql(view_path)
    try:
        validate_compiled_sql(compiled_sql, view_name)
    except ValueError as ve:
        global view_with_semicolon
        view_with_semicolon += 1
        return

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
        global view_with_errors
        view_with_errors += 1
        raise

def main():
    conn = get_snowflake_connection()
    try:
        for view_path in os.listdir(COMPILED_VIEW_PATH):
            global total_views
            total_views += 1
            validate_view(f"{COMPILED_VIEW_PATH}/{view_path}", conn)
    finally:
        conn.close()

    print("Validation Summary:")
    print(f"Total views validated: {total_views}")
    print(f"Views with syntax errors: {view_with_errors}")
    print(f"Views with trailing semicolons: {view_with_semicolon}")

if __name__ == "__main__":
    main()