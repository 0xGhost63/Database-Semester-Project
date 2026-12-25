# CUI ExamStash

![Python](https://img.shields.io/badge/Python-3.12+-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Flask](https://img.shields.io/badge/Flask-3.1+-000000?style=for-the-badge&logo=flask&logoColor=white)
![Microsoft SQL Server](https://img.shields.io/badge/MS%20SQL%20Server-2022-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![T-SQL](https://img.shields.io/badge/T--SQL-Pure-FF5400?style=for-the-badge&logo=databricks&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Ready-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![pyodbc](https://img.shields.io/badge/pyodbc-ODBC%2018-4B8BBE?style=for-the-badge&logo=python&logoColor=white)
![GSAP](https://img.shields.io/badge/GSAP-3.15-88CE02?style=for-the-badge&logo=greensock&logoColor=white)
![Vercel](https://img.shields.io/badge/Vercel-Deployed-000000?style=for-the-badge&logo=vercel&logoColor=white)

A Microsoft SQL Server (T-SQL) Database Lab project (`CUI_ExamStash_DB`) populated with real COMSATS past paper records and paired with a Flask web dashboard.

Live Demo: [0xghost63-db-project.vercel.app](https://0xghost63-db-project.vercel.app)

## Features

- 10 normalized T-SQL tables (6 to 14 columns each) with named `PK_`, `FK_`, `UQ_`, `CK_`, and `DF_` constraints
- 1,184 real past papers linked across courses, instructors, campuses, batches, and exam types (with `file_name`, `view_url`, and `download_url` stored directly on `dbo.papers`)
- Sample `bookmarks` table linking users to papers with priority (`Low`, `Medium`, `High`), optional note, timestamp, and unique `(user_id, paper_id)` constraint
- All 5 native T-SQL join types (5 queries total): `INNER JOIN`, `LEFT JOIN`, `RIGHT JOIN`, `SELF JOIN`, and `FULL OUTER JOIN`
- 4 analytical views, 5 indexes (covering, composite, filtered, filtered unique), and DCL roles with `GRANT`, `REVOKE`, and `DENY`
- Safe DDL/DML showcase: all `DROP` and `TRUNCATE` statements are strictly commented out in `sql/07_drop_DO_NOT_EXECUTE.sql`
- Dual-engine Flask dashboard: connects to live MS SQL Server locally via `pyodbc`, and falls back to the bundled JSON snapshot on Vercel

## Project Structure

```text
.
├── api/
│   └── index.py                           # Vercel Python serverless entrypoint
├── app/
│   ├── __init__.py                        # Flask application factory
│   ├── crud_helper.py                     # Search, pagination, and CRUD handlers
│   ├── data_store.py                      # Dual-engine layer (MS SQL + snapshot fallback)
│   ├── db.py                              # pyodbc connection and SQL loader helpers
│   ├── tables_config.py                   # Metadata for all 10 tables
│   ├── routes/                            # main, tables, joins, views, operations, sql_docs
│   ├── static/                            # CSS, JS (GSAP), and favicon
│   └── templates/                         # Jinja2 HTML templates
├── data/
│   ├── all_tables.json                    # Cached 10-table dataset snapshot
│   └── schema.json                        # Schema metadata snapshot
├── sql/
│   ├── 01_create_database_and_tables.sql  # CREATE DATABASE, USE, and 10 tables
│   ├── 02_seed_data.sql                   # Chunked INSERTs (<= 200 rows per batch)
│   ├── 03_ddl_dml_operations.sql          # ADD, ALTER, CHECK, UPDATE sync, demo CRUD
│   ├── 04_joins.sql                       # 5 queries covering all 5 join types
│   ├── 05_indexes_views_dcl.sql           # 5 indexes, 4 views, logins, roles, DCL
│   ├── 06_verify_counts.sql               # Row count and join sentinel checks
│   ├── 07_drop_DO_NOT_EXECUTE.sql         # Commented-out DROP/TRUNCATE examples only
│   ├── migrate_paper_files_to_bookmarks.sql # Safe migration for existing paper_files DBs
│   └── full_project_runnable.sql          # Combined 01 to 06 runnable script
├── config.py                              # Environment-driven configuration
├── fetch_and_seed.py                      # API fetcher, FK validator, and SQL generator
├── requirements.txt                       # Cloud/Vercel dependencies
├── requirements-local.txt                 # Local dependencies including pyodbc
├── run.py                                 # Local Flask dev server
├── vercel.json                            # Vercel routing configuration
└── .env.example                           # Example environment variables
```

## Database Schema

```mermaid
erDiagram
    campuses ||--o{ departments : "primary_campus_id"
    campuses ||--o{ instructors : "primary_campus_id"
    campuses ||--o{ papers : "campus_id"
    campuses ||--o{ users : "campus_id"
    departments ||--o{ courses : "dept_id"
    departments ||--o{ instructors : "dept_id"
    courses ||--o{ courses : "prerequisite_course_id"
    instructors ||--o{ instructors : "supervisor_id"
    courses ||--o{ papers : "course_id"
    instructors ||--o{ papers : "instructor_id"
    academic_batches ||--o{ papers : "batch_id"
    exam_types ||--o{ papers : "exam_type_id"
    papers ||--o{ bookmarks : "paper_id"
    users ||--o{ bookmarks : "user_id"
    papers ||--o{ download_logs : "paper_id"
    users ||--o{ download_logs : "user_id"
```

## DB Lab Requirements Checklist

| Req | Requirement | Deliverable |
| --- | --- | --- |
| 1 | Create database and use `USE` | Every operational script starts with `USE [CUI_ExamStash_DB]; GO`. |
| 2 | 10 tables with >= 6 attributes | All 10 tables have 6 to 14 columns with named constraints. |
| 3 | Seed data into all 10 tables | `sql/02_seed_data.sql` and `fetch_and_seed.py` populate every table. |
| 4 | `ADD`, `DROP` (unexecuted), `VIEW`, `UPDATE` | `sql/03_ddl_dml_operations.sql` plus commented `sql/07_drop_DO_NOT_EXECUTE.sql`. |
| 5 | All 5 SQL joins | `sql/04_joins.sql` includes 5 native T-SQL join queries. |
| 6 | DBMS implementation notes | Supports both SSMS/Azure Data Studio SQL execution and the Flask dashboard. |
| 7 | DML statements | `INSERT`, analytical `SELECT` (CTEs, window functions), `UPDATE`, and demo `DELETE`. |
| 8 | DDL statements | `CREATE DATABASE`, `CREATE TABLE`, `ALTER TABLE`, `CREATE INDEX`, and views. |
| 9 | Indexes, views, and DCL | `sql/05_indexes_views_dcl.sql` covers 5 indexes, 4 views, and `GRANT`/`REVOKE`/`DENY`. |

## Quick Start

### 1. Run SQL Scripts (SSMS, Azure Data Studio, or VS Code)

Execute scripts in order from `sql/01_create_database_and_tables.sql` through `sql/06_verify_counts.sql`, or run `sql/full_project_runnable.sql` once. Never execute `sql/07_drop_DO_NOT_EXECUTE.sql`.

If you are upgrading an **existing database** that still has `dbo.paper_files`, run `sql/migrate_paper_files_to_bookmarks.sql` first. It copies `file_name`, `view_url`, and `download_url` into `dbo.papers`, verifies that every row moved, creates and seeds `dbo.bookmarks`, updates `vw_paper_catalog`, indexes, and permissions, and only then drops `dbo.paper_files`.

### 2. Run the Dashboard Locally

```bash
cp .env.example .env
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-local.txt
python run.py
```

Open `http://127.0.0.1:8000`.

### 3. Re-seed from the Live API (Optional)

```bash
python fetch_and_seed.py --dry-run
python fetch_and_seed.py --generate-sql
```

## Tips

1. **Snapshot vs. live SQL Server on Vercel:** Serverless hosting cannot connect to a local Docker SQL Server on `localhost:1433`, so the deployed Vercel app automatically serves `data/all_tables.json` (read-only across cold starts). Use `requirements-local.txt` locally when connecting to MS SQL Server with `pyodbc`.
2. **Keep your database safe:** Do not uncomment anything in `sql/07_drop_DO_NOT_EXECUTE.sql` unless you intend to wipe the database. On VS Code (`ms-mssql.mssql`), highlight a single query before pressing `Ctrl+Shift+E` so you do not run an entire script by accident.

## Team

- [`0xGhost63`](https://github.com/0xGhost63)
- [`x-AR2`](https://github.com/x-AR2)
- [`hamza486245-art`](https://github.com/hamza486245-art)
- [`asad031-031`](https://github.com/asad031-031)
