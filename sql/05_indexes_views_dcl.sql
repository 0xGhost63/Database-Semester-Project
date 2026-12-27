-- =============================================================================
-- 05_indexes_views_dcl.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Indexes (2), Views (2), and DCL (login, user, role, GRANT/REVOKE/DENY)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- Indexes: faster searching (safe to re-run)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_papers_course' AND object_id = OBJECT_ID(N'dbo.papers'))
    CREATE INDEX IX_papers_course ON dbo.papers (course_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_download_logs_user' AND object_id = OBJECT_ID(N'dbo.download_logs'))
    CREATE INDEX IX_download_logs_user ON dbo.download_logs (user_id);
GO

-- View 1: papers with readable names
CREATE OR ALTER VIEW dbo.vw_paper_catalog AS
SELECT p.paper_id, p.paper_title, c.course_title, i.full_name, e.display_label
FROM dbo.papers AS p
INNER JOIN dbo.courses AS c ON p.course_id = c.course_id
INNER JOIN dbo.instructors AS i ON p.instructor_id = i.instructor_id
INNER JOIN dbo.exam_types AS e ON p.exam_type_id = e.exam_type_id;
GO

-- View 2: number of papers per instructor
CREATE OR ALTER VIEW dbo.vw_instructor_workload AS
SELECT i.full_name, COUNT(p.paper_id) AS paper_count
FROM dbo.instructors AS i
LEFT JOIN dbo.papers AS p ON i.instructor_id = p.instructor_id
GROUP BY i.full_name;
GO

-- name: vw_paper_catalog
SELECT TOP (20) * FROM dbo.vw_paper_catalog ORDER BY paper_id ASC;
GO

-- name: vw_instructor_workload
SELECT TOP (20) * FROM dbo.vw_instructor_workload ORDER BY paper_count DESC, full_name ASC;
GO

-- DCL: login, user, role, GRANT, REVOKE, and DENY (safe to re-run)
IF SUSER_ID(N'exam_login') IS NULL
    CREATE LOGIN exam_login WITH PASSWORD = N'Exam@Pass2026';
GO
IF DATABASE_PRINCIPAL_ID(N'exam_user') IS NULL
    CREATE USER exam_user FOR LOGIN exam_login;
IF DATABASE_PRINCIPAL_ID(N'exam_role') IS NULL
    CREATE ROLE exam_role;
ALTER ROLE exam_role ADD MEMBER exam_user;
GO

GRANT SELECT ON dbo.vw_paper_catalog TO exam_role;
GRANT SELECT ON dbo.vw_instructor_workload TO exam_role;
GRANT SELECT, UPDATE ON dbo.papers TO exam_role;
REVOKE UPDATE ON dbo.papers FROM exam_role;
DENY DELETE ON dbo.papers TO exam_role;
GO
