-- =============================================================================
-- 04_joins.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Req #5 — ALL 5 native T-SQL join types:
--          1. INNER JOIN (7-table joined catalog)
--          2. LEFT JOIN  (campuses -> papers; users -> download_logs)
--          3. RIGHT JOIN (papers -> courses; users -> download_logs)
--          4. SELF JOIN  (courses -> prerequisites; instructors -> supervisors)
--          5. FULL OUTER JOIN (users <-> download_logs; papers <-> download_logs)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- name: inner_join
SELECT TOP (50)
    p.paper_id,
    co.course_code,
    co.course_title,
    d.dept_code,
    i.full_name       AS instructor_name,
    ca.campus_name,
    ab.batch_code,
    et.display_label  AS exam_type,
    p.variant,
    p.uploaded_at
FROM dbo.papers AS p
INNER JOIN dbo.courses          AS co ON co.course_id     = p.course_id
INNER JOIN dbo.departments      AS d  ON d.dept_id        = co.dept_id
INNER JOIN dbo.instructors      AS i  ON i.instructor_id  = p.instructor_id
INNER JOIN dbo.campuses         AS ca ON ca.campus_id     = p.campus_id
INNER JOIN dbo.academic_batches AS ab ON ab.batch_id      = p.batch_id
INNER JOIN dbo.exam_types       AS et ON et.exam_type_id  = p.exam_type_id
ORDER BY p.paper_id ASC;
GO

-- name: left_join_campuses
SELECT
    ca.campus_code,
    ca.campus_name,
    ca.city,
    COUNT(p.paper_id) AS total_papers
FROM dbo.campuses AS ca
LEFT JOIN dbo.papers AS p
    ON p.campus_id = ca.campus_id
GROUP BY ca.campus_code, ca.campus_name, ca.city
ORDER BY total_papers ASC, ca.campus_name ASC;
GO

-- name: left_join_users
SELECT
    u.user_id,
    u.username,
    u.role_name,
    COUNT(dl.log_id) AS log_count
FROM dbo.users AS u
LEFT JOIN dbo.download_logs AS dl
    ON dl.user_id = u.user_id
GROUP BY u.user_id, u.username, u.role_name
ORDER BY log_count ASC, u.user_id ASC;
GO

-- name: right_join_courses
SELECT TOP (40)
    co.course_code,
    co.course_title,
    p.paper_id,
    p.paper_title,
    p.availability_status
FROM dbo.papers AS p
RIGHT JOIN dbo.courses AS co
    ON p.course_id = co.course_id
WHERE p.paper_id IS NULL OR co.course_code IN (N'ARC101', N'CSC270', N'CSC103')
ORDER BY p.paper_id ASC, co.course_code ASC;
GO

-- name: right_join_guest_logs
SELECT TOP (40)
    dl.log_id,
    u.username,
    dl.action_type,
    dl.export_format,
    dl.status,
    dl.client_ip,
    dl.logged_at
FROM dbo.users AS u
RIGHT JOIN dbo.download_logs AS dl
    ON u.user_id = dl.user_id
ORDER BY CASE WHEN u.username IS NULL THEN 0 ELSE 1 END, dl.log_id ASC;
GO

-- name: self_join_courses
SELECT
    c.course_code        AS course_code,
    c.course_title       AS course_title,
    c.course_level       AS course_level,
    pre.course_code      AS prerequisite_code,
    pre.course_title     AS prerequisite_title
FROM dbo.courses AS c
INNER JOIN dbo.courses AS pre
    ON pre.course_id = c.prerequisite_course_id
ORDER BY c.course_code ASC;
GO

-- name: self_join_instructors
SELECT TOP (50)
    emp.instructor_id,
    emp.full_name        AS instructor_name,
    emp.designation      AS instructor_designation,
    sup.full_name        AS supervisor_name,
    sup.designation      AS supervisor_designation
FROM dbo.instructors AS emp
INNER JOIN dbo.instructors AS sup
    ON sup.instructor_id = emp.supervisor_id
ORDER BY sup.full_name ASC, emp.full_name ASC;
GO

-- name: full_outer_join_users_logs
SELECT
    u.user_id,
    u.username,
    dl.log_id,
    dl.action_type,
    dl.status,
    CASE
        WHEN u.user_id IS NULL  THEN N'Guest Log (No User)'
        WHEN dl.log_id IS NULL  THEN N'Inactive User (0 Logs)'
        ELSE N'Matched User & Log'
    END AS match_state
FROM dbo.users AS u
FULL OUTER JOIN dbo.download_logs AS dl
    ON u.user_id = dl.user_id
WHERE u.user_id IS NULL OR dl.log_id IS NULL OR dl.log_id <= 10
ORDER BY match_state, COALESCE(u.user_id, 9999), COALESCE(dl.log_id, 9999);
GO

-- name: full_outer_join_papers_logs
SELECT TOP (60)
    p.paper_id,
    p.paper_title,
    dl.log_id,
    dl.action_type,
    dl.export_format,
    CASE
        WHEN p.paper_id IS NULL THEN N'Legacy Log (NULL paper_id)'
        WHEN dl.log_id IS NULL  THEN N'Unlogged Paper'
        ELSE N'Matched Paper & Log'
    END AS match_state
FROM dbo.papers AS p
FULL OUTER JOIN dbo.download_logs AS dl
    ON p.paper_id = dl.paper_id
WHERE p.paper_id IS NULL OR dl.log_id IS NOT NULL OR p.paper_id <= 15
ORDER BY CASE WHEN p.paper_id IS NULL THEN 0 WHEN dl.log_id IS NULL THEN 1 ELSE 2 END, dl.log_id, p.paper_id;
GO
