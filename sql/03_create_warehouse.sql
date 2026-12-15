USE dw;

CREATE TABLE IF NOT EXISTS dim_customer (
    customer_key INT AUTO_INCREMENT PRIMARY KEY,
    customer_id VARCHAR(5) NOT NULL UNIQUE,
    company_name VARCHAR(100),
    contact_name VARCHAR(100),
    contact_title VARCHAR(100),
    address VARCHAR(255),
    city VARCHAR(100),
    region VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100),
    phone VARCHAR(30),
    fax VARCHAR(30)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dim_product (
    product_key INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL UNIQUE,
    product_name VARCHAR(100),

    category_id INT,
    category_name VARCHAR(50),
    category_description TEXT,

    supplier_id INT,
    supplier_name VARCHAR(100),
    supplier_city VARCHAR(100),
    supplier_country VARCHAR(100),

    quantity_per_unit VARCHAR(100),
    unit_price DECIMAL(19,4),
    units_in_stock INT,
    units_on_order INT,
    reorder_level INT,
    discontinued TINYINT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dim_employee (
    employee_key INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL UNIQUE,

    first_name VARCHAR(100),
    last_name VARCHAR(100),
    full_name VARCHAR(200),

    title VARCHAR(100),
    title_of_courtesy VARCHAR(30),

    birth_date DATE,
    hire_date DATE,

    city VARCHAR(100),
    region VARCHAR(100),
    country VARCHAR(100),

    manager_id INT,
    manager_name VARCHAR(200)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dim_shipper (
    shipper_key INT AUTO_INCREMENT PRIMARY KEY,
    shipper_id INT NOT NULL UNIQUE,
    company_name VARCHAR(100),
    phone VARCHAR(30)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dim_geography (
    geography_key INT AUTO_INCREMENT PRIMARY KEY,
    geography_code CHAR(64) NOT NULL UNIQUE,

    country VARCHAR(100),
    region VARCHAR(100),
    city VARCHAR(100),
    postal_code VARCHAR(20)
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS dim_date (
    date_key INT PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,

    year SMALLINT NOT NULL,
    quarter TINYINT NOT NULL,
    quarter_name VARCHAR(2),

    month_number TINYINT NOT NULL,
    month_name VARCHAR(15),
    month_short_name VARCHAR(3),

    year_month_label CHAR(7),
    year_month_sort INT,

    semester TINYINT,
    semester_name VARCHAR(2),

    week_number TINYINT,
    iso_year SMALLINT,

    day_of_month TINYINT,
    day_of_year SMALLINT,
    day_of_week TINYINT,
    day_name VARCHAR(15),
    day_short_name VARCHAR(3),

    is_weekend BOOLEAN,
    is_weekday BOOLEAN,

    is_month_start BOOLEAN,
    is_month_end BOOLEAN,

    fiscal_year SMALLINT,
    fiscal_quarter TINYINT,
    fiscal_month TINYINT
) ENGINE=InnoDB;



CREATE TABLE IF NOT EXISTS fact_sales (
    sales_key BIGINT AUTO_INCREMENT PRIMARY KEY,

    -- Natural identifiers
    order_id INT NOT NULL,
    product_id INT NOT NULL,

    -- Dimension keys
    customer_key INT,
    product_key INT NOT NULL,
    employee_key INT,
    shipper_key INT,
    geography_key INT,

    -- Role-playing date keys
    order_date_key INT NOT NULL,
    required_date_key INT,
    shipped_date_key INT,

    -- Sales metrics
    quantity INT NOT NULL,
    unit_price DECIMAL(19,4) NOT NULL,
    discount DECIMAL(9,6) NOT NULL,

    gross_sales DECIMAL(19,4) NOT NULL,
    discount_amount DECIMAL(19,4) NOT NULL,
    net_sales DECIMAL(19,4) NOT NULL,

    -- Shipping metrics
    allocated_freight DECIMAL(19,4),
    shipping_days INT,
    delivery_delay_days INT,
    is_shipped BOOLEAN NOT NULL,
    is_late_delivery BOOLEAN,

    -- Business key for idempotent upserts
    CONSTRAINT uq_fact_sales
        UNIQUE (order_id, product_id),

    CONSTRAINT fk_sales_customer
        FOREIGN KEY (customer_key)
        REFERENCES dim_customer(customer_key),

    CONSTRAINT fk_sales_product
        FOREIGN KEY (product_key)
        REFERENCES dim_product(product_key),

    CONSTRAINT fk_sales_employee
        FOREIGN KEY (employee_key)
        REFERENCES dim_employee(employee_key),

    CONSTRAINT fk_sales_shipper
        FOREIGN KEY (shipper_key)
        REFERENCES dim_shipper(shipper_key),

    CONSTRAINT fk_sales_geography
        FOREIGN KEY (geography_key)
        REFERENCES dim_geography(geography_key),

    CONSTRAINT fk_sales_order_date
        FOREIGN KEY (order_date_key)
        REFERENCES dim_date(date_key),

    CONSTRAINT fk_sales_required_date
        FOREIGN KEY (required_date_key)
        REFERENCES dim_date(date_key),

    CONSTRAINT fk_sales_shipped_date
        FOREIGN KEY (shipped_date_key)
        REFERENCES dim_date(date_key)

) ENGINE=InnoDB;


-- =============================================
-- Date Dimension Generator
-- Range: 1990-01-01 to 9999-12-31
-- =============================================

SET SESSION lc_time_names = 'en_US';

INSERT INTO dw.dim_date (
    date_key,
    full_date,
    year,
    quarter,
    quarter_name,
    month_number,
    month_name,
    month_short_name,
    year_month_label,
    year_month_sort,
    semester,
    semester_name,
    week_number,
    iso_year,
    day_of_month,
    day_of_year,
    day_of_week,
    day_name,
    day_short_name,
    is_weekend,
    is_weekday,
    is_month_start,
    is_month_end,
    fiscal_year,
    fiscal_quarter,
    fiscal_month
)

WITH digits AS (
    SELECT 0 AS n
    UNION ALL SELECT 1
    UNION ALL SELECT 2
    UNION ALL SELECT 3
    UNION ALL SELECT 4
    UNION ALL SELECT 5
    UNION ALL SELECT 6
    UNION ALL SELECT 7
    UNION ALL SELECT 8
    UNION ALL SELECT 9
),

numbers AS (
    SELECT
          d0.n
        + d1.n * 10
        + d2.n * 100
        + d3.n * 1000
        + d4.n * 10000
        + d5.n * 100000
        + d6.n * 1000000 AS n

    FROM digits AS d0
    CROSS JOIN digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6

    WHERE d6.n <= 2
),

calendar AS (
    SELECT
        CASE
            WHEN n <= DATEDIFF(
                '9999-12-31',
                '1990-01-01'
            )
            THEN DATE_ADD(
                CAST('1990-01-01' AS DATE),
                INTERVAL n DAY
            )
        END AS calendar_date

    FROM numbers
)

SELECT
    -- Date identifiers
    CAST(
        DATE_FORMAT(calendar_date, '%Y%m%d')
        AS UNSIGNED
    ),
    calendar_date,

    -- Year and quarter
    YEAR(calendar_date),
    QUARTER(calendar_date),
    CONCAT('Q', QUARTER(calendar_date)),

    -- Month
    MONTH(calendar_date),
    MONTHNAME(calendar_date),
    DATE_FORMAT(calendar_date, '%b'),

    DATE_FORMAT(calendar_date, '%Y-%m'),
    YEAR(calendar_date) * 100
        + MONTH(calendar_date),

    -- Semester
    CASE
        WHEN MONTH(calendar_date) <= 6 THEN 1
        ELSE 2
    END,

    CASE
        WHEN MONTH(calendar_date) <= 6 THEN 'S1'
        ELSE 'S2'
    END,

    -- ISO week
    WEEK(calendar_date, 3),
    YEARWEEK(calendar_date, 3) DIV 100,

    -- Day attributes
    DAYOFMONTH(calendar_date),
    DAYOFYEAR(calendar_date),
    WEEKDAY(calendar_date) + 1,
    DAYNAME(calendar_date),
    DATE_FORMAT(calendar_date, '%a'),

    -- Weekend and weekday
    CASE
        WHEN WEEKDAY(calendar_date) >= 5 THEN 1
        ELSE 0
    END,

    CASE
        WHEN WEEKDAY(calendar_date) < 5 THEN 1
        ELSE 0
    END,

    -- Month boundaries
    CASE
        WHEN DAYOFMONTH(calendar_date) = 1 THEN 1
        ELSE 0
    END,

    CASE
        WHEN calendar_date = LAST_DAY(calendar_date)
        THEN 1
        ELSE 0
    END,

    -- Fiscal calendar: January to December
    YEAR(calendar_date),
    QUARTER(calendar_date),
    MONTH(calendar_date)

FROM calendar

WHERE calendar_date IS NOT NULL

AND NOT EXISTS (
    SELECT 1
    FROM dw.dim_date AS existing
    WHERE existing.full_date = calendar.calendar_date
)

ON DUPLICATE KEY UPDATE
    date_key = dim_date.date_key;
