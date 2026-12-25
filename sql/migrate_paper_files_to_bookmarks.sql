-- =============================================================================
-- migrate_paper_files_to_bookmarks.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Purpose: Safely migrates an existing database from dbo.paper_files to the
--          new 10-table schema (file_name, view_url, download_url moved into
--          dbo.papers + new dbo.bookmarks table).
-- Safety:  Copies and verifies data inside a transaction BEFORE dropping
--          dbo.paper_files. Rolls back completely on any error.
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

SET XACT_ABORT ON;

-- Step 1: Ensure the 3 file columns exist on dbo.papers
IF COL_LENGTH(N'dbo.papers', N'file_name') IS NULL
    ALTER TABLE dbo.papers ADD file_name NVARCHAR(260) NULL;
IF COL_LENGTH(N'dbo.papers', N'view_url') IS NULL
    ALTER TABLE dbo.papers ADD view_url NVARCHAR(300) NULL;
IF COL_LENGTH(N'dbo.papers', N'download_url') IS NULL
    ALTER TABLE dbo.papers ADD download_url NVARCHAR(300) NULL;
GO

-- Step 2: Move data from dbo.paper_files -> dbo.papers, verify, then drop legacy table
IF OBJECT_ID(N'dbo.paper_files', N'U') IS NOT NULL
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE p
        SET
            p.file_name    = COALESCE(p.file_name, pf.file_name),
            p.view_url     = COALESCE(p.view_url, pf.view_url),
            p.download_url = COALESCE(p.download_url, pf.download_url)
        FROM dbo.papers AS p
        INNER JOIN dbo.paper_files AS pf
            ON pf.paper_id = p.paper_id
        WHERE p.file_name IS NULL
           OR p.view_url IS NULL
           OR p.download_url IS NULL;

        -- Verify every non-null paper_files value exists on dbo.papers before dropping
        IF EXISTS (
            SELECT 1
            FROM dbo.paper_files AS pf
            LEFT JOIN dbo.papers AS p
                ON p.paper_id = pf.paper_id
            WHERE p.paper_id IS NULL
               OR (pf.file_name IS NOT NULL AND p.file_name IS NULL)
               OR (pf.view_url IS NOT NULL AND p.view_url IS NULL)
               OR (pf.download_url IS NOT NULL AND p.download_url IS NULL)
        )
        BEGIN
            THROW 50001, 'Migration aborted: one or more dbo.paper_files rows were not copied into dbo.papers.', 1;
        END

        -- Drop legacy index on dbo.paper_files if present
        IF EXISTS (
            SELECT 1 FROM sys.indexes
            WHERE name = N'IX_paper_files_sized_only'
              AND object_id = OBJECT_ID(N'dbo.paper_files')
        )
            DROP INDEX IX_paper_files_sized_only ON dbo.paper_files;

        COMMIT TRANSACTION;
        PRINT 'Verified all dbo.paper_files data migrated cleanly into dbo.papers.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END
GO

-- Step 3: Create dbo.bookmarks (after both dbo.users and dbo.papers exist)
IF OBJECT_ID(N'dbo.bookmarks', N'U') IS NULL
CREATE TABLE dbo.bookmarks (
    bookmark_id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_bookmarks PRIMARY KEY,
    user_id     INT               NOT NULL CONSTRAINT FK_bookmarks_user FOREIGN KEY REFERENCES dbo.users(user_id),
    paper_id    INT               NOT NULL CONSTRAINT FK_bookmarks_paper FOREIGN KEY REFERENCES dbo.papers(paper_id),
    priority    NVARCHAR(10)      NOT NULL CONSTRAINT DF_bookmarks_priority DEFAULT N'Medium' CONSTRAINT CK_bookmarks_priority CHECK (priority IN (N'Low', N'Medium', N'High')),
    note        NVARCHAR(300)     NULL,
    created_at  DATETIME2(0)      NOT NULL CONSTRAINT DF_bookmarks_created DEFAULT SYSUTCDATETIME(),
    CONSTRAINT UQ_bookmarks_user_paper UNIQUE (user_id, paper_id)
);
GO

