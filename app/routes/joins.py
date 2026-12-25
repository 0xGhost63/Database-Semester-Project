from flask import Blueprint, render_template
from app.data_store import fetch_joins

joins_bp = Blueprint("joins", __name__)

JOIN_SECTIONS = [
    ("inner_join", "INNER JOIN", "Teacher → Course", "Lists distinct instructor and course title pairs from papers."),
    ("left_join_courses", "LEFT JOIN", "Course → Paper Count", "Keeps all courses (including those with 0 papers) and counts papers per course."),
    ("right_join_instructors", "RIGHT JOIN", "Teacher → Paper Count", "Keeps all instructors (including those with 0 papers) and counts papers per instructor."),
    ("self_join_courses", "SELF JOIN", "Course → Prerequisite", "Joins dbo.courses to itself via prerequisite_course_id to show each course's prerequisite code."),
    ("full_outer_join_users_logs", "FULL OUTER JOIN", "Users ↔ Download Logs", "Shows all users and download logs, including inactive users and guest logs."),
]


@joins_bp.route("/joins")
def joins_page():
    sections = fetch_joins(JOIN_SECTIONS)
    return render_template("joins.html", sections=sections)
