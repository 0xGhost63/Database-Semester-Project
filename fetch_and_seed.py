#!/usr/bin/env python3
"""
fetch_and_seed.py — Fetches normalized relational data from the COMSATS Past Papers Vault API
and generates MS SQL Server (T-SQL) schema/seed scripts (and optionally loads directly into SQL Server).

Usage:
    python3 fetch_and_seed.py --generate-sql                # Fetch from API (or cache) & write sql/01, 02, full
    python3 fetch_and_seed.py --from-cache --generate-sql   # Rebuild SQL from data/all_tables.json
    python3 fetch_and_seed.py --dry-run                     # Validate schema, counts, and FK integrity
    python3 fetch_and_seed.py --load-mssql                  # Load directly into MS SQL Server via pyodbc
"""

import argparse
import json
import os
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

try:
    import requests
except ImportError:
    requests = None

ROOT = Path(__file__).resolve().parent
DATA_DIR = ROOT / "data"
SQL_DIR = ROOT / "sql"
API_BASE = os.environ.get("VAULT_API_URL", "https://0xghost-cui.vercel.app").rstrip("/")
DB_NAME = "CUI_ExamStash_DB"
CHUNK_SIZE = 200

TABLE_ORDER = [
    "campuses",
    "departments",
    "courses",
    "instructors",
    "academic_batches",
    "exam_types",
    "papers",
    "paper_files",
    "users",
    "download_logs",
]

IDENTITY_TABLES = {
    "campuses",
    "departments",
    "courses",
    "instructors",
    "academic_batches",
    "exam_types",
    "paper_files",
    "users",
    "download_logs",
}

SELF_FKS = {
    "courses": ("course_id", "prerequisite_course_id"),
    "instructors": ("instructor_id", "supervisor_id"),
}

