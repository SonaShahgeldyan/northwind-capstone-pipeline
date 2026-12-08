
from sqlalchemy import text

from src.db_connector import get_engine
from src.stage_raw_data import (
    LOAD_ORDER,
    read_raw_csv,
)


def validate_staging():
    """Validate staging data quality."""

    engine = get_engine("stg")

    checks = {
        "Duplicate order details": """
            SELECT COUNT(*)
            FROM (
                SELECT orderID, productID
                FROM stg.order_details
                GROUP BY orderID, productID
                HAVING COUNT(*) > 1
            ) AS duplicates
        """,

        "Orphan order details": """
            SELECT COUNT(*)
            FROM stg.order_details AS od
            LEFT JOIN stg.orders AS o
                ON od.orderID = o.orderID
            LEFT JOIN stg.products AS p
                ON od.productID = p.productID
            WHERE o.orderID IS NULL
               OR p.productID IS NULL
        """,

        "Invalid sales values": """
            SELECT COUNT(*)
            FROM stg.order_details
            WHERE quantity <= 0
               OR unitPrice < 0
               OR discount < 0
               OR discount > 1
               OR quantity IS NULL
               OR unitPrice IS NULL
               OR discount IS NULL
        """,

        "Invalid order dates": """
            SELECT COUNT(*)
            FROM stg.orders
            WHERE shippedDate < orderDate
               OR requiredDate < orderDate
               OR orderDate IS NULL
        """,
    }

    errors = []

    try:
        with engine.connect() as connection:

            print("\nROW COUNT VALIDATION\n")

            for table in LOAD_ORDER:

                expected = len(read_raw_csv(table))

                actual = connection.execute(
                    text(
                        f"SELECT COUNT(*) "
                        f"FROM stg.`{table}`"
                    )
                ).scalar_one()

                if actual == expected:
                    print(
                        f"[PASS] {table}: "
                        f"{actual}/{expected}"
                    )
                else:
                    errors.append(table)

                    print(
                        f"[FAIL] {table}: "
                        f"{actual}/{expected}"
                    )

            print("\nDATA QUALITY VALIDATION\n")

            for name, query in checks.items():

                result = connection.execute(
                    text(query)
                ).scalar_one()

                if result == 0:
                    print(f"[PASS] {name}")
                else:
                    errors.append(name)

                    print(
                        f"[FAIL] {name}: "
                        f"{result} issues"
                    )

        if errors:
            raise RuntimeError(
                "Staging validation failed: "
                + ", ".join(errors)
            )

        print(
            "\n[OK] All staging validation "
            "checks passed."
        )

    finally:
        engine.dispose()


if __name__ == "__main__":
    validate_staging()
