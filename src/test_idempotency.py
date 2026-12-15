
import hashlib
import subprocess
import sys

from sqlalchemy import text

from src.db_connector import get_engine

TABLES = {
    "dim_customer": "customer_key",
    "dim_product": "product_key",
    "dim_employee": "employee_key",
    "dim_shipper": "shipper_key",
    "dim_geography": "geography_key",
    "dim_date": "date_key",
    "fact_sales": "sales_key"
}

def get_snapshot():
    """Create warehouse fingerprints."""

    engine = get_engine("dw")
    snapshot = {}

    try:
        with engine.connect() as connection:

            for table, key in TABLES.items():

                print(
                    f"[PROCESSING] {table}...",
                    flush=True
                )

                # Optimized snapshot for date dimension
                if table == "dim_date":

                    stats = connection.execute(
                        text("""
                            SELECT
                                COUNT(*) AS row_count,
                                MIN(full_date) AS min_date,
                                MAX(full_date) AS max_date
                            FROM dw.dim_date
                        """)
                    ).mappings().one()

                    checksum = connection.execute(
                        text("""
                            CHECKSUM TABLE dw.dim_date
                            EXTENDED
                        """)
                    ).one()[1]

                    if checksum is None:
                        raise RuntimeError(
                            "Calendar checksum unavailable"
                        )

                    snapshot[table] = {
                        "row_count": stats["row_count"],
                        "min_date": stats["min_date"],
                        "max_date": stats["max_date"],
                        "checksum": checksum
                    }

                else:

                    query = text(
                        f"SELECT * FROM dw.`{table}` "
                        f"ORDER BY `{key}`"
                    )

                    digest = hashlib.sha256()
                    row_count = 0

                    result = connection.execute(query)

                    for row in result:
                        digest.update(
                            repr(tuple(row)).encode("utf-8")
                        )
                        digest.update(b"\n")

                        row_count += 1

                    result.close()

                    snapshot[table] = {
                        "row_count": row_count,
                        "hash": digest.hexdigest()
                    }

                print(
                    f"[SNAPSHOT] {table}: "
                    f"{snapshot[table]['row_count']:,} rows",
                    flush=True
                )

        return snapshot

    finally:
        engine.dispose()

def test_idempotency():

    print("\nFIRST SNAPSHOT\n")

    before = get_snapshot()

    print("\nRE-RUNNING PIPELINE\n")

    subprocess.run(
        [sys.executable, "run_pipeline.py"],
        check=True
    )

    print("\nSECOND SNAPSHOT\n")

    after = get_snapshot()

    print("\nIDEMPOTENCY RESULTS\n")

    failed = []

    for table in TABLES:

        if before[table] == after[table]:
            print(f"[PASS] {table}")

        else:
            failed.append(table)

            print(f"[FAIL] {table}")
            print(f"Before: {before[table]}")
            print(f"After:  {after[table]}")

    if failed:
        raise RuntimeError(
            "Idempotency failed: "
            + ", ".join(failed)
        )

    print("\n[OK] Idempotency test passed.")

if __name__ == "__main__":
    test_idempotency()
    