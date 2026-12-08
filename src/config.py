
import os
from pathlib import Path
from dotenv import load_dotenv

# Project directories
BASE_DIR = Path(__file__).resolve().parents[1]

RAW_DATA_DIR = BASE_DIR / "data" / "raw"
SQL_DIR = BASE_DIR / "sql"

# Environment variables
load_dotenv(BASE_DIR / ".env")

# Database configuration
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", 3306))
DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")

DB_STAGING = "stg"
DB_WAREHOUSE = "dw"

# GitHub source
GITHUB_RAW_URL = (
    "https://raw.githubusercontent.com/"
    "graphql-compose/graphql-compose-examples/"
    "master/examples/northwind/data/csv"
)

# Source tables
TABLES = [
    "categories",
    "customers",
    "employee_territories",
    "employees",
    "order_details",
    "orders",
    "products",
    "regions",
    "shippers",
    "suppliers",
    "territories",
]
