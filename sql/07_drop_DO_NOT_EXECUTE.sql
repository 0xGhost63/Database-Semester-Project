-- =============================================================================
-- 07_drop_DO_NOT_EXECUTE.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- WARNING: Hehe.. you can't! Every DROP / TRUNCATE statement below is STRICTLY
--          COMMENTED OUT to protect the database, per DB Lab Requirement #4.
--          Do NOT uncomment unless you intentionally want to destroy data!
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- 1. Drop added columns from dbo.papers (COMMENTED OUT)
-- ALTER TABLE dbo.papers DROP CONSTRAINT CK_papers_download_count;
-- ALTER TABLE dbo.papers DROP CONSTRAINT DF_papers_download_count;
-- ALTER TABLE dbo.papers DROP COLUMN download_count;
-- ALTER TABLE dbo.papers DROP COLUMN last_accessed_at;
-- GO

-- 2. Truncate child tables (COMMENTED OUT)
-- TRUNCATE TABLE dbo.download_logs;
-- TRUNCATE TABLE dbo.paper_files;
-- GO

-- 3. Drop views (COMMENTED OUT)
-- DROP VIEW IF EXISTS dbo.vw_download_analytics;
-- DROP VIEW IF EXISTS dbo.vw_instructor_workload;
-- DROP VIEW IF EXISTS dbo.vw_campus_department_summary;
-- DROP VIEW IF EXISTS dbo.vw_paper_catalog;
-- GO

-- 4. Drop all 10 tables in reverse FK-dependency order (COMMENTED OUT)
-- DROP TABLE IF EXISTS dbo.download_logs;
-- DROP TABLE IF EXISTS dbo.users;
-- DROP TABLE IF EXISTS dbo.paper_files;
-- DROP TABLE IF EXISTS dbo.papers;
-- DROP TABLE IF EXISTS dbo.exam_types;
-- DROP TABLE IF EXISTS dbo.academic_batches;
-- DROP TABLE IF EXISTS dbo.instructors;
-- DROP TABLE IF EXISTS dbo.courses;
-- DROP TABLE IF EXISTS dbo.departments;
-- DROP TABLE IF EXISTS dbo.campuses;
-- GO

-- 5. Drop the entire database (COMMENTED OUT)
-- USE [master];
-- GO
-- ALTER DATABASE [CUI_ExamStash_DB] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
-- DROP DATABASE IF EXISTS [CUI_ExamStash_DB];
-- GO
