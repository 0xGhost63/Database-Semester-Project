-- =============================================================================
-- 05_indexes_views_dcl.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Indexes (5), Views (4), and Roles / Permissions (DCL)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- -----------------------------------------------------------------------------
-- Part A: Indexes
-- -----------------------------------------------------------------------------
-- Speed up filtering papers by course, batch, and campus while covering common columns.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_papers_course_batch_campus'
        AND object_id = OBJECT_ID(N'dbo.papers')
)
CREATE NONCLUSTERED INDEX IX_papers_course_batch_campus
ON dbo.papers (course_id, batch_id, campus_id)
INCLUDE (paper_title, variant, availability_status, uploaded_at);
GO

-- Speed up looking up papers by instructor and exam type.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_papers_instructor_exam'
        AND object_id = OBJECT_ID(N'dbo.papers')
)
CREATE NONCLUSTERED INDEX IX_papers_instructor_exam
ON dbo.papers (instructor_id, exam_type_id);
GO

-- Speed up finding bookmarks for a paper ordered or filtered by priority.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_bookmarks_paper_priority'
        AND object_id = OBJECT_ID(N'dbo.bookmarks')
)
CREATE NONCLUSTERED INDEX IX_bookmarks_paper_priority
ON dbo.bookmarks (paper_id, priority)
INCLUDE (user_id, created_at);
GO

-- Speed up fetching a user's most recent download logs first.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_download_logs_user_time'
        AND object_id = OBJECT_ID(N'dbo.download_logs')
)
CREATE NONCLUSTERED INDEX IX_download_logs_user_time
ON dbo.download_logs (user_id, logged_at DESC);
GO

-- Keep instructor emails unique whenever an email is provided (filtered index ignores NULLs).
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'UX_instructors_email_notnull'
        AND object_id = OBJECT_ID(N'dbo.instructors')
)
CREATE UNIQUE NONCLUSTERED INDEX UX_instructors_email_notnull
ON dbo.instructors (email)
WHERE email IS NOT NULL;
GO

-- -----------------------------------------------------------------------------
-- Part B: Views
-- -----------------------------------------------------------------------------
-- Combine each paper with its course, department, instructor, campus, batch, exam type, and file links.
-- Uses CREATE OR ALTER VIEW so this script can be re-run safely without dropping the view first.
CREATE OR ALTER VIEW dbo.vw_paper_catalog
AS
SELECT
    p.paper_id,
    c.course_code,
    c.course_title,
    c.acronym,
    d.dept_code,
    d.dept_name,
    i.full_name AS instructor_name,
    cm.campus_code,
    cm.campus_name,
    b.batch_code,
    b.academic_year,
    et.exam_type,
    et.exam_category,
    et.display_label AS exam_label,
    p.variant,
    p.paper_title,
    p.availability_status,
    p.uploaded_at,
    p.file_name,
    p.view_url,
    p.download_url
FROM dbo.papers AS p
INNER JOIN dbo.courses AS c
    ON c.course_id = p.course_id
INNER JOIN dbo.departments AS d
    ON d.dept_id = c.dept_id
INNER JOIN dbo.instructors AS i
    ON i.instructor_id = p.instructor_id
LEFT JOIN dbo.campuses AS cm
    ON cm.campus_id = p.campus_id
LEFT JOIN dbo.academic_batches AS b
    ON b.batch_id = p.batch_id
INNER JOIN dbo.exam_types AS et
    ON et.exam_type_id = p.exam_type_id;
GO

-- Summarize distinct courses, papers, and instructors for each campus and department.
CREATE OR ALTER VIEW dbo.vw_campus_department_summary
AS
SELECT
    cm.campus_code,
    cm.campus_name,
    d.dept_code,
    d.dept_name,
    COUNT(DISTINCT c.course_id) AS course_count,
    COUNT(DISTINCT p.paper_id) AS paper_count,
    COUNT(DISTINCT p.instructor_id) AS instructor_count
FROM dbo.campuses AS cm
LEFT JOIN dbo.papers AS p
    ON p.campus_id = cm.campus_id
LEFT JOIN dbo.courses AS c
    ON c.course_id = p.course_id
LEFT JOIN dbo.departments AS d
    ON d.dept_id = c.dept_id
GROUP BY
    cm.campus_code,
    cm.campus_name,
    d.dept_code,
    d.dept_name;
GO

-- Show each instructor's campus, department, supervisor, total papers, and distinct courses taught.
CREATE OR ALTER VIEW dbo.vw_instructor_workload
AS
SELECT
    i.instructor_id,
    i.full_name,
    i.designation,
    cm.campus_name,
    d.dept_code,
    sup.full_name AS supervisor_name,
    COUNT(p.paper_id) AS paper_count,
    COUNT(DISTINCT p.course_id) AS distinct_courses
FROM dbo.instructors AS i
LEFT JOIN dbo.campuses AS cm
    ON cm.campus_id = i.primary_campus_id
LEFT JOIN dbo.departments AS d
    ON d.dept_id = i.dept_id
LEFT JOIN dbo.instructors AS sup
    ON sup.instructor_id = i.supervisor_id
LEFT JOIN dbo.papers AS p
    ON p.instructor_id = i.instructor_id
GROUP BY
    i.instructor_id,
    i.full_name,
    i.designation,
    cm.campus_name,
    d.dept_code,
    sup.full_name;
GO

