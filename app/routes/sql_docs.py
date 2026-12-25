from pathlib import Path
from flask import Blueprint, abort, current_app, render_template, send_file
from app.tables_config import SQL_FILES_META

sql_bp = Blueprint("sql_docs", __name__)
ALLOWED_NAMES = {name for name, _, _ in SQL_FILES_META} | {"full_project_runnable.sql"}


@sql_bp.route("/sql")
def sql_page():
    sql_dir = Path(current_app.config["SQL_DIR"])
    selected = None
    files = []
    for fname, title, desc in SQL_FILES_META:
        fpath = sql_dir / fname
        size_kb = round(fpath.stat().st_size / 1024, 1) if fpath.exists() else 0
        files.append({
            "name": fname,
            "title": title,
            "desc": desc,
            "size_kb": size_kb,
            "is_danger": "drop" in fname.lower(),
            "exists": fpath.exists(),
        })

    active_name = "04_joins.sql"
    from flask import request
    req_file = request.args.get("file", active_name).strip()
    if req_file in ALLOWED_NAMES and (sql_dir / req_file).exists():
        active_name = req_file
    content = (sql_dir / active_name).read_text(encoding="utf-8") if (sql_dir / active_name).exists() else ""
    if len(content) > 45000:
        preview = content[:45000] + "\n\n-- ... (truncated in browser preview; click Download to view full file) ..."
    else:
        preview = content

    return render_template("sql_docs.html", files=files, active_name=active_name, content=preview)


@sql_bp.route("/sql/download/<filename>")
def download_sql(filename: str):
    if filename not in ALLOWED_NAMES:
        abort(404)
    fpath = Path(current_app.config["SQL_DIR"]) / filename
    if not fpath.exists():
        abort(404)
    return send_file(fpath, as_attachment=True, download_name=filename)
