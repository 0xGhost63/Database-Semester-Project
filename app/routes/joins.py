from flask import Blueprint, render_template
from app.data_store import fetch_joins

joins_bp = Blueprint("joins", __name__)

JOIN_SECTIONS = [
    ("inner_join", "INNER JOIN", "7-Table Paper Catalog", "Matches papers across courses, departments, instructors, campuses, academic_batches, and exam_types."),
    ("left_join_campuses", "LEFT JOIN", "Campuses → Papers", "Keeps all campuses including CUI Abbottabad with 0 papers."),
    ("left_join_users", "LEFT JOIN", "Users → Download Logs", "Keeps all 16 users including the 3 inactive users with 0 download logs."),
    ("right_join_courses", "RIGHT JOIN", "Papers → Courses", "Surfaces courses with no papers yet, notably ARC101 (NULL paper columns)."),
    ("right_join_guest_logs", "RIGHT JOIN", "Users → Download Logs (Guests)", "Keeps all download logs including the 4 guest events where user_id is NULL."),
    ("self_join_courses", "SELF JOIN", "Course Prerequisites", "Joins dbo.courses to itself via prerequisite_course_id to reveal the 16 prerequisite chains."),
    ("self_join_instructors", "SELF JOIN", "Instructor → Supervisor", "Joins dbo.instructors to itself via supervisor_id to map faculty reporting hierarchies."),
    ("full_outer_join_users_logs", "FULL OUTER JOIN", "Users ↔ Download Logs", "Native FULL OUTER JOIN showing BOTH inactive users (0 logs) AND guest logs (NULL user_id)."),
    ("full_outer_join_papers_logs", "FULL OUTER JOIN", "Papers ↔ Download Logs", "Shows BOTH unlogged papers AND the 2 legacy download logs with NULL paper_id."),
]


@joins_bp.route("/joins")
def joins_page():
    sections = fetch_joins(JOIN_SECTIONS)
    return render_template("joins.html", sections=sections)