SCHEMA_DDL = f"""-- =============================================================================
-- 01_create_database_and_tables.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Notes:   Creates CUI_ExamStash_DB and all 10 normalized tables (>= 8 cols)
--          with named PK_, FK_, UQ_, CK_, and DF_ constraints.
-- =============================================================================

IF DB_ID(N'{DB_NAME}') IS NULL
BEGIN
    CREATE DATABASE [{DB_NAME}];
END
GO

USE [{DB_NAME}];
GO

-- 1. dbo.campuses (8 columns, IDENTITY PK)
IF OBJECT_ID(N'dbo.campuses', N'U') IS NULL
CREATE TABLE dbo.campuses (
    campus_id   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_campuses PRIMARY KEY,
    campus_code NVARCHAR(10)      NOT NULL CONSTRAINT UQ_campuses_code UNIQUE,
    campus_name NVARCHAR(100)     NOT NULL CONSTRAINT UQ_campuses_name UNIQUE,
    city        NVARCHAR(60)      NOT NULL,
    province    NVARCHAR(60)      NOT NULL,
    region      NVARCHAR(40)      NOT NULL,
    website_url NVARCHAR(200)     NULL,
    is_active   BIT               NOT NULL CONSTRAINT DF_campuses_active DEFAULT 1
);
GO

-- 2. dbo.departments (8 columns, IDENTITY PK, FK -> campuses)
IF OBJECT_ID(N'dbo.departments', N'U') IS NULL
CREATE TABLE dbo.departments (
    dept_id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_departments PRIMARY KEY,
    dept_code         NVARCHAR(10)      NOT NULL CONSTRAINT UQ_departments_code UNIQUE,
    dept_name         NVARCHAR(120)     NOT NULL,
    faculty_name      NVARCHAR(120)     NOT NULL,
    primary_campus_id INT               NULL CONSTRAINT FK_departments_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    head_name         NVARCHAR(100)     NULL,
    office_room       NVARCHAR(40)      NULL,
    created_at        DATETIME2(0)      NOT NULL CONSTRAINT DF_departments_created DEFAULT SYSUTCDATETIME()
);
GO

-- 3. dbo.courses (8 columns, IDENTITY PK, FK -> departments, self-FK -> courses)
IF OBJECT_ID(N'dbo.courses', N'U') IS NULL
CREATE TABLE dbo.courses (
    course_id              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_courses PRIMARY KEY,
    course_code            NVARCHAR(20)      NOT NULL CONSTRAINT UQ_courses_code UNIQUE,
    course_title           NVARCHAR(180)     NOT NULL,
    acronym                NVARCHAR(15)      NOT NULL,
    dept_id                INT               NOT NULL CONSTRAINT FK_courses_dept FOREIGN KEY REFERENCES dbo.departments(dept_id),
    credit_hours           TINYINT           NOT NULL CONSTRAINT DF_courses_credits DEFAULT 3 CONSTRAINT CK_courses_credits CHECK (credit_hours BETWEEN 1 AND 6),
    course_level           NVARCHAR(20)      NOT NULL CONSTRAINT CK_courses_level CHECK (course_level IN (N'Introductory', N'Intermediate', N'Advanced', N'Graduate')),
    prerequisite_course_id INT               NULL CONSTRAINT FK_courses_prereq FOREIGN KEY REFERENCES dbo.courses(course_id)
);
GO

-- 4. dbo.instructors (9 columns, IDENTITY PK, FKs -> campuses/departments, self-FK -> instructors)
IF OBJECT_ID(N'dbo.instructors', N'U') IS NULL
CREATE TABLE dbo.instructors (
    instructor_id     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_instructors PRIMARY KEY,
    honorific         NVARCHAR(20)      NULL,
    full_name         NVARCHAR(120)     NOT NULL CONSTRAINT UQ_instructors_full_name UNIQUE,
    clean_name        NVARCHAR(100)     NOT NULL,
    primary_campus_id INT               NULL CONSTRAINT FK_instructors_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    dept_id           INT               NULL CONSTRAINT FK_instructors_dept FOREIGN KEY REFERENCES dbo.departments(dept_id),
    designation       NVARCHAR(50)      NOT NULL,
    email             NVARCHAR(150)     NULL,
    supervisor_id     INT               NULL CONSTRAINT FK_instructors_supervisor FOREIGN KEY REFERENCES dbo.instructors(instructor_id)
);
GO

-- 5. dbo.academic_batches (8 columns, IDENTITY PK)
IF OBJECT_ID(N'dbo.academic_batches', N'U') IS NULL
CREATE TABLE dbo.academic_batches (
    batch_id      INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_academic_batches PRIMARY KEY,
    batch_code    NVARCHAR(15)      NOT NULL CONSTRAINT UQ_batches_code UNIQUE,
    term_name     NVARCHAR(15)      NOT NULL CONSTRAINT CK_batches_term CHECK (term_name IN (N'Spring', N'Fall', N'Summer', N'Unknown')),
    academic_year SMALLINT          NULL CONSTRAINT CK_batches_year CHECK (academic_year IS NULL OR academic_year BETWEEN 2000 AND 2035),
    term_order    TINYINT           NOT NULL,
    start_date    DATE              NULL,
    end_date      DATE              NULL,
    is_current    BIT               NOT NULL CONSTRAINT DF_batches_current DEFAULT 0
);
GO

-- 6. dbo.exam_types (8 columns, IDENTITY PK, UNIQUE pair)
IF OBJECT_ID(N'dbo.exam_types', N'U') IS NULL
CREATE TABLE dbo.exam_types (
    exam_type_id  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_exam_types PRIMARY KEY,
    exam_type     NVARCHAR(30)      NOT NULL,
    exam_category NVARCHAR(20)      NOT NULL CONSTRAINT CK_exam_category CHECK (exam_category IN (N'Theory', N'Lab')),
    display_label NVARCHAR(60)      NOT NULL,
    weightage_pct DECIMAL(5,2)      NOT NULL CONSTRAINT CK_exam_weightage CHECK (weightage_pct BETWEEN 0 AND 100),
    duration_mins SMALLINT          NOT NULL CONSTRAINT CK_exam_duration CHECK (duration_mins > 0),
    total_marks   SMALLINT          NOT NULL CONSTRAINT CK_exam_marks CHECK (total_marks > 0),
    description   NVARCHAR(255)     NULL,
    CONSTRAINT UQ_exam_types_pair UNIQUE (exam_type, exam_category)
);
GO

-- 7. dbo.papers (11 columns, non-IDENTITY PK, FKs -> courses, instructors, campuses, academic_batches, exam_types)
IF OBJECT_ID(N'dbo.papers', N'U') IS NULL
CREATE TABLE dbo.papers (
    paper_id            INT           NOT NULL CONSTRAINT PK_papers PRIMARY KEY,
    course_id           INT           NOT NULL CONSTRAINT FK_papers_course FOREIGN KEY REFERENCES dbo.courses(course_id),
    instructor_id       INT           NOT NULL CONSTRAINT FK_papers_instructor FOREIGN KEY REFERENCES dbo.instructors(instructor_id),
    campus_id           INT           NULL CONSTRAINT FK_papers_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    batch_id            INT           NULL CONSTRAINT FK_papers_batch FOREIGN KEY REFERENCES dbo.academic_batches(batch_id),
    exam_type_id        INT           NOT NULL CONSTRAINT FK_papers_exam_type FOREIGN KEY REFERENCES dbo.exam_types(exam_type_id),
    variant             NVARCHAR(5)   NOT NULL CONSTRAINT DF_papers_variant DEFAULT N'01',
    paper_title         NVARCHAR(240) NOT NULL,
    uploaded_at         DATETIME2(0)  NOT NULL,
    availability_status NVARCHAR(20)  NOT NULL CONSTRAINT DF_papers_status DEFAULT N'Available' CONSTRAINT CK_papers_status CHECK (availability_status IN (N'Available', N'Archived', N'Pending Review')),
    source_system       NVARCHAR(40)  NOT NULL CONSTRAINT DF_papers_source DEFAULT N'CUI Archive Cache'
);
GO

-- 8. dbo.paper_files (14 columns, IDENTITY PK, UNIQUE FK -> papers)
IF OBJECT_ID(N'dbo.paper_files', N'U') IS NULL
CREATE TABLE dbo.paper_files (
    file_id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_paper_files PRIMARY KEY,
    paper_id            INT               NOT NULL CONSTRAINT UQ_paper_files_paper UNIQUE CONSTRAINT FK_paper_files_paper FOREIGN KEY REFERENCES dbo.papers(paper_id),
    file_name           NVARCHAR(260)     NOT NULL,
    storage_path        NVARCHAR(400)     NOT NULL,
    view_url            NVARCHAR(300)     NULL,
    download_url        NVARCHAR(300)     NULL,
    gdrive_file_id      NVARCHAR(128)     NULL,
    gdrive_view_url     NVARCHAR(300)     NULL,
    gdrive_download_url NVARCHAR(300)     NULL,
    mime_type           NVARCHAR(60)      NOT NULL CONSTRAINT DF_paper_files_mime DEFAULT N'application/pdf',
    file_size_bytes     BIGINT            NULL CONSTRAINT CK_paper_files_size CHECK (file_size_bytes IS NULL OR file_size_bytes >= 0),
    checksum_sha256     CHAR(64)          NULL,
    watermark_stripped  BIT               NOT NULL CONSTRAINT DF_paper_files_wm DEFAULT 1,
    cached_at           DATETIME2(0)      NULL
);
GO

-- Idempotent upgrade guards for existing dbo.paper_files tables (no DROP/TRUNCATE)
IF COL_LENGTH(N'dbo.paper_files', N'view_url') IS NULL
    ALTER TABLE dbo.paper_files ADD view_url NVARCHAR(300) NULL;
IF COL_LENGTH(N'dbo.paper_files', N'download_url') IS NULL
    ALTER TABLE dbo.paper_files ADD download_url NVARCHAR(300) NULL;
IF COL_LENGTH(N'dbo.paper_files', N'gdrive_file_id') IS NULL
    ALTER TABLE dbo.paper_files ADD gdrive_file_id NVARCHAR(128) NULL;
IF COL_LENGTH(N'dbo.paper_files', N'gdrive_view_url') IS NULL
    ALTER TABLE dbo.paper_files ADD gdrive_view_url NVARCHAR(300) NULL;
IF COL_LENGTH(N'dbo.paper_files', N'gdrive_download_url') IS NULL
    ALTER TABLE dbo.paper_files ADD gdrive_download_url NVARCHAR(300) NULL;
GO

-- 9. dbo.users (8 columns, IDENTITY PK, FK -> campuses)
IF OBJECT_ID(N'dbo.users', N'U') IS NULL
CREATE TABLE dbo.users (
    user_id    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_users PRIMARY KEY,
    username   NVARCHAR(50)      NOT NULL CONSTRAINT UQ_users_username UNIQUE,
    full_name  NVARCHAR(100)     NOT NULL,
    email      NVARCHAR(150)     NOT NULL CONSTRAINT UQ_users_email UNIQUE,
    role_name  NVARCHAR(20)      NOT NULL CONSTRAINT CK_users_role CHECK (role_name IN (N'admin', N'editor', N'student', N'viewer')),
    campus_id  INT               NULL CONSTRAINT FK_users_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    is_active  BIT               NOT NULL CONSTRAINT DF_users_active DEFAULT 1,
    created_at DATETIME2(0)      NOT NULL CONSTRAINT DF_users_created DEFAULT SYSUTCDATETIME()
);
GO

-- 10. dbo.download_logs (8 columns, IDENTITY PK, nullable FKs -> papers, users)
IF OBJECT_ID(N'dbo.download_logs', N'U') IS NULL
CREATE TABLE dbo.download_logs (
    log_id        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_download_logs PRIMARY KEY,
    paper_id      INT               NULL CONSTRAINT FK_download_logs_paper FOREIGN KEY REFERENCES dbo.papers(paper_id),
    user_id       INT               NULL CONSTRAINT FK_download_logs_user FOREIGN KEY REFERENCES dbo.users(user_id),
    action_type   NVARCHAR(20)      NOT NULL CONSTRAINT CK_download_logs_action CHECK (action_type IN (N'VIEW', N'DOWNLOAD', N'ZIP_EXPORT')),
    export_format NVARCHAR(10)      NOT NULL CONSTRAINT CK_download_logs_format CHECK (export_format IN (N'PDF', N'ZIP', N'JSON')),
    status        NVARCHAR(20)      NOT NULL CONSTRAINT CK_download_logs_status CHECK (status IN (N'SUCCESS', N'FAILED', N'RATE_LIMITED')),
    client_ip     NVARCHAR(45)      NOT NULL,
    logged_at     DATETIME2(0)      NOT NULL
);
GO
"""


