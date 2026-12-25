from flask import Blueprint, render_template
from app.data_store import fetch_views

views_bp = Blueprint("views", __name__)

VIEW_META = [
    ("vw_paper_catalog", "vw_paper_catalog", "Unified catalog joining papers (including file_name, view_url, download_url), courses, departments, instructors, campuses, batches, and exam types."),
    ("vw_campus_department_summary", "vw_campus_department_summary", "Aggregates course, paper, and instructor counts by campus and department (including 0-paper CUI Abbottabad)."),
    ("vw_instructor_workload", "vw_instructor_workload", "Lists instructors with supervisor hierarchy, paper counts, and distinct courses taught."),
    ("vw_download_analytics", "vw_download_analytics", "Summarizes access events by action, format, status, guest count, and legacy NULL-paper logs."),
]

INDEXES_INFO = [
    ("IX_papers_course_batch_campus", "Nonclustered Covering", "dbo.papers (course_id, batch_id, campus_id) INCLUDE (paper_title, variant, availability_status, uploaded_at)"),
    ("IX_papers_instructor_exam", "Nonclustered Composite", "dbo.papers (instructor_id, exam_type_id)"),
    ("IX_bookmarks_paper_priority", "Nonclustered Covering", "dbo.bookmarks (paper_id, priority) INCLUDE (user_id, created_at)"),
    ("IX_download_logs_user_time", "Nonclustered DESC", "dbo.download_logs (user_id, logged_at DESC)"),
    ("UX_instructors_email_notnull", "Filtered Unique", "dbo.instructors (email) WHERE email IS NOT NULL"),
]

DCL_INFO = [
    ("vault_reader", "GRANT SELECT", "vw_paper_catalog, vw_campus_department_summary, campuses, courses, papers, bookmarks"),
    ("vault_analyst", "GRANT SELECT / INSERT / UPDATE", "All 4 views + INSERT on dbo.download_logs + SELECT/INSERT/UPDATE on dbo.bookmarks"),
    ("vault_analyst", "GRANT → REVOKE UPDATE", "Demonstrates revoking UPDATE permission on dbo.papers"),
    ("vault_reader", "DENY", "Explicitly blocks DELETE on papers/bookmarks/download_logs & SELECT on users"),
]


@views_bp.route("/views")
def views_page():
    views = fetch_views(VIEW_META)
    return render_template("views.html", views=views, indexes=INDEXES_INFO, dcl_items=DCL_INFO)
