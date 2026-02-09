import os
import logging
from snowflake.connector import SnowflakeConnection
from snowflake.connector.errors import ProgrammingError
from snowflake_connection import get_snowflake_connection

logging.basicConfig(level=logging.INFO)

total_views = 0
view_with_errors = 0
view_with_semicolon = 0
view_with_missing_deps = 0

COMPILED_VIEW_PATH = (
    "snowflake-dbt/target/compiled/"
    "snowflake_dbt/models/views"
)

def read_compiled_sql(path: str) -> str:
    if not os.path.exists(path):
        raise FileNotFoundError(f"Compiled SQL not found: {path}")

    with open(path, "r", encoding="utf-8", errors="replace") as f:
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
        EXPLAIN USING TEXT
        CREATE OR REPLACE VIEW TEMP_VALIDATE_VIEW AS
        {compiled_sql}
        """)
        logging.info(f"✅ View syntax is valid for view '{view_name}'")
    except ProgrammingError as e:
        err_str = str(e).lower()
        if any(x in err_str for x in ("does not exist", "not authorized")):
            global view_with_missing_deps
            view_with_missing_deps += 1
            logging.warning(
                f"⚠️ Skipped (missing/unauthorized dependency): '{view_name}' — {str(e)}"
            )
        else:
            global view_with_errors
            view_with_errors += 1
            logging.error(f"❌ View syntax validation failed for view '{view_name}'")
            logging.error(f"Error details: {str(e)}")
    except Exception as e:
        # global view_with_errors
        view_with_errors += 1
        logging.error(f"❌ View syntax validation failed for view '{view_name}'")
        logging.error(f"Error details: {str(e)}")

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
    print(f"Views skipped (missing/unauthorized dependency): {view_with_missing_deps}")

if __name__ == "__main__":
    main()