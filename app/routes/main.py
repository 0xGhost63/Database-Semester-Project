from flask import Blueprint, jsonify, render_template, request
from app.data_store import get_table_counts, get_tracer_options, trace_papers

main_bp = Blueprint("main", __name__)

FEATURED_MODULES = [
    {
        "title": "ALL 5 T-SQL JOINS",
        "subtitle": "INNER · LEFT · RIGHT · SELF · FULL OUTER",
        "endpoint": "joins.joins_page",
        "color": "#ff5400",
        "badge": "05",
        "note": "Teacher → Course, Course → Paper Count, Teacher → Paper Count, Prerequisites & User Logs.",
    },
    {
        "title": "VIEWS & INDEXES",
        "subtitle": "2 Views · 2 Indexes · DCL Roles",
        "endpoint": "views.views_page",
        "color": "#1a54e4",
        "badge": "02",
        "note": "2 views, 2 indexes, and DCL roles.",
    },
    {
        "title": "DDL & DML LAB OPS",
        "subtitle": "ADD · UPDATE · VIEW · SAFE DROP",
        "endpoint": "operations.operations_page",
        "color": "#8135cc",
        "badge": "04",
        "note": "Live column add, table explorer, and guarded DROP button (never executes!).",
    },
    {
        "title": "T-SQL DELIVERABLES",
        "subtitle": "Scripts 01 -> 07 · Pure MS SQL",
        "endpoint": "sql_docs.sql_page",
        "color": "#f25525",
        "badge": "07",
        "note": "Browse & copy every generated script plus full_project_runnable.sql.",
    },
    {
        "title": "PAST PAPERS",
        "subtitle": "1,184 Real COMSATS Past Papers",
        "endpoint": "tables.list_table",
        "slug": "papers",
        "color": "#153fe3",
        "badge": "1.1k",
        "note": "Search, paginate, and inspect every normalized paper linked across 5 FKs.",
    },
    {
        "title": "DOWNLOAD LOGS",
        "subtitle": "80 Events · Guest & Legacy NULLs",
        "endpoint": "tables.list_table",
        "slug": "download-logs",
        "color": "#a84b96",
        "badge": "80",
        "note": "Includes 4 guest logs (user_id NULL) & 2 legacy logs (paper_id NULL).",
    },
]

TESTIMONIAL_CARDS = [
    {
        "name": "Oreo",
        "role": "Chief Nap Officer, Tuxedo Division",
        "heading": "Zero dangling foreign keys. I checked between naps.",
        "quote": "Every single one of the 1,184 papers connects cleanly to a real course, instructor, campus, batch, and exam type. Even the 16 course prerequisites and 432 instructor supervisors have zero self-loops.",
        "accent": "#000000",
        "initials": "OR",
    },
    {
        "name": "Oliver",
        "role": "Ginger Tabby · Senior Query Auditor",
        "heading": "CUI Abbottabad & ARC101 finally get their spotlight.",
        "quote": "Thanks to intentional zero-row entities, LEFT JOIN shows CUI Abbottabad with 0 papers, RIGHT JOIN surfaces ARC101, and FULL OUTER JOIN reveals both inactive users and NULL guest logs in one gorgeous table.",
        "accent": "#ff5400",
        "initials": "OL",
    },
    {
        "name": "Dr. SQL",
        "role": "MS SQL Server Strictness Enforcer",
        "heading": "100% pure T-SQL with zero MySQL leaks.",
        "quote": "No AUTO_INCREMENT, no backticks, no LIMIT. Just crisp IDENTITY(1,1), NVARCHAR, DATETIME2(0), GO batching, chunked 200-row INSERTs, named PK_/FK_/UQ_/CK_/DF_ constraints, and full DCL GRANT/REVOKE/DENY.",
        "accent": "#1a54e4",
        "initials": "TS",
    },
    {
        "name": "Vault API",
        "role": "Live Data Feed (0xghost-cui.vercel.app)",
        "heading": "Seeded straight from real COMSATS archive data.",
        "quote": "fetch_and_seed.py pulls /api/db/schema and /api/db/all in exact FK-safe order, validates every relationship, and writes ready-to-run SQL scripts for SSMS, Azure Data Studio, or pyodbc.",
        "accent": "#8135cc",
        "initials": "AP",
    },
    {
        "name": "Safety Guard",
        "role": "DROP Protection Specialist",
        "heading": "No accidental DROP TABLE disasters on our watch.",
        "quote": "All DROP and TRUNCATE statements are strictly isolated and commented out inside sql/07_drop_DO_NOT_EXECUTE.sql. And clicking DROP in the UI? You'll get a cheeky reminder first.",
        "accent": "#f25525",
        "initials": "SG",
    },
]