def sql_literal(val: Any) -> str:
    if val is None:
        return "NULL"
    if isinstance(val, bool):
        return "1" if val else "0"
    if isinstance(val, (int, float)):
        return str(val)
    text = str(val).replace("'", "''")
    return f"N'{text}'"


PAPER_FILES_COLS = [
    "file_id",
    "paper_id",
    "file_name",
    "storage_path",
    "view_url",
    "download_url",
    "gdrive_file_id",
    "gdrive_view_url",
    "gdrive_download_url",
    "mime_type",
    "file_size_bytes",
    "checksum_sha256",
    "watermark_stripped",
    "cached_at",
]


def ensure_paper_file_urls(schema: Dict[str, Any], dataset: Dict[str, Any], api_base: str) -> None:
    """Ensure paper_files carries all 14 columns in canonical order (proxy + Google Drive links)."""
    base = api_base.rstrip("/")
    pf_meta = schema["tables"]["paper_files"]
    pf_meta["columns"] = list(PAPER_FILES_COLS)
    pf_meta["column_count"] = len(PAPER_FILES_COLS)
    for row in dataset["tables"]["paper_files"]:
        pid = row["paper_id"]
        # Always enforce live proxy URLs pointing to the configured api_base
        row["view_url"] = f"{base}/api/view/{pid}"
        row["download_url"] = f"{base}/api/download-paper/{pid}"
        row.setdefault("gdrive_file_id", None)
        row.setdefault("gdrive_view_url", None)
        row.setdefault("gdrive_download_url", None)