-- Step 4: Seed clearly sample bookmarks if table is empty
IF NOT EXISTS (SELECT 1 FROM dbo.bookmarks)
BEGIN
    SET IDENTITY_INSERT dbo.bookmarks ON;
    INSERT INTO dbo.bookmarks ([bookmark_id], [user_id], [paper_id], [priority], [note], [created_at]) VALUES
        (1, 1, 2,  N'High',   N'Sample: Key Database Systems midterm for lab prep', N'2026-03-01 09:15:00'),
        (2, 1, 14, N'Medium', N'Sample: Practice dynamic programming questions', N'2026-03-02 14:30:00'),
        (3, 2, 7,  N'High',   N'Sample: Review HTML/JS and REST API section', N'2026-03-03 11:05:00'),
        (4, 3, 1,  N'Medium', N'Sample: Good EDA and regression examples', N'2026-03-04 16:45:00'),
        (5, 4, 5,  N'High',   N'Sample: Must revise subnetting and TCP before final', N'2026-03-05 10:20:00'),
        (6, 4, 10, N'Low',    N'Sample: Compare Variant 02 against Variant 01', N'2026-03-06 18:10:00'),
        (7, 5, 4,  N'Medium', N'Sample: Helpful probability distribution problems', N'2026-03-07 13:00:00'),
        (8, 6, 12, N'Low',    N'Sample: Optional extra practice for root finding', N'2026-03-08 08:40:00');
    SET IDENTITY_INSERT dbo.bookmarks OFF;
END
GO

-- Step 5: Create replacement index on dbo.bookmarks
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_bookmarks_paper_priority' AND object_id = OBJECT_ID(N'dbo.bookmarks'))
CREATE NONCLUSTERED INDEX IX_bookmarks_paper_priority
    ON dbo.bookmarks (paper_id, priority)
    INCLUDE (user_id, created_at);
GO

-- Step 6: Update dbo.vw_paper_catalog to read file columns from dbo.papers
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
    paper.file_name,
    paper.view_url,
    paper.download_url
FROM dbo.papers AS paper
INNER JOIN dbo.courses          AS course     ON course.course_id        = paper.course_id
INNER JOIN dbo.departments      AS dept       ON dept.dept_id            = course.dept_id
INNER JOIN dbo.instructors      AS instructor ON instructor.instructor_id = paper.instructor_id
LEFT  JOIN dbo.campuses         AS campus     ON campus.campus_id        = paper.campus_id
LEFT  JOIN dbo.academic_batches AS batch      ON batch.batch_id          = paper.batch_id
INNER JOIN dbo.exam_types       AS exam_type  ON exam_type.exam_type_id  = paper.exam_type_id;
GO

-- Step 7: Update permissions for vault_reader / vault_analyst (if roles exist)
IF DATABASE_PRINCIPAL_ID(N'vault_reader') IS NOT NULL
BEGIN
    GRANT SELECT ON dbo.bookmarks TO [vault_reader];
    DENY DELETE ON dbo.bookmarks TO [vault_reader];
END
IF DATABASE_PRINCIPAL_ID(N'vault_analyst') IS NOT NULL
BEGIN
    GRANT SELECT, INSERT, UPDATE ON dbo.bookmarks TO [vault_analyst];
END
GO

-- Step 8: Drop dbo.paper_files ONLY AFTER data migration & view update succeed
IF OBJECT_ID(N'dbo.paper_files', N'U') IS NOT NULL
BEGIN
    IF EXISTS (
        SELECT 1
        FROM dbo.paper_files AS pf
        LEFT JOIN dbo.papers AS p
            ON p.paper_id = pf.paper_id
        WHERE p.paper_id IS NULL
           OR (pf.file_name IS NOT NULL AND p.file_name IS NULL)
           OR (pf.view_url IS NOT NULL AND p.view_url IS NULL)
           OR (pf.download_url IS NOT NULL AND p.download_url IS NULL)
    )
    BEGIN
        THROW 50002, 'Refusing to drop dbo.paper_files: unmigrated rows detected.', 1;
    END

    DROP TABLE dbo.paper_files;
    PRINT 'Dropped legacy dbo.paper_files after verifying all rows moved into dbo.papers.';
END
GO
