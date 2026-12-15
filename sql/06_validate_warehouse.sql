SELECT
    'Customers' AS table_name,
    (SELECT COUNT(*) FROM stg.customers) AS source_rows,
    (SELECT COUNT(*) FROM dw.dim_customer) AS target_rows

UNION ALL

SELECT
    'Products',
    (SELECT COUNT(*) FROM stg.products),
    (SELECT COUNT(*) FROM dw.dim_product)

UNION ALL

SELECT
    'Employees',
    (SELECT COUNT(*) FROM stg.employees),
    (SELECT COUNT(*) FROM dw.dim_employee)

UNION ALL

SELECT
    'Shippers',
    (SELECT COUNT(*) FROM stg.shippers),
    (SELECT COUNT(*) FROM dw.dim_shipper)

UNION ALL

SELECT
    'Sales',
    (SELECT COUNT(*) FROM stg.order_details),
    (SELECT COUNT(*) FROM dw.fact_sales);

    SELECT
    order_id,
    product_id,
    COUNT(*) AS duplicate_count
FROM dw.fact_sales
GROUP BY order_id, product_id
HAVING COUNT(*) > 1;

SELECT
    SUM(customer_key IS NULL) AS missing_customer,
    SUM(product_key IS NULL) AS missing_product,
    SUM(employee_key IS NULL) AS missing_employee,
    SUM(shipper_key IS NULL) AS missing_shipper,
    SUM(geography_key IS NULL) AS missing_geography,
    SUM(order_date_key IS NULL) AS missing_order_date
FROM dw.fact_sales;

WITH source_sales AS (
    SELECT
        SUM(quantity) AS quantity,

        SUM(
            ROUND(quantity * unitPrice, 4)
        ) AS gross_sales,

        SUM(
            ROUND(quantity * unitPrice * discount, 4)
        ) AS discount_amount,

        SUM(
            ROUND(quantity * unitPrice * (1 - discount), 4)
        ) AS net_sales

    FROM stg.order_details
),

warehouse_sales AS (
    SELECT
        SUM(quantity) AS quantity,
        SUM(gross_sales) AS gross_sales,
        SUM(discount_amount) AS discount_amount,
        SUM(net_sales) AS net_sales
    FROM dw.fact_sales
)

SELECT
    s.quantity - w.quantity AS quantity_difference,

    ROUND(
        s.gross_sales - w.gross_sales, 4
    ) AS gross_sales_difference,

    ROUND(
        s.discount_amount - w.discount_amount, 4
    ) AS discount_difference,

    ROUND(
        s.net_sales - w.net_sales, 4
    ) AS net_sales_difference

FROM source_sales AS s
CROSS JOIN warehouse_sales AS w;

SELECT
    o.orderID,
    o.freight AS source_freight,
    SUM(f.allocated_freight) AS warehouse_freight
FROM stg.orders AS o
LEFT JOIN dw.fact_sales AS f
    ON o.orderID = f.order_id
GROUP BY o.orderID, o.freight
HAVING NOT (
    CAST(o.freight AS DECIMAL(19,4))
    <=>
    SUM(f.allocated_freight)
);

SELECT
    COUNT(*) AS total_dates,
    MIN(full_date) AS start_date,
    MAX(full_date) AS end_date,
    DATEDIFF(
        MAX(full_date),
        MIN(full_date)
    ) + 1 - COUNT(*) AS missing_dates
FROM dw.dim_date;