-- =============================================================================
-- 01_create_database_and_tables.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Notes:   Creates CUI_ExamStash_DB and all 10 normalized tables (>= 8 cols)
--          with named PK_, FK_, UQ_, CK_, and DF_ constraints.
-- =============================================================================

IF DB_ID(N'CUI_ExamStash_DB') IS NULL
BEGIN
    CREATE DATABASE [CUI_ExamStash_DB];
END
GO

USE [CUI_ExamStash_DB];
GO

-- 1. dbo.campuses (8 columns, IDENTITY PK)
IF OBJECT_ID(N'dbo.campuses', N'U') IS NULL
CREATE TABLE dbo.campuses (
    campus_id   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_campuses PRIMARY KEY,
    campus_code NVARCHAR(10)      NOT NULL CONSTRAINT UQ_campuses_code UNIQUE,
    campus_name NVARCHAR(100)     NOT NULL CONSTRAINT UQ_campuses_name UNIQUE,
    city        NVARCHAR(60)      NOT NULL,
    province    NVARCHAR(60)      NOT NULL,
    region      NVARCHAR(40)      NOT NULL,
    website_url NVARCHAR(200)     NULL,
    is_active   BIT               NOT NULL CONSTRAINT DF_campuses_active DEFAULT 1
);
GO

-- 2. dbo.departments (8 columns, IDENTITY PK, FK -> campuses)
IF OBJECT_ID(N'dbo.departments', N'U') IS NULL
CREATE TABLE dbo.departments (
    dept_id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_departments PRIMARY KEY,
    dept_code         NVARCHAR(10)      NOT NULL CONSTRAINT UQ_departments_code UNIQUE,
    dept_name         NVARCHAR(120)     NOT NULL,
    faculty_name      NVARCHAR(120)     NOT NULL,
    primary_campus_id INT               NULL CONSTRAINT FK_departments_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    head_name         NVARCHAR(100)     NULL,
    office_room       NVARCHAR(40)      NULL,
    created_at        DATETIME2(0)      NOT NULL CONSTRAINT DF_departments_created DEFAULT SYSUTCDATETIME()
);
GO

-- 3. dbo.courses (8 columns, IDENTITY PK, FK -> departments, self-FK -> courses)
IF OBJECT_ID(N'dbo.courses', N'U') IS NULL
CREATE TABLE dbo.courses (
    course_id              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_courses PRIMARY KEY,
    course_code            NVARCHAR(20)      NOT NULL CONSTRAINT UQ_courses_code UNIQUE,
    course_title           NVARCHAR(180)     NOT NULL,
    acronym                NVARCHAR(15)      NOT NULL,
    dept_id                INT               NOT NULL CONSTRAINT FK_courses_dept FOREIGN KEY REFERENCES dbo.departments(dept_id),
    credit_hours           TINYINT           NOT NULL CONSTRAINT DF_courses_credits DEFAULT 3 CONSTRAINT CK_courses_credits CHECK (credit_hours BETWEEN 1 AND 6),
    course_level           NVARCHAR(20)      NOT NULL CONSTRAINT CK_courses_level CHECK (course_level IN (N'Introductory', N'Intermediate', N'Advanced', N'Graduate')),
    prerequisite_course_id INT               NULL CONSTRAINT FK_courses_prereq FOREIGN KEY REFERENCES dbo.courses(course_id)
);
GO

-- 4. dbo.instructors (9 columns, IDENTITY PK, FKs -> campuses/departments, self-FK -> instructors)
IF OBJECT_ID(N'dbo.instructors', N'U') IS NULL
CREATE TABLE dbo.instructors (
    instructor_id     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_instructors PRIMARY KEY,
    honorific         NVARCHAR(20)      NULL,
    full_name         NVARCHAR(120)     NOT NULL CONSTRAINT UQ_instructors_full_name UNIQUE,
    clean_name        NVARCHAR(100)     NOT NULL,
    primary_campus_id INT               NULL CONSTRAINT FK_instructors_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    dept_id           INT               NULL CONSTRAINT FK_instructors_dept FOREIGN KEY REFERENCES dbo.departments(dept_id),
    designation       NVARCHAR(50)      NOT NULL,
    email             NVARCHAR(150)     NULL,
    supervisor_id     INT               NULL CONSTRAINT FK_instructors_supervisor FOREIGN KEY REFERENCES dbo.instructors(instructor_id)
);
GO

