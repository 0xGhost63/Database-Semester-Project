"""
Unified dual-engine data layer for CUI_ExamStash_DB:
  1. Uses live MS SQL Server (via pyodbc) whenever connected.
  2. Seamlessly falls back to the live Vault API snapshot (data/all_tables.json)
     with an in-memory Python relational engine so all 10 tables, search,
     pagination, 5 JOIN queries, 4 VIEWs, and DDL/DML operations work out of the box.
"""

from __future__ import annotations

import copy
import json
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from flask import current_app

from app.db import check_connection, execute_statement, load_named_queries, query_one, query_rows
from app.tables_config import TABLES_BY_NAME, TABLES_CONFIG

# In-memory cache & sandbox overlay (active only when MS SQL Server is offline)
_CACHE: Dict[str, List[Dict[str, Any]]] = {}
_CACHE_LOADED = False
_ADDED_COLUMNS: Dict[str, List[Tuple[str, str]]] = defaultdict(list)


def _build_pdf_urls(paper_id: Any) -> Tuple[Optional[str], Optional[str]]:
    """Build portable live PDF preview/download URLs using VAULT_API_URL."""
    if paper_id is None:
        return None, None
    base = current_app.config["VAULT_API_URL"].rstrip("/")
    return f"{base}/api/view/{paper_id}", f"{base}/api/download-paper/{paper_id}"


def _attach_live_pdf_links(rows: List[Dict[str, Any]], table_name: str) -> List[Dict[str, Any]]:
    """Always use live proxy view_url/download_url via VAULT_API_URL."""
    if table_name not in ("papers", "vw_paper_catalog"):
        return rows
    out = []
    for row in rows:
        pid = row.get("paper_id")
        if pid is None:
            out.append(row)
            continue
        view_url, dl_url = _build_pdf_urls(pid)
        r = dict(row)
        r["view_url"] = view_url
        r["download_url"] = dl_url
        out.append(r)
    return out


def _load_cache() -> Dict[str, List[Dict[str, Any]]]:
    global _CACHE, _CACHE_LOADED
    if _CACHE_LOADED and _CACHE:
        return _CACHE
    path = Path(current_app.config["DATA_DIR"]) / "all_tables.json"
    if path.exists():
        raw = json.loads(path.read_text(encoding="utf-8"))
        _CACHE = {k: [dict(r) for r in v] for k, v in raw.get("tables", {}).items()}
        _CACHE_LOADED = True
    return _CACHE


def data_source_info() -> Dict[str, Any]:
    if check_connection():
        return {"connected": True, "mode": "mssql", "label": "MS SQL Server: connected"}
    cache = _load_cache()
    if cache:
        return {"connected": False, "mode": "cache", "label": "Snapshot Active (MS SQL offline)"}
    return {"connected": False, "mode": "offline", "label": "Database: not connected"}


def get_table_counts() -> List[Dict[str, Any]]:
    counts: List[Dict[str, Any]] = []
    if check_connection():
        for cfg in TABLES_CONFIG:
            # Count how many rows are in each table.
            row, ok = query_one(f"SELECT COUNT(*) AS total FROM dbo.[{cfg['table']}]")
            counts.append({
                "title": cfg["title"],
                "slug": cfg["slug"],
                "table": cfg["table"],
                "short": cfg["short"],
                "brush_color": cfg["brush_color"],
                "provenance": cfg["provenance"],
                "total": int(row["total"]) if (ok and row and row.get("total") is not None) else 0,
            })
        return counts

    cache = _load_cache()
    for cfg in TABLES_CONFIG:
        counts.append({
            "title": cfg["title"],
            "slug": cfg["slug"],
            "table": cfg["table"],
            "short": cfg["short"],
            "brush_color": cfg["brush_color"],
            "provenance": cfg["provenance"],
            "total": len(cache.get(cfg["table"], [])),
        })
    return counts


