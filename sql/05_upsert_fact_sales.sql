
USE dw;

-- =============================================
-- Northwind Enterprise Analytics Pipeline
-- Fact Sales UPSERT
-- Grain: One row per order and product
-- =============================================

INSERT INTO dw.fact_sales (
    order_id,
    product_id,

    customer_key,
    product_key,
    employee_key,
    shipper_key,
    geography_key,

    order_date_key,
    required_date_key,
    shipped_date_key,

    quantity,
    unit_price,
    discount,

    gross_sales,
    discount_amount,
    net_sales,

    allocated_freight,
    shipping_days,
    delivery_delay_days,
    is_shipped,
    is_late_delivery
)

WITH sales_base AS (

    SELECT
        o.orderID AS order_id,
        od.productID AS product_id,

        o.customerID AS customer_id,
        o.employeeID AS employee_id,
        o.shipVia AS shipper_id,

        SHA2(
            JSON_ARRAY(
                o.shipCountry,
                o.shipRegion,
                o.shipCity,
                o.shipPostalCode
            ),
            256
        ) AS geography_code,

        DATE(o.orderDate) AS order_date,
        DATE(o.requiredDate) AS required_date,
        DATE(o.shippedDate) AS shipped_date,

        od.quantity,
        od.unitPrice AS unit_price,
        od.discount,

        ROUND(
            od.quantity * od.unitPrice,
            4
        ) AS gross_sales,

        ROUND(
            od.quantity * od.unitPrice
            * od.discount,
            4
        ) AS discount_amount,

        ROUND(
            od.quantity * od.unitPrice
            * (1 - od.discount),
            4
        ) AS net_sales,

        o.freight

    FROM stg.orders AS o

    INNER JOIN stg.order_details AS od
        ON o.orderID = od.orderID
),

sales_totals AS (

    SELECT
        sb.*,

        SUM(net_sales) OVER (
            PARTITION BY order_id
        ) AS order_net_sales,

        COUNT(*) OVER (
            PARTITION BY order_id
        ) AS order_line_count,

        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY product_id
        ) AS line_number

    FROM sales_base AS sb
),

freight_calculation AS (

    SELECT
        st.*,

        ROUND(
            CASE
                WHEN order_net_sales = 0
                THEN freight / order_line_count

                ELSE freight * net_sales
                    / order_net_sales
            END,
            4
        ) AS initial_freight

    FROM sales_totals AS st
),

freight_adjustment AS (

    SELECT
        fc.*,

        SUM(initial_freight) OVER (
            PARTITION BY order_id
        ) AS total_allocated_freight

    FROM freight_calculation AS fc
),

final_sales AS (

    SELECT
        f.order_id,
        f.product_id,

        dc.customer_key,
        dp.product_key,
        de.employee_key,
        ds.shipper_key,
        dg.geography_key,

        dd_order.date_key AS order_date_key,
        dd_required.date_key AS required_date_key,
        dd_shipped.date_key AS shipped_date_key,

        f.quantity,
        f.unit_price,
        f.discount,

        f.gross_sales,
        f.discount_amount,
        f.net_sales,

        CASE
            WHEN f.line_number = 1
            THEN f.initial_freight
                + f.freight
                - f.total_allocated_freight

            ELSE f.initial_freight
        END AS allocated_freight,

        DATEDIFF(
            f.shipped_date,
            f.order_date
        ) AS shipping_days,

        DATEDIFF(
            f.shipped_date,
            f.required_date
        ) AS delivery_delay_days,

        CASE
            WHEN f.shipped_date IS NOT NULL
            THEN 1
            ELSE 0
        END AS is_shipped,

        CASE
            WHEN f.shipped_date IS NULL
              OR f.required_date IS NULL
            THEN NULL

            WHEN f.shipped_date > f.required_date
            THEN 1

            ELSE 0
        END AS is_late_delivery

  
FROM freight_adjustment AS f

LEFT JOIN dw.dim_customer AS dc
    ON f.customer_id COLLATE utf8mb4_unicode_ci
     = dc.customer_id COLLATE utf8mb4_unicode_ci

LEFT JOIN dw.dim_product AS dp
    ON f.product_id = dp.product_id

LEFT JOIN dw.dim_employee AS de
    ON f.employee_id = de.employee_id

LEFT JOIN dw.dim_shipper AS ds
    ON f.shipper_id = ds.shipper_id

LEFT JOIN dw.dim_geography AS dg
    ON f.geography_code COLLATE utf8mb4_unicode_ci
     = dg.geography_code COLLATE utf8mb4_unicode_ci

LEFT JOIN dw.dim_date AS dd_order
    ON f.order_date = dd_order.full_date

LEFT JOIN dw.dim_date AS dd_required
    ON f.required_date = dd_required.full_date

LEFT JOIN dw.dim_date AS dd_shipped
    ON f.shipped_date = dd_shipped.full_date

)

SELECT
    src.order_id,
    src.product_id,

    src.customer_key,
    src.product_key,
    src.employee_key,
    src.shipper_key,
    src.geography_key,

    src.order_date_key,
    src.required_date_key,
    src.shipped_date_key,

    src.quantity,
    src.unit_price,
    src.discount,

    src.gross_sales,
    src.discount_amount,
    src.net_sales,

    src.allocated_freight,
    src.shipping_days,
    src.delivery_delay_days,
    src.is_shipped,
    src.is_late_delivery

FROM final_sales AS src

ON DUPLICATE KEY UPDATE

    customer_key = src.customer_key,
    product_key = src.product_key,
    employee_key = src.employee_key,
    shipper_key = src.shipper_key,
    geography_key = src.geography_key,

    order_date_key = src.order_date_key,
    required_date_key = src.required_date_key,
    shipped_date_key = src.shipped_date_key,

    quantity = src.quantity,
    unit_price = src.unit_price,
    discount = src.discount,

    gross_sales = src.gross_sales,
    discount_amount = src.discount_amount,
    net_sales = src.net_sales,

    allocated_freight = src.allocated_freight,
    shipping_days = src.shipping_days,
    delivery_delay_days = src.delivery_delay_days,
    is_shipped = src.is_shipped,
    is_late_delivery = src.is_late_delivery;
