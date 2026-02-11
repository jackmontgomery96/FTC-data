import os
import logging
from snowflake.connector import SnowflakeConnection
from snowflake.connector.errors import ProgrammingError
from snowflake_connection import get_snowflake_connection

logging.basicConfig(level=logging.INFO)

total_tables = 0
table_with_errors = 0
table_with_semicolon = 0
table_with_missing_deps = 0

COMPILED_TABLE_PATH = (
    "snowflake-dbt/target/compiled/"
    "snowflake_dbt/models/tables"
)

def read_compiled_sql(path: str) -> str:
    if not os.path.exists(path):
        raise FileNotFoundError(f"Compiled SQL not found: {path}")

    with open(path, "r", encoding="utf-8", errors="replace") as f:
        sql = f.read()

    return sql.strip()

def get_table_name(path: str) -> str:
    """Extract table name from file path (filename without .sql extension)"""
    filename = os.path.basename(path)
    return os.path.splitext(filename)[0]

def validate_compiled_sql(compiled_sql: str, table_name: str) -> None:
    if compiled_sql.endswith(";"):
        raise ValueError(
            f"❌ Trailing semicolon detected in table '{table_name}'. "
            "dbt models must not end with ';'"
        )
    else:
        logging.info(f"✅ No trailing semicolon detected for table '{table_name}'")

def validate_table(table_path: str, conn: SnowflakeConnection) -> None:
    table_name = get_table_name(table_path)
    compiled_sql = read_compiled_sql(table_path)
    try:
        validate_compiled_sql(compiled_sql, table_name)
    except ValueError as ve:
        global table_with_semicolon
        table_with_semicolon += 1
        return

    try:
        logging.info(f"Validating compiled table SQL in Snowflake for table '{table_name}'...")
        conn.execute_string(f"""
        EXPLAIN USING TEXT
        CREATE OR REPLACE TABLE TEMP_VALIDATE_TABLE AS
        {compiled_sql}
        """)
        logging.info(f"✅ Table syntax is valid for table '{table_name}'")
    except ProgrammingError as e:
        err_str = str(e).lower()
        if any(x in err_str for x in ("does not exist", "not authorized")):
            global table_with_missing_deps
            table_with_missing_deps += 1
            logging.warning(
                f"⚠️ Skipped (missing/unauthorized dependency): '{table_name}' — {str(e)}"
            )
        else:
            global table_with_errors
            table_with_errors += 1
            logging.error(f"❌ Table syntax validation failed for table '{table_name}'")
            logging.error(f"Error details: {str(e)}")
    except Exception as e:
        global table_with_errors
        table_with_errors += 1
        logging.error(f"❌ Table syntax validation failed for table '{table_name}'")
        logging.error(f"Error details: {str(e)}")

def main():
    conn = get_snowflake_connection()
    try:
        for table_path in os.listdir(COMPILED_TABLE_PATH):
            global total_tables
            total_tables += 1
            validate_table(f"{COMPILED_TABLE_PATH}/{table_path}", conn)
    finally:
        conn.close()

    print("Validation Summary:")
    print(f"Total tables validated: {total_tables}")
    print(f"Tables with syntax errors: {table_with_errors}")
    print(f"Tables with trailing semicolons: {table_with_semicolon}")
    print(f"Tables skipped (missing/unauthorized dependency): {table_with_missing_deps}")

if __name__ == "__main__":
    main()