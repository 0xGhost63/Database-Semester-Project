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
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_papers_course_batch_campus' AND object_id = OBJECT_ID(N'dbo.papers'))
CREATE NONCLUSTERED INDEX IX_papers_course_batch_campus
    ON dbo.papers (course_id, batch_id, campus_id)
    INCLUDE (paper_title, variant, availability_status, uploaded_at);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_papers_instructor_exam' AND object_id = OBJECT_ID(N'dbo.papers'))
CREATE NONCLUSTERED INDEX IX_papers_instructor_exam
    ON dbo.papers (instructor_id, exam_type_id);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_paper_files_sized_only' AND object_id = OBJECT_ID(N'dbo.paper_files'))
CREATE NONCLUSTERED INDEX IX_paper_files_sized_only
    ON dbo.paper_files (paper_id)
    WHERE file_size_bytes IS NOT NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_download_logs_user_time' AND object_id = OBJECT_ID(N'dbo.download_logs'))
CREATE NONCLUSTERED INDEX IX_download_logs_user_time
    ON dbo.download_logs (user_id, logged_at DESC);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_instructors_email_notnull' AND object_id = OBJECT_ID(N'dbo.instructors'))
CREATE UNIQUE NONCLUSTERED INDEX UX_instructors_email_notnull
    ON dbo.instructors (email)
    WHERE email IS NOT NULL;
GO

-- -----------------------------------------------------------------------------
-- Part B: Views
-- -----------------------------------------------------------------------------
CREATE OR ALTER VIEW dbo.vw_paper_catalog
AS
SELECT
    paper.paper_id,
    course.course_code,
    course.course_title,
    course.acronym,
    dept.dept_code,
    dept.dept_name,
    instructor.full_name      AS instructor_name,
    campus.campus_code,
    campus.campus_name,
    batch.batch_code,
    batch.academic_year,
    exam_type.exam_type,
    exam_type.exam_category,
    exam_type.display_label   AS exam_label,
    paper.variant,
    paper.paper_title,
    paper.availability_status,
    paper.uploaded_at,
    paper_file.file_name,
    paper_file.watermark_stripped,
    paper_file.view_url,
    paper_file.download_url,
    paper_file.gdrive_file_id,
    paper_file.gdrive_view_url,
    paper_file.gdrive_download_url
FROM dbo.papers AS paper
INNER JOIN dbo.courses          AS course     ON course.course_id        = paper.course_id
INNER JOIN dbo.departments      AS dept       ON dept.dept_id            = course.dept_id
INNER JOIN dbo.instructors      AS instructor ON instructor.instructor_id = paper.instructor_id
LEFT  JOIN dbo.campuses         AS campus     ON campus.campus_id        = paper.campus_id
LEFT  JOIN dbo.academic_batches AS batch      ON batch.batch_id          = paper.batch_id
INNER JOIN dbo.exam_types       AS exam_type  ON exam_type.exam_type_id  = paper.exam_type_id
LEFT  JOIN dbo.paper_files      AS paper_file ON paper_file.paper_id     = paper.paper_id;
GO

CREATE OR ALTER VIEW dbo.vw_campus_department_summary
AS
SELECT
    campus.campus_code,
    campus.campus_name,
    dept.dept_code,
    dept.dept_name,
    COUNT(DISTINCT course.course_id)    AS course_count,
    COUNT(DISTINCT paper.paper_id)      AS paper_count,
    COUNT(DISTINCT paper.instructor_id) AS instructor_count
FROM dbo.campuses AS campus
LEFT JOIN dbo.papers AS paper
    ON paper.campus_id = campus.campus_id
LEFT JOIN dbo.courses AS course
    ON course.course_id = paper.course_id
LEFT JOIN dbo.departments AS dept
    ON dept.dept_id = course.dept_id
GROUP BY campus.campus_code, campus.campus_name, dept.dept_code, dept.dept_name;
GO

CREATE OR ALTER VIEW dbo.vw_instructor_workload
AS
SELECT
    instructor.instructor_id,
    instructor.full_name,
    instructor.designation,
    campus.campus_name,
    dept.dept_code,
    supervisor.full_name         AS supervisor_name,
    COUNT(paper.paper_id)        AS paper_count,
    COUNT(DISTINCT paper.course_id) AS distinct_courses
FROM dbo.instructors AS instructor
LEFT JOIN dbo.campuses    AS campus     ON campus.campus_id        = instructor.primary_campus_id
LEFT JOIN dbo.departments AS dept       ON dept.dept_id            = instructor.dept_id
LEFT JOIN dbo.instructors AS supervisor ON supervisor.instructor_id = instructor.supervisor_id
LEFT JOIN dbo.papers      AS paper      ON paper.instructor_id     = instructor.instructor_id
GROUP BY
    instructor.instructor_id,
    instructor.full_name,
    instructor.designation,
    campus.campus_name,
    dept.dept_code,
    supervisor.full_name;
