-- =============================================================================
-- 05_indexes_views_dcl.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Req #9 — Indexes (5), Views (4), and DCL (Roles, Logins, Users,
--          GRANT, REVOKE, DENY, and sys.database_permissions inspection).
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- -----------------------------------------------------------------------------
-- PART A: Indexes (Covering, Composite, Filtered, and Filtered Unique)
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
-- PART B: Views (4 analytical views with CREATE OR ALTER VIEW)
-- -----------------------------------------------------------------------------
CREATE OR ALTER VIEW dbo.vw_paper_catalog
AS
SELECT
    p.paper_id,
    co.course_code,
    co.course_title,
    co.acronym,
    d.dept_code,
    d.dept_name,
    i.full_name          AS instructor_name,
    ca.campus_code,
    ca.campus_name,
    ab.batch_code,
    ab.academic_year,
    et.exam_type,
    et.exam_category,
    et.display_label     AS exam_label,
    p.variant,
    p.paper_title,
    p.availability_status,
    p.uploaded_at,
    pf.file_name,
    pf.watermark_stripped,
    pf.view_url,
    pf.download_url,
    pf.gdrive_file_id,
    pf.gdrive_view_url,
    pf.gdrive_download_url
FROM dbo.papers AS p
INNER JOIN dbo.courses          AS co ON co.course_id     = p.course_id
INNER JOIN dbo.departments      AS d  ON d.dept_id        = co.dept_id
INNER JOIN dbo.instructors      AS i  ON i.instructor_id  = p.instructor_id
LEFT  JOIN dbo.campuses         AS ca ON ca.campus_id     = p.campus_id
LEFT  JOIN dbo.academic_batches AS ab ON ab.batch_id      = p.batch_id
INNER JOIN dbo.exam_types       AS et ON et.exam_type_id  = p.exam_type_id
LEFT  JOIN dbo.paper_files      AS pf ON pf.paper_id      = p.paper_id;
GO

CREATE OR ALTER VIEW dbo.vw_campus_department_summary
AS
SELECT
    ca.campus_code,
    ca.campus_name,
    d.dept_code,
    d.dept_name,
    COUNT(DISTINCT co.course_id)   AS course_count,
    COUNT(DISTINCT p.paper_id)     AS paper_count,
    COUNT(DISTINCT p.instructor_id) AS instructor_count
FROM dbo.campuses AS ca
LEFT JOIN dbo.papers AS p
    ON p.campus_id = ca.campus_id
LEFT JOIN dbo.courses AS co
    ON co.course_id = p.course_id
LEFT JOIN dbo.departments AS d
    ON d.dept_id = co.dept_id
GROUP BY ca.campus_code, ca.campus_name, d.dept_code, d.dept_name;
GO

CREATE OR ALTER VIEW dbo.vw_instructor_workload
AS
SELECT
    i.instructor_id,
    i.full_name,
    i.designation,
    ca.campus_name,
    d.dept_code,
    sup.full_name             AS supervisor_name,
    COUNT(p.paper_id)         AS paper_count,
    COUNT(DISTINCT p.course_id) AS distinct_courses
FROM dbo.instructors AS i
LEFT JOIN dbo.campuses    AS ca  ON ca.campus_id     = i.primary_campus_id
LEFT JOIN dbo.departments AS d   ON d.dept_id        = i.dept_id
LEFT JOIN dbo.instructors AS sup ON sup.instructor_id = i.supervisor_id
LEFT JOIN dbo.papers      AS p   ON p.instructor_id  = i.instructor_id
GROUP BY i.instructor_id, i.full_name, i.designation, ca.campus_name, d.dept_code, sup.full_name;
GO

CREATE OR ALTER VIEW dbo.vw_download_analytics
AS
SELECT
    dl.action_type,
    dl.export_format,
    dl.status,
    COUNT(*)                                           AS event_count,
    COUNT(DISTINCT dl.user_id)                         AS registered_users,
    SUM(CASE WHEN dl.user_id IS NULL THEN 1 ELSE 0 END) AS guest_events,
    SUM(CASE WHEN dl.paper_id IS NULL THEN 1 ELSE 0 END) AS legacy_null_paper_events,
    MIN(dl.logged_at)                                  AS first_event_at,
    MAX(dl.logged_at)                                  AS last_event_at
FROM dbo.download_logs AS dl
GROUP BY dl.action_type, dl.export_format, dl.status;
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
-- PART C: DCL (Logins, Users, Roles, GRANT, REVOKE, DENY & Inspection)
-- -----------------------------------------------------------------------------
-- Note: CREATE LOGIN requires server-level permission (sysadmin/securityadmin).
-- Wrap in dynamic SQL check so reruns stay idempotent.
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

-- Inspect effective permissions
SELECT
    dp.name             AS principal_name,
    dp.type_desc        AS principal_type,
    perm.state_desc     AS permission_state,
    perm.permission_name,
    OBJECT_NAME(perm.major_id) AS object_name
FROM sys.database_permissions AS perm
INNER JOIN sys.database_principals AS dp
    ON dp.principal_id = perm.grantee_principal_id
WHERE dp.name IN (N'vault_reader', N'vault_analyst', N'vault_user_reader', N'vault_user_analyst')
ORDER BY dp.name, perm.state_desc, object_name;
GO
