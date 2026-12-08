from sqlalchemy import create_engine, text

# Connect with Sql
engine = create_engine(
    "mssql+pyodbc://@localhost/home_credit"
    "?driver=ODBC+Driver+18+for+SQL+Server"
    "&trusted_connection=yes"
    "&TrustServerCertificate=yes",
    fast_executemany=True
)

if __name__ == "__main__":
    with engine.connect() as conn:
        print(conn.execute(text("SELECT DB_NAME()")).scalar())