FAQ_ITEMS = [
    ("What database is this project built for?", "Strictly Microsoft SQL Server (T-SQL), named CUI_ExamStash_DB. Every single operational script begins with USE [CUI_ExamStash_DB]; and uses native T-SQL syntax, with zero SQLite or MySQL leaks."),
    ("Where did all 1,184 papers come from?", "Fetched live from the COMSATS Past Papers Vault API (GET /api/db/all and /api/db/schema) by fetch_and_seed.py, verified for zero dangling foreign keys, and chunked into <= 200-row INSERT batches (well under SQL Server's 1,000-row limit)."),
    ("Are all 10 tables always accessible?", "Yes! Every single table (campuses, departments, courses, instructors, academic_batches, exam_types, papers, bookmarks, users, and download_logs) lives in the persistent left sidebar with live row counts, search, and pagination."),
    ("What happens if I click the DROP button?", "Nothing gets deleted! Per DB Lab Requirement #4, all DROP and TRUNCATE statements are commented out inside sql/07_drop_DO_NOT_EXECUTE.sql, and clicking the DROP button pops up a cheeky warning alert instead."),
    ("Are all 5 required SQL JOINs implemented?", "Yes—5 queries covering all 5 types: INNER JOIN (Teacher → Course), LEFT JOIN (Course → Paper Count), RIGHT JOIN (Teacher → Paper Count), SELF JOIN (Course → Prerequisite), and FULL OUTER JOIN (Users ↔ Download Logs)."),
    ("What about Requirement #6 (DBMS implementation notes)?", "The project works both standalone in SSMS / Azure Data Studio (run sql/01 through sql/06 or full_project_runnable.sql) AND via live API seeding with this Flask dashboard. See README.md for SQL Server version & auth questions for the instructor."),
    ("What's with all the cats?", "Those are Oreo and Oliver. They aren't technically listed in dbo.instructors, but they supervise the database from the corner and mostly nap through JOIN demos."),
]


def _parse_int_arg(name: str):
    raw = request.args.get(name, "").strip()
    if not raw:
        return None
    try:
        return int(raw)
    except ValueError:
        return None


@main_bp.route("/api/query-trace")
def api_query_trace():
    return jsonify(
        trace_papers(
            instructor_id=_parse_int_arg("instructor_id"),
            course_id=_parse_int_arg("course_id"),
            campus_id=_parse_int_arg("campus_id"),
            exam_type_id=_parse_int_arg("exam_type_id"),
            batch_id=_parse_int_arg("batch_id"),
        )
    )


@main_bp.route("/")
def index():
    counts = get_table_counts()
    tracer_options = get_tracer_options()
    default_cid = tracer_options["default_course_id"] or None
    initial_trace = trace_papers(course_id=default_cid)
    return render_template(
        "index.html",
        counts=counts,
        featured_modules=FEATURED_MODULES,
        testimonials=TESTIMONIAL_CARDS,
        faqs=FAQ_ITEMS,
        tracer_options=tracer_options,
        initial_trace=initial_trace,
    )
