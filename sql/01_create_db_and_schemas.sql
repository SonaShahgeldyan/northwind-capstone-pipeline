
-- =============================================
-- Northwind Enterprise Analytics Pipeline
-- Step 1: Database and Schema Initialization
-- =============================================

CREATE DATABASE IF NOT EXISTS stg
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

CREATE DATABASE IF NOT EXISTS dw
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
