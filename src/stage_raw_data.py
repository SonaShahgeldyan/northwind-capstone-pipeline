
import requests
import pandas as pd
from sqlalchemy import text, inspect

from src.db_connector import get_engine

from src.config import (
    RAW_DATA_DIR,
    GITHUB_RAW_URL,
    TABLES,
)


def extract_raw_data():
    """Download raw Northwind CSV files from GitHub."""

    RAW_DATA_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    downloaded_files = []

    for table in TABLES:

        url = f"{GITHUB_RAW_URL}/{table}.csv"

        file_path = RAW_DATA_DIR / f"raw_{table}.csv"

        response = requests.get(
            url,
            timeout=60
        )

        response.raise_for_status()

        file_path.write_bytes(response.content)

        downloaded_files.append(file_path)

        print(f"[OK] Downloaded: {file_path.name}")

    print(
        f"\nSuccessfully downloaded "
        f"{len(downloaded_files)} CSV files."
    )

    return downloaded_files


# Order of loading based on foreign key dependencies
LOAD_ORDER = [
    "categories",
    "customers",
    "regions",
    "shippers",
    "suppliers",
    "employees",
    "territories",
    "products",
    "orders",
    "employee_territories",
    "order_details",
]


def read_raw_csv(table):
    """Read CSV without automatic type conversion."""

    file_path = RAW_DATA_DIR / f"raw_{table}.csv"

    df = pd.read_csv(
        file_path,
        dtype=str,
        keep_default_na=False,
        encoding="utf-8-sig"
    )

    # Convert source NULL markers to SQL NULL
    df = df.replace({"NULL": None})

    return df


def clear_staging(connection):
    """Delete existing rows in reverse dependency order."""

    for table in reversed(LOAD_ORDER):

        if table == "employees":
            connection.execute(
                text("""
                    UPDATE stg.employees
                    SET reportsTo = NULL
                """)
            )

        connection.execute(
            text(f"DELETE FROM stg.`{table}`")
        )


def load_employees(df, connection):
    """Load employees with self-referencing foreign key."""

    employees = df.copy()

    # First insert employees without managers
    employees["reportsTo"] = None

    employees.to_sql(
        name="employees",
        con=connection,
        schema="stg",
        if_exists="append",
        index=False
    )

    # Restore original manager relationships
    for row in df.to_dict("records"):

        connection.execute(
            text("""
                UPDATE stg.employees
                SET reportsTo = :manager_id
                WHERE employeeID = :employee_id
            """),
            {
                "manager_id": row["reportsTo"],
                "employee_id": row["employeeID"]
            }
        )


def load_staging():
    """Load all raw CSV files into staging tables."""

    engine = get_engine("stg")

    try:
        frames = {
            table: read_raw_csv(table)
            for table in LOAD_ORDER
        }

        total_rows = 0

        with engine.begin() as connection:

            inspector = inspect(connection)

            # Validate table structure before deleting data
            for table, df in frames.items():

                db_columns = [
                    column["name"]
                    for column in inspector.get_columns(
                        table, schema="stg"
                    )
                ]

                if db_columns != list(df.columns):
                    raise ValueError(
                        f"Column mismatch: {table}"
                    )

                pk = inspector.get_pk_constraint(
                    table, schema="stg"
                )

                if not pk.get("constrained_columns"):
                    raise ValueError(
                        f"Missing primary key: {table}"
                    )

            clear_staging(connection)

            for table in LOAD_ORDER:

                df = frames[table]

                if table == "employees":
                    load_employees(df, connection)

                else:
                    df.to_sql(
                        name=table,
                        con=connection,
                        schema="stg",
                        if_exists="append",
                        index=False,
                        chunksize=500
                    )

                # Validate row count
                row_count = connection.execute(
                    text(
                        f"SELECT COUNT(*) "
                        f"FROM stg.`{table}`"
                    )
                ).scalar_one()

                if row_count != len(df):
                    raise ValueError(
                        f"Row count mismatch: {table}"
                    )

                total_rows += row_count

                print(
                    f"[OK] Loaded {table}: "
                    f"{row_count} rows"
                )

        print(
            f"\nSuccessfully loaded "
            f"{total_rows} rows into staging."
        )

    finally:
        engine.dispose()
