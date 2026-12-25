"""Parameterized CRUD helpers backed by the dual-engine data_store."""

from __future__ import annotations

import math
from typing import Any, Dict, List

from flask import flash, redirect, render_template, request, url_for

from app.data_store import (
    delete_record,
    fetch_record,
    fetch_table_rows,
    get_form_options,
    insert_record,
    update_record,
)


def extract_form_values(columns: List[Dict[str, Any]], form: Any) -> Dict[str, Any]:
    values: Dict[str, Any] = {}
    for col in columns:
        if col.get("hidden_in_ui"):
            continue
        raw = form.get(col["name"], "").strip()
        if raw == "":
            values[col["name"]] = None
        elif col["type"] == "number":
            values[col["name"]] = float(raw) if "." in raw else int(raw)
        elif col.get("value_type") == "int":
            values[col["name"]] = int(raw)
        elif col["type"] == "datetime-local":
            values[col["name"]] = raw.replace("T", " ")
        else:
            values[col["name"]] = raw
    return values


def render_table_list(cfg: Dict[str, Any]):
    search = request.args.get("q", "").strip()
    try:
        page = max(1, int(request.args.get("page", 1)))
    except ValueError:
        page = 1
    per_page = 50

    rows, total, col_defs = fetch_table_rows(cfg, search=search, page=page, per_page=per_page)
    total_pages = max(1, math.ceil(total / per_page))
    page = min(page, total_pages)

    return render_template(
        "table_list.html",
        cfg=cfg,
        display_columns=col_defs,
        rows=rows,
        total=total,
        search=search,
        page=page,
        per_page=per_page,
        total_pages=total_pages,
    )


def handle_table_create(cfg: Dict[str, Any]):
    list_url = url_for("tables.list_table", slug=cfg["slug"])
    form_options = get_form_options(cfg)
    if request.method == "POST":
        try:
            values = extract_form_values(cfg["columns"], request.form)
        except ValueError:
            flash("Please enter valid numeric values for number fields.", "error")
            return render_template("table_form.html", cfg=cfg, mode="Add", record={}, form_options=form_options)

        ok, msg = insert_record(cfg, values)
        if ok:
            flash(msg or f"Added a new record to {cfg['title']}.", "success")
            return redirect(list_url)
        flash(msg, "error")

    return render_template("table_form.html", cfg=cfg, mode="Add", record={}, form_options=form_options)


def handle_table_edit(cfg: Dict[str, Any], record_id: int):
    list_url = url_for("tables.list_table", slug=cfg["slug"])
    form_options = get_form_options(cfg)
    if request.method == "POST":
        try:
            values = extract_form_values(cfg["columns"], request.form)
        except ValueError:
            flash("Please enter valid numeric values for number fields.", "error")
            return render_template("table_form.html", cfg=cfg, mode="Edit", record={}, form_options=form_options)

        ok, msg = update_record(cfg, record_id, values)
        if ok:
            flash(msg or f"Updated record #{record_id} in {cfg['title']}.", "success")
            return redirect(list_url)
        flash(msg, "error")
        return render_template("table_form.html", cfg=cfg, mode="Edit", record=values, form_options=form_options)

    record = fetch_record(cfg, record_id)
    if not record:
        flash(f"Record #{record_id} was not found.", "error")
        return redirect(list_url)
    return render_template("table_form.html", cfg=cfg, mode="Edit", record=record, form_options=form_options)


def handle_table_delete(cfg: Dict[str, Any], record_id: int):
    list_url = url_for("tables.list_table", slug=cfg["slug"])
    ok, msg = delete_record(cfg, record_id)
    flash(msg or f"Deleted record #{record_id} from {cfg['title']}.", "success" if ok else "error")
    return redirect(list_url)
