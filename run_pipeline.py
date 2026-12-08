
from src.config import SQL_DIR, TABLES

from src.validate_staging import validate_staging

from src.db_connector import (
    test_connection,
    execute_sql_file,
)

from src.stage_raw_data import (
    extract_raw_data,
    load_staging,
)


def main():

    print("=" * 60)
    print("NORTHWIND ENTERPRISE ANALYTICS PIPELINE")
    print("=" * 60)

    # Step 1: Extract source data
    print("\nSTEP 1: EXTRACT RAW DATA FROM GITHUB\n")

    files = extract_raw_data()

    if len(files) != len(TABLES):
        raise RuntimeError(
            f"Expected {len(TABLES)} source CSV files."
        )

    # Step 2: Initialize database
    print("\nSTEP 2: DATABASE INITIALIZATION\n")

    test_connection()

    execute_sql_file(
        SQL_DIR / "01_create_db_and_schemas.sql"
    )

    # Step 3: Create staging tables
    print("\nSTEP 3: CREATE STAGING TABLES\n")

    execute_sql_file(
        SQL_DIR / "02_create_staging.sql",
        database="stg"
    )

    # Step 4: Load raw data
    print("\nSTEP 4: LOAD RAW DATA INTO STAGING\n")

    load_staging()

    # Step 5: Validate staging data
    print("\nSTEP 5: VALIDATE STAGING DATA\n")

    validate_staging()

    print("\n" + "=" * 60)
    print("PIPELINE COMPLETED SUCCESSFULLY")
    print("=" * 60)


if __name__ == "__main__":
    main()
