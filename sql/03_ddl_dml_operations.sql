-- =============================================================================
-- 03_ddl_dml_operations.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  ADD, ALTER, CHECK, UPDATE, INSERT/SELECT/UPDATE/DELETE, GROUP BY
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- ADD new columns (safe to re-run)
IF COL_LENGTH(N'dbo.papers', N'download_count') IS NULL
    ALTER TABLE dbo.papers ADD download_count INT NOT NULL CONSTRAINT DF_papers_download_count DEFAULT 0;
IF COL_LENGTH(N'dbo.papers', N'last_accessed_at') IS NULL
    ALTER TABLE dbo.papers ADD last_accessed_at DATETIME2(0) NULL;
GO

-- ALTER: make source_system longer
ALTER TABLE dbo.papers ALTER COLUMN source_system NVARCHAR(60) NOT NULL;
GO

-- ADD a CHECK rule: count cannot be negative
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_papers_download_count')
    ALTER TABLE dbo.papers ADD CONSTRAINT CK_papers_download_count CHECK (download_count >= 0);
GO

-- UPDATE: fill the new columns from download_logs
UPDATE dbo.papers
SET download_count   = (SELECT COUNT(*) FROM dbo.download_logs AS d WHERE d.paper_id = papers.paper_id),
    last_accessed_at = (SELECT MAX(logged_at) FROM dbo.download_logs AS d WHERE d.paper_id = papers.paper_id);
GO

-- DML demo: INSERT -> SELECT -> UPDATE -> DELETE a single test row
INSERT INTO dbo.download_logs (paper_id, user_id, action_type, export_format, status, client_ip, logged_at)
VALUES (1, 1, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.250', SYSUTCDATETIME());

SELECT * FROM dbo.download_logs WHERE client_ip = N'198.51.100.250';

UPDATE dbo.download_logs SET action_type = N'DOWNLOAD' WHERE client_ip = N'198.51.100.250';

DELETE FROM dbo.download_logs WHERE client_ip = N'198.51.100.250';
GO

-- Simple GROUP BY + ORDER BY summary
SELECT c.campus_name, COUNT(p.paper_id) AS paper_count
FROM dbo.campuses AS c
LEFT JOIN dbo.papers AS p ON p.campus_id = c.campus_id
GROUP BY c.campus_name
ORDER BY paper_count DESC;
GO

-- Commented-out DROP examples (never executed here — see 07_drop_DO_NOT_EXECUTE.sql)
-- ALTER TABLE dbo.papers DROP CONSTRAINT CK_papers_download_count;
-- ALTER TABLE dbo.papers DROP COLUMN download_count;
-- DROP TABLE dbo.download_logs;
