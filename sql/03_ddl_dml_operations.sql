-- =============================================================================
-- 03_ddl_dml_operations.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  DDL changes, UPDATE sync, demo CRUD, and analytical queries
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- -----------------------------------------------------------------------------
-- Part A: Add new columns, widen source_system, and add a CHECK constraint
-- -----------------------------------------------------------------------------
-- Add a download_count column to papers (defaults to 0) if it does not exist yet.
IF COL_LENGTH(N'dbo.papers', N'download_count') IS NULL
BEGIN
    ALTER TABLE dbo.papers
    ADD download_count INT NOT NULL
        CONSTRAINT DF_papers_download_count DEFAULT 0;
END
GO

-- Add a last_accessed_at column to papers (empty until synced) if it does not exist yet.
IF COL_LENGTH(N'dbo.papers', N'last_accessed_at') IS NULL
BEGIN
    ALTER TABLE dbo.papers
    ADD last_accessed_at DATETIME2(0) NULL;
END
GO

-- Increase the maximum length of source_system from 40 to 60 characters.
ALTER TABLE dbo.papers
ALTER COLUMN source_system NVARCHAR(60) NOT NULL;
GO

-- Make sure download_count can never be negative (kept as a named CHECK constraint).
IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE name = N'CK_papers_download_count'
)
BEGIN
    ALTER TABLE dbo.papers
    ADD CONSTRAINT CK_papers_download_count CHECK (download_count >= 0);
END
GO

-- -----------------------------------------------------------------------------
-- Part B: Sync download_count and last_accessed_at from download_logs
-- -----------------------------------------------------------------------------
-- Count total log events and latest timestamp per paper, then copy them onto dbo.papers.
-- Kept as a CTE + LEFT JOIN + COALESCE so papers with zero logs are reset to 0 / NULL.
;WITH log_totals AS (
    SELECT
        paper_id,
        COUNT(*) AS total_events,
        MAX(logged_at) AS latest_event
    FROM dbo.download_logs
    WHERE paper_id IS NOT NULL
    GROUP BY paper_id
)
UPDATE p
SET
    p.download_count = COALESCE(lt.total_events, 0),
    p.last_accessed_at = lt.latest_event
FROM dbo.papers AS p
LEFT JOIN log_totals AS lt
    ON lt.paper_id = p.paper_id;
GO

-- -----------------------------------------------------------------------------
-- Part C: Demo INSERT, SELECT, UPDATE, and DELETE on a single test log row
-- -----------------------------------------------------------------------------
DECLARE @demo_log_id INT;

-- Insert one temporary download log row for testing.
INSERT INTO dbo.download_logs (
    paper_id,
    user_id,
    action_type,
    export_format,
    status,
    client_ip,
    logged_at
)
VALUES (
    1,
    1,
    N'VIEW',
    N'PDF',
    N'SUCCESS',
    N'198.51.100.250',
    SYSUTCDATETIME()
);

-- Save the ID generated for the temporary row so we only touch that row.
SET @demo_log_id = CAST(SCOPE_IDENTITY() AS INT);

-- Show the temporary row right after inserting it.
SELECT
    log_id,
    paper_id,
    user_id,
    action_type,
    export_format,
    status,
    client_ip,
    logged_at
FROM dbo.download_logs
WHERE log_id = @demo_log_id;

-- Change the temporary row's action type and export format.
UPDATE dbo.download_logs
SET
    action_type = N'DOWNLOAD',
    export_format = N'ZIP'
WHERE log_id = @demo_log_id;

-- Show the temporary row again to confirm the update worked.
SELECT
    log_id,
    action_type,
    export_format,
    status
FROM dbo.download_logs
WHERE log_id = @demo_log_id;

-- Remove the temporary row so the seeded data stays unchanged.
DELETE FROM dbo.download_logs
WHERE log_id = @demo_log_id
    AND client_ip = N'198.51.100.250';
GO

-- -----------------------------------------------------------------------------
-- Part D: Analytical queries
-- -----------------------------------------------------------------------------
-- D1. Count papers per campus and label each campus by archive size (CASE + HAVING kept as required features).
-- HAVING COUNT(p.paper_id) >= 0 keeps every campus, including campuses with 0 papers.
SELECT
    c.campus_name,
    COUNT(p.paper_id) AS paper_count,
    CASE
        WHEN COUNT(p.paper_id) = 0 THEN N'No Papers Yet'
        WHEN COUNT(p.paper_id) < 50 THEN N'Small Archive'
        WHEN COUNT(p.paper_id) < 300 THEN N'Medium Archive'
        ELSE N'Large Archive'
    END AS archive_tier
FROM dbo.campuses AS c
LEFT JOIN dbo.papers AS p
    ON p.campus_id = c.campus_id
GROUP BY c.campus_name
HAVING COUNT(p.paper_id) >= 0
ORDER BY
    paper_count DESC,
    c.campus_name ASC;
GO

-- D2. Find the top 3 courses per department ranked by paper count (CTE + DENSE_RANK window function kept).
;WITH course_counts AS (
    SELECT
        d.dept_code,
        c.course_code,
        c.course_title,
        COUNT(p.paper_id) AS paper_count,
        DENSE_RANK() OVER (
            PARTITION BY d.dept_code
            ORDER BY COUNT(p.paper_id) DESC
        ) AS dept_rank
    FROM dbo.departments AS d
    INNER JOIN dbo.courses AS c
        ON c.dept_id = d.dept_id
    LEFT JOIN dbo.papers AS p
        ON p.course_id = c.course_id
    GROUP BY
        d.dept_code,
        c.course_code,
        c.course_title
)
SELECT TOP (30)
    dept_code,
    course_code,
    course_title,
    paper_count,
    dept_rank
FROM course_counts
WHERE dept_rank <= 3
    AND paper_count > 0
ORDER BY
    dept_code,
    dept_rank,
    course_code;
GO

-- -----------------------------------------------------------------------------
-- Part E: Preview top papers by download count
-- -----------------------------------------------------------------------------
-- Show the 15 most-downloaded papers (ties broken by paper_id).
SELECT TOP (15)
    paper_id,
    paper_title,
    variant,
    availability_status,
    download_count,
    last_accessed_at
FROM dbo.papers
ORDER BY
    download_count DESC,
    paper_id ASC;
GO

-- -----------------------------------------------------------------------------
-- Part F: Commented-out DROP examples (never run these)
-- See sql/07_drop_DO_NOT_EXECUTE.sql for isolated commented examples.
-- -----------------------------------------------------------------------------
-- ALTER TABLE dbo.papers DROP CONSTRAINT CK_papers_download_count;
-- ALTER TABLE dbo.papers DROP CONSTRAINT DF_papers_download_count;
-- ALTER TABLE dbo.papers DROP COLUMN download_count;
-- ALTER TABLE dbo.papers DROP COLUMN last_accessed_at;
-- DROP TABLE dbo.download_logs;
-- DROP DATABASE [CUI_ExamStash_DB];
