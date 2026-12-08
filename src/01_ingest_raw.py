import time
import pandas as pd
from sqlalchemy import VARCHAR
from config import engine

files = ["application_train", "bureau", "previous_application",
         "credit_card_balance", "POS_CASH_balance",
         "installments_payments", "bureau_balance"]

for name in files:
    start = time.time()
    rows = 0
    for i, chunk in enumerate(pd.read_csv(f"data/raw/{name}.csv", dtype=str, chunksize=200_000)):
        chunk.to_sql(name, engine, schema="raw",
                     if_exists="replace" if i == 0 else "append",
                     index=False, chunksize=10_000,
                     dtype={c: VARCHAR(255) for c in chunk.columns})
        rows += len(chunk)
        print(f"  {name}: {rows:,} dòng")
    print(f"XONG {name}: {rows:,} dòng, {time.time() - start:.0f} giây\n")