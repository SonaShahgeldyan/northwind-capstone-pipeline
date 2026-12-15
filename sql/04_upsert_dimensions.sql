
USE dw;

-- =============================================
-- 1. UPSERT DIM_CUSTOMER
-- =============================================

INSERT INTO dw.dim_customer (
    customer_id,
    company_name,
    contact_name,
    contact_title,
    address,
    city,
    region,
    postal_code,
    country,
    phone,
    fax
)
SELECT
    c.customerID,
    c.companyName,
    c.contactName,
    c.contactTitle,
    c.address,
    c.city,
    c.region,
    c.postalCode,
    c.country,
    c.phone,
    c.fax
FROM stg.customers AS c

ON DUPLICATE KEY UPDATE
    company_name = c.companyName,
    contact_name = c.contactName,
    contact_title = c.contactTitle,
    address = c.address,
    city = c.city,
    region = c.region,
    postal_code = c.postalCode,
    country = c.country,
    phone = c.phone,
    fax = c.fax;



-- =============================================
-- 2. UPSERT DIM_PRODUCT
-- =============================================

INSERT INTO dw.dim_product (
    product_id,
    product_name,
    category_id,
    category_name,
    category_description,
    supplier_id,
    supplier_name,
    supplier_city,
    supplier_country,
    quantity_per_unit,
    unit_price,
    units_in_stock,
    units_on_order,
    reorder_level,
    discontinued
)
SELECT
    p.productID,
    p.productName,
    p.categoryID,
    c.categoryName,
    c.description,
    p.supplierID,
    s.companyName,
    s.city,
    s.country,
    p.quantityPerUnit,
    p.unitPrice,
    p.unitsInStock,
    p.unitsOnOrder,
    p.reorderLevel,
    p.discontinued

FROM stg.products AS p

LEFT JOIN stg.categories AS c
    ON p.categoryID = c.categoryID

LEFT JOIN stg.suppliers AS s
    ON p.supplierID = s.supplierID

ON DUPLICATE KEY UPDATE
    product_name = p.productName,
    category_id = p.categoryID,
    category_name = c.categoryName,
    category_description = c.description,
    supplier_id = p.supplierID,
    supplier_name = s.companyName,
    supplier_city = s.city,
    supplier_country = s.country,
    quantity_per_unit = p.quantityPerUnit,
    unit_price = p.unitPrice,
    units_in_stock = p.unitsInStock,
    units_on_order = p.unitsOnOrder,
    reorder_level = p.reorderLevel,
    discontinued = p.discontinued;



-- =============================================
-- 3. UPSERT DIM_EMPLOYEE
-- =============================================

INSERT INTO dw.dim_employee (
    employee_id,
    first_name,
    last_name,
    full_name,
    title,
    title_of_courtesy,
    birth_date,
    hire_date,
    city,
    region,
    country,
    manager_id,
    manager_name
)
SELECT
    e.employeeID,
    e.firstName,
    e.lastName,
    CONCAT_WS(' ', e.firstName, e.lastName),
    e.title,
    e.titleOfCourtesy,
    DATE(e.birthDate),
    DATE(e.hireDate),
    e.city,
    e.region,
    e.country,
    e.reportsTo,
    CONCAT(m.firstName, ' ', m.lastName)

FROM stg.employees AS e

LEFT JOIN stg.employees AS m
    ON e.reportsTo = m.employeeID

ON DUPLICATE KEY UPDATE
    first_name = e.firstName,
    last_name = e.lastName,
    full_name = CONCAT_WS(
        ' ', e.firstName, e.lastName
    ),
    title = e.title,
    title_of_courtesy = e.titleOfCourtesy,
    birth_date = DATE(e.birthDate),
    hire_date = DATE(e.hireDate),
    city = e.city,
    region = e.region,
    country = e.country,
    manager_id = e.reportsTo,
    manager_name = CONCAT(
        m.firstName, ' ', m.lastName
    );



-- =============================================
-- 4. UPSERT DIM_SHIPPER
-- =============================================

INSERT INTO dw.dim_shipper (
    shipper_id,
    company_name,
    phone
)
SELECT
    s.shipperID,
    s.companyName,
    s.phone

FROM stg.shippers AS s

ON DUPLICATE KEY UPDATE
    company_name = s.companyName,
    phone = s.phone;



-- =============================================
-- 5. UPSERT DIM_GEOGRAPHY
-- =============================================

INSERT INTO dw.dim_geography (
    geography_code,
    country,
    region,
    city,
    postal_code
)
SELECT
    src.geography_code,
    src.country,
    src.region,
    src.city,
    src.postal_code

FROM (
    SELECT DISTINCT
        SHA2(
            JSON_ARRAY(
                shipCountry,
                shipRegion,
                shipCity,
                shipPostalCode
            ),
            256
        ) AS geography_code,

        shipCountry AS country,
        shipRegion AS region,
        shipCity AS city,
        shipPostalCode AS postal_code

    FROM stg.orders
) AS src

ON DUPLICATE KEY UPDATE
    country = src.country,
    region = src.region,
    city = src.city,
    postal_code = src.postal_code;
