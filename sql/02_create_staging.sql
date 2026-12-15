
-- =============================================
-- Northwind Enterprise Analytics Pipeline
-- Staging Schema DDL
-- =============================================

USE stg;

-- 1. Categories

CREATE TABLE IF NOT EXISTS categories (
    categoryID INT NOT NULL,
    categoryName VARCHAR(50),
    description TEXT,
    picture LONGTEXT,

    PRIMARY KEY (categoryID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 2. Customers

CREATE TABLE IF NOT EXISTS customers (
    customerID VARCHAR(5) NOT NULL,
    companyName VARCHAR(100),
    contactName VARCHAR(100),
    contactTitle VARCHAR(100),
    address VARCHAR(255),
    city VARCHAR(100),
    region VARCHAR(100),
    postalCode VARCHAR(20),
    country VARCHAR(100),
    phone VARCHAR(30),
    fax VARCHAR(30),

    PRIMARY KEY (customerID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 3. Regions

CREATE TABLE IF NOT EXISTS regions (
    regionID INT NOT NULL,
    regionDescription VARCHAR(100),

    PRIMARY KEY (regionID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 4. Shippers

CREATE TABLE IF NOT EXISTS shippers (
    shipperID INT NOT NULL,
    companyName VARCHAR(100),
    phone VARCHAR(30),

    PRIMARY KEY (shipperID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 5. Suppliers

CREATE TABLE IF NOT EXISTS suppliers (
    supplierID INT NOT NULL,
    companyName VARCHAR(100),
    contactName VARCHAR(100),
    contactTitle VARCHAR(100),
    address VARCHAR(255),
    city VARCHAR(100),
    region VARCHAR(100),
    postalCode VARCHAR(20),
    country VARCHAR(100),
    phone VARCHAR(30),
    fax VARCHAR(30),
    homePage TEXT,

    PRIMARY KEY (supplierID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 6. Employees

CREATE TABLE IF NOT EXISTS employees (
    employeeID INT NOT NULL,
    lastName VARCHAR(100),
    firstName VARCHAR(100),
    title VARCHAR(100),
    titleOfCourtesy VARCHAR(30),
    birthDate DATETIME(3),
    hireDate DATETIME(3),
    address VARCHAR(255),
    city VARCHAR(100),
    region VARCHAR(100),
    postalCode VARCHAR(20),
    country VARCHAR(100),
    homePhone VARCHAR(30),
    extension VARCHAR(10),
    photo LONGTEXT,
    notes TEXT,
    reportsTo INT,
    photoPath VARCHAR(255),

    PRIMARY KEY (employeeID),

    CONSTRAINT fk_employees_manager
        FOREIGN KEY (reportsTo)
        REFERENCES employees(employeeID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 7. Territories

CREATE TABLE IF NOT EXISTS territories (
    territoryID VARCHAR(20) NOT NULL,
    territoryDescription VARCHAR(100),
    regionID INT,

    PRIMARY KEY (territoryID),

    CONSTRAINT fk_territories_region
        FOREIGN KEY (regionID)
        REFERENCES regions(regionID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 8. Products

CREATE TABLE IF NOT EXISTS products (
    productID INT NOT NULL,
    productName VARCHAR(100),
    supplierID INT,
    categoryID INT,
    quantityPerUnit VARCHAR(100),
    unitPrice DECIMAL(19,4),
    unitsInStock INT,
    unitsOnOrder INT,
    reorderLevel INT,
    discontinued TINYINT,

    PRIMARY KEY (productID),

    CONSTRAINT fk_products_supplier
        FOREIGN KEY (supplierID)
        REFERENCES suppliers(supplierID),

    CONSTRAINT fk_products_category
        FOREIGN KEY (categoryID)
        REFERENCES categories(categoryID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 9. Orders

CREATE TABLE IF NOT EXISTS orders (
    orderID INT NOT NULL,
    customerID VARCHAR(5),
    employeeID INT,
    orderDate DATETIME(3),
    requiredDate DATETIME(3),
    shippedDate DATETIME(3),
    shipVia INT,
    freight DECIMAL(19,4),
    shipName VARCHAR(100),
    shipAddress VARCHAR(255),
    shipCity VARCHAR(100),
    shipRegion VARCHAR(100),
    shipPostalCode VARCHAR(20),
    shipCountry VARCHAR(100),

    PRIMARY KEY (orderID),

    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customerID)
        REFERENCES customers(customerID),

    CONSTRAINT fk_orders_employee
        FOREIGN KEY (employeeID)
        REFERENCES employees(employeeID),

    CONSTRAINT fk_orders_shipper
        FOREIGN KEY (shipVia)
        REFERENCES shippers(shipperID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 10. Employee Territories

CREATE TABLE IF NOT EXISTS employee_territories (
    employeeID INT NOT NULL,
    territoryID VARCHAR(20) NOT NULL,

    PRIMARY KEY (employeeID, territoryID),

    CONSTRAINT fk_employee_territories_employee
        FOREIGN KEY (employeeID)
        REFERENCES employees(employeeID),

    CONSTRAINT fk_employee_territories_territory
        FOREIGN KEY (territoryID)
        REFERENCES territories(territoryID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;


-- 11. Order Details

CREATE TABLE IF NOT EXISTS order_details (
    orderID INT NOT NULL,
    productID INT NOT NULL,
    unitPrice DECIMAL(19,4),
    quantity INT,
    discount DECIMAL(9,6),

    PRIMARY KEY (orderID, productID),

    CONSTRAINT fk_order_details_order
        FOREIGN KEY (orderID)
        REFERENCES orders(orderID),

    CONSTRAINT fk_order_details_product
        FOREIGN KEY (productID)
        REFERENCES products(productID)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;