-- Summarize download logs by action type, file format, and status (counting guests and missing paper IDs).
CREATE OR ALTER VIEW dbo.vw_download_analytics
AS
SELECT
    dl.action_type,
    dl.export_format,
    dl.status,
    COUNT(*) AS event_count,
    COUNT(DISTINCT dl.user_id) AS registered_users,
    SUM(CASE WHEN dl.user_id IS NULL THEN 1 ELSE 0 END) AS guest_events,
    SUM(CASE WHEN dl.paper_id IS NULL THEN 1 ELSE 0 END) AS legacy_null_paper_events,
    MIN(dl.logged_at) AS first_event_at,
    MAX(dl.logged_at) AS last_event_at
FROM dbo.download_logs AS dl
GROUP BY
    dl.action_type,
    dl.export_format,
    dl.status;
GO

-- Preview all 4 views
-- name: vw_paper_catalog
-- Preview the first 20 papers from the full catalog view.
SELECT TOP (20) *
FROM dbo.vw_paper_catalog
ORDER BY paper_id ASC;
GO

-- name: vw_campus_department_summary
-- Preview the top 20 campus/department rows ordered by paper count.
SELECT TOP (20) *
FROM dbo.vw_campus_department_summary
ORDER BY
    paper_count DESC,
    campus_name ASC;
GO

-- name: vw_instructor_workload
-- Preview the top 20 instructors ordered by paper count.
SELECT TOP (20) *
FROM dbo.vw_instructor_workload
ORDER BY
    paper_count DESC,
    full_name ASC;
GO

-- name: vw_download_analytics
-- Preview the top 20 download summary groups ordered by event count.
SELECT TOP (20) *
FROM dbo.vw_download_analytics
ORDER BY event_count DESC;
GO

-- -----------------------------------------------------------------------------
-- Part C: Logins, users, roles, and permissions (DCL)
-- -----------------------------------------------------------------------------
-- Create the read-only server login if it does not exist yet (requires sysadmin or securityadmin).
IF SUSER_ID(N'vault_app_reader') IS NULL
BEGIN
    CREATE LOGIN [vault_app_reader] WITH PASSWORD = N'Vault!ReadOnly2026#';
END
GO

-- Create the analyst server login if it does not exist yet (requires sysadmin or securityadmin).
IF SUSER_ID(N'vault_app_analyst') IS NULL
BEGIN
    CREATE LOGIN [vault_app_analyst] WITH PASSWORD = N'Vault!Analyst2026#';
END
GO

-- Create the database role for read-only users.
IF DATABASE_PRINCIPAL_ID(N'vault_reader') IS NULL
    CREATE ROLE [vault_reader];
GO

-- Create the database role for analysts.
IF DATABASE_PRINCIPAL_ID(N'vault_analyst') IS NULL
    CREATE ROLE [vault_analyst];
GO

-- Map the read-only login to a database user.
IF DATABASE_PRINCIPAL_ID(N'vault_user_reader') IS NULL
    CREATE USER [vault_user_reader] FOR LOGIN [vault_app_reader];
GO

-- Map the analyst login to a database user.
IF DATABASE_PRINCIPAL_ID(N'vault_user_analyst') IS NULL
    CREATE USER [vault_user_analyst] FOR LOGIN [vault_app_analyst];
GO

-- Add each database user to its matching role.
ALTER ROLE [vault_reader] ADD MEMBER [vault_user_reader];
ALTER ROLE [vault_analyst] ADD MEMBER [vault_user_analyst];
GO

-- Grant read-only SELECT access to public views and tables.
GRANT SELECT ON dbo.vw_paper_catalog TO [vault_reader];
GRANT SELECT ON dbo.vw_campus_department_summary TO [vault_reader];
GRANT SELECT ON dbo.campuses TO [vault_reader];
GRANT SELECT ON dbo.courses TO [vault_reader];
GRANT SELECT ON dbo.papers TO [vault_reader];
GRANT SELECT ON dbo.bookmarks TO [vault_reader];

-- Grant analysts SELECT on all 4 views, INSERT on download_logs, and bookmark management.
GRANT SELECT ON dbo.vw_paper_catalog TO [vault_analyst];
GRANT SELECT ON dbo.vw_campus_department_summary TO [vault_analyst];
GRANT SELECT ON dbo.vw_instructor_workload TO [vault_analyst];
GRANT SELECT ON dbo.vw_download_analytics TO [vault_analyst];
GRANT INSERT ON dbo.download_logs TO [vault_analyst];
GRANT SELECT, INSERT, UPDATE ON dbo.bookmarks TO [vault_analyst];

-- Demonstrate REVOKE by granting and then removing UPDATE permission on dbo.papers.
GRANT UPDATE ON dbo.papers TO [vault_analyst];
REVOKE UPDATE ON dbo.papers FROM [vault_analyst];

-- Demonstrate DENY by explicitly blocking DELETE actions and SELECT on dbo.users.
DENY DELETE ON dbo.papers TO [vault_reader];
DENY DELETE ON dbo.bookmarks TO [vault_reader];
DENY DELETE ON dbo.download_logs TO [vault_reader];
DENY SELECT ON dbo.users TO [vault_reader];
GO

-- List every permission assigned to our custom vault roles and users.
SELECT
    pr.name AS principal_name,
    pr.type_desc AS principal_type,
    pm.state_desc AS permission_state,
    pm.permission_name,
    OBJECT_NAME(pm.major_id) AS object_name
FROM sys.database_permissions AS pm
INNER JOIN sys.database_principals AS pr
    ON pr.principal_id = pm.grantee_principal_id
WHERE pr.name IN (
    N'vault_reader',
    N'vault_analyst',
    N'vault_user_reader',
    N'vault_user_analyst'
)
ORDER BY
    pr.name,
    pm.state_desc,
    object_name;
GO
