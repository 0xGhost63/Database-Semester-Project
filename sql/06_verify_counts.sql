-- =============================================================================
-- 06_verify_counts.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Notes:   Verifies row counts for all 10 tables and highlights intentional
--          unmatched records required for LEFT / RIGHT / FULL OUTER join demos.
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- 1. Row counts across all 10 tables
SELECT N'campuses'         AS table_name, COUNT(*) AS row_count FROM dbo.campuses         UNION ALL
SELECT N'departments',                    COUNT(*)              FROM dbo.departments      UNION ALL
SELECT N'courses',                        COUNT(*)              FROM dbo.courses          UNION ALL
SELECT N'instructors',                    COUNT(*)              FROM dbo.instructors      UNION ALL
SELECT N'academic_batches',               COUNT(*)              FROM dbo.academic_batches UNION ALL
SELECT N'exam_types',                     COUNT(*)              FROM dbo.exam_types       UNION ALL
SELECT N'papers',                         COUNT(*)              FROM dbo.papers           UNION ALL
SELECT N'users',                          COUNT(*)              FROM dbo.users            UNION ALL
SELECT N'bookmarks',                      COUNT(*)              FROM dbo.bookmarks        UNION ALL
SELECT N'download_logs',                  COUNT(*)              FROM dbo.download_logs;
GO

-- 2. Check unmatched and special rows used in join demos
SELECT N'Campuses with 0 papers (expect CUI Abbottabad)' AS check_name, COUNT(*) AS found_count
FROM dbo.campuses AS campus
LEFT JOIN dbo.papers AS paper
    ON paper.campus_id = campus.campus_id
WHERE paper.paper_id IS NULL
UNION ALL
SELECT N'Courses with 0 papers (expect ARC101)', COUNT(*)
FROM dbo.courses AS course
LEFT JOIN dbo.papers AS paper
    ON paper.course_id = course.course_id
WHERE paper.paper_id IS NULL
UNION ALL
SELECT N'Users with 0 download logs (expect 3)', COUNT(*)
FROM dbo.users AS account
LEFT JOIN dbo.download_logs AS log
    ON log.user_id = account.user_id
WHERE log.log_id IS NULL
UNION ALL
SELECT N'Guest download logs with NULL user_id (expect 4)', COUNT(*)
FROM dbo.download_logs
WHERE user_id IS NULL
UNION ALL
SELECT N'Legacy download logs with NULL paper_id (expect 2)', COUNT(*)
FROM dbo.download_logs
WHERE paper_id IS NULL
UNION ALL
SELECT N'Courses with prerequisites (SELF JOIN)', COUNT(*)
FROM dbo.courses
WHERE prerequisite_course_id IS NOT NULL
UNION ALL
SELECT N'Instructors with supervisors (SELF JOIN)', COUNT(*)
FROM dbo.instructors
WHERE supervisor_id IS NOT NULL
UNION ALL
SELECT N'Papers with file_name migrated into dbo.papers', COUNT(*)
FROM dbo.papers
WHERE file_name IS NOT NULL
UNION ALL
SELECT N'Sample bookmarks', COUNT(*)
FROM dbo.bookmarks;
GO
