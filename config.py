import os
from dotenv import load_dotenv

load_dotenv()

BASE_DIR = os.path.dirname(os.path.abspath(__file__))


class Config:
    SECRET_KEY = os.getenv("SECRET_KEY", "cui-examstash-dev-secret-2026")
    DB_DRIVER = os.getenv("DB_DRIVER", "ODBC Driver 18 for SQL Server")
    DB_SERVER = os.getenv("DB_SERVER", "127.0.0.1,1433")
    DB_NAME = os.getenv("DB_NAME", "CUI_ExamStash_DB")
    DB_USER = os.getenv("DB_USER", "sa")
    DB_PASSWORD = os.getenv("DB_PASSWORD", "")
    DB_ENCRYPT = os.getenv("DB_ENCRYPT", "yes")
    DB_TRUST_CERT = os.getenv("DB_TRUST_CERT", "yes")
    VAULT_API_URL = os.getenv("VAULT_API_URL", "https://0xghost-cui.vercel.app").rstrip("/")
    SQL_DIR = os.path.join(BASE_DIR, "sql")
    DATA_DIR = os.path.join(BASE_DIR, "data")
    # Backwards-compat alias
    QUERIES_DIR = SQL_DIR
