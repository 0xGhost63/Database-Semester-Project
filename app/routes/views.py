from flask import Blueprint, render_template
from app.data_store import fetch_views

views_bp = Blueprint("views", __name__)

VIEW_META = [
    ("vw_paper_catalog", "vw_paper_catalog", "Papers with course, instructor, and exam type."),
    ("vw_instructor_workload", "vw_instructor_workload", "Number of papers per instructor."),
]

INDEXES_INFO = [
    ("IX_papers_course", "Nonclustered", "dbo.papers (course_id)"),
    ("IX_download_logs_user", "Nonclustered", "dbo.download_logs (user_id)"),
]

DCL_INFO = [
    ("exam_role", "GRANT", "SELECT on both views and dbo.papers"),
    ("exam_role", "REVOKE", "UPDATE on dbo.papers"),
    ("exam_role", "DENY", "DELETE on dbo.papers"),
]


@views_bp.route("/views")
def views_page():
    views = fetch_views(VIEW_META)
    return render_template("views.html", views=views, indexes=INDEXES_INFO, dcl_items=DCL_INFO)
