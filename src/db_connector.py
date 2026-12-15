
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

from src.config import (
    DB_HOST,
    DB_PORT,
    DB_USER,
    DB_PASSWORD,
)


def get_engine(database=None):
    """Create a SQLAlchemy engine for MySQL."""

    url = URL.create(
        drivername="mysql+pymysql",
        username=DB_USER,
        password=DB_PASSWORD,
        host=DB_HOST,
        port=DB_PORT,
        database=database,
        query={"charset": "utf8mb4"},
    )

    return create_engine(
        url,
        pool_pre_ping=True,
    )


def test_connection():
    """Validate the MySQL connection."""

    engine = get_engine()

    try:
        with engine.connect() as connection:
            version = connection.execute(
                text("SELECT VERSION()")
            ).scalar()

            print("[OK] MySQL connection successful")
            print(f"MySQL version: {version}")

    finally:
        engine.dispose()




def execute_sql_file(file_path, database=None):
    """Execute SQL statements from a file."""

    engine = get_engine(database)

    try:
        sql_script = file_path.read_text(
            encoding="utf-8"
        )

        statements = [
            statement.strip()
            for statement in sql_script.split(";")
            if statement.strip()
        ]

        with engine.begin() as connection:
            for statement in statements:
                connection.exec_driver_sql(
                    statement,
                    execution_options={
                        "no_parameters": True
                    }
                )

        print(f"[OK] Executed: {file_path.name}")

    finally:
        engine.dispose()


if __name__ == "__main__":
    test_connection()