def fetch_from_api(api_base: str) -> tuple[Dict[str, Any], Dict[str, Any]]:
    if requests is None:
        raise RuntimeError("The 'requests' library is required to fetch from the API.")
    print(f"Fetching schema from {api_base}/api/db/schema ...")
    schema_resp = requests.get(f"{api_base}/api/db/schema", timeout=20)
    schema_resp.raise_for_status()
    schema = schema_resp.json()

    print(f"Fetching all 10 tables from {api_base}/api/db/all ...")
    data_resp = requests.get(f"{api_base}/api/db/all", timeout=60)
    data_resp.raise_for_status()
    dataset = data_resp.json()

    ensure_paper_file_urls(schema, dataset, api_base)
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    (DATA_DIR / "schema.json").write_text(json.dumps(schema, indent=2), encoding="utf-8")
    (DATA_DIR / "all_tables.json").write_text(json.dumps(dataset), encoding="utf-8")
    return schema, dataset


def load_from_cache(api_base: str = API_BASE) -> tuple[Dict[str, Any], Dict[str, Any]]:
    schema = json.loads((DATA_DIR / "schema.json").read_text(encoding="utf-8"))
    dataset = json.loads((DATA_DIR / "all_tables.json").read_text(encoding="utf-8"))
    ensure_paper_file_urls(schema, dataset, api_base)
    return schema, dataset


