
from sqlalchemy import text

from src.db_connector import get_engine


def validate_warehouse():
    """Validate warehouse data quality."""

    engine = get_engine("dw")

    checks = {
        "Customer row count": """
            SELECT ABS(
                (SELECT COUNT(*) FROM stg.customers) -
                (SELECT COUNT(*) FROM dw.dim_customer)
            )
        """,

        "Product row count": """
            SELECT ABS(
                (SELECT COUNT(*) FROM stg.products) -
                (SELECT COUNT(*) FROM dw.dim_product)
            )
        """,

        "Employee row count": """
            SELECT ABS(
                (SELECT COUNT(*) FROM stg.employees) -
                (SELECT COUNT(*) FROM dw.dim_employee)
            )
        """,

        "Shipper row count": """
            SELECT ABS(
                (SELECT COUNT(*) FROM stg.shippers) -
                (SELECT COUNT(*) FROM dw.dim_shipper)
            )
        """,

        "Fact sales row count": """
            SELECT ABS(
                (SELECT COUNT(*) FROM stg.order_details) -
                (SELECT COUNT(*) FROM dw.fact_sales)
            )
        """,

        "Duplicate facts": """
            SELECT COUNT(*)
            FROM (
                SELECT order_id, product_id
                FROM dw.fact_sales
                GROUP BY order_id, product_id
                HAVING COUNT(*) > 1
            ) AS duplicates
        """,

        "Missing dimension keys": """
            SELECT COUNT(*)
            FROM dw.fact_sales
            WHERE customer_key IS NULL
               OR product_key IS NULL
               OR employee_key IS NULL
               OR shipper_key IS NULL
               OR geography_key IS NULL
               OR order_date_key IS NULL
        """,

        "Missing source facts": """
            SELECT COUNT(*)
            FROM stg.order_details AS od
            LEFT JOIN dw.fact_sales AS f
                ON od.orderID = f.order_id
                AND od.productID = f.product_id
            WHERE f.sales_key IS NULL
        """,

        "Unexpected warehouse facts": """
            SELECT COUNT(*)
            FROM dw.fact_sales AS f
            LEFT JOIN stg.order_details AS od
                ON od.orderID = f.order_id
                AND od.productID = f.product_id
            WHERE od.orderID IS NULL
        """,

        "Invalid financial values": """
            SELECT COUNT(*)
            FROM dw.fact_sales
            WHERE quantity <= 0
               OR unit_price < 0
               OR discount < 0
               OR discount > 1
               OR ABS(
                   gross_sales
                   - discount_amount
                   - net_sales
               ) > 0.0001
        """,

        "Revenue reconciliation": """
            SELECT ABS(
                COALESCE(
                    (SELECT SUM(
                        ROUND(
                            quantity * unitPrice
                            * (1 - discount), 4
                        )
                    ) FROM stg.order_details), 0
                )
                -
                COALESCE(
                    (SELECT SUM(net_sales)
                     FROM dw.fact_sales), 0
                )
            )
        """,

        "Freight reconciliation": """
            SELECT COUNT(*)
            FROM (
                SELECT o.orderID
                FROM stg.orders AS o
                LEFT JOIN dw.fact_sales AS f
                    ON o.orderID = f.order_id
                GROUP BY o.orderID, o.freight
                HAVING NOT (
                    CAST(o.freight AS DECIMAL(19,4))
                    <=>
                    SUM(f.allocated_freight)
                )
            ) AS mismatches
        """,

        "Calendar completeness": """
            SELECT ABS(
                COUNT(*) -
                (DATEDIFF(
                    '9999-12-31',
                    '1990-01-01'
                ) + 1)
            )
            FROM dw.dim_date
        """,

        "Calendar boundaries": """
            SELECT CASE
                WHEN MIN(full_date) = '1990-01-01'
                 AND MAX(full_date) = '9999-12-31'
                THEN 0
                ELSE 1
            END
            FROM dw.dim_date
        """
    }

    errors = []

    try:
        with engine.connect() as connection:

            print("\nWAREHOUSE DATA QUALITY CHECKS\n")

            for name, query in checks.items():

                result = connection.execute(
                    text(query)
                ).scalar_one()

                tolerance = (
                    0.0001
                    if name == "Revenue reconciliation"
                    else 0
                )

                if result is not None and abs(result) <= tolerance:
                    print(f"[PASS] {name}")
                else:
                    errors.append(name)
                    print(f"[FAIL] {name}: {result}")

        if errors:
            raise RuntimeError(
                "Warehouse validation failed: "
                + ", ".join(errors)
            )

        print("\n[OK] All warehouse checks passed.")

    finally:
        engine.dispose()


if __name__ == "__main__":
    validate_warehouse()