-- 5. dbo.academic_batches (8 columns, IDENTITY PK)
IF OBJECT_ID(N'dbo.academic_batches', N'U') IS NULL
CREATE TABLE dbo.academic_batches (
    batch_id      INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_academic_batches PRIMARY KEY,
    batch_code    NVARCHAR(15)      NOT NULL CONSTRAINT UQ_batches_code UNIQUE,
    term_name     NVARCHAR(15)      NOT NULL CONSTRAINT CK_batches_term CHECK (term_name IN (N'Spring', N'Fall', N'Summer', N'Unknown')),
    academic_year SMALLINT          NULL CONSTRAINT CK_batches_year CHECK (academic_year IS NULL OR academic_year BETWEEN 2000 AND 2035),
    term_order    TINYINT           NOT NULL,
    start_date    DATE              NULL,
    end_date      DATE              NULL,
    is_current    BIT               NOT NULL CONSTRAINT DF_batches_current DEFAULT 0
);
GO

-- 6. dbo.exam_types (8 columns, IDENTITY PK, UNIQUE pair)
IF OBJECT_ID(N'dbo.exam_types', N'U') IS NULL
CREATE TABLE dbo.exam_types (
    exam_type_id  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_exam_types PRIMARY KEY,
    exam_type     NVARCHAR(30)      NOT NULL,
    exam_category NVARCHAR(20)      NOT NULL CONSTRAINT CK_exam_category CHECK (exam_category IN (N'Theory', N'Lab')),
    display_label NVARCHAR(60)      NOT NULL,
    weightage_pct DECIMAL(5,2)      NOT NULL CONSTRAINT CK_exam_weightage CHECK (weightage_pct BETWEEN 0 AND 100),
    duration_mins SMALLINT          NOT NULL CONSTRAINT CK_exam_duration CHECK (duration_mins > 0),
    total_marks   SMALLINT          NOT NULL CONSTRAINT CK_exam_marks CHECK (total_marks > 0),
    description   NVARCHAR(255)     NULL,
    CONSTRAINT UQ_exam_types_pair UNIQUE (exam_type, exam_category)
);
GO

-- 7. dbo.papers (14 columns, non-IDENTITY PK, FKs -> courses, instructors, campuses, academic_batches, exam_types)
IF OBJECT_ID(N'dbo.papers', N'U') IS NULL
CREATE TABLE dbo.papers (
    paper_id            INT           NOT NULL CONSTRAINT PK_papers PRIMARY KEY,
    course_id           INT           NOT NULL CONSTRAINT FK_papers_course FOREIGN KEY REFERENCES dbo.courses(course_id),
    instructor_id       INT           NOT NULL CONSTRAINT FK_papers_instructor FOREIGN KEY REFERENCES dbo.instructors(instructor_id),
    campus_id           INT           NULL CONSTRAINT FK_papers_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    batch_id            INT           NULL CONSTRAINT FK_papers_batch FOREIGN KEY REFERENCES dbo.academic_batches(batch_id),
    exam_type_id        INT           NOT NULL CONSTRAINT FK_papers_exam_type FOREIGN KEY REFERENCES dbo.exam_types(exam_type_id),
    variant             NVARCHAR(5)   NOT NULL CONSTRAINT DF_papers_variant DEFAULT N'01',
    paper_title         NVARCHAR(240) NOT NULL,
    uploaded_at         DATETIME2(0)  NOT NULL,
    availability_status NVARCHAR(20)  NOT NULL CONSTRAINT DF_papers_status DEFAULT N'Available' CONSTRAINT CK_papers_status CHECK (availability_status IN (N'Available', N'Archived', N'Pending Review')),
    source_system       NVARCHAR(40)  NOT NULL CONSTRAINT DF_papers_source DEFAULT N'CUI Archive Cache',
    file_name           NVARCHAR(260) NULL,
    view_url            NVARCHAR(300) NULL,
    download_url        NVARCHAR(300) NULL
);
GO

