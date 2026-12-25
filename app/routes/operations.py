import re
from flask import Blueprint, flash, redirect, render_template, request, url_for
from app.data_store import add_column as store_add_column, fetch_table_rows
from app.tables_config import ALLOWED_COLUMN_TYPES, TABLES_BY_NAME, TABLES_CONFIG

operations_bp = Blueprint("operations", __name__)
COLUMN_NAME_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]{0,60}$")


@operations_bp.route("/operations")
def operations_page():
    selected_table = request.args.get("view_table", "").strip()
    view_rows = []
    view_columns = []
    total = 0

    if selected_table in TABLES_BY_NAME:
        cfg = TABLES_BY_NAME[selected_table]
        view_rows, total, col_defs = fetch_table_rows(cfg, page=1, per_page=30)
        view_columns = [c["key"] for c in col_defs]
    else:
        selected_table = ""

    return render_template(
        "operations.html",
        tables=TABLES_CONFIG,
        column_types=ALLOWED_COLUMN_TYPES,
        selected_table=selected_table,
        view_columns=view_columns,
        view_rows=view_rows,
        total=total,
    )


@operations_bp.route("/operations/add-column", methods=["POST"])
def add_column():
    table_name = request.form.get("table_name", "").strip()
    column_name = request.form.get("column_name", "").strip()
    data_type = request.form.get("data_type", "").strip()

    if table_name not in TABLES_BY_NAME:
        flash("Please choose a valid table.", "error")
        return redirect(url_for("operations.operations_page"))

    if not COLUMN_NAME_RE.match(column_name):
        flash("Column name must start with a letter or underscore (alphanumeric + _ only).", "error")
        return redirect(url_for("operations.operations_page"))

    if data_type not in ALLOWED_COLUMN_TYPES:
        flash("Please choose a valid T-SQL column type.", "error")
        return redirect(url_for("operations.operations_page"))

    ok, msg = store_add_column(table_name, column_name, data_type)
    flash(msg or f"Added column '{column_name}' ({data_type}) to dbo.{table_name}.", "success" if ok else "error")
    return redirect(url_for("operations.operations_page", view_table=table_name))
