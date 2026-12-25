-- =============================================================================
-- 03_ddl_dml_operations.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Req #4 (ADD, UPDATE, VIEW — DROP is strictly commented out!)
--          Req #7 (DML: INSERT, SELECT/WHERE/GROUP BY/HAVING/ORDER BY/CASE/CTE/Window, UPDATE, DELETE)
--          Req #8 (DDL: ALTER TABLE ADD, ALTER COLUMN, ADD CONSTRAINT)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- -----------------------------------------------------------------------------
-- PART A: DDL Operations (Req #4 ADD + Req #8 ALTER TABLE)
-- -----------------------------------------------------------------------------
IF COL_LENGTH(N'dbo.papers', N'download_count') IS NULL
BEGIN
    ALTER TABLE dbo.papers
        ADD download_count INT NOT NULL
            CONSTRAINT DF_papers_download_count DEFAULT 0;
END
GO

IF COL_LENGTH(N'dbo.papers', N'last_accessed_at') IS NULL
BEGIN
    ALTER TABLE dbo.papers
        ADD last_accessed_at DATETIME2(0) NULL;
END
GO

-- Alter existing column length safely (widening NVARCHAR)
ALTER TABLE dbo.papers
    ALTER COLUMN source_system NVARCHAR(60) NOT NULL;
GO

-- Add named CHECK constraint idempotently
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints WHERE name = N'CK_papers_download_count'
)
BEGIN
    ALTER TABLE dbo.papers
        ADD CONSTRAINT CK_papers_download_count CHECK (download_count >= 0);
END
GO

-- -----------------------------------------------------------------------------
-- PART B: UPDATE Operations (Req #4 UPDATE — sync download_count from logs)
-- -----------------------------------------------------------------------------
;WITH log_totals AS (
    SELECT
        paper_id,
        COUNT(*)       AS total_events,
        MAX(logged_at) AS latest_event
    FROM dbo.download_logs
    WHERE paper_id IS NOT NULL
    GROUP BY paper_id
)
UPDATE p
SET
    p.download_count   = COALESCE(lt.total_events, 0),
    p.last_accessed_at = lt.latest_event
FROM dbo.papers AS p
LEFT JOIN log_totals AS lt
    ON lt.paper_id = p.paper_id;
GO

-- -----------------------------------------------------------------------------
-- PART C: DML Lifecycle Demo (INSERT -> SELECT -> UPDATE -> DELETE ONLY demo row)
-- -----------------------------------------------------------------------------
DECLARE @demo_log_id INT;

INSERT INTO dbo.download_logs (
    paper_id, user_id, action_type, export_format, status, client_ip, logged_at
)
VALUES (
    1, 1, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.250', SYSUTCDATETIME()
);

SET @demo_log_id = CAST(SCOPE_IDENTITY() AS INT);

-- Inspect inserted demo row
SELECT log_id, paper_id, user_id, action_type, export_format, status, client_ip, logged_at
FROM dbo.download_logs
WHERE log_id = @demo_log_id;

-- Update ONLY the demo row
UPDATE dbo.download_logs
SET action_type = N'DOWNLOAD',
    export_format = N'ZIP'
WHERE log_id = @demo_log_id;

-- Confirm updated demo row
SELECT log_id, action_type, export_format, status
FROM dbo.download_logs
WHERE log_id = @demo_log_id;

-- Delete ONLY the demo row so seeded data stays pristine
DELETE FROM dbo.download_logs
WHERE log_id = @demo_log_id
  AND client_ip = N'198.51.100.250';
GO

-- -----------------------------------------------------------------------------
-- PART D: Analytical SELECT (WHERE, GROUP BY, HAVING, ORDER BY, CASE, CTE, Window)
-- -----------------------------------------------------------------------------
-- D1. Papers per campus with HAVING and CASE categorization
SELECT
    c.campus_name,
    COUNT(p.paper_id) AS paper_count,
    CASE
        WHEN COUNT(p.paper_id) = 0   THEN N'No Papers Yet'
        WHEN COUNT(p.paper_id) < 50  THEN N'Small Archive'
        WHEN COUNT(p.paper_id) < 300 THEN N'Medium Archive'
        ELSE N'Large Archive'
    END AS archive_tier
FROM dbo.campuses AS c
LEFT JOIN dbo.papers AS p ON p.campus_id = c.campus_id
GROUP BY c.campus_name
HAVING COUNT(p.paper_id) >= 0
ORDER BY paper_count DESC, c.campus_name ASC;
GO

-- D2. CTE + Window Function: Top 3 courses per department by paper count
;WITH course_counts AS (
    SELECT
        d.dept_code,
        co.course_code,
        co.course_title,
        COUNT(p.paper_id) AS paper_count,
        DENSE_RANK() OVER (
            PARTITION BY d.dept_code
            ORDER BY COUNT(p.paper_id) DESC
        ) AS dept_rank
    FROM dbo.departments AS d
    INNER JOIN dbo.courses AS co ON co.dept_id = d.dept_id
    LEFT JOIN dbo.papers AS p ON p.course_id = co.course_id
    GROUP BY d.dept_code, co.course_code, co.course_title
)
SELECT TOP (30)
    dept_code, course_code, course_title, paper_count, dept_rank
FROM course_counts
WHERE dept_rank <= 3 AND paper_count > 0
ORDER BY dept_code, dept_rank, course_code;
GO

-- -----------------------------------------------------------------------------
-- PART E: VIEW / Inspection Read (Req #4 VIEW)
-- -----------------------------------------------------------------------------
SELECT TOP (15)
    paper_id, paper_title, variant, availability_status, download_count, last_accessed_at
FROM dbo.papers
ORDER BY download_count DESC, paper_id ASC;
GO

-- -----------------------------------------------------------------------------
-- PART F: DROP Demonstration (STRICTLY COMMENTED OUT — NEVER EXECUTE!)
-- See sql/07_drop_DO_NOT_EXECUTE.sql for isolated commented examples.
-- -----------------------------------------------------------------------------
-- ALTER TABLE dbo.papers DROP CONSTRAINT CK_papers_download_count;
-- ALTER TABLE dbo.papers DROP CONSTRAINT DF_papers_download_count;
-- ALTER TABLE dbo.papers DROP COLUMN download_count;
-- ALTER TABLE dbo.papers DROP COLUMN last_accessed_at;
-- DROP TABLE dbo.download_logs;
-- DROP DATABASE [CUI_ExamStash_DB];