-- Idempotent upgrade guards for existing dbo.papers tables (copies file data from legacy dbo.paper_files without dropping)
IF COL_LENGTH(N'dbo.papers', N'file_name') IS NULL
    ALTER TABLE dbo.papers ADD file_name NVARCHAR(260) NULL;
IF COL_LENGTH(N'dbo.papers', N'view_url') IS NULL
    ALTER TABLE dbo.papers ADD view_url NVARCHAR(300) NULL;
IF COL_LENGTH(N'dbo.papers', N'download_url') IS NULL
    ALTER TABLE dbo.papers ADD download_url NVARCHAR(300) NULL;
GO

-- Copy file_name, view_url, and download_url from legacy dbo.paper_files into dbo.papers (safe, never drops).
IF OBJECT_ID(N'dbo.paper_files', N'U') IS NOT NULL
BEGIN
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
END
GO

-- 8. dbo.users (8 columns, IDENTITY PK, FK -> campuses)
IF OBJECT_ID(N'dbo.users', N'U') IS NULL
CREATE TABLE dbo.users (
    user_id    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_users PRIMARY KEY,
    username   NVARCHAR(50)      NOT NULL CONSTRAINT UQ_users_username UNIQUE,
    full_name  NVARCHAR(100)     NOT NULL,
    email      NVARCHAR(150)     NOT NULL CONSTRAINT UQ_users_email UNIQUE,
    role_name  NVARCHAR(20)      NOT NULL CONSTRAINT CK_users_role CHECK (role_name IN (N'admin', N'editor', N'student', N'viewer')),
    campus_id  INT               NULL CONSTRAINT FK_users_campus FOREIGN KEY REFERENCES dbo.campuses(campus_id),
    is_active  BIT               NOT NULL CONSTRAINT DF_users_active DEFAULT 1,
    created_at DATETIME2(0)      NOT NULL CONSTRAINT DF_users_created DEFAULT SYSUTCDATETIME()
);
GO

-- 9. dbo.bookmarks (6 columns, IDENTITY PK, FKs -> users, papers, UNIQUE (user_id, paper_id))
-- Created after both dbo.users and dbo.papers so foreign keys resolve cleanly.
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

-- 10. dbo.download_logs (8 columns, IDENTITY PK, nullable FKs -> papers, users)
IF OBJECT_ID(N'dbo.download_logs', N'U') IS NULL
CREATE TABLE dbo.download_logs (
    log_id        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_download_logs PRIMARY KEY,
    paper_id      INT               NULL CONSTRAINT FK_download_logs_paper FOREIGN KEY REFERENCES dbo.papers(paper_id),
    user_id       INT               NULL CONSTRAINT FK_download_logs_user FOREIGN KEY REFERENCES dbo.users(user_id),
    action_type   NVARCHAR(20)      NOT NULL CONSTRAINT CK_download_logs_action CHECK (action_type IN (N'VIEW', N'DOWNLOAD', N'ZIP_EXPORT')),
    export_format NVARCHAR(10)      NOT NULL CONSTRAINT CK_download_logs_format CHECK (export_format IN (N'PDF', N'ZIP', N'JSON')),
    status        NVARCHAR(20)      NOT NULL CONSTRAINT CK_download_logs_status CHECK (status IN (N'SUCCESS', N'FAILED', N'RATE_LIMITED')),
    client_ip     NVARCHAR(45)      NOT NULL,
    logged_at     DATETIME2(0)      NOT NULL
);
GO