def validate_dataset(schema: Dict[str, Any], dataset: Dict[str, Any]) -> None:
    tables = dataset["tables"]
    order = schema.get("table_order", TABLE_ORDER)
    assert len(order) == 10, f"Expected 10 tables, got {len(order)}"

    def id_set(tbl: str, pk: str) -> set:
        return {r[pk] for r in tables[tbl]}

    fk_checks = [
        ("departments", "primary_campus_id", "campuses", "campus_id"),
        ("courses", "dept_id", "departments", "dept_id"),
        ("courses", "prerequisite_course_id", "courses", "course_id"),
        ("instructors", "primary_campus_id", "campuses", "campus_id"),
        ("instructors", "dept_id", "departments", "dept_id"),
        ("instructors", "supervisor_id", "instructors", "instructor_id"),
        ("papers", "course_id", "courses", "course_id"),
        ("papers", "instructor_id", "instructors", "instructor_id"),
        ("papers", "campus_id", "campuses", "campus_id"),
        ("papers", "batch_id", "academic_batches", "batch_id"),
        ("papers", "exam_type_id", "exam_types", "exam_type_id"),
        ("paper_files", "paper_id", "papers", "paper_id"),
        ("users", "campus_id", "campuses", "campus_id"),
        ("download_logs", "paper_id", "papers", "paper_id"),
        ("download_logs", "user_id", "users", "user_id"),
    ]

    print(f"Database: {schema['database']} | Dialect: {schema['dialect']} | Tables: {len(order)}")
    for tbl in order:
        rows = tables[tbl]
        cols = schema["tables"][tbl]["columns"]
        assert len(cols) >= 6, f"{tbl} has fewer than 6 columns"
        assert len(rows) > 0, f"{tbl} is empty"
        print(f"  {tbl:18s}: {len(rows):4d} rows, {len(cols):2d} cols")

    for src_t, fk_col, dst_t, pk_col in fk_checks:
        valid = id_set(dst_t, pk_col)
        dangling = [r[fk_col] for r in tables[src_t] if r[fk_col] is not None and r[fk_col] not in valid]
        if dangling:
            raise ValueError(f"Dangling FK {src_t}.{fk_col} -> {dst_t}.{pk_col}: {dangling[:5]}")
        if src_t == dst_t:
            loops = [r[pk_col] for r in tables[src_t] if r[fk_col] == r[pk_col]]
            if loops:
                raise ValueError(f"Self-referencing loop in {src_t}: {loops[:5]}")

    print("FK Integrity: PASS (0 dangling FKs, 0 self-referencing loops)")


