-- =============================================================================
-- 06_verify_counts.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Notes:   Verifies row counts for all 10 tables and highlights intentional
--          unmatched records required for LEFT / RIGHT / FULL OUTER join demos.
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- 1. Show the row count of every table in one combined result.
SELECT N'campuses' AS table_name, COUNT(*) AS row_count FROM dbo.campuses
UNION ALL
SELECT N'departments' AS table_name, COUNT(*) AS row_count FROM dbo.departments
UNION ALL
SELECT N'courses' AS table_name, COUNT(*) AS row_count FROM dbo.courses
UNION ALL
SELECT N'instructors' AS table_name, COUNT(*) AS row_count FROM dbo.instructors
UNION ALL
SELECT N'academic_batches' AS table_name, COUNT(*) AS row_count FROM dbo.academic_batches
UNION ALL
SELECT N'exam_types' AS table_name, COUNT(*) AS row_count FROM dbo.exam_types
UNION ALL
SELECT N'papers' AS table_name, COUNT(*) AS row_count FROM dbo.papers
UNION ALL
SELECT N'users' AS table_name, COUNT(*) AS row_count FROM dbo.users
UNION ALL
SELECT N'bookmarks' AS table_name, COUNT(*) AS row_count FROM dbo.bookmarks
UNION ALL
SELECT N'download_logs' AS table_name, COUNT(*) AS row_count FROM dbo.download_logs;
GO

-- 2. Verify special edge-case rows used to demonstrate unmatched joins and migrated data.
SELECT N'Campuses with 0 papers (expect CUI Abbottabad)' AS check_name, COUNT(*) AS found_count
FROM dbo.campuses AS cm
LEFT JOIN dbo.papers AS p
    ON p.campus_id = cm.campus_id
WHERE p.paper_id IS NULL
UNION ALL
SELECT N'Courses with 0 papers (expect ARC101)' AS check_name, COUNT(*) AS found_count
FROM dbo.courses AS c
LEFT JOIN dbo.papers AS p
    ON p.course_id = c.course_id
WHERE p.paper_id IS NULL
UNION ALL
SELECT N'Users with 0 download logs (expect 3)' AS check_name, COUNT(*) AS found_count
FROM dbo.users AS u
LEFT JOIN dbo.download_logs AS dl
    ON dl.user_id = u.user_id
WHERE dl.log_id IS NULL
UNION ALL
SELECT N'Guest download logs with NULL user_id (expect 4)' AS check_name, COUNT(*) AS found_count
FROM dbo.download_logs
WHERE user_id IS NULL
UNION ALL
SELECT N'Legacy download logs with NULL paper_id (expect 2)' AS check_name, COUNT(*) AS found_count
FROM dbo.download_logs
WHERE paper_id IS NULL
UNION ALL
SELECT N'Courses with prerequisites (SELF JOIN)' AS check_name, COUNT(*) AS found_count
FROM dbo.courses
WHERE prerequisite_course_id IS NOT NULL
UNION ALL
SELECT N'Instructors with supervisors (SELF JOIN)' AS check_name, COUNT(*) AS found_count
FROM dbo.instructors
WHERE supervisor_id IS NOT NULL
UNION ALL
SELECT N'Papers with file_name migrated into dbo.papers' AS check_name, COUNT(*) AS found_count
FROM dbo.papers
WHERE file_name IS NOT NULL
UNION ALL
SELECT N'Sample bookmarks' AS check_name, COUNT(*) AS found_count
FROM dbo.bookmarks;
GO