def _get_lookup_rows(table_name: str) -> List[Dict[str, Any]]:
    """Fetch rows for a lookup table from MS SQL when connected, otherwise from cache."""
    if check_connection():
        # Fetch all rows from the lookup table so IDs can be shown as names.
        rows, ok = query_rows(f"SELECT * FROM dbo.[{table_name}]")
        if ok:
            return rows
    return _load_cache().get(table_name, [])


def _enrich_papers_rows(rows: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """Attach human-readable FK display fields to papers rows without mutating DB fields."""
    if not rows:
        return rows
    courses = {r["course_id"]: r for r in _get_lookup_rows("courses")}
    instructors = {r["instructor_id"]: r for r in _get_lookup_rows("instructors")}
    campuses = {r["campus_id"]: r for r in _get_lookup_rows("campuses")}
    batches = {r["batch_id"]: r for r in _get_lookup_rows("academic_batches")}
    exam_types = {r["exam_type_id"]: r for r in _get_lookup_rows("exam_types")}

    enriched: List[Dict[str, Any]] = []
    for row in rows:
        r = dict(row)
        c = courses.get(r.get("course_id"))
        r["course_display"] = f"{c['course_code']} - {c['course_title']}" if c else None

        ins = instructors.get(r.get("instructor_id"))
        r["instructor_display"] = ins.get("full_name") if ins else None

        cmp = campuses.get(r.get("campus_id"))
        r["campus_display"] = cmp.get("campus_name") if cmp else None

        b = batches.get(r.get("batch_id"))
        r["batch_display"] = b.get("batch_code") if b else None

        ex = exam_types.get(r.get("exam_type_id"))
        r["exam_type_display"] = (ex.get("display_label") or ex.get("exam_type")) if ex else None

        enriched.append(r)
    return enriched


def _enrich_bookmarks_rows(rows: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """Attach username and paper_title display fields to bookmarks rows."""
    if not rows:
        return rows
    users = {r["user_id"]: r for r in _get_lookup_rows("users")}
    papers = {r["paper_id"]: r for r in _get_lookup_rows("papers")}

    enriched: List[Dict[str, Any]] = []
    for row in rows:
        r = dict(row)
        u = users.get(r.get("user_id"))
        r["username"] = u.get("username") if u else None
        p = papers.get(r.get("paper_id"))
        r["paper_title"] = p.get("paper_title") if p else None
        enriched.append(r)
    return enriched


def get_form_options(cfg: Dict[str, Any]) -> Dict[str, List[Tuple[Any, str]]]:
    """Return dropdown options for foreign-key and enum fields in Add/Edit forms."""
    if cfg["table"] == "bookmarks":
        users = sorted(_get_lookup_rows("users"), key=lambda x: (x.get("username") or "").lower())
        papers = sorted(_get_lookup_rows("papers"), key=lambda x: (x.get("paper_title") or "").lower())
        return {
            "user_id": [(u["user_id"], f"{u['username']} ({u.get('full_name') or ''})".strip()) for u in users],
            "paper_id": [(p["paper_id"], p["paper_title"]) for p in papers],
            "priority": [
                ("Low", "Low"),
                ("Medium", "Medium"),
                ("High", "High"),
            ],
        }
    if cfg["table"] != "papers":
        return {}
    courses = sorted(_get_lookup_rows("courses"), key=lambda x: (x.get("course_code") or ""))
    instructors = sorted(_get_lookup_rows("instructors"), key=lambda x: (x.get("full_name") or ""))
    campuses = sorted(_get_lookup_rows("campuses"), key=lambda x: (x.get("campus_name") or ""))
    batches = sorted(_get_lookup_rows("academic_batches"), key=lambda x: (x.get("batch_id") or 0))
    exam_types = sorted(_get_lookup_rows("exam_types"), key=lambda x: (x.get("exam_type_id") or 0))
    return {
        "course_id": [(c["course_id"], f"{c['course_code']} - {c['course_title']}") for c in courses],
        "instructor_id": [(i["instructor_id"], i["full_name"]) for i in instructors],
        "campus_id": [(c["campus_id"], c["campus_name"]) for c in campuses],
        "batch_id": [(b["batch_id"], b["batch_code"]) for b in batches],
        "exam_type_id": [(e["exam_type_id"], e.get("display_label") or e.get("exam_type")) for e in exam_types],
        "availability_status": [
            ("Available", "Available"),
            ("Archived", "Archived"),
            ("Pending Review", "Pending Review"),
        ],
    }


def get_all_columns(cfg: Dict[str, Any]) -> List[Dict[str, str]]:
    table_name = cfg["table"]
    if table_name == "papers":
        cols = [
            {"key": "paper_title", "label": "Paper Title"},
            {"key": "course_display", "label": "Course"},
            {"key": "instructor_display", "label": "Instructor"},
            {"key": "campus_display", "label": "Campus"},
            {"key": "batch_display", "label": "Academic Batch"},
            {"key": "exam_type_display", "label": "Exam Type"},
            {"key": "variant", "label": "Variant"},
            {"key": "uploaded_at", "label": "Uploaded At"},
            {"key": "availability_status", "label": "Availability Status"},
            {"key": "file_name", "label": "File Name"},
            {"key": "view_url", "label": "View PDF"},
            {"key": "download_url", "label": "Download PDF"},
        ]
    elif table_name == "bookmarks":
        cols = [
            {"key": "bookmark_id", "label": "bookmark_id"},
            {"key": "username", "label": "User"},
            {"key": "paper_title", "label": "Paper"},
            {"key": "priority", "label": "Priority"},
            {"key": "note", "label": "Note"},
            {"key": "created_at", "label": "Created At"},
        ]
    else:
        cols = [{"key": cfg["pk"], "label": cfg["pk"]}]
        cols.extend({"key": c["name"], "label": c["label"]} for c in cfg["columns"])
    for added_name, _ in _ADDED_COLUMNS.get(table_name, []):
        if not any(x["key"] == added_name for x in cols):
            cols.append({"key": added_name, "label": f"{added_name} (Added)"})
    return cols


def fetch_table_rows(
    cfg: Dict[str, Any],
    search: str = "",
    page: int = 1,
    per_page: int = 50,
) -> Tuple[List[Dict[str, Any]], int, List[Dict[str, str]]]:
    table_name = cfg["table"]
    pk_col = cfg["pk"]
    col_defs = get_all_columns(cfg)
    offset = max(0, (page - 1) * per_page)

    if check_connection():
        # Fetch all rows ordered by primary key for consistent pagination.
        rows, ok = query_rows(f"SELECT * FROM dbo.[{table_name}] ORDER BY [{pk_col}]")
        if ok:
            if table_name == "papers":
                rows = _enrich_papers_rows(rows)
            elif table_name == "bookmarks":
                rows = _enrich_bookmarks_rows(rows)
            if search:
                q = search.lower()
                rows = [r for r in rows if any(q in str(v).lower() for v in r.values() if v is not None)]
            total = len(rows)
            if rows and table_name not in ("papers", "bookmarks"):
                col_defs = [{"key": k, "label": k} for k in rows[0].keys()]
            page_rows = _attach_live_pdf_links(rows[offset : offset + per_page], table_name)
            return page_rows, total, col_defs

    cache = _load_cache()
    rows = cache.get(table_name, [])
    if table_name == "papers":
        rows = _enrich_papers_rows(rows)
    elif table_name == "bookmarks":
        rows = _enrich_bookmarks_rows(rows)
    if search:
        q = search.lower()
        rows = [r for r in rows if any(q in str(v).lower() for v in r.values() if v is not None)]
    total = len(rows)
    page_rows = _attach_live_pdf_links(rows[offset : offset + per_page], table_name)
    return page_rows, total, col_defs


def fetch_record(cfg: Dict[str, Any], record_id: int) -> Optional[Dict[str, Any]]:
    table_name = cfg["table"]
    pk_col = cfg["pk"]
    if check_connection():
        # Fetch a single record by its primary key (parameterized to prevent SQL injection).
        row, ok = query_one(f"SELECT * FROM dbo.[{table_name}] WHERE [{pk_col}] = ?", (record_id,))
        if ok:
            return row
    cache = _load_cache()
    for row in cache.get(table_name, []):
        if row.get(pk_col) == record_id:
            return row
    return None


def _resolve_insert_value(table_name: str, col: Dict[str, Any], data: Dict[str, Any]) -> Any:
    """Resolve a column value for INSERT, supplying safe defaults for hidden technical fields."""
    name = col["name"]
    if name in data and data[name] is not None:
        return data[name]
    if table_name == "bookmarks" and name == "created_at":
        return datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S")
    return col.get("default")


def insert_record(cfg: Dict[str, Any], data: Dict[str, Any]) -> Tuple[bool, str]:
    table_name = cfg["table"]
    pk_col = cfg["pk"]
    if check_connection():
        cols = [c["name"] for c in cfg["columns"]]
        vals = [_resolve_insert_value(table_name, c, data) for c in cfg["columns"]]
        if not cfg.get("identity", True):
            cols = [pk_col] + cols
            # For non-IDENTITY tables like papers, pick the next available ID number.
            row, _ = query_one(f"SELECT ISNULL(MAX([{pk_col}]), 0) + 1 AS next_id FROM dbo.[{table_name}]")
            vals = [row["next_id"] if row else 1] + vals
        cols_sql = ", ".join(f"[{c}]" for c in cols)
        placeholders = ", ".join(["?"] * len(cols))
        # Insert the new row using parameterized placeholders.
        ok, err = execute_statement(f"INSERT INTO dbo.[{table_name}] ({cols_sql}) VALUES ({placeholders})", tuple(vals))
        return ok, err

    cache = _load_cache()
    rows = cache.setdefault(table_name, [])
    if table_name == "bookmarks":
        uid, pid = data.get("user_id"), data.get("paper_id")
        if any(r.get("user_id") == uid and r.get("paper_id") == pid for r in rows):
            return False, "This user has already bookmarked that paper (unique constraint UQ_bookmarks_user_paper)."
    next_id = max((int(r.get(pk_col) or 0) for r in rows), default=0) + 1
    new_row = {pk_col: next_id}
    for c in cfg["columns"]:
        new_row[c["name"]] = _resolve_insert_value(table_name, c, data)
    for added_name, _ in _ADDED_COLUMNS.get(table_name, []):
        new_row[added_name] = None
    rows.insert(0, new_row)
    return True, f"(Cache mode) Added record #{next_id} to {cfg['title']}."


def update_record(cfg: Dict[str, Any], record_id: int, data: Dict[str, Any]) -> Tuple[bool, str]:
    table_name = cfg["table"]
    pk_col = cfg["pk"]
    editable_cols = [c["name"] for c in cfg["columns"] if not c.get("hidden_in_ui")]
    if check_connection():
        set_clause = ", ".join(f"[{c}] = ?" for c in editable_cols)
        vals = [data.get(c) for c in editable_cols] + [record_id]
        # Update only the editable columns for this single record.
        return execute_statement(f"UPDATE dbo.[{table_name}] SET {set_clause} WHERE [{pk_col}] = ?", tuple(vals))

    cache = _load_cache()
    rows = cache.get(table_name, [])
    if table_name == "bookmarks":
        uid, pid = data.get("user_id"), data.get("paper_id")
        if any(r.get(pk_col) != record_id and r.get("user_id") == uid and r.get("paper_id") == pid for r in rows):
            return False, "This user has already bookmarked that paper (unique constraint UQ_bookmarks_user_paper)."
    for row in rows:
        if row.get(pk_col) == record_id:
            for c in editable_cols:
                row[c] = data.get(c)
            return True, f"(Cache mode) Updated record #{record_id} in {cfg['title']}."
    return False, f"Record #{record_id} was not found."


def delete_record(cfg: Dict[str, Any], record_id: int) -> Tuple[bool, str]:
    table_name = cfg["table"]
    pk_col = cfg["pk"]
    if check_connection():
        # Delete a single record matching its primary key.
        return execute_statement(f"DELETE FROM dbo.[{table_name}] WHERE [{pk_col}] = ?", (record_id,))

    cache = _load_cache()
    rows = cache.get(table_name, [])
    before = len(rows)
    cache[table_name] = [r for r in rows if r.get(pk_col) != record_id]
    if len(cache[table_name]) < before:
        return True, f"(Cache mode) Deleted record #{record_id} from {cfg['title']}."
    return False, f"Record #{record_id} was not found."


def add_column(table_name: str, column_name: str, data_type: str) -> Tuple[bool, str]:
    if check_connection():
        # Add a new nullable column to the chosen table.
        return execute_statement(f"ALTER TABLE dbo.[{table_name}] ADD [{column_name}] {data_type} NULL")

    cache = _load_cache()
    if any(n == column_name for n, _ in _ADDED_COLUMNS[table_name]):
        return False, f"Column '{column_name}' already exists on {table_name}."
    _ADDED_COLUMNS[table_name].append((column_name, data_type))
    for row in cache.get(table_name, []):
        row.setdefault(column_name, None)
    return True, f"(Cache mode) Simulated ALTER TABLE dbo.[{table_name}] ADD [{column_name}] {data_type} NULL."


def _compute_cache_joins() -> Dict[str, List[Dict[str, Any]]]:
    t = _load_cache()
    campuses = {r["campus_id"]: r for r in t.get("campuses", [])}
    depts = {r["dept_id"]: r for r in t.get("departments", [])}
    courses = {r["course_id"]: r for r in t.get("courses", [])}
    instructors = {r["instructor_id"]: r for r in t.get("instructors", [])}
    batches = {r["batch_id"]: r for r in t.get("academic_batches", [])}
    exam_types = {r["exam_type_id"]: r for r in t.get("exam_types", [])}
    papers = t.get("papers", [])
    papers_by_id = {r["paper_id"]: r for r in papers}
    users = t.get("users", [])
    users_by_id = {r["user_id"]: r for r in users}
    logs = t.get("download_logs", [])

    # 1. INNER JOIN (Teacher -> Course)
    seen_pairs = set()
    inner_rows = []
    for p in papers:
        ins = instructors.get(p["instructor_id"])
        co = courses.get(p["course_id"])
        if ins and co:
            pair = (ins["full_name"], co["course_title"])
            if pair not in seen_pairs:
                seen_pairs.add(pair)
                inner_rows.append({"full_name": pair[0], "course_title": pair[1]})
    inner_rows.sort(key=lambda x: (x["full_name"], x["course_title"]))

    # 2. LEFT JOIN courses -> papers (Course -> Paper Count)
    p_by_course = Counter(p["course_id"] for p in papers)
    left_courses = sorted(
        [
            {
                "course_code": co["course_code"],
                "total_papers": p_by_course.get(co["course_id"], 0),
            }
            for co in courses.values()
        ],
        key=lambda x: (x["total_papers"], x["course_code"]),
    )

    # 3. RIGHT JOIN papers -> instructors (Teacher -> Paper Count)
    p_by_instructor = Counter(p["instructor_id"] for p in papers)
    right_instructors = sorted(
        [
            {
                "full_name": ins["full_name"],
                "total_papers": p_by_instructor.get(ins["instructor_id"], 0),
            }
            for ins in instructors.values()
        ],
        key=lambda x: (x["total_papers"], x["full_name"]),
    )

    # 4. SELF JOIN courses -> prerequisite (Course -> Prerequisite)
    self_courses = sorted(
        [
            {
                "course_code": c["course_code"],
                "prerequisite_code": courses[c["prerequisite_course_id"]]["course_code"],
            }
            for c in courses.values()
            if c.get("prerequisite_course_id") in courses
        ],
        key=lambda x: x["course_code"],
    )

    # 5. FULL OUTER JOIN users <-> download_logs (Users <-> Download Logs)
    full_users_logs = []
    matched_user_ids = set()
    for dl in logs:
        u = users_by_id.get(dl["user_id"])
        if u:
            matched_user_ids.add(u["user_id"])
            full_users_logs.append({
                "username": u["username"],
                "log_id": dl["log_id"],
            })
        else:
            full_users_logs.append({
                "username": None,
                "log_id": dl["log_id"],
            })
    for u in users:
        if u["user_id"] not in matched_user_ids:
            full_users_logs.append({
                "username": u["username"],
                "log_id": None,
            })
    full_users_logs.sort(key=lambda x: (x["username"] or "", x["log_id"] or 0))

    return {
        "inner_join": inner_rows,
        "left_join_courses": left_courses,
        "right_join_instructors": right_instructors,
        "self_join_courses": self_courses,
        "full_outer_join_users_logs": full_users_logs,
    }


def fetch_joins(join_meta: List[Tuple[str, str, str, str]]) -> List[Dict[str, Any]]:
    named_sql = load_named_queries("04_joins.sql")
    cache_results = None if check_connection() else _compute_cache_joins()
    sections = []

    for marker, badge, heading, description in join_meta:
        sql = named_sql.get(marker, "")
        rows: List[Dict[str, Any]] = []
        if check_connection() and sql:
            rows, ok = query_rows(sql)
            if not ok:
                rows = []
        elif cache_results is not None:
            rows = cache_results.get(marker, [])

        columns = list(rows[0].keys()) if rows else []
        sections.append({
            "marker": marker,
            "badge": badge,
            "heading": heading,
            "description": description,
            "sql": sql,
            "columns": columns,
            "rows": rows,
            "row_count": len(rows),
        })
    return sections


def _compute_cache_views() -> Dict[str, List[Dict[str, Any]]]:
    t = _load_cache()
    courses = {r["course_id"]: r for r in t.get("courses", [])}
    instructors = {r["instructor_id"]: r for r in t.get("instructors", [])}
    exam_types = {r["exam_type_id"]: r for r in t.get("exam_types", [])}
    papers = t.get("papers", [])

    # 1. vw_paper_catalog (5 readable columns matching sql/05_indexes_views_dcl.sql)
    v_catalog = [
        {
            "paper_id": p["paper_id"],
            "paper_title": p["paper_title"],
            "course_title": courses[p["course_id"]]["course_title"],
            "full_name": instructors[p["instructor_id"]]["full_name"],
            "display_label": exam_types[p["exam_type_id"]]["display_label"],
        }
        for p in sorted(papers, key=lambda x: x["paper_id"])[:20]
    ]

    # 2. vw_instructor_workload (2 readable columns matching sql/05_indexes_views_dcl.sql)
    paper_counts = Counter(p["instructor_id"] for p in papers)
    v_workload = sorted(
        [
            {
                "full_name": ins["full_name"],
                "paper_count": paper_counts.get(ins["instructor_id"], 0),
            }
            for ins in instructors.values()
        ],
        key=lambda x: (-x["paper_count"], x["full_name"]),
    )[:20]

    return {
        "vw_paper_catalog": v_catalog,
        "vw_instructor_workload": v_workload,
    }


def fetch_views(view_meta: List[Tuple[str, str, str]]) -> List[Dict[str, Any]]:
    named_sql = load_named_queries("05_indexes_views_dcl.sql")
    cache_results = None if check_connection() else _compute_cache_views()
    out = []
    for name, title, description in view_meta:
        sql = named_sql.get(name, "")
        rows: List[Dict[str, Any]] = []
        if check_connection() and sql:
            rows, ok = query_rows(sql)
            if not ok:
                rows = []
            elif name == "vw_paper_catalog":
                rows = _attach_live_pdf_links(rows, "vw_paper_catalog")
        elif cache_results is not None:
            rows = cache_results.get(name, [])
        columns = list(rows[0].keys()) if rows else []
        out.append({
            "name": name,
            "title": title,
            "description": description,
            "sql": sql,
            "columns": columns,
            "rows": rows,
            "row_count": len(rows),
        })
    return out


# =============================================================================
# Read-only Visual Query Tracer helpers (UI only — never modifies any table/SQL)
# =============================================================================
def get_tracer_options() -> Dict[str, Any]:
    instructors = sorted(
        _get_lookup_rows("instructors"),
        key=lambda r: str(r.get("full_name", "")).lower(),
    )
    courses = sorted(
        _get_lookup_rows("courses"),
        key=lambda r: (str(r.get("course_title", "")).lower(), str(r.get("course_code", ""))),
    )
    campuses = sorted(
        _get_lookup_rows("campuses"),
        key=lambda r: str(r.get("campus_name", "")),
    )
    exam_types = sorted(
        _get_lookup_rows("exam_types"),
        key=lambda r: str(r.get("display_label", "")),
    )
    batches = sorted(
        _get_lookup_rows("academic_batches"),
        key=lambda r: (int(r.get("academic_year") or 0), int(r.get("term_order") or 0)),
        reverse=True,
    )

    default_course_id = ""
    for c in courses:
        if "linear algebra" in str(c.get("course_title", "")).lower():
            default_course_id = c["course_id"]
            break

    return {
        "instructors": [{"id": r["instructor_id"], "label": r["full_name"]} for r in instructors if r.get("full_name")],
        "courses": [{"id": r["course_id"], "label": f"{r['course_title']} ({r['course_code']})"} for r in courses if r.get("course_title")],
        "campuses": [{"id": r["campus_id"], "label": r["campus_name"]} for r in campuses if r.get("campus_name")],
        "exam_types": [{"id": r["exam_type_id"], "label": r["display_label"]} for r in exam_types if r.get("display_label")],
        "batches": [{"id": r["batch_id"], "label": r["batch_code"]} for r in batches if r.get("batch_code")],
        "default_course_id": default_course_id,
    }


def trace_papers(
    instructor_id: Optional[int] = None,
    course_id: Optional[int] = None,
    campus_id: Optional[int] = None,
    exam_type_id: Optional[int] = None,
    batch_id: Optional[int] = None,
) -> Dict[str, Any]:
    papers = _get_lookup_rows("papers")
    instructors = {r["instructor_id"]: r for r in _get_lookup_rows("instructors")}
    courses = {r["course_id"]: r for r in _get_lookup_rows("courses")}
    campuses = {r["campus_id"]: r for r in _get_lookup_rows("campuses")}
    exam_types = {r["exam_type_id"]: r for r in _get_lookup_rows("exam_types")}
    batches = {r["batch_id"]: r for r in _get_lookup_rows("academic_batches")}

    total_papers = len(papers)

    def apply_filter(rows: List[Dict[str, Any]], key: str, val: Optional[int]) -> List[Dict[str, Any]]:
        if val is None:
            return rows
        return [r for r in rows if r.get(key) == val]

    after_instructor = apply_filter(papers, "instructor_id", instructor_id)
    after_course = apply_filter(after_instructor, "course_id", course_id)
    after_campus = apply_filter(after_course, "campus_id", campus_id)
    after_exam = apply_filter(after_campus, "exam_type_id", exam_type_id)
    after_batch = apply_filter(after_exam, "batch_id", batch_id)

    where_clauses = []
    if instructor_id is not None and instructor_id in instructors:
        val = str(instructors[instructor_id]["full_name"]).replace("'", "''")
        where_clauses.append(f"i.full_name = N'{val}'")
    if course_id is not None and course_id in courses:
        val = str(courses[course_id]["course_code"]).replace("'", "''")
        where_clauses.append(f"c.course_code = N'{val}'")
    if campus_id is not None and campus_id in campuses:
        val = str(campuses[campus_id]["campus_name"]).replace("'", "''")
        where_clauses.append(f"cm.campus_name = N'{val}'")
    if exam_type_id is not None and exam_type_id in exam_types:
        val = str(exam_types[exam_type_id]["display_label"]).replace("'", "''")
        where_clauses.append(f"e.display_label = N'{val}'")
    if batch_id is not None and batch_id in batches:
        val = str(batches[batch_id]["batch_code"]).replace("'", "''")
        where_clauses.append(f"b.batch_code = N'{val}'")

    sql_lines = [
        "SELECT p.paper_id, p.paper_title, i.full_name, c.course_code, cm.campus_name, b.batch_code, e.display_label",
        "FROM dbo.papers AS p",
        "INNER JOIN dbo.instructors      AS i  ON p.instructor_id = i.instructor_id",
        "INNER JOIN dbo.courses          AS c  ON p.course_id     = c.course_id",
        "LEFT  JOIN dbo.campuses         AS cm ON p.campus_id     = cm.campus_id",
        "INNER JOIN dbo.exam_types       AS e  ON p.exam_type_id  = e.exam_type_id",
        "LEFT  JOIN dbo.academic_batches AS b  ON p.batch_id      = b.batch_id",
    ]
    if where_clauses:
        sql_lines.append("WHERE " + "\n  AND ".join(where_clauses) + ";")
    else:
        sql_lines[-1] = sql_lines[-1] + ";"

    result_rows = []
    for p in after_batch[:8]:
        ins = instructors.get(p.get("instructor_id"), {})
        co = courses.get(p.get("course_id"), {})
        cm = campuses.get(p.get("campus_id"), {})
        et = exam_types.get(p.get("exam_type_id"), {})
        bt = batches.get(p.get("batch_id"), {})
        view_url, _ = _build_pdf_urls(p.get("paper_id"))
        result_rows.append({
            "paper_id": p.get("paper_id"),
            "paper_title": p.get("paper_title"),
            "instructor_name": ins.get("full_name") or "Unknown",
            "course_code": co.get("course_code") or "",
            "course_title": co.get("course_title") or "",
            "campus_name": cm.get("campus_name") or "Unknown",
            "batch_code": bt.get("batch_code") or "Unknown",
            "exam_label": et.get("display_label") or "",
            "view_url": view_url,
        })

    return {
        "total_papers": total_papers,
        "total_matched": len(after_batch),
        "steps": [
            {
                "table": "dbo.instructors",
                "fk": "instructor_id",
                "active": instructor_id is not None,
                "selected": instructors[instructor_id]["full_name"] if (instructor_id in instructors) else f"{len(instructors)} rows",
                "count_after": len(after_instructor),
            },
            {
                "table": "dbo.courses",
                "fk": "course_id",
                "active": course_id is not None,
                "selected": courses[course_id]["course_code"] if (course_id in courses) else f"{len(courses)} rows",
                "count_after": len(after_course),
            },
            {
                "table": "dbo.campuses",
                "fk": "campus_id",
                "active": campus_id is not None,
                "selected": campuses[campus_id]["campus_name"] if (campus_id in campuses) else f"{len(campuses)} rows",
                "count_after": len(after_campus),
            },
            {
                "table": "dbo.exam_types",
                "fk": "exam_type_id",
                "active": exam_type_id is not None,
                "selected": exam_types[exam_type_id]["display_label"] if (exam_type_id in exam_types) else f"{len(exam_types)} rows",
                "count_after": len(after_exam),
            },
            {
                "table": "dbo.academic_batches",
                "fk": "batch_id",
                "active": batch_id is not None,
                "selected": batches[batch_id]["batch_code"] if (batch_id in batches) else f"{len(batches)} rows",
                "count_after": len(after_batch),
            },
        ],
        "sql_preview": "\n".join(sql_lines),
        "rows": result_rows,
    }
