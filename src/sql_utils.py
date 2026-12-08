import re
from config import engine

def run_sql_file(path):
    """Đọc file .sql, tách theo dòng GO, chạy lần lượt từng khối lệnh."""
    with open(path, encoding="utf-8") as f:
        batches = re.split(r"^\s*GO\s*$", f.read(), flags=re.MULTILINE | re.IGNORECASE)
    with engine.begin() as conn:
        for batch in batches:
            if batch.strip():
                conn.exec_driver_sql(batch)
    print("Đã chạy xong:", path)
