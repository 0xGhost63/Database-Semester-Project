import os
import re
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple
from flask import current_app, g

try:
    import pyodbc
except ImportError:
    pyodbc = None


def _set_connected(status: bool) -> None:
    try:
        g.db_connected = status
    except RuntimeError:
        pass


def build_connection_string(database: Optional[str] = None) -> str:
    cfg = current_app.config
    target_db = database or cfg["DB_NAME"]
    return (
        f"DRIVER={{{cfg['DB_DRIVER']}}};"
        f"SERVER={cfg['DB_SERVER']};"
        f"DATABASE={target_db};"
        f"UID={cfg['DB_USER']};"
        f"PWD={cfg['DB_PASSWORD']};"
        f"Encrypt={cfg['DB_ENCRYPT']};"
        f"TrustServerCertificate={cfg['DB_TRUST_CERT']};"
    )


def get_connection(database: Optional[str] = None):
    if pyodbc is None:
        raise RuntimeError("pyodbc is not installed")
    return pyodbc.connect(build_connection_string(database=database), timeout=2)


def check_connection() -> bool:
    """Return True if MS SQL Server is reachable; cache result per request."""
    try:
        if hasattr(g, "db_connected"):
            return bool(g.db_connected)
    except RuntimeError:
        pass

    if pyodbc is None:
        _set_connected(False)
        return False

    try:
        with get_connection():
            _set_connected(True)
            return True
    except Exception:
        _set_connected(False)
        return False


def _is_connection_error(exc: Exception) -> bool:
    text = str(exc).lower()
    markers = ("08001", "08s01", "hyt00", "28000", "im002", "connect", "login timeout", "driver", "pyodbc")
    return any(m in text for m in markers)


def query_rows(sql: str, params: Tuple[Any, ...] = ()) -> Tuple[List[Dict[str, Any]], bool]:
    if pyodbc is None:
        _set_connected(False)
        return [], False
    try:
        with get_connection() as conn:
            _set_connected(True)
            cursor = conn.cursor()
            cursor.execute(sql, params)
            columns = [col[0] for col in cursor.description] if cursor.description else []
            rows = [dict(zip(columns, row)) for row in cursor.fetchall()]
            return rows, True
    except Exception as exc:
        if _is_connection_error(exc):
            _set_connected(False)
            return [], False
        _set_connected(True)
        return [], True


def query_one(sql: str, params: Tuple[Any, ...] = ()) -> Tuple[Optional[Dict[str, Any]], bool]:
    rows, connected = query_rows(sql, params)
    return (rows[0] if rows else None), connected


def execute_statement(sql: str, params: Tuple[Any, ...] = ()) -> Tuple[bool, str]:
    if pyodbc is None:
        _set_connected(False)
        return False, "pyodbc / SQL Server offline"
    try:
        with get_connection() as conn:
            _set_connected(True)
            cursor = conn.cursor()
            cursor.execute(sql, params)
            conn.commit()
            return True, ""
    except Exception as exc:
        if _is_connection_error(exc):
            _set_connected(False)
            return False, "Database not connected"
        _set_connected(True)
        return False, f"SQL Error: {exc}"


def load_sql_file(filename: str) -> str:
    safe_name = os.path.basename(filename)
    sql_path = Path(current_app.config["SQL_DIR"]) / safe_name
    if not sql_path.exists():
        return ""
    return sql_path.read_text(encoding="utf-8")


def strip_sql_comments(sql_text: str) -> str:
    without_block = re.sub(r"/\*.*?\*/", "", sql_text, flags=re.DOTALL)
    without_line = re.sub(r"--.*?$", "", without_block, flags=re.MULTILINE)
    return without_line.strip()


def load_named_queries(filename: str) -> Dict[str, str]:
    text = load_sql_file(filename)
    if not text:
        return {}
    sections: Dict[str, List[str]] = {}
    current_name: Optional[str] = None
    for line in text.splitlines():
        match = re.match(r"^\s*--\s*name\s*:\s*([A-Za-z0-9_]+)\s*$", line, flags=re.IGNORECASE)
        if match:
            current_name = match.group(1)
            sections.setdefault(current_name, [])
            continue
        if current_name is not None:
            if re.match(r"^\s*GO\s*;?\s*$", line, flags=re.IGNORECASE):
                current_name = None
            else:
                sections[current_name].append(line)
    return {
        name: ("\n".join(lines).strip() if strip_sql_comments("\n".join(lines)) else "")
        for name, lines in sections.items()
    }
