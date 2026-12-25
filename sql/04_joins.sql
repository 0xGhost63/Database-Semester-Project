-- =============================================================================
-- 04_joins.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  All 5 join types (INNER, LEFT, RIGHT, SELF, FULL OUTER)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- name: inner_join
-- 1. INNER: Each instructor and the distinct courses they have papers for
SELECT DISTINCT
    instructors.full_name,
    courses.course_title
FROM papers
INNER JOIN instructors
    ON papers.instructor_id = instructors.instructor_id
INNER JOIN courses
    ON papers.course_id = courses.course_id;
GO

-- name: left_join_courses
-- 2. LEFT: All courses and how many papers each one has
SELECT
    courses.course_code,
    COUNT(papers.paper_id) AS total_papers
FROM courses
LEFT JOIN papers
    ON courses.course_id = papers.course_id
GROUP BY courses.course_code;
GO

-- name: right_join_instructors
-- 3. RIGHT: All instructors and how many papers each one has
SELECT
    instructors.full_name,
    COUNT(papers.paper_id) AS total_papers
FROM papers
RIGHT JOIN instructors
    ON papers.instructor_id = instructors.instructor_id
GROUP BY instructors.full_name;
GO

-- name: self_join_courses
-- 4. SELF: Courses that have a prerequisite course
SELECT
    course.course_code,
    prerequisite.course_code AS prerequisite_code
FROM courses AS course
INNER JOIN courses AS prerequisite
    ON course.prerequisite_course_id = prerequisite.course_id;
GO

-- name: full_outer_join_users_logs
-- 5. FULL OUTER: All users and all download logs, matched or unmatched
SELECT
    users.username,
    download_logs.log_id
FROM users
FULL OUTER JOIN download_logs
    ON users.user_id = download_logs.user_id;
GO
