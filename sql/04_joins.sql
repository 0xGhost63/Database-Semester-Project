-- =============================================================================
-- 04_joins.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  All 5 join types (INNER, LEFT, RIGHT, SELF, FULL OUTER)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- name: inner_join
-- 1. INNER JOIN: List each instructor and the unique courses they have papers for.
SELECT DISTINCT
    i.full_name,
    c.course_title
FROM papers AS p
INNER JOIN instructors AS i
    ON p.instructor_id = i.instructor_id
INNER JOIN courses AS c
    ON p.course_id = c.course_id;
GO

-- name: left_join_courses
-- 2. LEFT JOIN: List every course and how many papers it has (0 if none).
SELECT
    c.course_code,
    COUNT(p.paper_id) AS total_papers
FROM courses AS c
LEFT JOIN papers AS p
    ON c.course_id = p.course_id
GROUP BY c.course_code;
GO

-- name: right_join_instructors
-- 3. RIGHT JOIN: List every instructor and how many papers they have (0 if none).
SELECT
    i.full_name,
    COUNT(p.paper_id) AS total_papers
FROM papers AS p
RIGHT JOIN instructors AS i
    ON p.instructor_id = i.instructor_id
GROUP BY i.full_name;
GO

-- name: self_join_courses
-- 4. SELF JOIN: Pair each course that has a prerequisite with its prerequisite course code.
SELECT
    course.course_code,
    prerequisite.course_code AS prerequisite_code
FROM courses AS course
INNER JOIN courses AS prerequisite
    ON course.prerequisite_course_id = prerequisite.course_id;
GO

-- name: full_outer_join_users_logs
-- 5. FULL OUTER JOIN: List all users and all download logs, including unmatched rows on either side.
SELECT
    u.username,
    dl.log_id
FROM users AS u
FULL OUTER JOIN download_logs AS dl
    ON u.user_id = dl.user_id;
GO