def build_seed_sql(schema: Dict[str, Any], dataset: Dict[str, Any]) -> str:
    tables = dataset["tables"]
    order = schema.get("table_order", TABLE_ORDER)
    lines: List[str] = [
        "-- =============================================================================",
        "-- 02_seed_data.sql",
        f"-- Auto-generated from COMSATS Past Papers Vault API for {DB_NAME}",
        "-- All multi-row INSERT batches are chunked <= 200 rows (SQL Server limit: 1000).",
        "-- Self-referencing FKs are inserted as NULL first, then populated via UPDATE.",
        "-- =============================================================================",
        "",
        f"USE [{DB_NAME}];",
        "GO",
        "",
    ]

    for tbl in order:
        rows = tables[tbl]
        cols = schema["tables"][tbl]["columns"]
        col_list = ", ".join(f"[{c}]" for c in cols)
        self_fk = SELF_FKS.get(tbl)

        lines.append(f"-- Seed dbo.{tbl} ({len(rows)} rows)")
        lines.append(f"IF NOT EXISTS (SELECT 1 FROM dbo.[{tbl}])")
        lines.append("BEGIN")
        if tbl in IDENTITY_TABLES:
            lines.append(f"    SET IDENTITY_INSERT dbo.[{tbl}] ON;")

        for start in range(0, len(rows), CHUNK_SIZE):
            chunk = rows[start : start + CHUNK_SIZE]
            lines.append(f"    INSERT INTO dbo.[{tbl}] ({col_list}) VALUES")
            val_rows = []
            for row in chunk:
                formatted = []
                for c in cols:
                    val = None if (self_fk and c == self_fk[1]) else row.get(c)
                    formatted.append(sql_literal(val))
                val_rows.append("        (" + ", ".join(formatted) + ")")
            lines.append(",\n".join(val_rows) + ";")

        if tbl in IDENTITY_TABLES:
            lines.append(f"    SET IDENTITY_INSERT dbo.[{tbl}] OFF;")
        lines.append("END")
        lines.append("GO")
        lines.append("")

    # Also emit safe UPDATE statements for existing paper_files rows matched by paper_id
    pf_rows = tables.get("paper_files", [])
    if pf_rows:
        lines.append("-- Sync link columns on existing dbo.paper_files rows (matched by paper_id)")
        for r in pf_rows:
            lines.append(
                "UPDATE dbo.[paper_files] SET "
                f"[view_url] = {sql_literal(r.get('view_url'))}, "
                f"[download_url] = {sql_literal(r.get('download_url'))}, "
                f"[gdrive_file_id] = {sql_literal(r.get('gdrive_file_id'))}, "
                f"[gdrive_view_url] = {sql_literal(r.get('gdrive_view_url'))}, "
                f"[gdrive_download_url] = {sql_literal(r.get('gdrive_download_url'))} "
                f"WHERE [paper_id] = {sql_literal(r['paper_id'])};"
            )
        lines.append("GO")
        lines.append("")

    # Populate self-referencing FKs
    lines.append("-- Populate self-referencing foreign keys")
    for tbl, (pk_col, fk_col) in SELF_FKS.items():
        updates = [
            f"UPDATE dbo.[{tbl}] SET [{fk_col}] = {sql_literal(r[fk_col])} WHERE [{pk_col}] = {sql_literal(r[pk_col])};"
            for r in tables[tbl]
            if r.get(fk_col) is not None
        ]
        lines.append(f"-- {tbl}.{fk_col} ({len(updates)} rows)")
        lines.extend(updates)
        lines.append("GO")
        lines.append("")

    return "\n".join(lines)