GO

CREATE OR ALTER VIEW dbo.vw_download_analytics
AS
SELECT
    log.action_type,
    log.export_format,
    log.status,
    COUNT(*)                                           AS event_count,
    COUNT(DISTINCT log.user_id)                        AS registered_users,
    SUM(CASE WHEN log.user_id IS NULL THEN 1 ELSE 0 END)  AS guest_events,
    SUM(CASE WHEN log.paper_id IS NULL THEN 1 ELSE 0 END) AS legacy_null_paper_events,
    MIN(log.logged_at)                                 AS first_event_at,
    MAX(log.logged_at)                                 AS last_event_at
FROM dbo.download_logs AS log
GROUP BY log.action_type, log.export_format, log.status;
GO

-- Preview all 4 views
-- name: vw_paper_catalog
SELECT TOP (20) * FROM dbo.vw_paper_catalog ORDER BY paper_id ASC;
GO

-- name: vw_campus_department_summary
SELECT TOP (20) * FROM dbo.vw_campus_department_summary ORDER BY paper_count DESC, campus_name ASC;
GO

-- name: vw_instructor_workload
SELECT TOP (20) * FROM dbo.vw_instructor_workload ORDER BY paper_count DESC, full_name ASC;
GO

-- name: vw_download_analytics
SELECT TOP (20) * FROM dbo.vw_download_analytics ORDER BY event_count DESC;
GO

-- -----------------------------------------------------------------------------
-- Part C: Logins, users, roles, and permissions (DCL)
-- -----------------------------------------------------------------------------
-- Creating logins requires sysadmin or securityadmin permissions.
IF SUSER_ID(N'vault_app_reader') IS NULL
BEGIN
    CREATE LOGIN [vault_app_reader] WITH PASSWORD = N'Vault!ReadOnly2026#';
END
GO

IF SUSER_ID(N'vault_app_analyst') IS NULL
BEGIN
    CREATE LOGIN [vault_app_analyst] WITH PASSWORD = N'Vault!Analyst2026#';
END
GO

IF DATABASE_PRINCIPAL_ID(N'vault_reader') IS NULL
    CREATE ROLE [vault_reader];
GO

IF DATABASE_PRINCIPAL_ID(N'vault_analyst') IS NULL
    CREATE ROLE [vault_analyst];
GO

IF DATABASE_PRINCIPAL_ID(N'vault_user_reader') IS NULL
    CREATE USER [vault_user_reader] FOR LOGIN [vault_app_reader];
GO

IF DATABASE_PRINCIPAL_ID(N'vault_user_analyst') IS NULL
    CREATE USER [vault_user_analyst] FOR LOGIN [vault_app_analyst];
GO

ALTER ROLE [vault_reader]  ADD MEMBER [vault_user_reader];
ALTER ROLE [vault_analyst] ADD MEMBER [vault_user_analyst];
GO

-- GRANT read access to catalog views and public tables
GRANT SELECT ON dbo.vw_paper_catalog             TO [vault_reader];
GRANT SELECT ON dbo.vw_campus_department_summary TO [vault_reader];
GRANT SELECT ON dbo.campuses                     TO [vault_reader];
GRANT SELECT ON dbo.courses                      TO [vault_reader];
GRANT SELECT ON dbo.papers                       TO [vault_reader];

-- Analyst gets all views + INSERT on download_logs
GRANT SELECT ON dbo.vw_paper_catalog             TO [vault_analyst];
GRANT SELECT ON dbo.vw_campus_department_summary TO [vault_analyst];
GRANT SELECT ON dbo.vw_instructor_workload       TO [vault_analyst];
GRANT SELECT ON dbo.vw_download_analytics        TO [vault_analyst];
GRANT INSERT ON dbo.download_logs                TO [vault_analyst];

-- Demonstrate REVOKE (temporarily grant then revoke UPDATE on papers)
GRANT  UPDATE ON dbo.papers TO [vault_analyst];
REVOKE UPDATE ON dbo.papers FROM [vault_analyst];

-- Demonstrate DENY (explicitly block DELETE and user email peeking)
DENY DELETE ON dbo.papers        TO [vault_reader];
DENY DELETE ON dbo.download_logs TO [vault_reader];
DENY SELECT ON dbo.users         TO [vault_reader];
GO

-- Check permissions assigned to the vault roles and users
SELECT
    principal.name               AS principal_name,
    principal.type_desc          AS principal_type,
    permission.state_desc        AS permission_state,
    permission.permission_name,
    OBJECT_NAME(permission.major_id) AS object_name
FROM sys.database_permissions AS permission
INNER JOIN sys.database_principals AS principal
    ON principal.principal_id = permission.grantee_principal_id
WHERE principal.name IN (N'vault_reader', N'vault_analyst', N'vault_user_reader', N'vault_user_analyst')
ORDER BY principal.name, permission.state_desc, object_name;
GO
