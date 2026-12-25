-- =============================================================================
-- 04_joins.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Req #5 — ALL 5 native T-SQL join types:
--          1. INNER JOIN      (Teacher -> Course)
--          2. LEFT JOIN       (Course -> Paper Count)
--          3. RIGHT JOIN      (Teacher -> Paper Count)
--          4. SELF JOIN       (Course -> Prerequisite)
--          5. FULL OUTER JOIN (Users <-> Download Logs)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- name: inner_join
-- 1. INNER: teacher -> course
SELECT DISTINCT instructors.full_name, courses.course_title
FROM papers
INNER JOIN instructors ON papers.instructor_id = instructors.instructor_id
INNER JOIN courses ON papers.course_id = courses.course_id;
GO

-- name: left_join_courses
-- 2. LEFT: course -> paper count
SELECT courses.course_code, COUNT(papers.paper_id) AS total_papers
FROM courses
LEFT JOIN papers ON courses.course_id = papers.course_id
GROUP BY courses.course_code;
GO

-- name: right_join_instructors
-- 3. RIGHT: teacher -> paper count
SELECT instructors.full_name, COUNT(papers.paper_id) AS total_papers
FROM papers
RIGHT JOIN instructors ON papers.instructor_id = instructors.instructor_id
GROUP BY instructors.full_name;
GO

-- name: self_join_courses
-- 4. SELF: course -> prerequisite
SELECT c.course_code, p.course_code AS prerequisite_code
FROM courses AS c
INNER JOIN courses AS p ON c.prerequisite_course_id = p.course_id;
GO

-- name: full_outer_join_users_logs
-- 5. FULL OUTER: users <-> download logs
SELECT users.username, download_logs.log_id
FROM users
FULL OUTER JOIN download_logs ON users.user_id = download_logs.user_id;
GO