def build_combined_sql() -> str:
    ordered_files = [
        "01_create_database_and_tables.sql",
        "02_seed_data.sql",
        "03_ddl_dml_operations.sql",
        "04_joins.sql",
        "05_indexes_views_dcl.sql",
        "06_verify_counts.sql",
    ]
    parts = [
        "-- =============================================================================",
        "-- full_project_runnable.sql",
        f"-- Combined runnable T-SQL suite (scripts 01 -> 06) for {DB_NAME}",
        "-- SAFETY: Contains ZERO executable DROP or TRUNCATE statements!",
        "--         Dangerous statements live ONLY commented out in 07_drop_DO_NOT_EXECUTE.sql",
        "-- =============================================================================",
        "",
    ]
    for fname in ordered_files:
        fpath = SQL_DIR / fname
        if fpath.exists():
            parts.append(f"\n-- >>>>>>>>>>>>>>>>>>>> {fname} <<<<<<<<<<<<<<<<<<<<\n")
            parts.append(fpath.read_text(encoding="utf-8"))
    return "\n".join(parts)


def load_into_mssql(sql_text: str) -> None:
    import re
    import pyodbc

    conn_str = (
        f"DRIVER={{{os.environ.get('DB_DRIVER', 'ODBC Driver 18 for SQL Server')}}};"
        f"SERVER={os.environ.get('DB_SERVER', 'localhost,1433')};"
        f"DATABASE=master;"
        f"UID={os.environ.get('DB_USER', 'sa')};"
        f"PWD={os.environ.get('DB_PASSWORD', '')};"
        f"Encrypt={os.environ.get('DB_ENCRYPT', 'yes')};"
        f"TrustServerCertificate={os.environ.get('DB_TRUST_CERT', 'yes')};"
    )
    batches = [b.strip() for b in re.split(r"(?im)^\s*GO\s*;?\s*$", sql_text) if b.strip()]
    with pyodbc.connect(conn_str, autocommit=True, timeout=10) as conn:
        cursor = conn.cursor()
        for idx, batch in enumerate(batches, 1):
            cursor.execute(batch)
        print(f"Executed {len(batches)} batches against MS SQL Server successfully.")


def main() -> int:
    parser = argparse.ArgumentParser(description="Fetch & seed CUI_ExamStash_DB")
    parser.add_argument("--api-base", default=API_BASE, help="Vault API base URL")
    parser.add_argument("--from-cache", action="store_true", help="Read data/all_tables.json instead of hitting API")
    parser.add_argument("--generate-sql", action="store_true", help="Write sql/01, sql/02, and sql/full_project_runnable.sql")
    parser.add_argument("--load-mssql", action="store_true", help="Execute 01 -> 06 directly against MS SQL Server")
    parser.add_argument("--dry-run", action="store_true", help="Validate row counts and FK integrity only")
    args = parser.parse_args()

    if args.from_cache and (DATA_DIR / "all_tables.json").exists():
        schema, dataset = load_from_cache(args.api_base.rstrip("/"))
    else:
        schema, dataset = fetch_from_api(args.api_base.rstrip("/"))

    validate_dataset(schema, dataset)

    if args.dry_run and not args.generate_sql and not args.load_mssql:
        return 0

    SQL_DIR.mkdir(parents=True, exist_ok=True)
    if args.generate_sql or args.load_mssql:
        (SQL_DIR / "01_create_database_and_tables.sql").write_text(SCHEMA_DDL, encoding="utf-8")
        seed_sql = build_seed_sql(schema, dataset)
        (SQL_DIR / "02_seed_data.sql").write_text(seed_sql, encoding="utf-8")
        combined_sql = build_combined_sql()
        (SQL_DIR / "full_project_runnable.sql").write_text(combined_sql, encoding="utf-8")
        print(f"Generated SQL scripts in {SQL_DIR}/ (01, 02, full_project_runnable.sql)")

    if args.load_mssql:
        combined = (SQL_DIR / "full_project_runnable.sql").read_text(encoding="utf-8")
        load_into_mssql(combined)

    return 0


if __name__ == "__main__":
    sys.exit(main())
