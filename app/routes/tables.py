from flask import Blueprint, abort
from app.crud_helper import (
    handle_table_create,
    handle_table_delete,
    handle_table_edit,
    render_table_list,
)
from app.tables_config import TABLES_BY_SLUG

tables_bp = Blueprint("tables", __name__)


def _get_table_or_404(slug: str):
    cfg = TABLES_BY_SLUG.get(slug)
    if not cfg:
        abort(404)
    return cfg


@tables_bp.route("/table/<slug>")
def list_table(slug: str):
    return render_table_list(_get_table_or_404(slug))


@tables_bp.route("/table/<slug>/add", methods=["GET", "POST"])
def add_table_row(slug: str):
    return handle_table_create(_get_table_or_404(slug))


@tables_bp.route("/table/<slug>/<int:record_id>/edit", methods=["GET", "POST"])
def edit_table_row(slug: str, record_id: int):
    return handle_table_edit(_get_table_or_404(slug), record_id)


@tables_bp.route("/table/<slug>/<int:record_id>/delete", methods=["POST"])
def delete_table_row(slug: str, record_id: int):
    return handle_table_delete(_get_table_or_404(slug), record_id)
