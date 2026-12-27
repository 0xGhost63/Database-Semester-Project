-- =============================================================================
-- 06_verify_counts.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Notes:   Verifies row counts for all 10 tables.
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

SELECT N'campuses' AS table_name, COUNT(*) AS row_count FROM dbo.campuses
UNION ALL SELECT N'departments',      COUNT(*) FROM dbo.departments
UNION ALL SELECT N'courses',          COUNT(*) FROM dbo.courses
UNION ALL SELECT N'instructors',      COUNT(*) FROM dbo.instructors
UNION ALL SELECT N'academic_batches', COUNT(*) FROM dbo.academic_batches
UNION ALL SELECT N'exam_types',       COUNT(*) FROM dbo.exam_types
UNION ALL SELECT N'papers',           COUNT(*) FROM dbo.papers
UNION ALL SELECT N'users',            COUNT(*) FROM dbo.users
UNION ALL SELECT N'bookmarks',        COUNT(*) FROM dbo.bookmarks
UNION ALL SELECT N'download_logs',    COUNT(*) FROM dbo.download_logs;
GO
