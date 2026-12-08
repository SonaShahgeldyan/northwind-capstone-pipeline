SELECT 'categories' AS table_name, COUNT(*) AS row_count FROM stg.categories
UNION ALL
SELECT 'customers', COUNT(*) FROM stg.customers
UNION ALL
SELECT 'employees', COUNT(*) FROM stg.employees
UNION ALL
SELECT 'employee_territories', COUNT(*) FROM stg.employee_territories
UNION ALL
SELECT 'orders', COUNT(*) FROM stg.orders
UNION ALL
SELECT 'order_details', COUNT(*) FROM stg.order_details
UNION ALL
SELECT 'products', COUNT(*) FROM stg.products
UNION ALL
SELECT 'regions', COUNT(*) FROM stg.regions
UNION ALL
SELECT 'shippers', COUNT(*) FROM stg.shippers
UNION ALL
SELECT 'suppliers', COUNT(*) FROM stg.suppliers
UNION ALL
SELECT 'territories', COUNT(*) FROM stg.territories;