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

-- Widen source_system column safely
ALTER TABLE dbo.papers
    ALTER COLUMN source_system NVARCHAR(60) NOT NULL;
GO

-- Add CHECK constraint if it does not already exist
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints WHERE name = N'CK_papers_download_count'
)
BEGIN
    ALTER TABLE dbo.papers
        ADD CONSTRAINT CK_papers_download_count CHECK (download_count >= 0);
END
GO

-- -----------------------------------------------------------------------------
-- Part B: Sync download_count and last_accessed_at from download_logs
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
UPDATE paper
SET
    paper.download_count   = COALESCE(log_total.total_events, 0),
    paper.last_accessed_at = log_total.latest_event
FROM dbo.papers AS paper
LEFT JOIN log_totals AS log_total
    ON log_total.paper_id = paper.paper_id;
GO

-- -----------------------------------------------------------------------------
-- Part C: Demo INSERT, SELECT, UPDATE, and DELETE on a single test log row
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
-- Part D: Analytical queries
-- -----------------------------------------------------------------------------
-- D1. Papers per campus grouped into archive size tiers
SELECT
    campus.campus_name,
    COUNT(paper.paper_id) AS paper_count,
    CASE
        WHEN COUNT(paper.paper_id) = 0   THEN N'No Papers Yet'
        WHEN COUNT(paper.paper_id) < 50  THEN N'Small Archive'
        WHEN COUNT(paper.paper_id) < 300 THEN N'Medium Archive'
        ELSE N'Large Archive'
    END AS archive_tier
FROM dbo.campuses AS campus
LEFT JOIN dbo.papers AS paper
    ON paper.campus_id = campus.campus_id
GROUP BY campus.campus_name
HAVING COUNT(paper.paper_id) >= 0
ORDER BY paper_count DESC, campus.campus_name ASC;
GO

-- D2. Top 3 courses per department by paper count
;WITH course_counts AS (
    SELECT
        dept.dept_code,
        course.course_code,
        course.course_title,
        COUNT(paper.paper_id) AS paper_count,
        DENSE_RANK() OVER (
            PARTITION BY dept.dept_code
            ORDER BY COUNT(paper.paper_id) DESC
        ) AS dept_rank
    FROM dbo.departments AS dept
    INNER JOIN dbo.courses AS course
        ON course.dept_id = dept.dept_id
    LEFT JOIN dbo.papers AS paper
        ON paper.course_id = course.course_id
    GROUP BY dept.dept_code, course.course_code, course.course_title
)
SELECT TOP (30)
    dept_code,
    course_code,
    course_title,
    paper_count,
    dept_rank
FROM course_counts
WHERE dept_rank <= 3 AND paper_count > 0
ORDER BY dept_code, dept_rank, course_code;
GO

-- -----------------------------------------------------------------------------
-- Part E: Preview top papers by download count
-- -----------------------------------------------------------------------------
SELECT TOP (15)
    paper_id,
    paper_title,
    variant,
    availability_status,
    download_count,
    last_accessed_at
FROM dbo.papers
ORDER BY download_count DESC, paper_id ASC;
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
