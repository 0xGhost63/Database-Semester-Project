-- =============================================================================
-- full_project_runnable.sql
-- Combined runnable T-SQL suite (scripts 01 -> 06) for CUI_ExamStash_DB
-- SAFETY: Contains ZERO executable DROP or TRUNCATE statements!
--         Dangerous statements live ONLY commented out in 07_drop_DO_NOT_EXECUTE.sql
-- =============================================================================


-- >>>>>>>>>>>>>>>>>>>> 01_create_database_and_tables.sql <<<<<<<<<<<<<<<<<<<<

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


-- >>>>>>>>>>>>>>>>>>>> 02_seed_data.sql <<<<<<<<<<<<<<<<<<<<

-- =============================================================================
-- 02_seed_data.sql
-- Auto-generated from COMSATS Past Papers Vault API for CUI_ExamStash_DB
-- All multi-row INSERT batches are chunked <= 200 rows (SQL Server limit: 1000).
-- Self-referencing FKs are inserted as NULL first, then populated via UPDATE.
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- Seed dbo.campuses (8 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[campuses])
BEGIN
    SET IDENTITY_INSERT dbo.[campuses] ON;
    INSERT INTO dbo.[campuses] ([campus_id], [campus_code], [campus_name], [city], [province], [region], [website_url], [is_active]) VALUES
        (1, N'ATD', N'CUI Abbottabad', N'Abbottabad', N'Khyber Pakhtunkhwa', N'KPK', N'https://abbottabad.comsats.edu.pk', 1),
        (2, N'ATK', N'CUI Attock', N'Attock', N'Punjab', N'Punjab', N'https://attock.comsats.edu.pk', 1),
        (3, N'ISB', N'CUI Islamabad', N'Islamabad', N'Islamabad Capital Territory', N'Federal', N'https://islamabad.comsats.edu.pk', 1),
        (4, N'LHR', N'CUI Lahore', N'Lahore', N'Punjab', N'Punjab', N'https://lahore.comsats.edu.pk', 1),
        (5, N'SWL', N'CUI Sahiwal', N'Sahiwal', N'Punjab', N'Punjab', N'https://sahiwal.comsats.edu.pk', 1),
        (6, N'VHR', N'CUI Vehari', N'Vehari', N'Punjab', N'Punjab', N'https://vehari.comsats.edu.pk', 1),
        (7, N'WAH', N'CUI Wah', N'Wah Cantt', N'Punjab', N'Punjab', N'https://wah.comsats.edu.pk', 1),
        (8, N'UNK', N'Unknown', N'Unknown', N'Unknown', N'Unknown', NULL, 0);
    SET IDENTITY_INSERT dbo.[campuses] OFF;
END
GO

-- Seed dbo.departments (26 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[departments])
BEGIN
    SET IDENTITY_INSERT dbo.[departments] ON;
    INSERT INTO dbo.[departments] ([dept_id], [dept_code], [dept_name], [faculty_name], [primary_campus_id], [head_name], [office_room], [created_at]) VALUES
        (1, N'ACC', N'Accounting & Finance', N'Faculty of Business Administration', 4, N'Dr. Tariq Mehmood', N'Block-B 204', N'2025-06-01 09:00:00'),
        (2, N'ARC', N'Architecture', N'Faculty of Architecture & Design', 1, N'Ar. Salman Haider', N'Studio-A 101', N'2025-06-01 09:00:00'),
        (3, N'BIO', N'Biosciences', N'Faculty of Sciences', 3, N'Dr. Ayesha Farooq', N'Bio-Wing 112', N'2025-06-01 09:00:00'),
        (4, N'BSC', N'Basic Sciences', N'Faculty of Sciences', 5, N'Dr. Kamran Siddiqui', N'Science-C 105', N'2025-06-01 09:00:00'),
        (5, N'CEE', N'Civil Engineering', N'Faculty of Engineering', 7, N'Dr. Bilal Anwar', N'Civil-Block 210', N'2025-06-01 09:00:00'),
        (6, N'CHE', N'Chemical Engineering', N'Faculty of Engineering', 4, N'Dr. Nadia Rashid', N'Chem-Block 108', N'2025-06-01 09:00:00'),
        (7, N'CPE', N'Computer Engineering', N'Faculty of Engineering', 4, N'Dr. Usman Ghani', N'Engg-B 305', N'2025-06-01 09:00:00'),
        (8, N'CSC', N'Computer Science', N'Faculty of Information Sciences & Technology', 4, N'Dr. Farhan Ahmed', N'CS-Block 201', N'2025-06-01 09:00:00'),
        (9, N'CSE', N'Software Engineering', N'Faculty of Information Sciences & Technology', 4, N'Dr. Sanaullah Khan', N'CS-Block 304', N'2025-06-01 09:00:00'),
        (10, N'ECO', N'Economics', N'Faculty of Business Administration', 4, N'Dr. Humaira Javed', N'Econ-Wing 109', N'2025-06-01 09:00:00'),
        (11, N'EEE', N'Electrical & Computer Engineering', N'Faculty of Engineering', 4, N'Dr. Kashif Nisar', N'EE-Block 202', N'2025-06-01 09:00:00'),
        (12, N'ENV', N'Environmental Sciences', N'Faculty of Sciences', 4, N'Dr. Zeeshan Malik', N'Env-Lab 103', N'2025-06-01 09:00:00'),
        (13, N'EPE', N'Electrical Power Engineering', N'Faculty of Engineering', 4, N'Dr. Waqas Ali', N'Power-Block 215', N'2025-06-01 09:00:00'),
        (14, N'FIN', N'Finance', N'Faculty of Business Administration', 4, N'Dr. Imran Qureshi', N'Mgmt-B 118', N'2025-06-01 09:00:00'),
        (15, N'FSN', N'Food Science & Nutrition', N'Faculty of Sciences', 5, N'Dr. Rabia Iqbal', N'FSN-Lab 102', N'2025-06-01 09:00:00'),
        (16, N'HUM', N'Humanities', N'Faculty of Business Administration', 4, N'Dr. Sadia Batool', N'Hum-Wing 104', N'2025-06-01 09:00:00'),
        (17, N'LAW', N'Law', N'Faculty of Business Administration', 4, N'Dr. Adeel Raza', N'Law-Room 107', N'2025-06-01 09:00:00'),
        (18, N'MEE', N'Mechanical Engineering', N'Faculty of Engineering', 7, N'Dr. Asif Nawaz', N'Mech-Block 201', N'2025-06-01 09:00:00'),
        (19, N'MGT', N'Management Sciences', N'Faculty of Business Administration', 4, N'Dr. Faisal Mahmood', N'Mgmt-A 205', N'2025-06-01 09:00:00'),
        (20, N'MKT', N'Marketing', N'Faculty of Business Administration', 4, N'Dr. Hina Tariq', N'Mgmt-B 212', N'2025-06-01 09:00:00'),
        (21, N'MTH', N'Mathematics', N'Faculty of Sciences', 4, N'Dr. Shahid Hussain', N'Math-Block 106', N'2025-06-01 09:00:00'),
        (22, N'PHM', N'Pharmacy', N'Faculty of Sciences', 4, N'Dr. Mehwish Aziz', N'Pharm-Block 114', N'2025-06-01 09:00:00'),
        (23, N'PHY', N'Physics', N'Faculty of Sciences', 4, N'Dr. Naeem Akhtar', N'Physics-Block 110', N'2025-06-01 09:00:00'),
        (24, N'PSY', N'Psychology', N'Faculty of Business Administration', 4, N'Dr. Amna Khalid', N'Hum-Wing 209', N'2025-06-01 09:00:00'),
        (25, N'SED', N'Software Engineering & Design', N'Faculty of Information Sciences & Technology', 4, N'Dr. Danish Raza', N'CS-Block 312', N'2025-06-01 09:00:00'),
        (26, N'STA', N'Statistics', N'Faculty of Sciences', 4, N'Dr. Rizwan Ullah', N'Stat-Room 108', N'2025-06-01 09:00:00');
    SET IDENTITY_INSERT dbo.[departments] OFF;
END
GO

-- Seed dbo.courses (241 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[courses])
BEGIN
    SET IDENTITY_INSERT dbo.[courses] ON;
    INSERT INTO dbo.[courses] ([course_id], [course_code], [course_title], [acronym], [dept_id], [credit_hours], [course_level], [prerequisite_course_id]) VALUES
        (1, N'ACC300', N'Contemporary Taxation', N'CTAX', 1, 3, N'Advanced', NULL),
        (2, N'ACC301', N'Intermediate Financial Accounting', N'IMFA', 1, 3, N'Advanced', NULL),
        (3, N'ACC530', N'Issues in Financial Accounting', N'IFA', 1, 3, N'Graduate', NULL),
        (4, N'ACC556', N'Financial Statement Analysis and Valuation', N'FSAV', 1, 3, N'Graduate', NULL),
        (5, N'ARC101', N'Architectural Design Studio I', N'ADSI', 2, 3, N'Introductory', NULL),
        (6, N'BIO100', N'Fundamentals of Biology', N'FBIO', 3, 3, N'Introductory', NULL),
        (7, N'BSC302', N'Fundamentals of Biotechnology', N'FBT', 4, 3, N'Advanced', NULL),
        (8, N'CEE203', N'Elementary Fluid Mechanics', N'EFM', 5, 3, N'Intermediate', NULL),
        (9, N'CHE111', N'Introduction to Chemical Engineering', N'ICE', 6, 3, N'Introductory', NULL),
        (10, N'CPE223', N'Signals and Systems', N'SS', 7, 3, N'Intermediate', NULL),
        (11, N'CPE342', N'Microprocessor Systems and Interfacing', N'MSI', 7, 3, N'Advanced', NULL),
        (12, N'CPE343', N'Computer Organization and Architecture', N'COA', 7, 3, N'Advanced', NULL),
        (13, N'CPE445', N'Internet of Things', N'IOT', 7, 3, N'Graduate', NULL),
        (14, N'CSC101', N'Applications of Information and Communication Technologies', N'ICT', 8, 3, N'Introductory', NULL),
        (15, N'CSC102', N'Discrete Structures', N'DS', 8, 3, N'Introductory', NULL),
        (16, N'CSC103', N'Programming Fundamentals', N'PF', 8, 4, N'Introductory', NULL),
        (17, N'CSC110', N'Professional Practices for IT', N'PPIT', 8, 3, N'Introductory', NULL),
        (18, N'CSC210', N'Professional Practices', N'PP', 8, 3, N'Intermediate', NULL),
        (19, N'CSC211', N'Data Structures and Algorithms', N'DSA', 8, 4, N'Intermediate', NULL),
        (20, N'CSC241', N'Object Oriented Programming', N'OOP', 8, 4, N'Intermediate', NULL),
        (21, N'CSC244', N'Object Oriented Concepts and Programming', N'OOCP', 8, 4, N'Intermediate', NULL),
        (22, N'CSC262', N'Artificial Intelligence Fundamentals', N'AIF', 8, 3, N'Intermediate', NULL),
        (23, N'CSC270', N'Database Systems', N'DBS', 8, 4, N'Intermediate', NULL),
        (24, N'CSC275', N'Computer Networks', N'CN', 8, 3, N'Intermediate', NULL),
        (25, N'CSC291', N'Software Engineering Concepts', N'SEC', 8, 3, N'Intermediate', NULL),
        (26, N'CSC301', N'Design and Analysis of Algorithm', N'DAA', 8, 3, N'Advanced', NULL),
        (27, N'CSC303', N'Mobile Application Development', N'MAD', 8, 3, N'Advanced', NULL),
        (28, N'CSC312', N'Theory of Automata', N'TA', 8, 3, N'Advanced', NULL),
        (29, N'CSC316', N'Advance Database Systems', N'ADBS', 8, 4, N'Advanced', NULL),
        (30, N'CSC321', N'Microprocessor and Assembly Language', N'MAL', 8, 3, N'Advanced', NULL),
        (31, N'CSC322', N'Operating Systems', N'OS', 8, 3, N'Advanced', NULL),
        (32, N'CSC323', N'Principles of Operating Systems', N'POS', 8, 3, N'Advanced', NULL),
        (33, N'CSC325', N'Computer Organization and Assembly Language', N'COAL', 8, 3, N'Advanced', NULL),
        (34, N'CSC331', N'Digital Image Processing', N'DIP', 8, 3, N'Advanced', NULL),
        (35, N'CSC334', N'Parallel and Distributed Computing', N'PDC', 8, 3, N'Advanced', NULL),
        (36, N'CSC336', N'Web Technologies', N'WT', 8, 3, N'Advanced', NULL),
        (37, N'CSC339', N'Data Communication and Computer Networks', N'DCCN', 8, 3, N'Advanced', NULL),
        (38, N'CSC347', N'Computational Intelligence', N'CI', 8, 3, N'Advanced', NULL),
        (39, N'CSC350', N'Topics in Software Engineering I', N'TSE1', 8, 3, N'Advanced', NULL),
        (40, N'CSC353', N'Computer Graphics', N'CG', 8, 3, N'Advanced', NULL),
        (41, N'CSC354', N'Machine Learning', N'ML', 8, 3, N'Advanced', NULL),
        (42, N'CSC356', N'Human Computer Interaction', N'HCI', 8, 3, N'Advanced', NULL),
        (43, N'CSC365', N'HCI and Computer Graphics', N'HCG', 8, 3, N'Advanced', NULL),
        (44, N'CSC371', N'Database Systems I', N'DBS1', 8, 4, N'Advanced', NULL),
        (45, N'CSC392', N'Software Design Methodologies', N'SDM', 8, 3, N'Advanced', NULL),
        (46, N'CSC432', N'Information Security', N'INS', 8, 3, N'Graduate', NULL),
        (47, N'CSC441', N'Compiler Construction', N'CC', 8, 3, N'Graduate', NULL),
        (48, N'CSC448', N'Data Visualization', N'DV', 8, 3, N'Graduate', NULL),
        (49, N'CSC455', N'Computer Vision', N'CV', 8, 3, N'Graduate', NULL),
        (50, N'CSC461', N'Introduction to Data Science', N'IDS', 8, 3, N'Graduate', NULL),
        (51, N'CSC462', N'Artificial Intelligence', N'AI', 8, 3, N'Graduate', NULL),
        (52, N'CSC475', N'Numerical Computing', N'NUMC', 8, 3, N'Graduate', NULL),
        (53, N'CSC479', N'Data Mining', N'DMIN', 8, 3, N'Graduate', NULL),
        (54, N'CSC495', N'Game Development', N'GD', 8, 3, N'Graduate', NULL),
        (55, N'CSC496', N'Data Warehousing and Data Mining', N'DWDM', 8, 3, N'Graduate', NULL),
        (56, N'CSC543', N'Formal Methods and Semantics', N'FMS', 8, 3, N'Graduate', NULL),
        (57, N'CSC573', N'Business Management Information Systems', N'BMIS', 8, 3, N'Graduate', NULL),
        (58, N'CSE291', N'Introduction to Software Engineering', N'ISE', 9, 3, N'Intermediate', NULL),
        (59, N'CSE302', N'Software Quality Engineering', N'SQE', 9, 3, N'Advanced', NULL),
        (60, N'CSE303', N'Software Design and Architecture', N'SDA', 9, 3, N'Advanced', NULL),
        (61, N'CSE304', N'Object Oriented Software Engineering', N'OOSE', 9, 3, N'Advanced', NULL),
        (62, N'CSE305', N'Software Requirement Engineering', N'SRE', 9, 3, N'Advanced', NULL),
        (63, N'CSE327', N'Software Re-Engineering', N'SREE', 9, 3, N'Advanced', NULL),
        (64, N'CSE330', N'E-Commerce', N'ECOM', 9, 3, N'Advanced', NULL),
        (65, N'CSE331', N'Software Engineering Economics', N'SEE', 9, 3, N'Advanced', NULL),
        (66, N'CSE356', N'Formal Methods', N'FM', 9, 3, N'Advanced', NULL),
        (67, N'CSE455', N'Software Testing', N'ST', 9, 3, N'Graduate', NULL),
        (68, N'CSE494', N'Software Project Management', N'SPM', 9, 3, N'Graduate', NULL),
        (69, N'ECO300', N'Engineering Economics', N'EECO', 10, 3, N'Advanced', NULL),
        (70, N'ECO501', N'Econometrics Theory and Applications', N'ETA', 10, 3, N'Graduate', NULL),
        (71, N'EEE121', N'Electrical Circuit Analysis I', N'ECA1', 11, 4, N'Introductory', NULL),
        (72, N'EEE222', N'Electric Circuits Analysis II', N'ECA2', 11, 4, N'Intermediate', NULL),
        (73, N'EEE231', N'Electronics I', N'EL1', 11, 3, N'Intermediate', NULL),
        (74, N'EEE232', N'Electronics II', N'EL2', 11, 3, N'Intermediate', NULL),
        (75, N'EEE240', N'Fundamentals of Digital Logic Design', N'FDLD', 11, 3, N'Intermediate', NULL),
        (76, N'EEE241', N'Digital Logic Design', N'DLD', 11, 3, N'Intermediate', NULL),
        (77, N'EEE251', N'Probability Methods in Engineering', N'PME', 11, 3, N'Intermediate', NULL),
        (78, N'EEE261', N'Electromagnetic Theory', N'EMT', 11, 3, N'Intermediate', NULL),
        (79, N'EEE281', N'Introduction to Power Engineering', N'IPE', 11, 3, N'Intermediate', NULL),
        (80, N'EEE324', N'Digital Signal Processing', N'DSP', 11, 3, N'Advanced', NULL),
        (81, N'EEE325', N'Control Systems', N'CSYS', 11, 3, N'Advanced', NULL),
        (82, N'EEE338', N'Power Electronics', N'PEL', 11, 3, N'Advanced', NULL),
        (83, N'EEE344', N'Digital System Design', N'DSD', 11, 3, N'Advanced', NULL),
        (84, N'EEE351', N'Principles of Communication Systems', N'PCS', 11, 3, N'Advanced', NULL),
        (85, N'EEE371', N'Electric Machines', N'ELM', 11, 3, N'Advanced', NULL),
        (86, N'EEE374', N'Electrical Measurements and Instrumentation', N'EMI', 11, 3, N'Advanced', NULL),
        (87, N'EEE375', N'Power Distribution and Utilization', N'PDU', 11, 3, N'Advanced', NULL),
        (88, N'EEE381', N'Power Transmission', N'PTR', 11, 3, N'Advanced', NULL),
        (89, N'EEE382', N'Power Generation', N'PG', 11, 3, N'Advanced', NULL),
        (90, N'EEE434', N'VLSI Design', N'VLD', 11, 3, N'Graduate', NULL),
        (91, N'EEE435', N'Industrial Electroncis', N'IEL', 11, 3, N'Graduate', NULL),
        (92, N'EEE440', N'Computer Architecture', N'CA', 11, 3, N'Graduate', NULL),
        (93, N'EEE447', N'Robotics', N'ROB', 11, 3, N'Graduate', NULL),
        (94, N'EEE488', N'Renewable and Alternate Energy Systems', N'RAES', 11, 3, N'Graduate', NULL),
        (95, N'ENV101', N'Fundamentals of Environment Science', N'FEC', 12, 3, N'Introductory', NULL),
        (96, N'EPE663', N'Renewable Energy Technologies', N'RET', 13, 3, N'Graduate', NULL),
        (97, N'FIN300', N'Financial Institution and Markets', N'FIM', 14, 3, N'Advanced', NULL),
        (98, N'FSN111', N'Introduction to Food Science and Nutrition', N'IFSN', 15, 3, N'Introductory', NULL),
        (99, N'FSN112', N'Introduction to Food Chemistry', N'IFC', 15, 3, N'Introductory', NULL),
        (100, N'FSN121', N'Food Safety and Security', N'FSS', 15, 3, N'Introductory', NULL),
        (101, N'FSN122', N'Principles of Human Nutrition', N'PHN', 15, 3, N'Introductory', NULL),
        (102, N'FSN123', N'Food Analysis', N'FAN', 15, 3, N'Introductory', NULL),
        (103, N'FSN232', N'Cereal Science', N'CERS', 15, 3, N'Intermediate', NULL),
        (104, N'FSN233', N'Techniques in Food Processing & Preservation', N'TFPP', 15, 3, N'Intermediate', NULL),
        (105, N'FSN241', N'Confectionery and Snack Foods', N'CSF', 15, 3, N'Intermediate', NULL),
        (106, N'FSN242', N'Processing of Fruits and Vegetables', N'PFV', 15, 3, N'Intermediate', NULL),
        (107, N'FSN354', N'Nutritional Quality Management', N'NQM', 15, 3, N'Advanced', NULL),
        (108, N'FSN355', N'Nutritional Requirements at Different Ages', N'NRDA', 15, 3, N'Advanced', NULL),
        (109, N'FSN361', N'Community Nutrition', N'COMN', 15, 3, N'Advanced', NULL),
        (110, N'FSN363', N'Sea Food Resources and Processing', N'SFRP', 15, 3, N'Advanced', NULL),
        (111, N'FSN364', N'Minerals and Vitamins', N'MVIT', 15, 3, N'Advanced', NULL),
        (112, N'FSN365', N'Nutritional Counselling', N'NUTC', 15, 3, N'Advanced', NULL),
        (113, N'FSN366', N'Global Food Issues', N'GFI', 15, 3, N'Advanced', NULL),
        (114, N'FSN472', N'Food Fermentation and Biotechnology', N'FFBT', 15, 3, N'Graduate', NULL),
        (115, N'HUM100', N'English Comprehension and Composition', N'ECC', 16, 3, N'Introductory', NULL),
        (116, N'HUM102', N'Report Writing Skills', N'RWS', 16, 3, N'Introductory', NULL),
        (117, N'HUM103', N'Communication Skills', N'COMS', 16, 3, N'Introductory', NULL),
        (118, N'HUM104', N'Functional English', N'FE', 16, 3, N'Introductory', NULL),
        (119, N'HUM106', N'Basic Linguisitcs', N'BL', 16, 3, N'Introductory', NULL),
        (120, N'HUM111', N'Pakistan Studies', N'PST', 16, 3, N'Introductory', NULL),
        (121, N'HUM112', N'Islamic Studies', N'IS', 16, 3, N'Introductory', NULL),
        (122, N'HUM113', N'Ideology and Constitution of Pakistan', N'ICP', 16, 3, N'Introductory', NULL),
        (123, N'HUM120', N'Expository Writing', N'EW', 16, 3, N'Introductory', NULL),
        (124, N'HUM121', N'Technical and Business Writing', N'TBW', 16, 3, N'Introductory', NULL),
        (125, N'HUM122', N'Fundamentals of Psychology', N'FPSY', 16, 3, N'Introductory', NULL),
        (126, N'HUM123', N'Fundamentals of Philosophy', N'FOP', 16, 3, N'Introductory', NULL),
        (127, N'HUM130', N'Fundamentals of Sociology', N'FSOC', 16, 3, N'Introductory', NULL),
        (128, N'HUM200', N'Business Communication Workshop', N'BCW', 16, 3, N'Intermediate', NULL),
        (129, N'HUM208', N'Civics and Community Engagement', N'CCE', 16, 3, N'Intermediate', NULL),
        (130, N'HUM220', N'Introduction to Psychology', N'IPSY', 16, 3, N'Intermediate', NULL),
        (131, N'HUM221', N'International Relations', N'IR', 16, 3, N'Intermediate', NULL),
        (132, N'HUM320', N'Introduction to Sociology', N'ISOC', 16, 3, N'Advanced', NULL),
        (133, N'HUM431', N'German', N'GER', 16, 3, N'Graduate', NULL),
        (134, N'LAW201', N'Business Law', N'BUSL', 17, 3, N'Intermediate', NULL),
        (135, N'LAW300', N'Corporate Law', N'CORL', 17, 3, N'Advanced', NULL),
        (136, N'MEE120', N'Thermodynamics I', N'TD1', 18, 3, N'Introductory', NULL),
        (137, N'MGT100', N'Introduction to Business', N'IBUS', 19, 3, N'Introductory', NULL),
        (138, N'MGT101', N'Introduction to Management', N'IM', 19, 3, N'Introductory', NULL),
        (139, N'MGT131', N'Financial Accounting', N'FINA', 19, 3, N'Introductory', NULL),
        (140, N'MGT132', N'Principles of Accounting', N'PAC', 19, 3, N'Introductory', NULL),
        (141, N'MGT162', N'Quantitative Analysis for Management II', N'QAM2', 19, 3, N'Introductory', NULL),
        (142, N'MGT171', N'Computing Technologies for Business', N'CTB', 19, 3, N'Introductory', NULL),
        (143, N'MGT173', N'Programming Language for Business Analytics', N'PLBA', 19, 4, N'Introductory', NULL),
        (144, N'MGT174', N'Business Data Analysis', N'BDA', 19, 3, N'Introductory', NULL),
        (145, N'MGT200', N'Management Practices', N'MPR', 19, 3, N'Intermediate', NULL),
        (146, N'MGT210', N'Fundamentals of Marketing', N'FMAR', 19, 3, N'Intermediate', NULL),
        (147, N'MGT231', N'Cost Accounting', N'CAC', 19, 3, N'Intermediate', NULL),
        (148, N'MGT232', N'Business Finance', N'BF', 19, 3, N'Intermediate', NULL),
        (149, N'MGT240', N'Statistics for Business Analytics', N'SBA', 19, 3, N'Intermediate', NULL),
        (150, N'MGT250', N'Introduction to Entrepreneurship', N'IENT', 19, 3, N'Intermediate', NULL),
        (151, N'MGT272', N'Advanced Mathematics for Business Analytics', N'AMBA', 19, 3, N'Intermediate', NULL),
        (152, N'MGT300', N'Organizational Behaviour', N'ORB', 19, 3, N'Advanced', NULL),
        (153, N'MGT301', N'Research Tools and Techniques', N'RTT', 19, 3, N'Advanced', NULL),
        (154, N'MGT315', N'Financial Reporting', N'FR', 19, 3, N'Advanced', NULL),
        (155, N'MGT330', N'Financial Management', N'FINM', 19, 3, N'Advanced', NULL),
        (156, N'MGT350', N'Human Resource Management', N'HRM', 19, 3, N'Advanced', NULL),
        (157, N'MGT362', N'Production and Operations Management', N'POM', 19, 3, N'Advanced', NULL),
        (158, N'MGT370', N'Auditing', N'AUD', 19, 3, N'Advanced', NULL),
        (159, N'MGT380', N'Global Business Management', N'GBM', 19, 3, N'Advanced', NULL),
        (160, N'MGT401', N'Corporate Governance', N'CORG', 19, 3, N'Graduate', NULL),
        (161, N'MGT403', N'Entrepreneurship', N'ENT', 19, 3, N'Graduate', NULL),
        (162, N'MGT407', N'Contemporary Issues in Management', N'CIM', 19, 3, N'Graduate', NULL),
        (163, N'MGT433', N'Financial Institutions', N'FINI', 19, 3, N'Graduate', NULL),
        (164, N'MGT461', N'Project Management', N'PM', 19, 3, N'Graduate', NULL),
        (165, N'MGT501', N'Strategic Management', N'STM', 19, 3, N'Graduate', NULL),
        (166, N'MGT502', N'Accounting Information System', N'AIS', 19, 3, N'Graduate', NULL),
        (167, N'MGT513', N'New Product Development', N'NPD', 19, 3, N'Graduate', NULL),
        (168, N'MGT516', N'Service Marketing', N'SERM', 19, 3, N'Graduate', NULL),
        (169, N'MGT519', N'Strategic Marketing', N'SMAR', 19, 3, N'Graduate', NULL),
        (170, N'MGT534', N'Credit Management', N'CRM', 19, 3, N'Graduate', NULL),
        (171, N'MGT535', N'Corporate Finance', N'CORF', 19, 3, N'Graduate', NULL),
        (172, N'MGT538', N'Business Taxation', N'BT', 19, 3, N'Graduate', NULL),
        (173, N'MGT540', N'Seminar in Finance', N'SFIN', 19, 3, N'Graduate', NULL),
        (174, N'MGT551', N'Human Resource Development', N'HRD', 19, 3, N'Graduate', NULL),
        (175, N'MGT552', N'Compensation Management', N'CM', 19, 3, N'Graduate', NULL),
        (176, N'MGT555', N'Performance and Career Management', N'PCM', 19, 3, N'Graduate', NULL),
        (177, N'MGT582', N'International Financial Management', N'IFM', 19, 3, N'Graduate', NULL),
        (178, N'MGT621', N'Management Accounting and Control', N'MAC', 19, 3, N'Graduate', NULL),
        (179, N'MGT785', N'Organizational Behavior and Leadership', N'OBL', 19, 3, N'Graduate', NULL),
        (180, N'MGT789', N'Legal and Regulatory Framework for Business', N'LRFB', 19, 3, N'Graduate', NULL),
        (181, N'MKT776', N'Marketing in Service Sector', N'MSS', 20, 3, N'Graduate', NULL),
        (182, N'MTH091', N'Pre-Calculus I', N'PC1', 21, 4, N'Introductory', NULL),
        (183, N'MTH092', N'Pre-Calculus II', N'PC2', 21, 4, N'Introductory', NULL),
        (184, N'MTH100', N'Mathematics I', N'MATH1', 21, 3, N'Introductory', NULL),
        (185, N'MTH101', N'Calculus I', N'CAL1', 21, 4, N'Introductory', NULL),
        (186, N'MTH102', N'Calculus II', N'CAL2', 21, 4, N'Introductory', NULL),
        (187, N'MTH103', N'Exploring Quantitative Skills', N'EQS', 21, 3, N'Introductory', NULL),
        (188, N'MTH104', N'Calculus and Analytic Geometry', N'CAG', 21, 4, N'Introductory', NULL),
        (189, N'MTH105', N'Multivariable Calculus', N'MVC', 21, 4, N'Introductory', NULL),
        (190, N'MTH108', N'Business Mathematics I', N'BM1', 21, 3, N'Introductory', NULL),
        (191, N'MTH114', N'Tools for Quantitative Reasoning', N'TQR', 21, 3, N'Introductory', NULL),
        (192, N'MTH161', N'Introduction to Statistics', N'IST', 21, 3, N'Introductory', NULL),
        (193, N'MTH211', N'Discrete Mathematics', N'DM', 21, 3, N'Intermediate', NULL),
        (194, N'MTH231', N'Linear Algebra', N'LA', 21, 3, N'Intermediate', NULL),
        (195, N'MTH241', N'Ordinary Differential Equations', N'ODEQ', 21, 3, N'Intermediate', NULL),
        (196, N'MTH242', N'Differential Equations', N'DEQ', 21, 3, N'Intermediate', NULL),
        (197, N'MTH251', N'Set Topology', N'STOP', 21, 3, N'Intermediate', NULL),
        (198, N'MTH262', N'Statistics and Probability Theory', N'SPT', 21, 3, N'Intermediate', NULL),
        (199, N'MTH264', N'Statistical Inference', N'SI', 21, 3, N'Intermediate', NULL),
        (200, N'MTH282', N'Tensor Analysis', N'TAN', 21, 3, N'Intermediate', NULL);
    INSERT INTO dbo.[courses] ([course_id], [course_code], [course_title], [acronym], [dept_id], [credit_hours], [course_level], [prerequisite_course_id]) VALUES
        (201, N'MTH321', N'Real Analysis I', N'RA1', 21, 3, N'Advanced', NULL),
        (202, N'MTH324', N'Complex Analysis', N'COMA', 21, 3, N'Advanced', NULL),
        (203, N'MTH343', N'Partial Differential Equations', N'PDEQ', 21, 3, N'Advanced', NULL),
        (204, N'MTH375', N'Numerical Computation', N'NCOM', 21, 3, N'Advanced', NULL),
        (205, N'MTH467', N'Operations Research', N'OR', 21, 3, N'Graduate', NULL),
        (206, N'PHM101', N'Pharmaceutical Chemistry I', N'PCH1', 22, 3, N'Introductory', NULL),
        (207, N'PHM109', N'Pharmaceutics I', N'PHAR1', 22, 3, N'Introductory', NULL),
        (208, N'PHM113', N'Physiology A', N'PHA', 22, 3, N'Introductory', NULL),
        (209, N'PHY120', N'Electricity, Magnetism and Optics', N'EMO', 23, 3, N'Introductory', NULL),
        (210, N'PHY121', N'Applied Physics for Engineers', N'APE', 23, 4, N'Introductory', NULL),
        (211, N'PHY124', N'Applied Physics', N'AP', 23, 4, N'Introductory', NULL),
        (212, N'PHY220', N'Electric and Magnetic Field', N'EMF', 23, 3, N'Intermediate', NULL),
        (213, N'PHY221', N'Circuit Theory', N'CT', 23, 4, N'Intermediate', NULL),
        (214, N'PHY226', N'Electromagnetic Theory I', N'EMT1', 23, 3, N'Intermediate', NULL),
        (215, N'PHY229', N'Modern Physics', N'MPHY', 23, 4, N'Intermediate', NULL),
        (216, N'PHY234', N'Electronics', N'EL', 23, 3, N'Intermediate', NULL),
        (217, N'PHY264', N'Mathematical Methods in Physics', N'MMP', 23, 4, N'Intermediate', NULL),
        (218, N'PHY341', N'Relativity', N'REL', 23, 3, N'Advanced', NULL),
        (219, N'PHY343', N'Quantum Mechanics II', N'QM2', 23, 3, N'Advanced', NULL),
        (220, N'PHY350', N'Solid State Physics II', N'SSP2', 23, 4, N'Advanced', NULL),
        (221, N'PHY369', N'Optics', N'OPT', 23, 3, N'Advanced', NULL),
        (222, N'PHY433', N'Nuclear Physics', N'NPHY', 23, 4, N'Graduate', NULL),
        (223, N'PHY451', N'Semiconductor Devices', N'SCD', 23, 3, N'Graduate', NULL),
        (224, N'PHY462', N'Introduction to Nanoscience and Technology', N'INST', 23, 3, N'Graduate', NULL),
        (225, N'PHY467', N'Statistical Physics II', N'SP2', 23, 4, N'Graduate', NULL),
        (226, N'PHY503', N'Mathematical and Computational Methods in Physics', N'MCMP', 23, 4, N'Graduate', NULL),
        (227, N'PHY609', N'Advanced Electromagnetic Fields and Waves', N'AEFW', 23, 3, N'Graduate', NULL),
        (228, N'PSY203', N'Introduction to Psychopharmacology', N'IPP', 24, 3, N'Intermediate', NULL),
        (229, N'PSY204', N'Experimental Psychology', N'EPSY', 24, 3, N'Intermediate', NULL),
        (230, N'PSY209', N'Social Psychology', N'SPSY', 24, 3, N'Intermediate', NULL),
        (231, N'PSY210', N'Personality Theories I', N'PT1', 24, 3, N'Intermediate', NULL),
        (232, N'PSY211', N'Personality Theories II', N'PT2', 24, 3, N'Intermediate', NULL),
        (233, N'PSY312', N'Mental Health and Psychopathology I', N'MHP1', 24, 3, N'Advanced', NULL),
        (234, N'PSY313', N'Psychological Testing I', N'PSYT1', 24, 3, N'Advanced', NULL),
        (235, N'PSY330', N'Research Methods I', N'RM1', 24, 3, N'Advanced', NULL),
        (236, N'PSY331', N'Elementary Statistics', N'ES', 24, 3, N'Advanced', NULL),
        (237, N'SED304', N'Design Patterns', N'DPAT', 25, 3, N'Advanced', NULL),
        (238, N'STA233', N'Sampling and Sampling Distributions', N'SSD', 26, 3, N'Intermediate', NULL),
        (239, N'STA242', N'Mathematical Tools for Statistics', N'MTS', 26, 3, N'Intermediate', NULL),
        (240, N'STA322', N'Probability and Probability Distribution', N'PPD', 26, 3, N'Advanced', NULL),
        (241, N'STA351', N'Computing Statistics I', N'CST1', 26, 3, N'Advanced', NULL);
    SET IDENTITY_INSERT dbo.[courses] OFF;
END
GO

-- Seed dbo.instructors (452 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[instructors])
BEGIN
    SET IDENTITY_INSERT dbo.[instructors] ON;
    INSERT INTO dbo.[instructors] ([instructor_id], [honorific], [full_name], [clean_name], [primary_campus_id], [dept_id], [designation], [email], [supervisor_id]) VALUES
        (1, N'Dr.', N'Dr. Aamer Bilal', N'Aamer Bilal', 4, 11, N'Assistant Professor', N'aamer.bilal@example.edu.pk', NULL),
        (2, N'Dr.', N'Dr. Aamir Razaq', N'Aamir Razaq', 4, 23, N'Assistant Professor', N'aamir.razaq@example.edu.pk', NULL),
        (3, N'Dr.', N'Dr. Aamir Sanaullah', N'Aamir Sanaullah', 4, 21, N'Assistant Professor', N'aamir.sanaullah@example.edu.pk', NULL),
        (4, N'Dr.', N'Dr. Aasia Nusrat', N'Aasia Nusrat', 4, 16, N'Assistant Professor', N'aasia.nusrat@example.edu.pk', NULL),
        (5, N'Dr.', N'Dr. Aasim Qureshi', N'Aasim Qureshi', 4, 8, N'Assistant Professor', N'aasim.qureshi@example.edu.pk', NULL),
        (6, N'Dr.', N'Dr. Abbas Javed', N'Abbas Javed', 4, 7, N'Assistant Professor', N'abbas.javed@example.edu.pk', NULL),
        (7, N'Dr.', N'Dr. Abdul Farooq', N'Abdul Farooq', 4, 10, N'Assistant Professor', N'abdul.farooq@example.edu.pk', NULL),
        (8, N'Dr.', N'Dr. Abrar Hussain', N'Abrar Hussain', 5, 15, N'Assistant Professor', N'abrar.hussain@example.edu.pk', NULL),
        (9, N'Dr.', N'Dr. Adnan Ahmad', N'Adnan Ahmad', 4, 8, N'Assistant Professor', N'adnan.ahmad@example.edu.pk', NULL),
        (10, N'Dr.', N'Dr. Adnan Jahangir', N'Adnan Jahangir', 7, 21, N'Assistant Professor', N'adnan.jahangir@example.edu.pk', NULL),
        (11, N'Dr.', N'Dr. Adnan Tahir', N'Adnan Tahir', 5, 15, N'Assistant Professor', N'adnan.tahir@example.edu.pk', NULL),
        (12, N'Dr.', N'Dr. Afshan Kanwal', N'Afshan Kanwal', 4, 21, N'Assistant Professor', N'afshan.kanwal@example.edu.pk', NULL),
        (13, N'Dr.', N'Dr. Afshan Noureen', N'Afshan Noureen', 4, 16, N'Assistant Professor', N'afshan.noureen@example.edu.pk', NULL),
        (14, N'Dr.', N'Dr. Afsheen Masood', N'Afsheen Masood', 4, 16, N'Assistant Professor', N'afsheen.masood@example.edu.pk', NULL),
        (15, N'Dr.', N'Dr. Aftab Naqvi', N'Aftab Naqvi', 5, 11, N'Assistant Professor', N'aftab.naqvi@example.edu.pk', NULL),
        (16, N'Dr.', N'Dr. Ajmal Khan', N'Ajmal Khan', 4, 23, N'Assistant Professor', N'ajmal.khan@example.edu.pk', NULL),
        (17, N'Dr.', N'Dr. Ali Usman', N'Ali Usman', 7, 18, N'Assistant Professor', N'ali.usman@example.edu.pk', NULL),
        (18, N'Dr.', N'Dr. Allah Bux Sargana', N'Allah Bux Sargana', 4, 8, N'Assistant Professor', N'allah.bux.sargana@example.edu.pk', NULL),
        (19, N'Dr.', N'Dr. Ambreen Sarwar', N'Ambreen Sarwar', 4, 21, N'Assistant Professor', N'ambreen.sarwar@example.edu.pk', NULL),
        (20, N'Dr.', N'Dr. Amjad Ali', N'Amjad Ali', 4, 8, N'Assistant Professor', N'amjad.ali@example.edu.pk', NULL),
        (21, N'Dr.', N'Dr. Ammar Abid', N'Ammar Abid', 4, 19, N'Assistant Professor', N'ammar.abid@example.edu.pk', NULL),
        (22, N'Dr.', N'Dr. Ammar Rauf', N'Ammar Rauf', 5, 21, N'Assistant Professor', N'ammar.rauf@example.edu.pk', NULL),
        (23, N'Dr.', N'Dr. Aqeel Ahmad', N'Aqeel Ahmad', 4, 21, N'Assistant Professor', N'aqeel.ahmad@example.edu.pk', NULL),
        (24, N'Dr.', N'Dr. Aqeel Imran', N'Aqeel Imran', 4, 22, N'Assistant Professor', N'aqeel.imran@example.edu.pk', NULL),
        (25, N'Dr.', N'Dr. Arsla Khan', N'Arsla Khan', 4, 7, N'Assistant Professor', N'arsla.khan@example.edu.pk', NULL),
        (26, N'Dr.', N'Dr. Ashfaq Ahmad', N'Ashfaq Ahmad', 4, 8, N'Assistant Professor', N'ashfaq.ahmad@example.edu.pk', NULL),
        (27, N'Dr.', N'Dr. Asim Ali', N'Asim Ali', 4, 11, N'Assistant Professor', N'asim.ali@example.edu.pk', NULL),
        (28, N'Dr.', N'Dr. Asim Mehmood', N'Asim Mehmood', 4, 15, N'Assistant Professor', N'asim.mehmood@example.edu.pk', NULL),
        (29, N'Dr.', N'Dr. Asma', N'Asma', 4, 21, N'Assistant Professor', N'asma@example.edu.pk', NULL),
        (30, N'Dr.', N'Dr. Asma Imran', N'Asma Imran', 4, 19, N'Assistant Professor', N'asma.imran@example.edu.pk', NULL),
        (31, N'Dr.', N'Dr. Asma Iqrar Ali', N'Asma Iqrar Ali', 5, 21, N'Assistant Professor', N'asma.iqrar.ali@example.edu.pk', NULL),
        (32, N'Dr.', N'Dr. Atif Ali', N'Atif Ali', 4, 1, N'Assistant Professor', N'atif.ali@example.edu.pk', NULL),
        (33, N'Dr.', N'Dr. Atif Saeed', N'Atif Saeed', 4, 8, N'Assistant Professor', N'atif.saeed@example.edu.pk', NULL),
        (34, N'Dr.', N'Dr. Atifa Athar', N'Atifa Athar', 4, 8, N'Assistant Professor', N'atifa.athar@example.edu.pk', NULL),
        (35, N'Dr.', N'Dr. Atiq-ur-Rehman', N'Atiq-ur-Rehman', 4, 21, N'Assistant Professor', N'atiq.ur.rehman@example.edu.pk', NULL),
        (36, N'Dr.', N'Dr. Ayesha Sohail', N'Ayesha Sohail', 4, 21, N'Assistant Professor', N'ayesha.sohail@example.edu.pk', NULL),
        (37, N'Dr.', N'Dr. Azam Zaka', N'Azam Zaka', 4, 21, N'Assistant Professor', N'azam.zaka@example.edu.pk', NULL),
        (38, N'Dr.', N'Dr. Basit Raza', N'Basit Raza', 3, 8, N'Assistant Professor', N'basit.raza@example.edu.pk', NULL),
        (39, N'Dr.', N'Dr. Faisal Ahmed', N'Faisal Ahmed', 4, 6, N'Assistant Professor', N'faisal.ahmed@example.edu.pk', NULL),
        (40, N'Dr.', N'Dr. Fakhar Mustafa', N'Fakhar Mustafa', 5, 21, N'Assistant Professor', N'fakhar.mustafa@example.edu.pk', NULL),
        (41, N'Dr.', N'Dr. Fariha Rehman', N'Fariha Rehman', 4, 10, N'Assistant Professor', N'fariha.rehman@example.edu.pk', NULL),
        (42, N'Dr.', N'Dr. Farooq Ahmad', N'Farooq Ahmad', 4, 9, N'Assistant Professor', N'farooq.ahmad@example.edu.pk', NULL),
        (43, N'Dr.', N'Dr. Farrukh Jamil', N'Farrukh Jamil', 5, 15, N'Assistant Professor', N'farrukh.jamil@example.edu.pk', NULL),
        (44, N'Dr.', N'Dr. Farrukh Zeshan', N'Farrukh Zeshan', 4, 8, N'Assistant Professor', N'farrukh.zeshan@example.edu.pk', NULL),
        (45, N'Dr.', N'Dr. Fatima Sabir', N'Fatima Sabir', 4, 8, N'Assistant Professor', N'fatima.sabir@example.edu.pk', NULL),
        (46, N'Dr.', N'Dr. Ghulam Farid', N'Ghulam Farid', 4, 21, N'Assistant Professor', N'ghulam.farid@example.edu.pk', NULL),
        (47, N'Dr.', N'Dr. Ghulam Hussain', N'Ghulam Hussain', 4, 19, N'Assistant Professor', N'ghulam.hussain@example.edu.pk', NULL),
        (48, N'Dr.', N'Dr. Ghulam Rasool', N'Ghulam Rasool', 4, 9, N'Assistant Professor', N'ghulam.rasool@example.edu.pk', NULL),
        (49, N'Dr.', N'Dr. Hafiz Afzal', N'Hafiz Afzal', 4, 21, N'Assistant Professor', N'hafiz.afzal@example.edu.pk', NULL),
        (50, N'Dr.', N'Dr. Hafiz M Arshad', N'Hafiz M Arshad', 5, 19, N'Assistant Professor', N'hafiz.m.arshad@example.edu.pk', NULL),
        (51, N'Dr.', N'Dr. Hafiz Obaid-Ullah', N'Hafiz Obaid-Ullah', 7, 21, N'Assistant Professor', N'hafiz.obaid.ullah@example.edu.pk', NULL),
        (52, N'Dr.', N'Dr. Hameedullah', N'Hameedullah', 5, 8, N'Assistant Professor', N'hameedullah@example.edu.pk', NULL),
        (53, N'Dr.', N'Dr. Hamid Turab', N'Hamid Turab', 4, 8, N'Assistant Professor', N'hamid.turab@example.edu.pk', NULL),
        (54, N'Dr.', N'Dr. Hammad Aziz', N'Hammad Aziz', 4, 23, N'Assistant Professor', N'hammad.aziz@example.edu.pk', NULL),
        (55, N'Dr.', N'Dr. Hasan Jamal', N'Hasan Jamal', 4, 8, N'Assistant Professor', N'hasan.jamal@example.edu.pk', NULL),
        (56, N'Dr.', N'Dr. Hasan Riaz', N'Hasan Riaz', 5, 15, N'Assistant Professor', N'hasan.riaz@example.edu.pk', NULL),
        (57, N'Dr.', N'Dr. Iffat Khalid', N'Iffat Khalid', 4, 16, N'Assistant Professor', N'iffat.khalid@example.edu.pk', NULL),
        (58, N'Dr.', N'Dr. Ijaz Ali', N'Ijaz Ali', 4, 21, N'Assistant Professor', N'ijaz.ali@example.edu.pk', NULL),
        (59, N'Dr.', N'Dr. Ikramullah', N'Ikramullah', 4, 8, N'Assistant Professor', N'ikramullah@example.edu.pk', NULL),
        (60, N'Dr.', N'Dr. Imran Ahmed', N'Imran Ahmed', 4, 21, N'Assistant Professor', N'imran.ahmed@example.edu.pk', NULL),
        (61, N'Dr.', N'Dr. Imran Nazir', N'Imran Nazir', 4, 22, N'Assistant Professor', N'imran.nazir@example.edu.pk', NULL),
        (62, N'Dr.', N'Dr. Jamal Hussain', N'Jamal Hussain', 7, 8, N'Assistant Professor', N'jamal.hussain@example.edu.pk', NULL),
        (63, N'Dr.', N'Dr. Javed Ferzund', N'Javed Ferzund', 5, 8, N'Assistant Professor', N'javed.ferzund@example.edu.pk', NULL),
        (64, N'Dr.', N'Dr. Jawad Shafi', N'Jawad Shafi', 4, 8, N'Assistant Professor', N'jawad.shafi@example.edu.pk', NULL),
        (65, N'Dr.', N'Dr. Jehangir Arshad', N'Jehangir Arshad', 4, 11, N'Assistant Professor', N'jehangir.arshad@example.edu.pk', NULL),
        (66, N'Dr.', N'Dr. Junaid Amjad', N'Junaid Amjad', 4, 23, N'Assistant Professor', N'junaid.amjad@example.edu.pk', NULL),
        (67, N'Dr.', N'Dr. Kashif Ayyub', N'Kashif Ayyub', 7, 8, N'Assistant Professor', N'kashif.ayyub@example.edu.pk', NULL),
        (68, N'Dr.', N'Dr. Kashif Nazar', N'Kashif Nazar', 4, 21, N'Assistant Professor', N'kashif.nazar@example.edu.pk', NULL),
        (69, N'Dr.', N'Dr. Kashif Tufail', N'Kashif Tufail', 4, 23, N'Assistant Professor', N'kashif.tufail@example.edu.pk', NULL),
        (70, N'Dr.', N'Dr. Khurram Ali', N'Khurram Ali', 4, 11, N'Assistant Professor', N'khurram.ali@example.edu.pk', NULL),
        (71, N'Dr.', N'Dr. Khurram Zaidi', N'Khurram Zaidi', 4, 11, N'Assistant Professor', N'khurram.zaidi@example.edu.pk', NULL),
        (72, N'Dr.', N'Dr. M Abuzar', N'M Abuzar', 5, 8, N'Assistant Professor', N'm.abuzar@example.edu.pk', NULL),
        (73, N'Dr.', N'Dr. M Ajmal Khan', N'M Ajmal Khan', 4, 23, N'Assistant Professor', N'm.ajmal.khan@example.edu.pk', NULL),
        (74, N'Dr.', N'Dr. M Aksam', N'M Aksam', 4, 8, N'Assistant Professor', N'm.aksam@example.edu.pk', NULL),
        (75, N'Dr.', N'Dr. M Amir', N'M Amir', 4, 19, N'Assistant Professor', N'm.amir@example.edu.pk', NULL),
        (76, N'Dr.', N'Dr. M Azhar', N'M Azhar', 5, 15, N'Assistant Professor', N'm.azhar@example.edu.pk', NULL),
        (77, N'Dr.', N'Dr. M Bilal', N'M Bilal', 4, 21, N'Assistant Professor', N'm.bilal@example.edu.pk', NULL),
        (78, N'Dr.', N'Dr. M Fahad Javaid', N'M Fahad Javaid', 4, 19, N'Assistant Professor', N'm.fahad.javaid@example.edu.pk', NULL),
        (79, N'Dr.', N'Dr. M Habib', N'M Habib', 4, 23, N'Assistant Professor', N'm.habib@example.edu.pk', NULL),
        (80, N'Dr.', N'Dr. M Ibrahim', N'M Ibrahim', 5, 15, N'Assistant Professor', N'm.ibrahim@example.edu.pk', NULL),
        (81, N'Dr.', N'Dr. M Idrees', N'M Idrees', 4, 23, N'Assistant Professor', N'm.idrees@example.edu.pk', NULL),
        (82, N'Dr.', N'Dr. M Ihtisham', N'M Ihtisham', 4, 22, N'Assistant Professor', N'm.ihtisham@example.edu.pk', NULL),
        (83, N'Dr.', N'Dr. M Imran', N'M Imran', 4, 23, N'Assistant Professor', N'm.imran@example.edu.pk', NULL),
        (84, N'Dr.', N'Dr. M Ismail', N'M Ismail', 4, 21, N'Assistant Professor', N'm.ismail@example.edu.pk', NULL),
        (85, N'Dr.', N'Dr. M Kamran', N'M Kamran', 4, 21, N'Assistant Professor', N'm.kamran@example.edu.pk', NULL),
        (86, N'Dr.', N'Dr. M Nadeem', N'M Nadeem', 5, 15, N'Assistant Professor', N'm.nadeem@example.edu.pk', NULL),
        (87, N'Dr.', N'Dr. M Nadeem Rafiq', N'M Nadeem Rafiq', 4, 11, N'Assistant Professor', N'm.nadeem.rafiq@example.edu.pk', NULL),
        (88, N'Dr.', N'Dr. M Naeem Awais', N'M Naeem Awais', 3, 7, N'Assistant Professor', N'm.naeem.awais@example.edu.pk', NULL),
        (89, N'Dr.', N'Dr. M Noor-ul-Amin', N'M Noor-ul-Amin', 4, 21, N'Assistant Professor', N'm.noor.ul.amin@example.edu.pk', NULL),
        (90, N'Dr.', N'Dr. M Omar', N'M Omar', 5, 21, N'Assistant Professor', N'm.omar@example.edu.pk', NULL),
        (91, N'Dr.', N'Dr. M Rafiullah', N'M Rafiullah', 4, 8, N'Assistant Professor', N'm.rafiullah@example.edu.pk', NULL),
        (92, N'Dr.', N'Dr. M Raza', N'M Raza', 5, 21, N'Assistant Professor', N'm.raza@example.edu.pk', NULL),
        (93, N'Dr.', N'Dr. M Sharjeel', N'M Sharjeel', 4, 8, N'Assistant Professor', N'm.sharjeel@example.edu.pk', NULL),
        (94, N'Dr.', N'Dr. M Shaukat', N'M Shaukat', 4, 8, N'Assistant Professor', N'm.shaukat@example.edu.pk', NULL),
        (95, N'Dr.', N'Dr. M Shoaib', N'M Shoaib', 5, 8, N'Assistant Professor', N'm.shoaib@example.edu.pk', NULL),
        (96, N'Dr.', N'Dr. M Tahir', N'M Tahir', 4, 19, N'Assistant Professor', N'm.tahir@example.edu.pk', NULL),
        (97, N'Dr.', N'Dr. M Tayyab', N'M Tayyab', 4, 8, N'Assistant Professor', N'm.tayyab@example.edu.pk', NULL),
        (98, N'Dr.', N'Dr. M Usman', N'M Usman', 4, 19, N'Assistant Professor', N'm.usman@example.edu.pk', NULL),
        (99, N'Dr.', N'Dr. M Yaqoob', N'M Yaqoob', 4, 11, N'Assistant Professor', N'm.yaqoob@example.edu.pk', NULL),
        (100, N'Dr.', N'Dr. M Yasir Rafique', N'M Yasir Rafique', 4, 23, N'Assistant Professor', N'm.yasir.rafique@example.edu.pk', NULL),
        (101, N'Dr.', N'Dr. M Younas', N'M Younas', 4, 21, N'Assistant Professor', N'm.younas@example.edu.pk', NULL),
        (102, N'Dr.', N'Dr. M Yousaf', N'M Yousaf', 4, 21, N'Assistant Professor', N'm.yousaf@example.edu.pk', NULL),
        (103, N'Dr.', N'Dr. Maaz', N'Maaz', 7, 8, N'Assistant Professor', N'maaz@example.edu.pk', NULL),
        (104, N'Dr.', N'Dr. Madiha Khalid', N'Madiha Khalid', 4, 21, N'Assistant Professor', N'madiha.khalid@example.edu.pk', NULL),
        (105, N'Dr.', N'Dr. Madiha Qayyum', N'Madiha Qayyum', 4, 21, N'Assistant Professor', N'madiha.qayyum@example.edu.pk', NULL),
        (106, N'Dr.', N'Dr. Manzoor Ahmad', N'Manzoor Ahmad', 4, 21, N'Assistant Professor', N'manzoor.ahmad@example.edu.pk', NULL),
        (107, N'Dr.', N'Dr. Maqsood Ahmad', N'Maqsood Ahmad', 4, 21, N'Assistant Professor', N'maqsood.ahmad@example.edu.pk', NULL),
        (108, N'Dr.', N'Dr. Masood Ahmad', N'Masood Ahmad', 4, 11, N'Assistant Professor', N'masood.ahmad@example.edu.pk', NULL),
        (109, N'Dr.', N'Dr. Mirza Ahmed', N'Mirza Ahmed', 5, 15, N'Assistant Professor', N'mirza.ahmed@example.edu.pk', NULL),
        (110, N'Dr.', N'Dr. Mirza Tariq', N'Mirza Tariq', 4, 11, N'Assistant Professor', N'mirza.tariq@example.edu.pk', NULL),
        (111, N'Dr.', N'Dr. Mujtaba Jaffery', N'Mujtaba Jaffery', 4, 11, N'Assistant Professor', N'mujtaba.jaffery@example.edu.pk', NULL),
        (112, N'Dr.', N'Dr. Mukhtar Ahmad', N'Mukhtar Ahmad', 4, 23, N'Assistant Professor', N'mukhtar.ahmad@example.edu.pk', NULL),
        (113, N'Dr.', N'Dr. Nadeem-ur-Rehman', N'Nadeem-ur-Rehman', 4, 19, N'Assistant Professor', N'nadeem.ur.rehman@example.edu.pk', NULL),
        (114, N'Dr.', N'Dr. Nadir Idrees', N'Nadir Idrees', 4, 19, N'Assistant Professor', N'nadir.idrees@example.edu.pk', NULL),
        (115, N'Dr.', N'Dr. Naeem Shehzad', N'Naeem Shehzad', 4, 11, N'Assistant Professor', N'naeem.shehzad@example.edu.pk', NULL),
        (116, N'Dr.', N'Dr. Naima Amin', N'Naima Amin', 4, 23, N'Assistant Professor', N'naima.amin@example.edu.pk', NULL),
        (117, N'Dr.', N'Dr. Najma Abdul Rehman', N'Najma Abdul Rehman', 5, 21, N'Assistant Professor', N'najma.abdul.rehman@example.edu.pk', NULL),
        (118, N'Dr.', N'Dr. Nauman Ahmad', N'Nauman Ahmad', 4, 19, N'Assistant Professor', N'nauman.ahmad@example.edu.pk', NULL),
        (119, N'Dr.', N'Dr. Nauman Bashir', N'Nauman Bashir', 4, 21, N'Assistant Professor', N'nauman.bashir@example.edu.pk', NULL),
        (120, N'Dr.', N'Dr. Nayyar Iqbal', N'Nayyar Iqbal', 4, 21, N'Assistant Professor', N'nayyar.iqbal@example.edu.pk', NULL),
        (121, N'Dr.', N'Dr. Nosheen Aklbar', N'Nosheen Aklbar', 4, 23, N'Assistant Professor', N'nosheen.aklbar@example.edu.pk', NULL),
        (122, N'Dr.', N'Dr. Qudsia Yousafi', N'Qudsia Yousafi', 5, 15, N'Assistant Professor', N'qudsia.yousafi@example.edu.pk', NULL),
        (123, N'Dr.', N'Dr. Rahib Ali', N'Rahib Ali', 5, 19, N'Assistant Professor', N'rahib.ali@example.edu.pk', NULL),
        (124, N'Dr.', N'Dr. Rai Zahoor', N'Rai Zahoor', 4, 16, N'Assistant Professor', N'rai.zahoor@example.edu.pk', NULL),
        (125, N'Dr.', N'Dr. Rao Adeel', N'Rao Adeel', 4, 8, N'Assistant Professor', N'rao.adeel@example.edu.pk', NULL),
        (126, N'Dr.', N'Dr. Rida Irfan', N'Rida Irfan', 5, 21, N'Assistant Professor', N'rida.irfan@example.edu.pk', NULL),
        (127, N'Dr.', N'Dr. Riffat Jabeen', N'Riffat Jabeen', 4, 21, N'Assistant Professor', N'riffat.jabeen@example.edu.pk', NULL),
        (128, N'Dr.', N'Dr. Rimsha Anam', N'Rimsha Anam', 4, 8, N'Assistant Professor', N'rimsha.anam@example.edu.pk', NULL),
        (129, N'Dr.', N'Dr. Sabeehuddin Hasan', N'Sabeehuddin Hasan', 4, 19, N'Assistant Professor', N'sabeehuddin.hasan@example.edu.pk', NULL),
        (130, N'Dr.', N'Dr. Sabir Ali Shehzad', N'Sabir Ali Shehzad', 5, 21, N'Assistant Professor', N'sabir.ali.shehzad@example.edu.pk', NULL),
        (131, N'Dr.', N'Dr. Sadia Arshad', N'Sadia Arshad', 4, 8, N'Assistant Professor', N'sadia.arshad@example.edu.pk', NULL),
        (132, N'Dr.', N'Dr. Sadia Khalid', N'Sadia Khalid', 4, 21, N'Assistant Professor', N'sadia.khalid@example.edu.pk', NULL),
        (133, N'Dr.', N'Dr. Saeed-ur-Rehman', N'Saeed-ur-Rehman', 7, 8, N'Assistant Professor', N'saeed.ur.rehman@example.edu.pk', NULL),
        (134, N'Dr.', N'Dr. Saif-ur-Rehman', N'Saif-ur-Rehman', 4, 23, N'Assistant Professor', N'saif.ur.rehman@example.edu.pk', NULL),
        (135, N'Dr.', N'Dr. Saira Aslam', N'Saira Aslam', 4, 8, N'Assistant Professor', N'saira.aslam@example.edu.pk', NULL),
        (136, N'Dr.', N'Dr. Sajid Nazir', N'Sajid Nazir', 4, 19, N'Assistant Professor', N'sajid.nazir@example.edu.pk', NULL),
        (137, N'Dr.', N'Dr. Saleem Akhtar', N'Saleem Akhtar', 4, 7, N'Assistant Professor', N'saleem.akhtar@example.edu.pk', NULL),
        (138, N'Dr.', N'Dr. Saleha Masood', N'Saleha Masood', 7, 8, N'Assistant Professor', N'saleha.masood@example.edu.pk', NULL),
        (139, N'Dr.', N'Dr. Saman Chaudhry', N'Saman Chaudhry', 4, 24, N'Assistant Professor', N'saman.chaudhry@example.edu.pk', NULL),
        (140, N'Dr.', N'Dr. Samia Aslam', N'Samia Aslam', 4, 23, N'Assistant Professor', N'samia.aslam@example.edu.pk', NULL),
        (141, N'Dr.', N'Dr. Sana Javed', N'Sana Javed', 4, 21, N'Assistant Professor', N'sana.javed@example.edu.pk', NULL),
        (142, N'Dr.', N'Dr. Sana Maqbool', N'Sana Maqbool', 4, 8, N'Assistant Professor', N'sana.maqbool@example.edu.pk', NULL),
        (143, N'Dr.', N'Dr. Sara Khan', N'Sara Khan', 4, 16, N'Assistant Professor', N'sara.khan@example.edu.pk', NULL),
        (144, N'Dr.', N'Dr. Shahbaz Akhtar', N'Shahbaz Akhtar', 4, 8, N'Assistant Professor', N'shahbaz.akhtar@example.edu.pk', NULL),
        (145, N'Dr.', N'Dr. Shaheen Akhter', N'Shaheen Akhter', 5, 8, N'Assistant Professor', N'shaheen.akhter@example.edu.pk', NULL),
        (146, N'Dr.', N'Dr. Shahid Qaisar', N'Shahid Qaisar', 5, 21, N'Assistant Professor', N'shahid.qaisar@example.edu.pk', NULL),
        (147, N'Dr.', N'Dr. Shahzad Saleem', N'Shahzad Saleem', 5, 15, N'Assistant Professor', N'shahzad.saleem@example.edu.pk', NULL),
        (148, N'Dr.', N'Dr. Shahzada Qamar', N'Shahzada Qamar', 4, 23, N'Assistant Professor', N'shahzada.qamar@example.edu.pk', NULL),
        (149, N'Dr.', N'Dr. Shamaila Rani', N'Shamaila Rani', 4, 21, N'Assistant Professor', N'shamaila.rani@example.edu.pk', NULL),
        (150, N'Dr.', N'Dr. Sulma Rashid', N'Sulma Rashid', 7, 8, N'Assistant Professor', N'sulma.rashid@example.edu.pk', NULL),
        (151, N'Dr.', N'Dr. Tahir Raza', N'Tahir Raza', 4, 21, N'Assistant Professor', N'tahir.raza@example.edu.pk', NULL),
        (152, N'Dr.', N'Dr. Taimoor Naeem', N'Taimoor Naeem', 4, 11, N'Assistant Professor', N'taimoor.naeem@example.edu.pk', NULL),
        (153, N'Dr.', N'Dr. Tajammal Hussain', N'Tajammal Hussain', 4, 21, N'Assistant Professor', N'tajammal.hussain@example.edu.pk', NULL),
        (154, N'Dr.', N'Dr. Talha Younas', N'Talha Younas', 5, 8, N'Assistant Professor', N'talha.younas@example.edu.pk', NULL),
        (155, N'Dr.', N'Dr. Tariq Shahzad', N'Tariq Shahzad', 5, 11, N'Assistant Professor', N'tariq.shahzad@example.edu.pk', NULL),
        (156, N'Dr.', N'Dr. Tariq Umer', N'Tariq Umer', 4, 8, N'Assistant Professor', N'tariq.umer@example.edu.pk', NULL),
        (157, N'Dr.', N'Dr. Tariq Zia', N'Tariq Zia', 4, 21, N'Assistant Professor', N'tariq.zia@example.edu.pk', NULL),
        (158, N'Dr.', N'Dr. Tayyaba Akram', N'Tayyaba Akram', 4, 21, N'Assistant Professor', N'tayyaba.akram@example.edu.pk', NULL),
        (159, N'Dr.', N'Dr. Touseef Tahir', N'Touseef Tahir', 4, 9, N'Assistant Professor', N'touseef.tahir@example.edu.pk', NULL),
        (160, N'Dr.', N'Dr. Usama Ijaz', N'Usama Ijaz', 4, 8, N'Assistant Professor', N'usama.ijaz@example.edu.pk', NULL),
        (161, N'Dr.', N'Dr. Waheed Akhter', N'Waheed Akhter', 4, 19, N'Assistant Professor', N'waheed.akhter@example.edu.pk', NULL),
        (162, N'Dr.', N'Dr. Wajahat Mahmood', N'Wajahat Mahmood', 4, 8, N'Assistant Professor', N'wajahat.mahmood@example.edu.pk', NULL),
        (163, N'Dr.', N'Dr. Waqas Ahmad', N'Waqas Ahmad', 5, 8, N'Assistant Professor', N'waqas.ahmad@example.edu.pk', NULL),
        (164, N'Dr.', N'Dr. Waqas Anwar', N'Waqas Anwar', 4, 8, N'Assistant Professor', N'waqas.anwar@example.edu.pk', NULL),
        (165, N'Dr.', N'Dr. Waqas Jadoon', N'Waqas Jadoon', 4, 8, N'Assistant Professor', N'waqas.jadoon@example.edu.pk', NULL),
        (166, N'Dr.', N'Dr. Wasim Sajid', N'Wasim Sajid', 5, 15, N'Assistant Professor', N'wasim.sajid@example.edu.pk', NULL),
        (167, N'Dr.', N'Dr. Yawar Abbas', N'Yawar Abbas', 5, 8, N'Assistant Professor', N'yawar.abbas@example.edu.pk', NULL),
        (168, N'Dr.', N'Dr. Zafar Iqbal', N'Zafar Iqbal', 5, 8, N'Assistant Professor', N'zafar.iqbal@example.edu.pk', NULL),
        (169, N'Dr.', N'Dr. Zafar-uz-Zaman', N'Zafar-uz-Zaman', 4, 19, N'Assistant Professor', N'zafar.uz.zaman@example.edu.pk', NULL),
        (170, N'Dr.', N'Dr. Zahida Ehsan', N'Zahida Ehsan', 4, 23, N'Assistant Professor', N'zahida.ehsan@example.edu.pk', NULL),
        (171, N'Dr.', N'Dr. Zaid Ahmad', N'Zaid Ahmad', 4, 11, N'Assistant Professor', N'zaid.ahmad@example.edu.pk', NULL),
        (172, N'Dr.', N'Dr. Zeeshan Gillani', N'Zeeshan Gillani', 4, 8, N'Assistant Professor', N'zeeshan.gillani@example.edu.pk', NULL),
        (173, N'Dr.', N'Dr. Zeeshan Raza', N'Zeeshan Raza', 5, 8, N'Assistant Professor', N'zeeshan.raza@example.edu.pk', NULL),
        (174, N'Dr.', N'Dr. Zulfiqar Habib', N'Zulfiqar Habib', 4, 8, N'Assistant Professor', N'zulfiqar.habib@example.edu.pk', NULL),
        (175, N'Dr.', N'Dr. Zunaira Khadim', N'Zunaira Khadim', 5, 16, N'Assistant Professor', N'zunaira.khadim@example.edu.pk', NULL),
        (176, N'Mr.', N'Mr. Aamer Mehmood', N'Aamer Mehmood', 4, 8, N'Lecturer', N'aamer.mehmood@example.edu.pk', NULL),
        (177, N'Mr.', N'Mr. Abdul Dayyan', N'Abdul Dayyan', 4, 8, N'Lecturer', N'abdul.dayyan@example.edu.pk', NULL),
        (178, N'Mr.', N'Mr. Abdul Jabbar', N'Abdul Jabbar', 4, 8, N'Lecturer', N'abdul.jabbar@example.edu.pk', NULL),
        (179, N'Mr.', N'Mr. Abdul Karim Shahid', N'Abdul Karim Shahid', 4, 8, N'Lecturer', N'abdul.karim.shahid@example.edu.pk', NULL),
        (180, N'Mr.', N'Mr. Abdul Khaliq', N'Abdul Khaliq', 5, 8, N'Lecturer', N'abdul.khaliq@example.edu.pk', NULL),
        (181, N'Mr.', N'Mr. Abdul Qadir', N'Abdul Qadir', 4, 16, N'Lecturer', N'abdul.qadir@example.edu.pk', NULL),
        (182, N'Mr.', N'Mr. Abdul Qayyum', N'Abdul Qayyum', 4, 8, N'Lecturer', N'abdul.qayyum@example.edu.pk', NULL),
        (183, N'Mr.', N'Mr. Abdul Sattar', N'Abdul Sattar', 4, 23, N'Lecturer', N'abdul.sattar@example.edu.pk', NULL),
        (184, N'Mr.', N'Mr. Abubakar Ijaz', N'Abubakar Ijaz', 4, 25, N'Lecturer', N'abubakar.ijaz@example.edu.pk', NULL),
        (185, N'Mr.', N'Mr. Adnan Aslam', N'Adnan Aslam', 4, 21, N'Lecturer', N'adnan.aslam@example.edu.pk', NULL),
        (186, N'Mr.', N'Mr. Affan Ahmed', N'Affan Ahmed', 4, 19, N'Lecturer', N'affan.ahmed@example.edu.pk', NULL),
        (187, N'Mr.', N'Mr. Ahmad Farid', N'Ahmad Farid', 5, 8, N'Lecturer', N'ahmad.farid@example.edu.pk', NULL),
        (188, N'Mr.', N'Mr. Ahmad Mudassir', N'Ahmad Mudassir', 4, 8, N'Lecturer', N'ahmad.mudassir@example.edu.pk', NULL),
        (189, N'Mr.', N'Mr. Ahmad Saeed', N'Ahmad Saeed', 4, 16, N'Lecturer', N'ahmad.saeed@example.edu.pk', NULL),
        (190, N'Mr.', N'Mr. Ahmad Shaf', N'Ahmad Shaf', 5, 8, N'Lecturer', N'ahmad.shaf@example.edu.pk', NULL),
        (191, N'Mr.', N'Mr. Ahmed Yaser', N'Ahmed Yaser', 4, 11, N'Lecturer', N'ahmed.yaser@example.edu.pk', NULL),
        (192, N'Mr.', N'Mr. Akhzar Nazir', N'Akhzar Nazir', 4, 8, N'Lecturer', N'akhzar.nazir@example.edu.pk', NULL),
        (193, N'Mr.', N'Mr. Ali Hassan', N'Ali Hassan', 4, 8, N'Lecturer', N'ali.hassan@example.edu.pk', NULL),
        (194, N'Mr.', N'Mr. Ali Mansoor', N'Ali Mansoor', 4, 11, N'Lecturer', N'ali.mansoor@example.edu.pk', NULL),
        (195, N'Mr.', N'Mr. Ali Sher Kashif', N'Ali Sher Kashif', 5, 8, N'Lecturer', N'ali.sher.kashif@example.edu.pk', NULL),
        (196, N'Mr.', N'Mr. Ali Taqi', N'Ali Taqi', 4, 21, N'Lecturer', N'ali.taqi@example.edu.pk', NULL),
        (197, N'Mr.', N'Mr. Amad Rashid', N'Amad Rashid', 4, 19, N'Lecturer', N'amad.rashid@example.edu.pk', NULL),
        (198, N'Mr.', N'Mr. Amaid Zia', N'Amaid Zia', 4, 8, N'Lecturer', N'amaid.zia@example.edu.pk', NULL),
        (199, N'Mr.', N'Mr. Amanullah', N'Amanullah', 4, 8, N'Lecturer', N'amanullah@example.edu.pk', NULL),
        (200, N'Mr.', N'Mr. Aneel Waqas', N'Aneel Waqas', 4, 16, N'Lecturer', N'aneel.waqas@example.edu.pk', NULL);
    INSERT INTO dbo.[instructors] ([instructor_id], [honorific], [full_name], [clean_name], [primary_campus_id], [dept_id], [designation], [email], [supervisor_id]) VALUES
        (201, N'Mr.', N'Mr. Anwar Mehdi', N'Anwar Mehdi', 5, 8, N'Lecturer', N'anwar.mehdi@example.edu.pk', NULL),
        (202, N'Mr.', N'Mr. Arslan Sarwar', N'Arslan Sarwar', 5, 8, N'Lecturer', N'arslan.sarwar@example.edu.pk', NULL),
        (203, N'Mr.', N'Mr. Asif Imran', N'Asif Imran', 5, 21, N'Lecturer', N'asif.imran@example.edu.pk', NULL),
        (204, N'Mr.', N'Mr. Asif Shahzad', N'Asif Shahzad', 4, 8, N'Lecturer', N'asif.shahzad@example.edu.pk', NULL),
        (205, N'Mr.', N'Mr. Assad Ali', N'Assad Ali', 4, 11, N'Lecturer', N'assad.ali@example.edu.pk', NULL),
        (206, N'Mr.', N'Mr. Ata-ur-Rehman', N'Ata-ur-Rehman', 4, 19, N'Lecturer', N'ata.ur.rehman@example.edu.pk', NULL),
        (207, N'Mr.', N'Mr. Atiq-ur-Rehman', N'Atiq-ur-Rehman', 4, 16, N'Lecturer', N'atiq.ur.rehman.207@example.edu.pk', NULL),
        (208, N'Mr.', N'Mr. Babar Farooq', N'Babar Farooq', 4, 16, N'Lecturer', N'babar.farooq@example.edu.pk', NULL),
        (209, N'Mr.', N'Mr. Basit Aziz', N'Basit Aziz', 4, 19, N'Lecturer', N'basit.aziz@example.edu.pk', NULL),
        (210, N'Mr.', N'Mr. Bilal Arshad', N'Bilal Arshad', 4, 8, N'Lecturer', N'bilal.arshad@example.edu.pk', NULL),
        (211, N'Mr.', N'Mr. Bilal Shabbir', N'Bilal Shabbir', 5, 8, N'Lecturer', N'bilal.shabbir@example.edu.pk', NULL),
        (212, N'Mr.', N'Mr. Fahad Amin', N'Fahad Amin', 5, 8, N'Lecturer', N'fahad.amin@example.edu.pk', NULL),
        (213, N'Mr.', N'Mr. Faisal Mumtaz', N'Faisal Mumtaz', 4, 8, N'Lecturer', N'faisal.mumtaz@example.edu.pk', NULL),
        (214, N'Mr.', N'Mr. Fakhar Mustafa', N'Fakhar Mustafa', 5, 21, N'Lecturer', N'fakhar.mustafa.214@example.edu.pk', NULL),
        (215, N'Mr.', N'Mr. Farhan Ahmed', N'Farhan Ahmed', 4, 19, N'Lecturer', N'farhan.ahmed@example.edu.pk', NULL),
        (216, N'Mr.', N'Mr. Farrukh Shehzad', N'Farrukh Shehzad', 4, 21, N'Lecturer', N'farrukh.shehzad@example.edu.pk', NULL),
        (217, N'Mr.', N'Mr. Fayez Afzaal', N'Fayez Afzaal', 5, 8, N'Lecturer', N'fayez.afzaal@example.edu.pk', NULL),
        (218, N'Mr.', N'Mr. Ghias-ul-Din', N'Ghias-ul-Din', 5, 8, N'Lecturer', N'ghias.ul.din@example.edu.pk', NULL),
        (219, N'Mr.', N'Mr. Ghulam Abbas', N'Ghulam Abbas', 4, 19, N'Lecturer', N'ghulam.abbas@example.edu.pk', NULL),
        (220, N'Mr.', N'Mr. Hafiz M Saleem Raza', N'Hafiz M Saleem Raza', 4, 16, N'Lecturer', N'hafiz.m.saleem.raza@example.edu.pk', NULL),
        (221, N'Mr.', N'Mr. Hafiz M Zuhaib', N'Hafiz M Zuhaib', 4, 16, N'Lecturer', N'hafiz.m.zuhaib@example.edu.pk', NULL),
        (222, N'Mr.', N'Mr. Hafiz Mubashir', N'Hafiz Mubashir', 4, 1, N'Lecturer', N'hafiz.mubashir@example.edu.pk', NULL),
        (223, N'Mr.', N'Mr. Hanan Sadiq', N'Hanan Sadiq', 4, 16, N'Lecturer', N'hanan.sadiq@example.edu.pk', NULL),
        (224, N'Mr.', N'Mr. Haroon Abbas', N'Haroon Abbas', 4, 19, N'Lecturer', N'haroon.abbas@example.edu.pk', NULL),
        (225, N'Mr.', N'Mr. Haroon Rashid', N'Haroon Rashid', 4, 19, N'Lecturer', N'haroon.rashid@example.edu.pk', NULL),
        (226, N'Mr.', N'Mr. Ibrahim Khan', N'Ibrahim Khan', 4, 23, N'Lecturer', N'ibrahim.khan@example.edu.pk', NULL),
        (227, N'Mr.', N'Mr. Iftikhar Masood', N'Iftikhar Masood', 4, 19, N'Lecturer', N'iftikhar.masood@example.edu.pk', NULL),
        (228, N'Mr.', N'Mr. Ihtesham Jadoon', N'Ihtesham Jadoon', 2, 11, N'Lecturer', N'ihtesham.jadoon@example.edu.pk', NULL),
        (229, N'Mr.', N'Mr. Iman-ur-Rehman', N'Iman-ur-Rehman', 4, 19, N'Lecturer', N'iman.ur.rehman@example.edu.pk', NULL),
        (230, N'Mr.', N'Mr. Imran Latif', N'Imran Latif', 4, 8, N'Lecturer', N'imran.latif@example.edu.pk', NULL),
        (231, N'Mr.', N'Mr. Imran Malik', N'Imran Malik', 5, 15, N'Lecturer', N'imran.malik@example.edu.pk', NULL),
        (232, N'Mr.', N'Mr. Imran Raza', N'Imran Raza', 4, 8, N'Lecturer', N'imran.raza@example.edu.pk', NULL),
        (233, N'Mr.', N'Mr. Imran Shahzad', N'Imran Shahzad', 5, 8, N'Lecturer', N'imran.shahzad@example.edu.pk', NULL),
        (234, N'Mr.', N'Mr. Inzmam-ul-Haq', N'Inzmam-ul-Haq', 4, 8, N'Lecturer', N'inzmam.ul.haq@example.edu.pk', NULL),
        (235, N'Mr.', N'Mr. Irtza Jafar Zaidi', N'Irtza Jafar Zaidi', 4, 19, N'Lecturer', N'irtza.jafar.zaidi@example.edu.pk', NULL),
        (236, N'Mr.', N'Mr. Jawwad Gillani', N'Jawwad Gillani', 4, 11, N'Lecturer', N'jawwad.gillani@example.edu.pk', NULL),
        (237, N'Mr.', N'Mr. Junaid Akhtar', N'Junaid Akhtar', 4, 11, N'Lecturer', N'junaid.akhtar@example.edu.pk', NULL),
        (238, N'Mr.', N'Mr. Junaid Ali', N'Junaid Ali', 4, 8, N'Lecturer', N'junaid.ali@example.edu.pk', NULL),
        (239, N'Mr.', N'Mr. Junaid Anjum', N'Junaid Anjum', 4, 8, N'Lecturer', N'junaid.anjum@example.edu.pk', NULL),
        (240, N'Mr.', N'Mr. Kamran Ashraf', N'Kamran Ashraf', 4, 8, N'Lecturer', N'kamran.ashraf@example.edu.pk', NULL),
        (241, N'Mr.', N'Mr. Kashif Luqman', N'Kashif Luqman', 4, 19, N'Lecturer', N'kashif.luqman@example.edu.pk', NULL),
        (242, N'Mr.', N'Mr. Khalid Majeed', N'Khalid Majeed', 5, 11, N'Lecturer', N'khalid.majeed@example.edu.pk', NULL),
        (243, N'Mr.', N'Mr. Khaliq-ur-Rehman', N'Khaliq-ur-Rehman', 4, 19, N'Lecturer', N'khaliq.ur.rehman@example.edu.pk', NULL),
        (244, N'Mr.', N'Mr. Khaqan Zaheer', N'Khaqan Zaheer', 4, 8, N'Lecturer', N'khaqan.zaheer@example.edu.pk', NULL),
        (245, N'Mr.', N'Mr. M Abubaker', N'M Abubaker', 4, 8, N'Lecturer', N'm.abubaker@example.edu.pk', NULL),
        (246, N'Mr.', N'Mr. M Amir Sabri', N'M Amir Sabri', 5, 8, N'Lecturer', N'm.amir.sabri@example.edu.pk', NULL),
        (247, N'Mr.', N'Mr. M Arif', N'M Arif', 4, 19, N'Lecturer', N'm.arif@example.edu.pk', NULL),
        (248, N'Mr.', N'Mr. M Bilal', N'M Bilal', 7, 8, N'Lecturer', N'm.bilal.248@example.edu.pk', NULL),
        (249, N'Mr.', N'Mr. M Fawad', N'M Fawad', 4, 9, N'Lecturer', N'm.fawad@example.edu.pk', NULL),
        (250, N'Mr.', N'Mr. M Fayez Afzaal', N'M Fayez Afzaal', 5, 8, N'Lecturer', N'm.fayez.afzaal@example.edu.pk', NULL),
        (251, N'Mr.', N'Mr. M Hamza Ijaz', N'M Hamza Ijaz', 5, 16, N'Lecturer', N'm.hamza.ijaz@example.edu.pk', NULL),
        (252, N'Mr.', N'Mr. M Jamil', N'M Jamil', 5, 8, N'Lecturer', N'm.jamil@example.edu.pk', NULL),
        (253, N'Mr.', N'Mr. M Kaleemullah', N'M Kaleemullah', 4, 23, N'Lecturer', N'm.kaleemullah@example.edu.pk', NULL),
        (254, N'Mr.', N'Mr. M Khadim Hussain', N'M Khadim Hussain', 5, 8, N'Lecturer', N'm.khadim.hussain@example.edu.pk', NULL),
        (255, N'Mr.', N'Mr. M Maaz', N'M Maaz', 4, 16, N'Lecturer', N'm.maaz@example.edu.pk', NULL),
        (256, N'Mr.', N'Mr. M Mudassar', N'M Mudassar', 4, 8, N'Lecturer', N'm.mudassar@example.edu.pk', NULL),
        (257, N'Mr.', N'Mr. M Nadeem', N'M Nadeem', 7, 16, N'Lecturer', N'm.nadeem.257@example.edu.pk', NULL),
        (258, N'Mr.', N'Mr. M Naveed', N'M Naveed', 4, 17, N'Lecturer', N'm.naveed@example.edu.pk', NULL),
        (259, N'Mr.', N'Mr. M Naveed Arshad', N'M Naveed Arshad', 4, 16, N'Lecturer', N'm.naveed.arshad@example.edu.pk', NULL),
        (260, N'Mr.', N'Mr. M Rehan Ashraf', N'M Rehan Ashraf', 6, 11, N'Lecturer', N'm.rehan.ashraf@example.edu.pk', NULL),
        (261, N'Mr.', N'Mr. M Tahir', N'M Tahir', 4, 8, N'Lecturer', N'm.tahir.261@example.edu.pk', NULL),
        (262, N'Mr.', N'Mr. M Tayyab', N'M Tayyab', 4, 16, N'Lecturer', N'm.tayyab.262@example.edu.pk', NULL),
        (263, N'Mr.', N'Mr. M Umar', N'M Umar', 5, 8, N'Lecturer', N'm.umar@example.edu.pk', NULL),
        (264, N'Mr.', N'Mr. M Umer', N'M Umer', 5, 8, N'Lecturer', N'm.umer@example.edu.pk', NULL),
        (265, N'Mr.', N'Mr. M Usman', N'M Usman', 4, 17, N'Lecturer', N'm.usman.265@example.edu.pk', NULL),
        (266, N'Mr.', N'Mr. M Usman Bhutta', N'M Usman Bhutta', 4, 19, N'Lecturer', N'm.usman.bhutta@example.edu.pk', NULL),
        (267, N'Mr.', N'Mr. M Yasin', N'M Yasin', 5, 8, N'Lecturer', N'm.yasin@example.edu.pk', NULL),
        (268, N'Mr.', N'Mr. M Yousaf', N'M Yousaf', 5, 8, N'Lecturer', N'm.yousaf.268@example.edu.pk', NULL),
        (269, N'Mr.', N'Mr. M Zubair', N'M Zubair', 4, 8, N'Lecturer', N'm.zubair@example.edu.pk', NULL),
        (270, N'Mr.', N'Mr. Majid Hassan', N'Majid Hassan', 4, 8, N'Lecturer', N'majid.hassan@example.edu.pk', NULL),
        (271, N'Mr.', N'Mr. Manzar Abbas', N'Manzar Abbas', 5, 8, N'Lecturer', N'manzar.abbas@example.edu.pk', NULL),
        (272, N'Mr.', N'Mr. Mian M Farooq', N'Mian M Farooq', 4, 26, N'Lecturer', N'mian.m.farooq@example.edu.pk', NULL),
        (273, N'Mr.', N'Mr. Moazzam Ali', N'Moazzam Ali', 4, 8, N'Lecturer', N'moazzam.ali@example.edu.pk', NULL),
        (274, N'Mr.', N'Mr. Modassir Ishfaq', N'Modassir Ishfaq', 4, 8, N'Lecturer', N'modassir.ishfaq@example.edu.pk', NULL),
        (275, N'Mr.', N'Mr. Mohsin Mehdi', N'Mohsin Mehdi', 4, 8, N'Lecturer', N'mohsin.mehdi@example.edu.pk', NULL),
        (276, N'Mr.', N'Mr. Mumtaz Husain', N'Mumtaz Husain', 4, 16, N'Lecturer', N'mumtaz.husain@example.edu.pk', NULL),
        (277, N'Mr.', N'Mr. Munawar-ul-Zaman', N'Munawar-ul-Zaman', 4, 8, N'Lecturer', N'munawar.ul.zaman@example.edu.pk', NULL),
        (278, N'Mr.', N'Mr. Muneeb Arslan', N'Muneeb Arslan', 7, 8, N'Lecturer', N'muneeb.arslan@example.edu.pk', NULL),
        (279, N'Mr.', N'Mr. Murtaza Waheed', N'Murtaza Waheed', 4, 19, N'Lecturer', N'murtaza.waheed@example.edu.pk', NULL),
        (280, N'Mr.', N'Mr. Musghees Ahmad', N'Musghees Ahmad', 4, 8, N'Lecturer', N'musghees.ahmad@example.edu.pk', NULL),
        (281, N'Mr.', N'Mr. Nadeem Ghafoor', N'Nadeem Ghafoor', 4, 8, N'Lecturer', N'nadeem.ghafoor@example.edu.pk', NULL),
        (282, N'Mr.', N'Mr. Nasir Inayat', N'Nasir Inayat', 4, 19, N'Lecturer', N'nasir.inayat@example.edu.pk', NULL),
        (283, N'Mr.', N'Mr. Nasir Mehdi', N'Nasir Mehdi', 5, 8, N'Lecturer', N'nasir.mehdi@example.edu.pk', NULL),
        (284, N'Mr.', N'Mr. Naveed Aslam', N'Naveed Aslam', 4, 23, N'Lecturer', N'naveed.aslam@example.edu.pk', NULL),
        (285, N'Mr.', N'Mr. Nayyar Butt', N'Nayyar Butt', 4, 19, N'Lecturer', N'nayyar.butt@example.edu.pk', NULL),
        (286, N'Mr.', N'Mr. Nesruminallah', N'Nesruminallah', 4, 11, N'Lecturer', N'nesruminallah@example.edu.pk', NULL),
        (287, N'Mr.', N'Mr. Osama Ahmed', N'Osama Ahmed', 5, 8, N'Lecturer', N'osama.ahmed@example.edu.pk', NULL),
        (288, N'Mr.', N'Mr. Rana M Ajmal', N'Rana M Ajmal', 4, 8, N'Lecturer', N'rana.m.ajmal@example.edu.pk', NULL),
        (289, N'Mr.', N'Mr. Rashid Waheed', N'Rashid Waheed', 4, 19, N'Lecturer', N'rashid.waheed@example.edu.pk', NULL),
        (290, N'Mr.', N'Mr. Riaz Ahmed', N'Riaz Ahmed', 7, 9, N'Lecturer', N'riaz.ahmed@example.edu.pk', NULL),
        (291, N'Mr.', N'Mr. Sabeehuddin Hasan', N'Sabeehuddin Hasan', 4, 19, N'Lecturer', N'sabeehuddin.hasan.291@example.edu.pk', NULL),
        (292, N'Mr.', N'Mr. Sajid Ibrahim', N'Sajid Ibrahim', 4, 9, N'Lecturer', N'sajid.ibrahim@example.edu.pk', NULL),
        (293, N'Mr.', N'Mr. Salman Abbas', N'Salman Abbas', 4, 24, N'Lecturer', N'salman.abbas@example.edu.pk', NULL),
        (294, N'Mr.', N'Mr. Sarmad Asim', N'Sarmad Asim', 4, 16, N'Lecturer', N'sarmad.asim@example.edu.pk', NULL),
        (295, N'Mr.', N'Mr. Shahbaz Ahmad', N'Shahbaz Ahmad', 4, 8, N'Lecturer', N'shahbaz.ahmad@example.edu.pk', NULL),
        (296, N'Mr.', N'Mr. Shahid Bhatti', N'Shahid Bhatti', 4, 8, N'Lecturer', N'shahid.bhatti@example.edu.pk', NULL),
        (297, N'Mr.', N'Mr. Shahid Hussain', N'Shahid Hussain', 4, 17, N'Lecturer', N'shahid.hussain@example.edu.pk', NULL),
        (298, N'Mr.', N'Mr. Shahzada Sufiyan', N'Shahzada Sufiyan', 5, 23, N'Lecturer', N'shahzada.sufiyan@example.edu.pk', NULL),
        (299, N'Mr.', N'Mr. Shomail Sarwar', N'Shomail Sarwar', 4, 19, N'Lecturer', N'shomail.sarwar@example.edu.pk', NULL),
        (300, N'Mr.', N'Mr. Shuja Akbar', N'Shuja Akbar', 4, 8, N'Lecturer', N'shuja.akbar@example.edu.pk', NULL),
        (301, N'Mr.', N'Mr. Sohaib Iqbal', N'Sohaib Iqbal', 4, 8, N'Lecturer', N'sohaib.iqbal@example.edu.pk', NULL),
        (302, N'Mr.', N'Mr. Suhail Afzal', N'Suhail Afzal', 5, 19, N'Lecturer', N'suhail.afzal@example.edu.pk', NULL),
        (303, N'Mr.', N'Mr. Tahir Aziz', N'Tahir Aziz', 4, 19, N'Lecturer', N'tahir.aziz@example.edu.pk', NULL),
        (304, N'Mr.', N'Mr. Tariq Rafiq', N'Tariq Rafiq', 5, 8, N'Lecturer', N'tariq.rafiq@example.edu.pk', NULL),
        (305, N'Mr.', N'Mr. Umair Shafiq', N'Umair Shafiq', 4, 11, N'Lecturer', N'umair.shafiq@example.edu.pk', NULL),
        (306, N'Mr.', N'Mr. Umar Farooq', N'Umar Farooq', 4, 19, N'Lecturer', N'umar.farooq@example.edu.pk', NULL),
        (307, N'Mr.', N'Mr. Usman Akram', N'Usman Akram', 4, 8, N'Lecturer', N'usman.akram@example.edu.pk', NULL),
        (308, N'Mr.', N'Mr. Usman Nasim', N'Usman Nasim', 5, 8, N'Lecturer', N'usman.nasim@example.edu.pk', NULL),
        (309, N'Mr.', N'Mr. Usman Nasir', N'Usman Nasir', 5, 8, N'Lecturer', N'usman.nasir@example.edu.pk', NULL),
        (310, N'Mr.', N'Mr. Usman Shehzaib', N'Usman Shehzaib', 4, 8, N'Lecturer', N'usman.shehzaib@example.edu.pk', NULL),
        (311, N'Mr.', N'Mr. Waheed Ahmad', N'Waheed Ahmad', 7, 8, N'Lecturer', N'waheed.ahmad@example.edu.pk', NULL),
        (312, N'Mr.', N'Mr. Yasar Mehmood', N'Yasar Mehmood', 4, 8, N'Lecturer', N'yasar.mehmood@example.edu.pk', NULL),
        (313, N'Mr.', N'Mr. Zaheer Ahmad', N'Zaheer Ahmad', 4, 8, N'Lecturer', N'zaheer.ahmad@example.edu.pk', NULL),
        (314, N'Mr.', N'Mr. Zeeshan Raza', N'Zeeshan Raza', 5, 8, N'Lecturer', N'zeeshan.raza.314@example.edu.pk', NULL),
        (315, N'Mr.', N'Mr. Zia Hassan', N'Zia Hassan', 5, 16, N'Lecturer', N'zia.hassan@example.edu.pk', NULL),
        (316, N'Ms.', N'Ms. Abida Kousar', N'Abida Kousar', 5, 8, N'Lecturer', N'abida.kousar@example.edu.pk', NULL),
        (317, N'Ms.', N'Ms. Aisha Habib', N'Aisha Habib', 4, 8, N'Lecturer', N'aisha.habib@example.edu.pk', NULL),
        (318, N'Ms.', N'Ms. Amina Hameed', N'Amina Hameed', 4, 19, N'Lecturer', N'amina.hameed@example.edu.pk', NULL),
        (319, N'Ms.', N'Ms. Amina Riaz', N'Amina Riaz', 4, 21, N'Lecturer', N'amina.riaz@example.edu.pk', NULL),
        (320, N'Ms.', N'Ms. Amna Arif', N'Amna Arif', 4, 11, N'Lecturer', N'amna.arif@example.edu.pk', NULL),
        (321, N'Ms.', N'Ms. Amna Bashir', N'Amna Bashir', 5, 8, N'Lecturer', N'amna.bashir@example.edu.pk', NULL),
        (322, N'Ms.', N'Ms. Amna Nisar', N'Amna Nisar', 4, 16, N'Lecturer', N'amna.nisar@example.edu.pk', NULL),
        (323, N'Ms.', N'Ms. Anosha Zafar', N'Anosha Zafar', 5, 15, N'Lecturer', N'anosha.zafar@example.edu.pk', NULL),
        (324, N'Ms.', N'Ms. Aqsa Farooq', N'Aqsa Farooq', 4, 21, N'Lecturer', N'aqsa.farooq@example.edu.pk', NULL),
        (325, N'Ms.', N'Ms. Arfa Mushtaq', N'Arfa Mushtaq', 4, 21, N'Lecturer', N'arfa.mushtaq@example.edu.pk', NULL),
        (326, N'Ms.', N'Ms. Asia Maqsood', N'Asia Maqsood', 4, 8, N'Lecturer', N'asia.maqsood@example.edu.pk', NULL),
        (327, N'Ms.', N'Ms. Asma Falik', N'Asma Falik', 4, 8, N'Lecturer', N'asma.falik@example.edu.pk', NULL),
        (328, N'Ms.', N'Ms. Asma Iqbal', N'Asma Iqbal', 5, 8, N'Lecturer', N'asma.iqbal@example.edu.pk', NULL),
        (329, N'Ms.', N'Ms. Asma Malik', N'Asma Malik', 4, 16, N'Lecturer', N'asma.malik@example.edu.pk', NULL),
        (330, N'Ms.', N'Ms. Asmara Safdar', N'Asmara Safdar', 4, 8, N'Lecturer', N'asmara.safdar@example.edu.pk', NULL),
        (331, N'Ms.', N'Ms. Ayesha Andalib', N'Ayesha Andalib', 4, 21, N'Lecturer', N'ayesha.andalib@example.edu.pk', NULL),
        (332, N'Ms.', N'Ms. Ayesha Asghar', N'Ayesha Asghar', 4, 8, N'Lecturer', N'ayesha.asghar@example.edu.pk', NULL),
        (333, N'Ms.', N'Ms. Ayesha Aziz', N'Ayesha Aziz', 4, 16, N'Lecturer', N'ayesha.aziz@example.edu.pk', NULL),
        (334, N'Ms.', N'Ms. Ayesha Israr', N'Ayesha Israr', 4, 21, N'Lecturer', N'ayesha.israr@example.edu.pk', NULL),
        (335, N'Ms.', N'Ms. Ayesha Muqaddas', N'Ayesha Muqaddas', 4, 8, N'Lecturer', N'ayesha.muqaddas@example.edu.pk', NULL),
        (336, N'Ms.', N'Ms. Ayesha Naeem', N'Ayesha Naeem', 7, 8, N'Lecturer', N'ayesha.naeem@example.edu.pk', NULL),
        (337, N'Ms.', N'Ms. Azha Aslam', N'Azha Aslam', 5, 16, N'Lecturer', N'azha.aslam@example.edu.pk', NULL),
        (338, N'Ms.', N'Ms. Azka Riaz', N'Azka Riaz', 5, 16, N'Lecturer', N'azka.riaz@example.edu.pk', NULL),
        (339, N'Ms.', N'Ms. Bareera Saeed', N'Bareera Saeed', 4, 24, N'Lecturer', N'bareera.saeed@example.edu.pk', NULL),
        (340, N'Ms.', N'Ms. Bushra Awan', N'Bushra Awan', 4, 16, N'Lecturer', N'bushra.awan@example.edu.pk', NULL),
        (341, N'Ms.', N'Ms. Fabeha Shahzad', N'Fabeha Shahzad', 4, 19, N'Lecturer', N'fabeha.shahzad@example.edu.pk', NULL),
        (342, N'Ms.', N'Ms. Fakhar-un-Nisa', N'Fakhar-un-Nisa', 4, 10, N'Lecturer', N'fakhar.un.nisa@example.edu.pk', NULL),
        (343, N'Ms.', N'Ms. Fareeha Iftikhar', N'Fareeha Iftikhar', 4, 8, N'Lecturer', N'fareeha.iftikhar@example.edu.pk', NULL),
        (344, N'Ms.', N'Ms. Fatima Safder', N'Fatima Safder', 4, 24, N'Lecturer', N'fatima.safder@example.edu.pk', NULL),
        (345, N'Ms.', N'Ms. Gull Bano Anwar', N'Gull Bano Anwar', 4, 8, N'Lecturer', N'gull.bano.anwar@example.edu.pk', NULL),
        (346, N'Ms.', N'Ms. Hadia Khan', N'Hadia Khan', 7, 16, N'Lecturer', N'hadia.khan@example.edu.pk', NULL),
        (347, N'Ms.', N'Ms. Hafiza Noshaba', N'Hafiza Noshaba', 4, 1, N'Lecturer', N'hafiza.noshaba@example.edu.pk', NULL),
        (348, N'Ms.', N'Ms. Hafsa Saleem', N'Hafsa Saleem', 5, 8, N'Lecturer', N'hafsa.saleem@example.edu.pk', NULL),
        (349, N'Ms.', N'Ms. Hafsa Shaukat', N'Hafsa Shaukat', 4, 19, N'Lecturer', N'hafsa.shaukat@example.edu.pk', NULL),
        (350, N'Ms.', N'Ms. Hamna Shahid', N'Hamna Shahid', 4, 24, N'Lecturer', N'hamna.shahid@example.edu.pk', NULL),
        (351, N'Ms.', N'Ms. Hina Nasir', N'Hina Nasir', 4, 16, N'Lecturer', N'hina.nasir@example.edu.pk', NULL),
        (352, N'Ms.', N'Ms. Hina Saleem', N'Hina Saleem', 4, 8, N'Lecturer', N'hina.saleem@example.edu.pk', NULL),
        (353, N'Ms.', N'Ms. Hudda Riaz', N'Hudda Riaz', 4, 19, N'Lecturer', N'hudda.riaz@example.edu.pk', NULL),
        (354, N'Ms.', N'Ms. Huma Ijaz', N'Huma Ijaz', 4, 16, N'Lecturer', N'huma.ijaz@example.edu.pk', NULL),
        (355, N'Ms.', N'Ms. Huma Nisar', N'Huma Nisar', 5, 8, N'Lecturer', N'huma.nisar@example.edu.pk', NULL),
        (356, N'Ms.', N'Ms. Humaira Afzal', N'Humaira Afzal', 4, 9, N'Lecturer', N'humaira.afzal@example.edu.pk', NULL),
        (357, N'Ms.', N'Ms. Humera Faisal', N'Humera Faisal', 4, 8, N'Lecturer', N'humera.faisal@example.edu.pk', NULL),
        (358, N'Ms.', N'Ms. Humera Niaz', N'Humera Niaz', 4, 8, N'Lecturer', N'humera.niaz@example.edu.pk', NULL),
        (359, N'Ms.', N'Ms. Iffat Khalid', N'Iffat Khalid', 4, 16, N'Lecturer', N'iffat.khalid.359@example.edu.pk', NULL),
        (360, N'Ms.', N'Ms. Iqra Obaid', N'Iqra Obaid', 4, 8, N'Lecturer', N'iqra.obaid@example.edu.pk', NULL),
        (361, N'Ms.', N'Ms. Iqra Sohail', N'Iqra Sohail', 4, 19, N'Lecturer', N'iqra.sohail@example.edu.pk', NULL),
        (362, N'Ms.', N'Ms. Kanwal Bilal', N'Kanwal Bilal', 4, 19, N'Lecturer', N'kanwal.bilal@example.edu.pk', NULL),
        (363, N'Ms.', N'Ms. Kanza Hamid', N'Kanza Hamid', 4, 8, N'Lecturer', N'kanza.hamid@example.edu.pk', NULL),
        (364, N'Ms.', N'Ms. Khaula Qadeer', N'Khaula Qadeer', 4, 8, N'Lecturer', N'khaula.qadeer@example.edu.pk', NULL),
        (365, N'Ms.', N'Ms. Laraib Ali', N'Laraib Ali', 4, 16, N'Lecturer', N'laraib.ali@example.edu.pk', NULL),
        (366, N'Ms.', N'Ms. Madiha Fatima', N'Madiha Fatima', 5, 9, N'Lecturer', N'madiha.fatima@example.edu.pk', NULL),
        (367, N'Ms.', N'Ms. Madiha Sultan', N'Madiha Sultan', 4, 11, N'Lecturer', N'madiha.sultan@example.edu.pk', NULL),
        (368, N'Ms.', N'Ms. Mah Noor Fatima', N'Mah Noor Fatima', 5, 8, N'Lecturer', N'mah.noor.fatima@example.edu.pk', NULL),
        (369, N'Ms.', N'Ms. Maham Saleem', N'Maham Saleem', 4, 9, N'Lecturer', N'maham.saleem@example.edu.pk', NULL),
        (370, N'Ms.', N'Ms. Mahrukh Saleem', N'Mahrukh Saleem', 4, 8, N'Lecturer', N'mahrukh.saleem@example.edu.pk', NULL),
        (371, N'Ms.', N'Ms. Mahwish Naz', N'Mahwish Naz', 7, 9, N'Lecturer', N'mahwish.naz@example.edu.pk', NULL),
        (372, N'Ms.', N'Ms. Mahwish Waqas', N'Mahwish Waqas', 4, 8, N'Lecturer', N'mahwish.waqas@example.edu.pk', NULL),
        (373, N'Ms.', N'Ms. Mamoona Tasadduq', N'Mamoona Tasadduq', 4, 8, N'Lecturer', N'mamoona.tasadduq@example.edu.pk', NULL),
        (374, N'Ms.', N'Ms. Maria Shamim', N'Maria Shamim', 4, 16, N'Lecturer', N'maria.shamim@example.edu.pk', NULL),
        (375, N'Ms.', N'Ms. Memoona Idris', N'Memoona Idris', 4, 16, N'Lecturer', N'memoona.idris@example.edu.pk', NULL),
        (376, N'Ms.', N'Ms. Minahil Saleem', N'Minahil Saleem', 4, 19, N'Lecturer', N'minahil.saleem@example.edu.pk', NULL),
        (377, N'Ms.', N'Ms. Muntaha Amjad', N'Muntaha Amjad', 4, 8, N'Lecturer', N'muntaha.amjad@example.edu.pk', NULL),
        (378, N'Ms.', N'Ms. Muntaha Iqbal', N'Muntaha Iqbal', 4, 8, N'Lecturer', N'muntaha.iqbal@example.edu.pk', NULL),
        (379, N'Ms.', N'Ms. Naida Aslam', N'Naida Aslam', 4, 24, N'Lecturer', N'naida.aslam@example.edu.pk', NULL),
        (380, N'Ms.', N'Ms. Naila Yousuf', N'Naila Yousuf', 4, 19, N'Lecturer', N'naila.yousuf@example.edu.pk', NULL),
        (381, N'Ms.', N'Ms. Najam-us-Sahar', N'Najam-us-Sahar', 4, 8, N'Lecturer', N'najam.us.sahar@example.edu.pk', NULL),
        (382, N'Ms.', N'Ms. Naseem Habib', N'Naseem Habib', 4, 19, N'Lecturer', N'naseem.habib@example.edu.pk', NULL),
        (383, N'Ms.', N'Ms. Nayab Pervez', N'Nayab Pervez', 5, 23, N'Lecturer', N'nayab.pervez@example.edu.pk', NULL),
        (384, N'Ms.', N'Ms. Nisma Saleem', N'Nisma Saleem', 4, 11, N'Lecturer', N'nisma.saleem@example.edu.pk', NULL),
        (385, N'Ms.', N'Ms. Noor-ul-Ain', N'Noor-ul-Ain', 4, 16, N'Lecturer', N'noor.ul.ain@example.edu.pk', NULL),
        (386, N'Ms.', N'Ms. Noreen Naeem', N'Noreen Naeem', 4, 26, N'Lecturer', N'noreen.naeem@example.edu.pk', NULL),
        (387, N'Ms.', N'Ms. Nosheen Ramzan', N'Nosheen Ramzan', 5, 21, N'Lecturer', N'nosheen.ramzan@example.edu.pk', NULL),
        (388, N'Ms.', N'Ms. Nusra Rehman', N'Nusra Rehman', 5, 19, N'Lecturer', N'nusra.rehman@example.edu.pk', NULL),
        (389, N'Ms.', N'Ms. Raheela Shahzadi', N'Raheela Shahzadi', 5, 8, N'Lecturer', N'raheela.shahzadi@example.edu.pk', NULL),
        (390, N'Ms.', N'Ms. Rehana Ghulam', N'Rehana Ghulam', 5, 8, N'Lecturer', N'rehana.ghulam@example.edu.pk', NULL),
        (391, N'Ms.', N'Ms. Rimsha Naheed', N'Rimsha Naheed', 5, 8, N'Lecturer', N'rimsha.naheed@example.edu.pk', NULL),
        (392, N'Ms.', N'Ms. Rimsha Tahir', N'Rimsha Tahir', 4, 16, N'Lecturer', N'rimsha.tahir@example.edu.pk', NULL),
        (393, N'Ms.', N'Ms. Sabeen Amin', N'Sabeen Amin', 5, 23, N'Lecturer', N'sabeen.amin@example.edu.pk', NULL),
        (394, N'Ms.', N'Ms. Sabeen Amjad', N'Sabeen Amjad', 4, 9, N'Lecturer', N'sabeen.amjad@example.edu.pk', NULL),
        (395, N'Ms.', N'Ms. Sabin Amin', N'Sabin Amin', 5, 23, N'Lecturer', N'sabin.amin@example.edu.pk', NULL),
        (396, N'Ms.', N'Ms. Sadaf Fatima', N'Sadaf Fatima', 4, 16, N'Lecturer', N'sadaf.fatima@example.edu.pk', NULL),
        (397, N'Ms.', N'Ms. Sadia Umar', N'Sadia Umar', 4, 19, N'Lecturer', N'sadia.umar@example.edu.pk', NULL),
        (398, N'Ms.', N'Ms. Sadia Yousaf', N'Sadia Yousaf', 4, 16, N'Lecturer', N'sadia.yousaf@example.edu.pk', NULL),
        (399, N'Ms.', N'Ms. Saira Aslam', N'Saira Aslam', 4, 8, N'Lecturer', N'saira.aslam.399@example.edu.pk', NULL),
        (400, N'Ms.', N'Ms. Saman Safdar', N'Saman Safdar', 4, 8, N'Lecturer', N'saman.safdar@example.edu.pk', NULL);
    INSERT INTO dbo.[instructors] ([instructor_id], [honorific], [full_name], [clean_name], [primary_campus_id], [dept_id], [designation], [email], [supervisor_id]) VALUES
        (401, N'Ms.', N'Ms. Sameen Fatima', N'Sameen Fatima', 5, 16, N'Lecturer', N'sameen.fatima@example.edu.pk', NULL),
        (402, N'Ms.', N'Ms. Samia Arshad', N'Samia Arshad', 4, 8, N'Lecturer', N'samia.arshad@example.edu.pk', NULL),
        (403, N'Ms.', N'Ms. Samiya Shahzad', N'Samiya Shahzad', 4, 16, N'Lecturer', N'samiya.shahzad@example.edu.pk', NULL),
        (404, N'Ms.', N'Ms. Samra Firdous', N'Samra Firdous', 5, 16, N'Lecturer', N'samra.firdous@example.edu.pk', NULL),
        (405, N'Ms.', N'Ms. Samreen Shahzaib', N'Samreen Shahzaib', 4, 24, N'Lecturer', N'samreen.shahzaib@example.edu.pk', NULL),
        (406, N'Ms.', N'Ms. Samya Tahir', N'Samya Tahir', 4, 19, N'Lecturer', N'samya.tahir@example.edu.pk', NULL),
        (407, N'Ms.', N'Ms. Sana Aslam', N'Sana Aslam', 4, 16, N'Lecturer', N'sana.aslam@example.edu.pk', NULL),
        (408, N'Ms.', N'Ms. Sana Farooq', N'Sana Farooq', 5, 16, N'Lecturer', N'sana.farooq@example.edu.pk', NULL),
        (409, N'Ms.', N'Ms. Sana Maqbool', N'Sana Maqbool', 4, 9, N'Lecturer', N'sana.maqbool.409@example.edu.pk', NULL),
        (410, N'Ms.', N'Ms. Sana Naseem', N'Sana Naseem', 4, 8, N'Lecturer', N'sana.naseem@example.edu.pk', NULL),
        (411, N'Ms.', N'Ms. Sana Nasir', N'Sana Nasir', 5, 8, N'Lecturer', N'sana.nasir@example.edu.pk', NULL),
        (412, N'Ms.', N'Ms. Sana Rizwan', N'Sana Rizwan', 4, 9, N'Lecturer', N'sana.rizwan@example.edu.pk', NULL),
        (413, N'Ms.', N'Ms. Sania Khalid', N'Sania Khalid', 4, 19, N'Lecturer', N'sania.khalid@example.edu.pk', NULL),
        (414, N'Ms.', N'Ms. Sania Qamar', N'Sania Qamar', 4, 8, N'Lecturer', N'sania.qamar@example.edu.pk', NULL),
        (415, N'Ms.', N'Ms. Sara Muneeb', N'Sara Muneeb', 4, 8, N'Lecturer', N'sara.muneeb@example.edu.pk', NULL),
        (416, N'Ms.', N'Ms. Sayma Sherazi', N'Sayma Sherazi', 5, 16, N'Lecturer', N'sayma.sherazi@example.edu.pk', NULL),
        (417, N'Ms.', N'Ms. Sehar Ali', N'Sehar Ali', 4, 8, N'Lecturer', N'sehar.ali@example.edu.pk', NULL),
        (418, N'Ms.', N'Ms. Seher Malik', N'Seher Malik', 4, 21, N'Lecturer', N'seher.malik@example.edu.pk', NULL),
        (419, N'Ms.', N'Ms. Sehrish Abdul Shakoor', N'Sehrish Abdul Shakoor', 4, 16, N'Lecturer', N'sehrish.abdul.shakoor@example.edu.pk', NULL),
        (420, N'Ms.', N'Ms. Shaheen Kousar', N'Shaheen Kousar', 5, 16, N'Lecturer', N'shaheen.kousar@example.edu.pk', NULL),
        (421, N'Ms.', N'Ms. Shamana Muddassar', N'Shamana Muddassar', 4, 16, N'Lecturer', N'shamana.muddassar@example.edu.pk', NULL),
        (422, N'Ms.', N'Ms. Shamyla Anwar', N'Shamyla Anwar', 4, 19, N'Lecturer', N'shamyla.anwar@example.edu.pk', NULL),
        (423, N'Ms.', N'Ms. Shazia Aziz', N'Shazia Aziz', 4, 16, N'Lecturer', N'shazia.aziz@example.edu.pk', NULL),
        (424, N'Ms.', N'Ms. Shazia Chand', N'Shazia Chand', 4, 16, N'Lecturer', N'shazia.chand@example.edu.pk', NULL),
        (425, N'Ms.', N'Ms. Shazia Rana', N'Shazia Rana', 4, 21, N'Lecturer', N'shazia.rana@example.edu.pk', NULL),
        (426, N'Ms.', N'Ms. Sheeza Zaheer', N'Sheeza Zaheer', 4, 8, N'Lecturer', N'sheeza.zaheer@example.edu.pk', NULL),
        (427, N'Ms.', N'Ms. Shumaila Atiq', N'Shumaila Atiq', 4, 19, N'Lecturer', N'shumaila.atiq@example.edu.pk', NULL),
        (428, N'Ms.', N'Ms. Shumaila Nawaz', N'Shumaila Nawaz', 4, 16, N'Lecturer', N'shumaila.nawaz@example.edu.pk', NULL),
        (429, N'Ms.', N'Ms. Sidra Iqbal', N'Sidra Iqbal', 5, 8, N'Lecturer', N'sidra.iqbal@example.edu.pk', NULL),
        (430, N'Ms.', N'Ms. Sobia Usman', N'Sobia Usman', 4, 9, N'Lecturer', N'sobia.usman@example.edu.pk', NULL),
        (431, N'Ms.', N'Ms. Sonia Abbas', N'Sonia Abbas', 5, 19, N'Lecturer', N'sonia.abbas@example.edu.pk', NULL),
        (432, N'Ms.', N'Ms. Sumaira Saleem', N'Sumaira Saleem', 4, 16, N'Lecturer', N'sumaira.saleem@example.edu.pk', NULL),
        (433, N'Ms.', N'Ms. Summera Fahmi', N'Summera Fahmi', 7, 5, N'Lecturer', N'summera.fahmi@example.edu.pk', NULL),
        (434, N'Ms.', N'Ms. Sunbal Siddique', N'Sunbal Siddique', 4, 9, N'Lecturer', N'sunbal.siddique@example.edu.pk', NULL),
        (435, N'Ms.', N'Ms. Sundas Saleem', N'Sundas Saleem', 4, 19, N'Lecturer', N'sundas.saleem@example.edu.pk', NULL),
        (436, N'Ms.', N'Ms. Syeda Fatima Usman', N'Syeda Fatima Usman', 5, 8, N'Lecturer', N'syeda.fatima.usman@example.edu.pk', NULL),
        (437, N'Ms.', N'Ms. Tabeer Sabri', N'Tabeer Sabri', 4, 16, N'Lecturer', N'tabeer.sabri@example.edu.pk', NULL),
        (438, N'Ms.', N'Ms. Tahreem Saeed', N'Tahreem Saeed', 5, 8, N'Lecturer', N'tahreem.saeed@example.edu.pk', NULL),
        (439, N'Ms.', N'Ms. Tamsila Parveen', N'Tamsila Parveen', 5, 4, N'Lecturer', N'tamsila.parveen@example.edu.pk', NULL),
        (440, N'Ms.', N'Ms. Tooba Ahmed', N'Tooba Ahmed', 4, 16, N'Lecturer', N'tooba.ahmed@example.edu.pk', NULL),
        (441, N'Ms.', N'Ms. Tooba Ajmal', N'Tooba Ajmal', 5, 8, N'Lecturer', N'tooba.ajmal@example.edu.pk', NULL),
        (442, N'Ms.', N'Ms. Umara Shaheen', N'Umara Shaheen', 4, 16, N'Lecturer', N'umara.shaheen@example.edu.pk', NULL),
        (443, N'Ms.', N'Ms. Wajeeha Khan', N'Wajeeha Khan', 4, 11, N'Lecturer', N'wajeeha.khan@example.edu.pk', NULL),
        (444, N'Ms.', N'Ms. Wajiha Farooq', N'Wajiha Farooq', 5, 16, N'Lecturer', N'wajiha.farooq@example.edu.pk', NULL),
        (445, N'Ms.', N'Ms. Yasmeen Khaliq', N'Yasmeen Khaliq', 7, 8, N'Lecturer', N'yasmeen.khaliq@example.edu.pk', NULL),
        (446, N'Ms.', N'Ms. Yella Mehroze', N'Yella Mehroze', 4, 9, N'Lecturer', N'yella.mehroze@example.edu.pk', NULL),
        (447, N'Ms.', N'Ms. Zaeema Farooq', N'Zaeema Farooq', 4, 24, N'Lecturer', N'zaeema.farooq@example.edu.pk', NULL),
        (448, N'Ms.', N'Ms. Zainab Akhtar', N'Zainab Akhtar', 4, 11, N'Lecturer', N'zainab.akhtar@example.edu.pk', NULL),
        (449, N'Ms.', N'Ms. Zeenat Afzal', N'Zeenat Afzal', 4, 8, N'Lecturer', N'zeenat.afzal@example.edu.pk', NULL),
        (450, N'Ms.', N'Ms. Zoya Abdullah', N'Zoya Abdullah', 5, 21, N'Lecturer', N'zoya.abdullah@example.edu.pk', NULL),
        (451, N'Ms.', N'Ms. Zunera Tariq', N'Zunera Tariq', 4, 24, N'Lecturer', N'zunera.tariq@example.edu.pk', NULL),
        (452, NULL, N'Unknown', N'Unknown', 4, 8, N'Lecturer', N'unknown@example.edu.pk', NULL);
    SET IDENTITY_INSERT dbo.[instructors] OFF;
END
GO

-- Seed dbo.academic_batches (23 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[academic_batches])
BEGIN
    SET IDENTITY_INSERT dbo.[academic_batches] ON;
    INSERT INTO dbo.[academic_batches] ([batch_id], [batch_code], [term_name], [academic_year], [term_order], [start_date], [end_date], [is_current]) VALUES
        (1, N'SP14', N'Spring', 2014, 1, N'2014-02-01', N'2014-06-30', 0),
        (2, N'FA14', N'Fall', 2014, 3, N'2014-09-01', N'2015-01-31', 0),
        (3, N'SP15', N'Spring', 2015, 1, N'2015-02-01', N'2015-06-30', 0),
        (4, N'FA16', N'Fall', 2016, 3, N'2016-09-01', N'2017-01-31', 0),
        (5, N'SP17', N'Spring', 2017, 1, N'2017-02-01', N'2017-06-30', 0),
        (6, N'FA17', N'Fall', 2017, 3, N'2017-09-01', N'2018-01-31', 0),
        (7, N'SP18', N'Spring', 2018, 1, N'2018-02-01', N'2018-06-30', 0),
        (8, N'FA18', N'Fall', 2018, 3, N'2018-09-01', N'2019-01-31', 0),
        (9, N'SP19', N'Spring', 2019, 1, N'2019-02-01', N'2019-06-30', 0),
        (10, N'FA19', N'Fall', 2019, 3, N'2019-09-01', N'2020-01-31', 0),
        (11, N'SP20', N'Spring', 2020, 1, N'2020-02-01', N'2020-06-30', 0),
        (12, N'FA20', N'Fall', 2020, 3, N'2020-09-01', N'2021-01-31', 0),
        (13, N'SP21', N'Spring', 2021, 1, N'2021-02-01', N'2021-06-30', 0),
        (14, N'FA21', N'Fall', 2021, 3, N'2021-09-01', N'2022-01-31', 0),
        (15, N'SP22', N'Spring', 2022, 1, N'2022-02-01', N'2022-06-30', 0),
        (16, N'FA22', N'Fall', 2022, 3, N'2022-09-01', N'2023-01-31', 0),
        (17, N'SP23', N'Spring', 2023, 1, N'2023-02-01', N'2023-06-30', 0),
        (18, N'FA23', N'Fall', 2023, 3, N'2023-09-01', N'2024-01-31', 0),
        (19, N'SP24', N'Spring', 2024, 1, N'2024-02-01', N'2024-06-30', 0),
        (20, N'FA24', N'Fall', 2024, 3, N'2024-09-01', N'2025-01-31', 0),
        (21, N'SP25', N'Spring', 2025, 1, N'2025-02-01', N'2025-06-30', 0),
        (22, N'FA25', N'Fall', 2025, 3, N'2025-09-01', N'2026-01-31', 1),
        (23, N'Unknown', N'Unknown', NULL, 0, NULL, NULL, 0);
    SET IDENTITY_INSERT dbo.[academic_batches] OFF;
END
GO

-- Seed dbo.exam_types (6 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[exam_types])
BEGIN
    SET IDENTITY_INSERT dbo.[exam_types] ON;
    INSERT INTO dbo.[exam_types] ([exam_type_id], [exam_type], [exam_category], [display_label], [weightage_pct], [duration_mins], [total_marks], [description]) VALUES
        (1, N'1st Sessional', N'Theory', N'1st Sessional (Theory)', 10.0, 60, 15, N'First theory sessional assessment covering initial syllabus units.'),
        (2, N'2nd Sessional', N'Theory', N'2nd Sessional (Theory)', 15.0, 60, 15, N'Second theory sessional assessment covering mid-semester units.'),
        (3, N'Final Term', N'Lab', N'Final Term (Lab)', 50.0, 180, 50, N'Comprehensive end-of-semester practical laboratory examination.'),
        (4, N'Final Term', N'Theory', N'Final Term (Theory)', 50.0, 180, 50, N'Comprehensive end-of-semester written theory examination.'),
        (5, N'Mid Term', N'Lab', N'Mid Term (Lab)', 25.0, 120, 25, N'Mid-semester practical laboratory examination.'),
        (6, N'Mid Term', N'Theory', N'Mid Term (Theory)', 25.0, 90, 25, N'Mid-semester written theory examination.');
    SET IDENTITY_INSERT dbo.[exam_types] OFF;
END
GO

-- Seed dbo.papers (1184 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[papers])
BEGIN
    INSERT INTO dbo.[papers] ([paper_id], [course_id], [instructor_id], [campus_id], [batch_id], [exam_type_id], [variant], [paper_title], [uploaded_at], [availability_status], [source_system], [file_name], [view_url], [download_url]) VALUES
        (1, 50, 64, 4, 11, 1, N'01', N'CSC461 - Introduction to Data Science (SP20 1st Sessional Var 01)', N'2025-06-14 16:14:26', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1', N'https://0xghost-cui.vercel.app/api/download-paper/1'),
        (2, 44, 182, 4, 14, 6, N'01', N'CSC371 - Database Systems I (FA21 Mid Term Var 01)', N'2025-06-14 16:27:52', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/2', N'https://0xghost-cui.vercel.app/api/download-paper/2'),
        (3, 1, 347, 4, 23, 6, N'01', N'ACC300 - Contemporary Taxation (Unknown Mid Term Var 01)', N'2025-06-14 16:31:09', N'Available', N'CUI Archive Cache', N'ACC300_Contemporary Taxation_UNKNOWN_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/3', N'https://0xghost-cui.vercel.app/api/download-paper/3'),
        (4, 198, 127, 4, 14, 6, N'01', N'MTH262 - Statistics and Probability Theory (FA21 Mid Term Var 01)', N'2025-06-14 16:32:04', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/4', N'https://0xghost-cui.vercel.app/api/download-paper/4'),
        (5, 37, 232, 4, 10, 4, N'01', N'CSC339 - Data Communication and Computer Networks (FA19 Final Term Var 01)', N'2025-06-14 16:35:12', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/5', N'https://0xghost-cui.vercel.app/api/download-paper/5'),
        (6, 37, 232, 4, 6, 4, N'01', N'CSC339 - Data Communication and Computer Networks (FA17 Final Term Var 01)', N'2025-06-14 16:38:27', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA17_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/6', N'https://0xghost-cui.vercel.app/api/download-paper/6'),
        (7, 36, 307, 4, 10, 4, N'01', N'CSC336 - Web Technologies (FA19 Final Term Var 01)', N'2025-06-14 16:40:07', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/7', N'https://0xghost-cui.vercel.app/api/download-paper/7'),
        (8, 61, 409, 4, 14, 6, N'01', N'CSE304 - Object Oriented Software Engineering (FA21 Mid Term Var 01)', N'2025-06-14 16:43:06', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/8', N'https://0xghost-cui.vercel.app/api/download-paper/8'),
        (9, 97, 452, 4, 14, 6, N'01', N'FIN300 - Financial Institution and Markets (FA21 Mid Term Var 01)', N'2025-06-14 16:47:16', N'Available', N'CUI Archive Cache', N'FIN300_Financial Institution and Markets_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/9', N'https://0xghost-cui.vercel.app/api/download-paper/9'),
        (10, 44, 53, 4, 14, 6, N'02', N'CSC371 - Database Systems I (FA21 Mid Term Var 02)', N'2025-06-14 16:48:09', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/10', N'https://0xghost-cui.vercel.app/api/download-paper/10'),
        (11, 196, 101, 4, 14, 6, N'01', N'MTH242 - Differential Equations (FA21 Mid Term Var 01)', N'2025-06-14 16:51:43', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/11', N'https://0xghost-cui.vercel.app/api/download-paper/11'),
        (12, 52, 270, 4, 14, 6, N'01', N'CSC475 - Numerical Computing (FA21 Mid Term Var 01)', N'2025-06-14 16:54:26', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/12', N'https://0xghost-cui.vercel.app/api/download-paper/12'),
        (13, 37, 232, 4, 14, 6, N'01', N'CSC339 - Data Communication and Computer Networks (FA21 Mid Term Var 01)', N'2025-06-14 16:57:07', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/13', N'https://0xghost-cui.vercel.app/api/download-paper/13'),
        (14, 26, 55, 4, 14, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (FA21 Mid Term Var 01)', N'2025-06-14 16:58:47', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/14', N'https://0xghost-cui.vercel.app/api/download-paper/14'),
        (15, 36, 300, 4, 14, 6, N'01', N'CSC336 - Web Technologies (FA21 Mid Term Var 01)', N'2025-06-14 17:01:18', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/15', N'https://0xghost-cui.vercel.app/api/download-paper/15'),
        (16, 50, 296, 4, 14, 4, N'01', N'CSC461 - Introduction to Data Science (FA21 Final Term Var 01)', N'2025-06-14 17:02:42', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/16', N'https://0xghost-cui.vercel.app/api/download-paper/16'),
        (17, 29, 452, 4, 23, 5, N'01', N'CSC316 - Advance Database Systems (Unknown Mid Term Var 01)', N'2025-06-14 17:05:59', N'Available', N'CUI Archive Cache', N'CSC316_Advance Database Systems_UNKNOWN_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/17', N'https://0xghost-cui.vercel.app/api/download-paper/17'),
        (18, 120, 208, 4, 14, 6, N'01', N'HUM111 - Pakistan Studies (FA21 Mid Term Var 01)', N'2025-06-14 17:08:26', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/18', N'https://0xghost-cui.vercel.app/api/download-paper/18'),
        (19, 215, 81, 4, 14, 6, N'01', N'PHY229 - Modern Physics (FA21 Mid Term Var 01)', N'2025-06-14 17:10:42', N'Available', N'CUI Archive Cache', N'PHY229_Modern Physics_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/19', N'https://0xghost-cui.vercel.app/api/download-paper/19'),
        (20, 27, 288, 4, 14, 6, N'01', N'CSC303 - Mobile Application Development (FA21 Mid Term Var 01)', N'2025-06-14 17:16:38', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/20', N'https://0xghost-cui.vercel.app/api/download-paper/20'),
        (21, 218, 66, 4, 14, 6, N'01', N'PHY341 - Relativity (FA21 Mid Term Var 01)', N'2025-06-14 17:18:43', N'Available', N'CUI Archive Cache', N'PHY341_Relativity_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/21', N'https://0xghost-cui.vercel.app/api/download-paper/21'),
        (22, 194, 157, 4, 14, 6, N'01', N'MTH231 - Linear Algebra (FA21 Mid Term Var 01)', N'2025-06-14 17:43:42', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/22', N'https://0xghost-cui.vercel.app/api/download-paper/22'),
        (23, 162, 30, 4, 14, 6, N'01', N'MGT407 - Contemporary Issues in Management (FA21 Mid Term Var 01)', N'2025-06-14 17:45:21', N'Available', N'CUI Archive Cache', N'MGT407_Contemporary Issues in Management_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/23', N'https://0xghost-cui.vercel.app/api/download-paper/23'),
        (24, 71, 71, 4, 10, 1, N'01', N'EEE121 - Electrical Circuit Analysis I (FA19 1st Sessional Var 01)', N'2025-06-15 01:14:04', N'Available', N'CUI Archive Cache', N'EEE121_Electrical Circuit Analysis I_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/24', N'https://0xghost-cui.vercel.app/api/download-paper/24'),
        (25, 71, 274, 4, 10, 1, N'02', N'EEE121 - Electrical Circuit Analysis I (FA19 1st Sessional Var 02)', N'2025-06-15 01:18:46', N'Available', N'CUI Archive Cache', N'EEE121_Electrical Circuit Analysis I_FA19_1st Sessional_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/25', N'https://0xghost-cui.vercel.app/api/download-paper/25'),
        (26, 49, 18, 4, 14, 6, N'01', N'CSC455 - Computer Vision (FA21 Mid Term Var 01)', N'2025-06-15 01:22:51', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/26', N'https://0xghost-cui.vercel.app/api/download-paper/26'),
        (27, 198, 84, 4, 14, 6, N'02', N'MTH262 - Statistics and Probability Theory (FA21 Mid Term Var 02)', N'2025-06-15 01:23:55', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/27', N'https://0xghost-cui.vercel.app/api/download-paper/27'),
        (28, 148, 247, 4, 14, 6, N'01', N'MGT232 - Business Finance (FA21 Mid Term Var 01)', N'2025-06-15 01:25:58', N'Available', N'CUI Archive Cache', N'MGT232_Business Finance_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/28', N'https://0xghost-cui.vercel.app/api/download-paper/28'),
        (29, 219, 183, 4, 14, 6, N'01', N'PHY343 - Quantum Mechanics II (FA21 Mid Term Var 01)', N'2025-06-15 01:28:02', N'Available', N'CUI Archive Cache', N'PHY343_Quantum Mechanics II_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/29', N'https://0xghost-cui.vercel.app/api/download-paper/29'),
        (30, 76, 237, 4, 14, 6, N'01', N'EEE241 - Digital Logic Design (FA21 Mid Term Var 01)', N'2025-06-15 01:32:31', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/30', N'https://0xghost-cui.vercel.app/api/download-paper/30'),
        (31, 46, 20, 4, 14, 6, N'01', N'CSC432 - Information Security (FA21 Mid Term Var 01)', N'2025-06-18 21:53:13', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/31', N'https://0xghost-cui.vercel.app/api/download-paper/31'),
        (32, 117, 4, 4, 14, 6, N'01', N'HUM103 - Communication Skills (FA21 Mid Term Var 01)', N'2025-06-18 21:55:05', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/32', N'https://0xghost-cui.vercel.app/api/download-paper/32'),
        (33, 198, 84, 4, 10, 2, N'01', N'MTH262 - Statistics and Probability Theory (FA19 2nd Sessional Var 01)', N'2025-06-18 21:56:42', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/33', N'https://0xghost-cui.vercel.app/api/download-paper/33'),
        (34, 198, 84, 4, 10, 1, N'01', N'MTH262 - Statistics and Probability Theory (FA19 1st Sessional Var 01)', N'2025-06-18 21:57:45', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/34', N'https://0xghost-cui.vercel.app/api/download-paper/34'),
        (35, 198, 84, 4, 10, 4, N'01', N'MTH262 - Statistics and Probability Theory (FA19 Final Term Var 01)', N'2025-06-18 21:58:19', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/35', N'https://0xghost-cui.vercel.app/api/download-paper/35'),
        (36, 117, 4, 4, 10, 2, N'01', N'HUM103 - Communication Skills (FA19 2nd Sessional Var 01)', N'2025-06-18 21:59:30', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/36', N'https://0xghost-cui.vercel.app/api/download-paper/36'),
        (37, 117, 4, 4, 10, 4, N'01', N'HUM103 - Communication Skills (FA19 Final Term Var 01)', N'2025-06-18 22:00:07', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/37', N'https://0xghost-cui.vercel.app/api/download-paper/37'),
        (38, 138, 362, 4, 10, 1, N'01', N'MGT101 - Introduction to Management (FA19 1st Sessional Var 01)', N'2025-06-18 22:01:44', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/38', N'https://0xghost-cui.vercel.app/api/download-paper/38'),
        (39, 138, 362, 4, 10, 2, N'01', N'MGT101 - Introduction to Management (FA19 2nd Sessional Var 01)', N'2025-06-18 22:02:36', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/39', N'https://0xghost-cui.vercel.app/api/download-paper/39'),
        (40, 138, 362, 4, 10, 4, N'01', N'MGT101 - Introduction to Management (FA19 Final Term Var 01)', N'2025-06-18 22:03:31', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/40', N'https://0xghost-cui.vercel.app/api/download-paper/40'),
        (41, 44, 53, 4, 10, 4, N'01', N'CSC371 - Database Systems I (FA19 Final Term Var 01)', N'2025-06-18 22:05:04', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/41', N'https://0xghost-cui.vercel.app/api/download-paper/41'),
        (42, 214, 148, 4, 12, 4, N'01', N'PHY226 - Electromagnetic Theory I (FA20 Final Term Var 01)', N'2025-06-18 22:12:39', N'Available', N'CUI Archive Cache', N'PHY226_Electromagnetic Theory I_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/42', N'https://0xghost-cui.vercel.app/api/download-paper/42'),
        (43, 222, 116, 4, 12, 4, N'01', N'PHY433 - Nuclear Physics (FA20 Final Term Var 01)', N'2025-06-18 22:16:00', N'Available', N'CUI Archive Cache', N'PHY433_Nuclear Physics_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/43', N'https://0xghost-cui.vercel.app/api/download-paper/43'),
        (44, 44, 182, 4, 14, 3, N'01', N'CSC371 - Database Systems I (FA21 Final Term Var 01)', N'2025-06-18 22:17:10', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/44', N'https://0xghost-cui.vercel.app/api/download-paper/44'),
        (45, 37, 327, 4, 14, 3, N'01', N'CSC339 - Data Communication and Computer Networks (FA21 Final Term Var 01)', N'2025-06-18 22:18:57', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/45', N'https://0xghost-cui.vercel.app/api/download-paper/45'),
        (46, 33, 452, 4, 14, 3, N'01', N'CSC325 - Computer Organization and Assembly Language (FA21 Final Term Var 01)', N'2025-06-19 00:11:33', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/46', N'https://0xghost-cui.vercel.app/api/download-paper/46'),
        (47, 19, 358, 4, 14, 3, N'01', N'CSC211 - Data Structures and Algorithms (FA21 Final Term Var 01)', N'2025-06-19 00:11:39', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/47', N'https://0xghost-cui.vercel.app/api/download-paper/47'),
        (48, 1, 347, 4, 14, 4, N'01', N'ACC300 - Contemporary Taxation (FA21 Final Term Var 01)', N'2025-06-19 00:12:50', N'Available', N'CUI Archive Cache', N'ACC300_Contemporary Taxation_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/48', N'https://0xghost-cui.vercel.app/api/download-paper/48'),
        (49, 79, 384, 4, 14, 4, N'01', N'EEE281 - Introduction to Power Engineering (FA21 Final Term Var 01)', N'2025-06-19 00:14:20', N'Available', N'CUI Archive Cache', N'EEE281_Introduction to Power Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/49', N'https://0xghost-cui.vercel.app/api/download-paper/49'),
        (50, 9, 39, 4, 14, 4, N'01', N'CHE111 - Introduction to Chemical Engineering (FA21 Final Term Var 01)', N'2025-06-19 00:15:32', N'Available', N'CUI Archive Cache', N'CHE111_Introduction to Chemical Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/50', N'https://0xghost-cui.vercel.app/api/download-paper/50'),
        (51, 215, 81, 4, 14, 4, N'01', N'PHY229 - Modern Physics (FA21 Final Term Var 01)', N'2025-06-19 00:16:05', N'Available', N'CUI Archive Cache', N'PHY229_Modern Physics_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/51', N'https://0xghost-cui.vercel.app/api/download-paper/51'),
        (52, 159, 186, 4, 14, 4, N'01', N'MGT380 - Global Business Management (FA21 Final Term Var 01)', N'2025-06-19 00:22:01', N'Available', N'CUI Archive Cache', N'MGT380_Global Business Management_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/52', N'https://0xghost-cui.vercel.app/api/download-paper/52'),
        (53, 82, 194, 4, 14, 4, N'01', N'EEE338 - Power Electronics (FA21 Final Term Var 01)', N'2025-06-19 00:25:07', N'Available', N'CUI Archive Cache', N'EEE338_Power Electronics_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/53', N'https://0xghost-cui.vercel.app/api/download-paper/53'),
        (54, 49, 18, 4, 14, 4, N'01', N'CSC455 - Computer Vision (FA21 Final Term Var 01)', N'2025-06-19 00:25:58', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/54', N'https://0xghost-cui.vercel.app/api/download-paper/54'),
        (55, 28, 26, 4, 13, 4, N'01', N'CSC312 - Theory of Automata (SP21 Final Term Var 01)', N'2025-06-19 00:27:04', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/55', N'https://0xghost-cui.vercel.app/api/download-paper/55'),
        (56, 28, 26, 4, 12, 4, N'01', N'CSC312 - Theory of Automata (FA20 Final Term Var 01)', N'2025-06-19 00:27:57', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/56', N'https://0xghost-cui.vercel.app/api/download-paper/56'),
        (57, 46, 20, 4, 14, 4, N'01', N'CSC432 - Information Security (FA21 Final Term Var 01)', N'2025-06-19 00:28:47', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/57', N'https://0xghost-cui.vercel.app/api/download-paper/57'),
        (58, 117, 423, 4, 14, 4, N'01', N'HUM103 - Communication Skills (FA21 Final Term Var 01)', N'2025-06-19 00:29:42', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/58', N'https://0xghost-cui.vercel.app/api/download-paper/58'),
        (59, 188, 105, 4, 14, 4, N'01', N'MTH104 - Calculus and Analytic Geometry (FA21 Final Term Var 01)', N'2025-06-19 00:31:32', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/59', N'https://0xghost-cui.vercel.app/api/download-paper/59'),
        (60, 67, 452, 4, 13, 4, N'01', N'CSE455 - Software Testing (SP21 Final Term Var 01)', N'2025-06-19 00:38:11', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/60', N'https://0xghost-cui.vercel.app/api/download-paper/60'),
        (61, 130, 322, 4, 14, 4, N'01', N'HUM220 - Introduction to Psychology (FA21 Final Term Var 01)', N'2025-06-19 00:39:36', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/61', N'https://0xghost-cui.vercel.app/api/download-paper/61'),
        (62, 198, 3, 4, 14, 4, N'01', N'MTH262 - Statistics and Probability Theory (FA21 Final Term Var 01)', N'2025-06-19 00:41:02', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/62', N'https://0xghost-cui.vercel.app/api/download-paper/62'),
        (63, 81, 111, 4, 14, 4, N'01', N'EEE325 - Control Systems (FA21 Final Term Var 01)', N'2025-06-19 00:42:04', N'Available', N'CUI Archive Cache', N'EEE325_Control Systems_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/63', N'https://0xghost-cui.vercel.app/api/download-paper/63'),
        (64, 84, 137, 4, 14, 4, N'01', N'EEE351 - Principles of Communication Systems (FA21 Final Term Var 01)', N'2025-06-19 00:43:30', N'Available', N'CUI Archive Cache', N'EEE351_Principles of Communication Systems_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/64', N'https://0xghost-cui.vercel.app/api/download-paper/64'),
        (65, 165, 118, 4, 14, 4, N'01', N'MGT501 - Strategic Management (FA21 Final Term Var 01)', N'2025-06-19 00:44:52', N'Available', N'CUI Archive Cache', N'MGT501_Strategic Management_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/65', N'https://0xghost-cui.vercel.app/api/download-paper/65'),
        (66, 162, 30, 4, 14, 4, N'01', N'MGT407 - Contemporary Issues in Management (FA21 Final Term Var 01)', N'2025-06-19 00:45:53', N'Available', N'CUI Archive Cache', N'MGT407_Contemporary Issues in Management_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/66', N'https://0xghost-cui.vercel.app/api/download-paper/66'),
        (67, 148, 406, 4, 14, 4, N'01', N'MGT232 - Business Finance (FA21 Final Term Var 01)', N'2025-06-19 00:53:53', N'Available', N'CUI Archive Cache', N'MGT232_Business Finance_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/67', N'https://0xghost-cui.vercel.app/api/download-paper/67'),
        (68, 145, 382, 4, 10, 4, N'01', N'MGT200 - Management Practices (FA19 Final Term Var 01)', N'2025-06-19 00:55:07', N'Available', N'CUI Archive Cache', N'MGT200_Management Practices_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/68', N'https://0xghost-cui.vercel.app/api/download-paper/68'),
        (69, 169, 285, 4, 14, 4, N'01', N'MGT519 - Strategic Marketing (FA21 Final Term Var 01)', N'2025-06-19 00:58:03', N'Available', N'CUI Archive Cache', N'MGT519_Strategic Marketing_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/69', N'https://0xghost-cui.vercel.app/api/download-paper/69'),
        (70, 169, 285, 4, 14, 6, N'01', N'MGT519 - Strategic Marketing (FA21 Mid Term Var 01)', N'2025-06-19 00:59:03', N'Available', N'CUI Archive Cache', N'MGT519_Strategic Marketing_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/70', N'https://0xghost-cui.vercel.app/api/download-paper/70'),
        (71, 158, 289, 4, 14, 4, N'01', N'MGT370 - Auditing (FA21 Final Term Var 01)', N'2025-06-19 01:01:43', N'Available', N'CUI Archive Cache', N'MGT370_Auditing_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/71', N'https://0xghost-cui.vercel.app/api/download-paper/71'),
        (72, 97, 452, 4, 14, 4, N'01', N'FIN300 - Financial Institution and Markets (FA21 Final Term Var 01)', N'2025-06-19 01:02:58', N'Available', N'CUI Archive Cache', N'FIN300_Financial Institution and Markets_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/72', N'https://0xghost-cui.vercel.app/api/download-paper/72'),
        (73, 174, 353, 4, 14, 4, N'01', N'MGT551 - Human Resource Development (FA21 Final Term Var 01)', N'2025-06-19 01:04:43', N'Available', N'CUI Archive Cache', N'MGT551_Human Resource Development_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/73', N'https://0xghost-cui.vercel.app/api/download-paper/73'),
        (74, 163, 96, 4, 14, 4, N'01', N'MGT433 - Financial Institutions (FA21 Final Term Var 01)', N'2025-06-19 01:06:29', N'Available', N'CUI Archive Cache', N'MGT433_Financial Institutions_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/74', N'https://0xghost-cui.vercel.app/api/download-paper/74'),
        (75, 67, 394, 4, 14, 4, N'01', N'CSE455 - Software Testing (FA21 Final Term Var 01)', N'2025-06-19 01:08:29', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/75', N'https://0xghost-cui.vercel.app/api/download-paper/75'),
        (76, 44, 240, 4, 15, 5, N'01', N'CSC371 - Database Systems I (SP22 Mid Term Var 01)', N'2025-06-19 01:09:25', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/76', N'https://0xghost-cui.vercel.app/api/download-paper/76'),
        (77, 37, 177, 4, 16, 5, N'01', N'CSC339 - Data Communication and Computer Networks (FA22 Mid Term Var 01)', N'2025-06-19 01:10:59', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/77', N'https://0xghost-cui.vercel.app/api/download-paper/77'),
        (78, 31, 20, 4, 15, 5, N'01', N'CSC322 - Operating Systems (SP22 Mid Term Var 01)', N'2025-06-19 01:16:56', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/78', N'https://0xghost-cui.vercel.app/api/download-paper/78'),
        (79, 44, 182, 4, 15, 6, N'01', N'CSC371 - Database Systems I (SP22 Mid Term Var 01)', N'2025-06-19 01:17:31', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/79', N'https://0xghost-cui.vercel.app/api/download-paper/79'),
        (80, 49, 172, 4, 15, 6, N'01', N'CSC455 - Computer Vision (SP22 Mid Term Var 01)', N'2025-06-19 01:22:29', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/80', N'https://0xghost-cui.vercel.app/api/download-paper/80'),
        (81, 138, 341, 4, 15, 6, N'01', N'MGT101 - Introduction to Management (SP22 Mid Term Var 01)', N'2025-06-19 01:23:33', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/81', N'https://0xghost-cui.vercel.app/api/download-paper/81'),
        (82, 31, 449, 4, 15, 6, N'01', N'CSC322 - Operating Systems (SP22 Mid Term Var 01)', N'2025-06-19 01:24:26', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/82', N'https://0xghost-cui.vercel.app/api/download-paper/82'),
        (83, 10, 137, 4, 15, 6, N'01', N'CPE223 - Signals and Systems (SP22 Mid Term Var 01)', N'2025-06-19 01:28:03', N'Available', N'CUI Archive Cache', N'CPE223_Signals and Systems_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/83', N'https://0xghost-cui.vercel.app/api/download-paper/83'),
        (84, 66, 42, 4, 15, 6, N'01', N'CSE356 - Formal Methods (SP22 Mid Term Var 01)', N'2025-06-19 01:29:38', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/84', N'https://0xghost-cui.vercel.app/api/download-paper/84'),
        (85, 37, 232, 4, 15, 6, N'01', N'CSC339 - Data Communication and Computer Networks (SP22 Mid Term Var 01)', N'2025-06-19 01:30:17', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/85', N'https://0xghost-cui.vercel.app/api/download-paper/85'),
        (86, 41, 18, 4, 15, 6, N'01', N'CSC354 - Machine Learning (SP22 Mid Term Var 01)', N'2025-06-19 01:35:33', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/86', N'https://0xghost-cui.vercel.app/api/download-paper/86'),
        (87, 38, 162, 4, 15, 6, N'01', N'CSC347 - Computational Intelligence (SP22 Mid Term Var 01)', N'2025-06-19 01:37:08', N'Available', N'CUI Archive Cache', N'CSC347_Computational Intelligence_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/87', N'https://0xghost-cui.vercel.app/api/download-paper/87'),
        (88, 171, 229, 4, 15, 6, N'01', N'MGT535 - Corporate Finance (SP22 Mid Term Var 01)', N'2025-06-19 01:43:41', N'Available', N'CUI Archive Cache', N'MGT535_Corporate Finance_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/88', N'https://0xghost-cui.vercel.app/api/download-paper/88'),
        (89, 67, 446, 4, 15, 6, N'01', N'CSE455 - Software Testing (SP22 Mid Term Var 01)', N'2025-06-19 01:44:55', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/89', N'https://0xghost-cui.vercel.app/api/download-paper/89'),
        (90, 68, 343, 4, 15, 6, N'01', N'CSE494 - Software Project Management (SP22 Mid Term Var 01)', N'2025-06-19 01:47:08', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/90', N'https://0xghost-cui.vercel.app/api/download-paper/90'),
        (91, 61, 409, 4, 15, 6, N'01', N'CSE304 - Object Oriented Software Engineering (SP22 Mid Term Var 01)', N'2025-06-19 01:47:54', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/91', N'https://0xghost-cui.vercel.app/api/download-paper/91'),
        (92, 44, 182, 4, 15, 6, N'02', N'CSC371 - Database Systems I (SP22 Mid Term Var 02)', N'2025-06-19 01:48:40', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/92', N'https://0xghost-cui.vercel.app/api/download-paper/92'),
        (93, 120, 223, 4, 15, 6, N'01', N'HUM111 - Pakistan Studies (SP22 Mid Term Var 01)', N'2025-06-19 01:49:33', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/93', N'https://0xghost-cui.vercel.app/api/download-paper/93'),
        (94, 70, 7, 4, 15, 6, N'01', N'ECO501 - Econometrics Theory and Applications (SP22 Mid Term Var 01)', N'2025-06-19 01:50:54', N'Available', N'CUI Archive Cache', N'ECO501_Econometrics Theory and Applications_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/94', N'https://0xghost-cui.vercel.app/api/download-paper/94'),
        (95, 135, 297, 4, 15, 6, N'01', N'LAW300 - Corporate Law (SP22 Mid Term Var 01)', N'2025-06-19 01:52:24', N'Available', N'CUI Archive Cache', N'LAW300_Corporate Law_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/95', N'https://0xghost-cui.vercel.app/api/download-paper/95'),
        (96, 198, 127, 4, 15, 6, N'01', N'MTH262 - Statistics and Probability Theory (SP22 Mid Term Var 01)', N'2025-06-19 01:53:38', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/96', N'https://0xghost-cui.vercel.app/api/download-paper/96'),
        (97, 47, 381, 4, 15, 6, N'01', N'CSC441 - Compiler Construction (SP22 Mid Term Var 01)', N'2025-06-19 01:54:23', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/97', N'https://0xghost-cui.vercel.app/api/download-paper/97'),
        (98, 120, 208, 4, 15, 6, N'02', N'HUM111 - Pakistan Studies (SP22 Mid Term Var 02)', N'2025-06-19 01:54:52', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/98', N'https://0xghost-cui.vercel.app/api/download-paper/98'),
        (99, 139, 224, 4, 15, 6, N'01', N'MGT131 - Financial Accounting (SP22 Mid Term Var 01)', N'2025-06-19 01:59:48', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/99', N'https://0xghost-cui.vercel.app/api/download-paper/99'),
        (100, 117, 442, 4, 14, 4, N'02', N'HUM103 - Communication Skills (FA21 Final Term Var 02)', N'2025-06-19 02:00:30', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA21_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/100', N'https://0xghost-cui.vercel.app/api/download-paper/100'),
        (101, 130, 322, 4, 15, 6, N'01', N'HUM220 - Introduction to Psychology (SP22 Mid Term Var 01)', N'2025-06-19 20:50:07', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/101', N'https://0xghost-cui.vercel.app/api/download-paper/101'),
        (102, 209, 116, 4, 15, 6, N'01', N'PHY120 - Electricity, Magnetism and Optics (SP22 Mid Term Var 01)', N'2025-06-19 20:51:43', N'Available', N'CUI Archive Cache', N'PHY120_Electricity, Magnetism and Optics_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/102', N'https://0xghost-cui.vercel.app/api/download-paper/102'),
        (103, 58, 356, 4, 14, 4, N'01', N'CSE291 - Introduction to Software Engineering (FA21 Final Term Var 01)', N'2025-06-19 20:58:30', N'Available', N'CUI Archive Cache', N'CSE291_Introduction to Software Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/103', N'https://0xghost-cui.vercel.app/api/download-paper/103'),
        (104, 90, 88, 4, 15, 6, N'01', N'EEE434 - VLSI Design (SP22 Mid Term Var 01)', N'2025-06-19 21:01:35', N'Available', N'CUI Archive Cache', N'EEE434_VLSI Design_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/104', N'https://0xghost-cui.vercel.app/api/download-paper/104'),
        (105, 58, 356, 4, 14, 6, N'01', N'CSE291 - Introduction to Software Engineering (FA21 Mid Term Var 01)', N'2025-06-19 21:02:29', N'Available', N'CUI Archive Cache', N'CSE291_Introduction to Software Engineering_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/105', N'https://0xghost-cui.vercel.app/api/download-paper/105'),
        (106, 80, 70, 4, 15, 6, N'01', N'EEE324 - Digital Signal Processing (SP22 Mid Term Var 01)', N'2025-06-19 21:06:10', N'Available', N'CUI Archive Cache', N'EEE324_Digital Signal Processing_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/106', N'https://0xghost-cui.vercel.app/api/download-paper/106'),
        (107, 85, 111, 4, 15, 6, N'01', N'EEE371 - Electric Machines (SP22 Mid Term Var 01)', N'2025-06-19 21:08:10', N'Available', N'CUI Archive Cache', N'EEE371_Electric Machines_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/107', N'https://0xghost-cui.vercel.app/api/download-paper/107'),
        (108, 196, 101, 4, 15, 6, N'01', N'MTH242 - Differential Equations (SP22 Mid Term Var 01)', N'2025-06-19 21:08:43', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/108', N'https://0xghost-cui.vercel.app/api/download-paper/108'),
        (109, 148, 161, 4, 15, 6, N'01', N'MGT232 - Business Finance (SP22 Mid Term Var 01)', N'2025-06-19 21:10:02', N'Available', N'CUI Archive Cache', N'MGT232_Business Finance_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/109', N'https://0xghost-cui.vercel.app/api/download-paper/109'),
        (110, 19, 256, 4, 15, 6, N'01', N'CSC211 - Data Structures and Algorithms (SP22 Mid Term Var 01)', N'2025-06-21 09:42:44', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/110', N'https://0xghost-cui.vercel.app/api/download-paper/110'),
        (111, 189, 23, 4, 15, 6, N'01', N'MTH105 - Multivariable Calculus (SP22 Mid Term Var 01)', N'2025-06-21 10:09:17', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/111', N'https://0xghost-cui.vercel.app/api/download-paper/111'),
        (112, 17, 310, 4, 15, 6, N'01', N'CSC110 - Professional Practices for IT (SP22 Mid Term Var 01)', N'2025-06-21 10:14:26', N'Available', N'CUI Archive Cache', N'CSC110_Professional Practices for IT_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/112', N'https://0xghost-cui.vercel.app/api/download-paper/112'),
        (113, 166, 376, 4, 15, 6, N'01', N'MGT502 - Accounting Information System (SP22 Mid Term Var 01)', N'2025-06-21 10:16:17', N'Available', N'CUI Archive Cache', N'MGT502_Accounting Information System_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/113', N'https://0xghost-cui.vercel.app/api/download-paper/113'),
        (114, 37, 327, 4, 15, 4, N'01', N'CSC339 - Data Communication and Computer Networks (SP22 Final Term Var 01)', N'2025-06-21 10:16:55', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/114', N'https://0xghost-cui.vercel.app/api/download-paper/114'),
        (115, 31, 452, 4, 15, 6, N'02', N'CSC322 - Operating Systems (SP22 Mid Term Var 02)', N'2025-06-21 10:20:44', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/115', N'https://0xghost-cui.vercel.app/api/download-paper/115'),
        (116, 196, 101, 4, 15, 4, N'01', N'MTH242 - Differential Equations (SP22 Final Term Var 01)', N'2025-06-21 10:21:25', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/116', N'https://0xghost-cui.vercel.app/api/download-paper/116'),
        (117, 220, 112, 4, 14, 6, N'01', N'PHY350 - Solid State Physics II (FA21 Mid Term Var 01)', N'2025-06-21 10:27:03', N'Available', N'CUI Archive Cache', N'PHY350_Solid State Physics II_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/117', N'https://0xghost-cui.vercel.app/api/download-paper/117'),
        (118, 216, 100, 4, 15, 6, N'01', N'PHY234 - Electronics (SP22 Mid Term Var 01)', N'2025-06-21 10:30:30', N'Available', N'CUI Archive Cache', N'PHY234_Electronics_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/118', N'https://0xghost-cui.vercel.app/api/download-paper/118'),
        (119, 224, 2, 4, 14, 4, N'01', N'PHY462 - Introduction to Nanoscience and Technology (FA21 Final Term Var 01)', N'2025-06-21 10:33:22', N'Available', N'CUI Archive Cache', N'PHY462_Introduction to Nanoscience and Technology_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/119', N'https://0xghost-cui.vercel.app/api/download-paper/119'),
        (120, 225, 252, 4, 14, 4, N'01', N'PHY467 - Statistical Physics II (FA21 Final Term Var 01)', N'2025-06-21 10:38:52', N'Available', N'CUI Archive Cache', N'PHY467_Statistical Physics II_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/120', N'https://0xghost-cui.vercel.app/api/download-paper/120'),
        (121, 31, 9, 4, 15, 4, N'01', N'CSC322 - Operating Systems (SP22 Final Term Var 01)', N'2025-06-21 10:39:53', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/121', N'https://0xghost-cui.vercel.app/api/download-paper/121'),
        (122, 69, 342, 4, 15, 4, N'01', N'ECO300 - Engineering Economics (SP22 Final Term Var 01)', N'2025-06-21 10:42:11', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/122', N'https://0xghost-cui.vercel.app/api/download-paper/122'),
        (123, 80, 70, 4, 15, 4, N'01', N'EEE324 - Digital Signal Processing (SP22 Final Term Var 01)', N'2025-06-21 10:42:52', N'Available', N'CUI Archive Cache', N'EEE324_Digital Signal Processing_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/123', N'https://0xghost-cui.vercel.app/api/download-paper/123'),
        (124, 41, 18, 4, 15, 4, N'01', N'CSC354 - Machine Learning (SP22 Final Term Var 01)', N'2025-06-21 10:43:24', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/124', N'https://0xghost-cui.vercel.app/api/download-paper/124'),
        (125, 66, 42, 4, 15, 4, N'01', N'CSE356 - Formal Methods (SP22 Final Term Var 01)', N'2025-06-21 10:43:47', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/125', N'https://0xghost-cui.vercel.app/api/download-paper/125'),
        (126, 198, 127, 4, 15, 4, N'01', N'MTH262 - Statistics and Probability Theory (SP22 Final Term Var 01)', N'2025-06-21 10:44:27', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/126', N'https://0xghost-cui.vercel.app/api/download-paper/126'),
        (127, 61, 409, 4, 15, 4, N'01', N'CSE304 - Object Oriented Software Engineering (SP22 Final Term Var 01)', N'2025-06-21 10:45:05', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/127', N'https://0xghost-cui.vercel.app/api/download-paper/127'),
        (128, 120, 223, 4, 15, 4, N'01', N'HUM111 - Pakistan Studies (SP22 Final Term Var 01)', N'2025-06-21 10:45:43', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/128', N'https://0xghost-cui.vercel.app/api/download-paper/128'),
        (129, 221, 83, 4, 15, 4, N'01', N'PHY369 - Optics (SP22 Final Term Var 01)', N'2025-06-21 10:46:57', N'Available', N'CUI Archive Cache', N'PHY369_Optics_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/129', N'https://0xghost-cui.vercel.app/api/download-paper/129'),
        (130, 57, 210, 4, 15, 4, N'01', N'CSC573 - Business Management Information Systems (SP22 Final Term Var 01)', N'2025-06-21 10:49:01', N'Available', N'CUI Archive Cache', N'CSC573_Business Management Information Systems_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/130', N'https://0xghost-cui.vercel.app/api/download-paper/130'),
        (131, 209, 116, 4, 15, 4, N'01', N'PHY120 - Electricity, Magnetism and Optics (SP22 Final Term Var 01)', N'2025-06-21 10:49:31', N'Available', N'CUI Archive Cache', N'PHY120_Electricity, Magnetism and Optics_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/131', N'https://0xghost-cui.vercel.app/api/download-paper/131'),
        (132, 130, 322, 4, 15, 4, N'01', N'HUM220 - Introduction to Psychology (SP22 Final Term Var 01)', N'2025-06-21 10:50:11', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/132', N'https://0xghost-cui.vercel.app/api/download-paper/132'),
        (133, 120, 208, 4, 15, 4, N'02', N'HUM111 - Pakistan Studies (SP22 Final Term Var 02)', N'2025-06-21 10:50:46', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/133', N'https://0xghost-cui.vercel.app/api/download-paper/133'),
        (134, 135, 297, 4, 15, 4, N'01', N'LAW300 - Corporate Law (SP22 Final Term Var 01)', N'2025-06-21 10:53:11', N'Available', N'CUI Archive Cache', N'LAW300_Corporate Law_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/134', N'https://0xghost-cui.vercel.app/api/download-paper/134'),
        (135, 62, 159, 4, 15, 4, N'01', N'CSE305 - Software Requirement Engineering (SP22 Final Term Var 01)', N'2025-06-21 10:54:12', N'Available', N'CUI Archive Cache', N'CSE305_Software Requirement Engineering_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/135', N'https://0xghost-cui.vercel.app/api/download-paper/135'),
        (136, 172, 347, 4, 15, 4, N'01', N'MGT538 - Business Taxation (SP22 Final Term Var 01)', N'2025-06-21 10:55:18', N'Available', N'CUI Archive Cache', N'MGT538_Business Taxation_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/136', N'https://0xghost-cui.vercel.app/api/download-paper/136'),
        (137, 140, 215, 4, 15, 4, N'01', N'MGT132 - Principles of Accounting (SP22 Final Term Var 01)', N'2025-06-21 10:58:06', N'Available', N'CUI Archive Cache', N'MGT132_Principles of Accounting_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/137', N'https://0xghost-cui.vercel.app/api/download-paper/137'),
        (138, 51, 34, 4, 15, 4, N'01', N'CSC462 - Artificial Intelligence (SP22 Final Term Var 01)', N'2025-06-21 11:02:38', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/138', N'https://0xghost-cui.vercel.app/api/download-paper/138'),
        (139, 166, 376, 4, 15, 4, N'01', N'MGT502 - Accounting Information System (SP22 Final Term Var 01)', N'2025-06-21 11:03:11', N'Available', N'CUI Archive Cache', N'MGT502_Accounting Information System_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/139', N'https://0xghost-cui.vercel.app/api/download-paper/139'),
        (140, 189, 23, 4, 15, 4, N'01', N'MTH105 - Multivariable Calculus (SP22 Final Term Var 01)', N'2025-06-21 11:03:48', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/140', N'https://0xghost-cui.vercel.app/api/download-paper/140'),
        (141, 91, 367, 4, 15, 4, N'01', N'EEE435 - Industrial Electroncis (SP22 Final Term Var 01)', N'2025-06-21 11:07:24', N'Available', N'CUI Archive Cache', N'EEE435_Industrial Electroncis_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/141', N'https://0xghost-cui.vercel.app/api/download-paper/141'),
        (142, 36, 307, 4, 15, 4, N'01', N'CSC336 - Web Technologies (SP22 Final Term Var 01)', N'2025-06-21 11:07:56', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/142', N'https://0xghost-cui.vercel.app/api/download-paper/142'),
        (143, 189, 141, 4, 15, 4, N'02', N'MTH105 - Multivariable Calculus (SP22 Final Term Var 02)', N'2025-06-21 11:08:51', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/143', N'https://0xghost-cui.vercel.app/api/download-paper/143'),
        (144, 117, 440, 4, 15, 4, N'01', N'HUM103 - Communication Skills (SP22 Final Term Var 01)', N'2025-06-21 11:09:55', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/144', N'https://0xghost-cui.vercel.app/api/download-paper/144'),
        (145, 78, 27, 4, 15, 4, N'01', N'EEE261 - Electromagnetic Theory (SP22 Final Term Var 01)', N'2025-06-21 11:12:04', N'Available', N'CUI Archive Cache', N'EEE261_Electromagnetic Theory_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/145', N'https://0xghost-cui.vercel.app/api/download-paper/145'),
        (146, 76, 320, 4, 15, 4, N'01', N'EEE241 - Digital Logic Design (SP22 Final Term Var 01)', N'2025-06-21 11:12:55', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/146', N'https://0xghost-cui.vercel.app/api/download-paper/146'),
        (147, 189, 102, 4, 15, 4, N'03', N'MTH105 - Multivariable Calculus (SP22 Final Term Var 03)', N'2025-06-21 11:13:34', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP22_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/147', N'https://0xghost-cui.vercel.app/api/download-paper/147'),
        (148, 189, 102, 4, 15, 6, N'02', N'MTH105 - Multivariable Calculus (SP22 Mid Term Var 02)', N'2025-06-21 11:15:02', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/148', N'https://0xghost-cui.vercel.app/api/download-paper/148'),
        (149, 44, 240, 4, 15, 3, N'01', N'CSC371 - Database Systems I (SP22 Final Term Var 01)', N'2025-06-21 11:20:10', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP22_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/149', N'https://0xghost-cui.vercel.app/api/download-paper/149'),
        (150, 117, 374, 4, 15, 4, N'02', N'HUM103 - Communication Skills (SP22 Final Term Var 02)', N'2025-06-21 11:22:16', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/150', N'https://0xghost-cui.vercel.app/api/download-paper/150'),
        (151, 19, 48, 4, 14, 4, N'01', N'CSC211 - Data Structures and Algorithms (FA21 Final Term Var 01)', N'2025-06-21 11:23:19', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/151', N'https://0xghost-cui.vercel.app/api/download-paper/151'),
        (152, 50, 64, 4, 15, 4, N'01', N'CSC461 - Introduction to Data Science (SP22 Final Term Var 01)', N'2025-06-21 11:24:53', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/152', N'https://0xghost-cui.vercel.app/api/download-paper/152'),
        (153, 20, 281, 4, 15, 3, N'01', N'CSC241 - Object Oriented Programming (SP22 Final Term Var 01)', N'2025-06-21 11:25:44', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP22_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/153', N'https://0xghost-cui.vercel.app/api/download-paper/153'),
        (154, 20, 281, 4, 15, 5, N'01', N'CSC241 - Object Oriented Programming (SP22 Mid Term Var 01)', N'2025-06-21 11:26:32', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/154', N'https://0xghost-cui.vercel.app/api/download-paper/154'),
        (155, 154, 279, 4, 15, 4, N'01', N'MGT315 - Financial Reporting (SP22 Final Term Var 01)', N'2025-06-21 11:28:10', N'Available', N'CUI Archive Cache', N'MGT315_Financial Reporting_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/155', N'https://0xghost-cui.vercel.app/api/download-paper/155'),
        (156, 57, 210, 4, 15, 4, N'02', N'CSC573 - Business Management Information Systems (SP22 Final Term Var 02)', N'2025-06-21 11:28:39', N'Available', N'CUI Archive Cache', N'CSC573_Business Management Information Systems_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/156', N'https://0xghost-cui.vercel.app/api/download-paper/156'),
        (157, 67, 394, 4, 10, 1, N'01', N'CSE455 - Software Testing (FA19 1st Sessional Var 01)', N'2025-06-21 11:30:08', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/157', N'https://0xghost-cui.vercel.app/api/download-paper/157'),
        (158, 120, 419, 4, 11, 1, N'01', N'HUM111 - Pakistan Studies (SP20 1st Sessional Var 01)', N'2025-06-21 11:31:07', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/158', N'https://0xghost-cui.vercel.app/api/download-paper/158'),
        (159, 57, 94, 4, 10, 1, N'01', N'CSC573 - Business Management Information Systems (FA19 1st Sessional Var 01)', N'2025-06-21 11:39:52', N'Available', N'CUI Archive Cache', N'CSC573_Business Management Information Systems_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/159', N'https://0xghost-cui.vercel.app/api/download-paper/159'),
        (160, 155, 227, 4, 10, 1, N'01', N'MGT330 - Financial Management (FA19 1st Sessional Var 01)', N'2025-06-21 11:46:01', N'Available', N'CUI Archive Cache', N'MGT330_Financial Management_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/160', N'https://0xghost-cui.vercel.app/api/download-paper/160'),
        (161, 132, 208, 4, 11, 1, N'01', N'HUM320 - Introduction to Sociology (SP20 1st Sessional Var 01)', N'2025-06-21 11:47:38', N'Available', N'CUI Archive Cache', N'HUM320_Introduction to Sociology_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/161', N'https://0xghost-cui.vercel.app/api/download-paper/161'),
        (162, 37, 232, 4, 11, 1, N'01', N'CSC339 - Data Communication and Computer Networks (SP20 1st Sessional Var 01)', N'2025-06-21 11:48:13', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/162', N'https://0xghost-cui.vercel.app/api/download-paper/162'),
        (163, 116, 452, 4, 7, 1, N'01', N'HUM102 - Report Writing Skills (SP18 1st Sessional Var 01)', N'2025-06-21 11:51:10', N'Available', N'CUI Archive Cache', N'HUM102_Report Writing Skills_SP18_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/163', N'https://0xghost-cui.vercel.app/api/download-paper/163'),
        (164, 196, 101, 4, 11, 1, N'01', N'MTH242 - Differential Equations (SP20 1st Sessional Var 01)', N'2025-06-21 11:51:46', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/164', N'https://0xghost-cui.vercel.app/api/download-paper/164'),
        (165, 44, 182, 4, 10, 1, N'01', N'CSC371 - Database Systems I (FA19 1st Sessional Var 01)', N'2025-06-21 11:56:36', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/165', N'https://0xghost-cui.vercel.app/api/download-paper/165'),
        (166, 48, 176, 4, 8, 1, N'01', N'CSC448 - Data Visualization (FA18 1st Sessional Var 01)', N'2025-06-21 11:59:46', N'Available', N'CUI Archive Cache', N'CSC448_Data Visualization_FA18_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/166', N'https://0xghost-cui.vercel.app/api/download-paper/166'),
        (167, 161, 299, 4, 10, 2, N'01', N'MGT403 - Entrepreneurship (FA19 2nd Sessional Var 01)', N'2025-06-21 12:05:00', N'Available', N'CUI Archive Cache', N'MGT403_Entrepreneurship_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/167', N'https://0xghost-cui.vercel.app/api/download-paper/167'),
        (168, 68, 412, 4, 11, 1, N'01', N'CSE494 - Software Project Management (SP20 1st Sessional Var 01)', N'2025-06-21 12:06:02', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/168', N'https://0xghost-cui.vercel.app/api/download-paper/168'),
        (169, 37, 232, 4, 10, 2, N'01', N'CSC339 - Data Communication and Computer Networks (FA19 2nd Sessional Var 01)', N'2025-06-21 12:07:07', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/169', N'https://0xghost-cui.vercel.app/api/download-paper/169'),
        (170, 117, 4, 4, 10, 1, N'01', N'HUM103 - Communication Skills (FA19 1st Sessional Var 01)', N'2025-06-21 12:08:17', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/170', N'https://0xghost-cui.vercel.app/api/download-paper/170'),
        (171, 204, 36, 4, 11, 1, N'01', N'MTH375 - Numerical Computation (SP20 1st Sessional Var 01)', N'2025-06-21 12:13:15', N'Available', N'CUI Archive Cache', N'MTH375_Numerical Computation_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/171', N'https://0xghost-cui.vercel.app/api/download-paper/171'),
        (172, 44, 182, 4, 11, 1, N'01', N'CSC371 - Database Systems I (SP20 1st Sessional Var 01)', N'2025-06-21 12:13:56', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/172', N'https://0xghost-cui.vercel.app/api/download-paper/172'),
        (173, 132, 419, 4, 10, 2, N'01', N'HUM320 - Introduction to Sociology (FA19 2nd Sessional Var 01)', N'2025-06-21 12:16:42', N'Available', N'CUI Archive Cache', N'HUM320_Introduction to Sociology_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/173', N'https://0xghost-cui.vercel.app/api/download-paper/173'),
        (174, 84, 27, 4, 11, 1, N'01', N'EEE351 - Principles of Communication Systems (SP20 1st Sessional Var 01)', N'2025-06-21 12:20:56', N'Available', N'CUI Archive Cache', N'EEE351_Principles of Communication Systems_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/174', N'https://0xghost-cui.vercel.app/api/download-paper/174'),
        (175, 42, 245, 4, 10, 3, N'01', N'CSC356 - Human Computer Interaction (FA19 Final Term Var 01)', N'2025-06-21 12:30:38', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA19_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/175', N'https://0xghost-cui.vercel.app/api/download-paper/175'),
        (176, 53, 172, 4, 9, 1, N'01', N'CSC479 - Data Mining (SP19 1st Sessional Var 01)', N'2025-06-21 12:34:43', N'Available', N'CUI Archive Cache', N'CSC479_Data Mining_SP19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/176', N'https://0xghost-cui.vercel.app/api/download-paper/176'),
        (177, 53, 172, 4, 8, 1, N'01', N'CSC479 - Data Mining (FA18 1st Sessional Var 01)', N'2025-06-21 12:37:17', N'Available', N'CUI Archive Cache', N'CSC479_Data Mining_FA18_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/177', N'https://0xghost-cui.vercel.app/api/download-paper/177'),
        (178, 137, 206, 4, 11, 1, N'01', N'MGT100 - Introduction to Business (SP20 1st Sessional Var 01)', N'2025-06-21 12:39:26', N'Available', N'CUI Archive Cache', N'MGT100_Introduction to Business_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/178', N'https://0xghost-cui.vercel.app/api/download-paper/178'),
        (179, 190, 35, 4, 11, 1, N'01', N'MTH108 - Business Mathematics I (SP20 1st Sessional Var 01)', N'2025-06-21 12:42:36', N'Available', N'CUI Archive Cache', N'MTH108_Business Mathematics I_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/179', N'https://0xghost-cui.vercel.app/api/download-paper/179'),
        (180, 115, 432, 4, 11, 1, N'01', N'HUM100 - English Comprehension and Composition (SP20 1st Sessional Var 01)', N'2025-06-21 12:45:47', N'Available', N'CUI Archive Cache', N'HUM100_English Comprehension and Composition_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/180', N'https://0xghost-cui.vercel.app/api/download-paper/180'),
        (181, 116, 452, 4, 12, 1, N'01', N'HUM102 - Report Writing Skills (FA20 1st Sessional Var 01)', N'2025-06-21 12:49:18', N'Available', N'CUI Archive Cache', N'HUM102_Report Writing Skills_FA20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/181', N'https://0xghost-cui.vercel.app/api/download-paper/181'),
        (182, 133, 207, 4, 11, 1, N'01', N'HUM431 - German (SP20 1st Sessional Var 01)', N'2025-06-21 12:55:09', N'Available', N'CUI Archive Cache', N'HUM431_German_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/182', N'https://0xghost-cui.vercel.app/api/download-paper/182'),
        (183, 216, 100, 4, 15, 6, N'02', N'PHY234 - Electronics (SP22 Mid Term Var 02)', N'2025-06-21 12:55:37', N'Available', N'CUI Archive Cache', N'PHY234_Electronics_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/183', N'https://0xghost-cui.vercel.app/api/download-paper/183'),
        (184, 223, 148, 4, 15, 4, N'01', N'PHY451 - Semiconductor Devices (SP22 Final Term Var 01)', N'2025-06-21 12:56:52', N'Available', N'CUI Archive Cache', N'PHY451_Semiconductor Devices_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/184', N'https://0xghost-cui.vercel.app/api/download-paper/184'),
        (185, 185, 151, 4, 8, 4, N'01', N'MTH101 - Calculus I (FA18 Final Term Var 01)', N'2025-06-21 12:58:50', N'Available', N'CUI Archive Cache', N'MTH101_Calculus I_FA18_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/185', N'https://0xghost-cui.vercel.app/api/download-paper/185'),
        (186, 31, 449, 4, 16, 6, N'01', N'CSC322 - Operating Systems (FA22 Mid Term Var 01)', N'2025-06-21 12:59:30', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/186', N'https://0xghost-cui.vercel.app/api/download-paper/186'),
        (187, 1, 347, 4, 16, 6, N'01', N'ACC300 - Contemporary Taxation (FA22 Mid Term Var 01)', N'2025-06-21 13:00:37', N'Available', N'CUI Archive Cache', N'ACC300_Contemporary Taxation_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/187', N'https://0xghost-cui.vercel.app/api/download-paper/187'),
        (188, 31, 160, 4, 16, 6, N'02', N'CSC322 - Operating Systems (FA22 Mid Term Var 02)', N'2025-06-21 13:01:07', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/188', N'https://0xghost-cui.vercel.app/api/download-paper/188'),
        (189, 210, 140, 4, 16, 6, N'01', N'PHY121 - Applied Physics for Engineers (FA22 Mid Term Var 01)', N'2025-06-21 13:02:57', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/189', N'https://0xghost-cui.vercel.app/api/download-paper/189'),
        (190, 210, 79, 4, 16, 6, N'02', N'PHY121 - Applied Physics for Engineers (FA22 Mid Term Var 02)', N'2025-06-21 13:06:28', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/190', N'https://0xghost-cui.vercel.app/api/download-paper/190'),
        (191, 42, 415, 4, 16, 6, N'01', N'CSC356 - Human Computer Interaction (FA22 Mid Term Var 01)', N'2025-06-21 13:07:10', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/191', N'https://0xghost-cui.vercel.app/api/download-paper/191'),
        (192, 138, 186, 4, 16, 6, N'01', N'MGT101 - Introduction to Management (FA22 Mid Term Var 01)', N'2025-06-21 13:07:39', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/192', N'https://0xghost-cui.vercel.app/api/download-paper/192'),
        (193, 204, 91, 4, 16, 6, N'01', N'MTH375 - Numerical Computation (FA22 Mid Term Var 01)', N'2025-06-21 13:08:14', N'Available', N'CUI Archive Cache', N'MTH375_Numerical Computation_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/193', N'https://0xghost-cui.vercel.app/api/download-paper/193'),
        (194, 83, 305, 4, 16, 6, N'01', N'EEE344 - Digital System Design (FA22 Mid Term Var 01)', N'2025-06-21 13:12:32', N'Available', N'CUI Archive Cache', N'EEE344_Digital System Design_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/194', N'https://0xghost-cui.vercel.app/api/download-paper/194'),
        (195, 229, 405, 4, 16, 6, N'01', N'PSY204 - Experimental Psychology (FA22 Mid Term Var 01)', N'2025-06-21 13:14:59', N'Available', N'CUI Archive Cache', N'PSY204_Experimental Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/195', N'https://0xghost-cui.vercel.app/api/download-paper/195'),
        (196, 36, 307, 4, 16, 6, N'01', N'CSC336 - Web Technologies (FA22 Mid Term Var 01)', N'2025-06-21 13:17:29', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/196', N'https://0xghost-cui.vercel.app/api/download-paper/196'),
        (197, 238, 196, 4, 16, 6, N'01', N'STA233 - Sampling and Sampling Distributions (FA22 Mid Term Var 01)', N'2025-06-21 13:19:01', N'Available', N'CUI Archive Cache', N'STA233_Sampling and Sampling Distributions_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/197', N'https://0xghost-cui.vercel.app/api/download-paper/197'),
        (198, 120, 223, 4, 16, 6, N'01', N'HUM111 - Pakistan Studies (FA22 Mid Term Var 01)', N'2025-06-21 13:19:46', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/198', N'https://0xghost-cui.vercel.app/api/download-paper/198'),
        (199, 120, 424, 4, 16, 6, N'02', N'HUM111 - Pakistan Studies (FA22 Mid Term Var 02)', N'2025-06-21 13:21:22', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/199', N'https://0xghost-cui.vercel.app/api/download-paper/199'),
        (200, 130, 340, 4, 16, 6, N'01', N'HUM220 - Introduction to Psychology (FA22 Mid Term Var 01)', N'2025-06-21 13:21:51', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/200', N'https://0xghost-cui.vercel.app/api/download-paper/200');
    INSERT INTO dbo.[papers] ([paper_id], [course_id], [instructor_id], [campus_id], [batch_id], [exam_type_id], [variant], [paper_title], [uploaded_at], [availability_status], [source_system], [file_name], [view_url], [download_url]) VALUES
        (201, 27, 288, 4, 16, 6, N'01', N'CSC303 - Mobile Application Development (FA22 Mid Term Var 01)', N'2025-06-21 13:22:32', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/201', N'https://0xghost-cui.vercel.app/api/download-paper/201'),
        (202, 28, 26, 4, 16, 6, N'01', N'CSC312 - Theory of Automata (FA22 Mid Term Var 01)', N'2025-06-21 13:23:06', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/202', N'https://0xghost-cui.vercel.app/api/download-paper/202'),
        (203, 130, 322, 4, 16, 6, N'02', N'HUM220 - Introduction to Psychology (FA22 Mid Term Var 02)', N'2025-06-21 13:28:49', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/203', N'https://0xghost-cui.vercel.app/api/download-paper/203'),
        (204, 194, 158, 4, 16, 6, N'01', N'MTH231 - Linear Algebra (FA22 Mid Term Var 01)', N'2025-06-21 13:30:05', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/204', N'https://0xghost-cui.vercel.app/api/download-paper/204'),
        (205, 130, 437, 4, 16, 6, N'03', N'HUM220 - Introduction to Psychology (FA22 Mid Term Var 03)', N'2025-06-21 13:30:51', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/205', N'https://0xghost-cui.vercel.app/api/download-paper/205'),
        (206, 80, 191, 4, 16, 6, N'01', N'EEE324 - Digital Signal Processing (FA22 Mid Term Var 01)', N'2025-06-21 13:33:06', N'Available', N'CUI Archive Cache', N'EEE324_Digital Signal Processing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/206', N'https://0xghost-cui.vercel.app/api/download-paper/206'),
        (207, 40, 452, 4, 16, 6, N'01', N'CSC353 - Computer Graphics (FA22 Mid Term Var 01)', N'2025-06-21 13:39:43', N'Available', N'CUI Archive Cache', N'CSC353_Computer Graphics_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/207', N'https://0xghost-cui.vercel.app/api/download-paper/207'),
        (208, 156, 245, 4, 16, 6, N'01', N'MGT350 - Human Resource Management (FA22 Mid Term Var 01)', N'2025-06-21 13:48:45', N'Available', N'CUI Archive Cache', N'MGT350_Human Resource Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/208', N'https://0xghost-cui.vercel.app/api/download-paper/208'),
        (209, 52, 91, 4, 16, 6, N'01', N'CSC475 - Numerical Computing (FA22 Mid Term Var 01)', N'2025-06-21 13:50:01', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/209', N'https://0xghost-cui.vercel.app/api/download-paper/209'),
        (210, 156, 349, 4, 16, 6, N'02', N'MGT350 - Human Resource Management (FA22 Mid Term Var 02)', N'2025-06-21 13:50:36', N'Available', N'CUI Archive Cache', N'MGT350_Human Resource Management_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/210', N'https://0xghost-cui.vercel.app/api/download-paper/210'),
        (211, 158, 289, 4, 16, 6, N'01', N'MGT370 - Auditing (FA22 Mid Term Var 01)', N'2025-06-21 13:51:03', N'Available', N'CUI Archive Cache', N'MGT370_Auditing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/211', N'https://0xghost-cui.vercel.app/api/download-paper/211'),
        (212, 34, 160, 4, 16, 6, N'01', N'CSC331 - Digital Image Processing (FA22 Mid Term Var 01)', N'2025-06-21 13:51:34', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/212', N'https://0xghost-cui.vercel.app/api/download-paper/212'),
        (213, 194, 425, 4, 16, 6, N'02', N'MTH231 - Linear Algebra (FA22 Mid Term Var 02)', N'2025-06-21 13:52:37', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/213', N'https://0xghost-cui.vercel.app/api/download-paper/213'),
        (214, 234, 350, 4, 16, 6, N'01', N'PSY313 - Psychological Testing I (FA22 Mid Term Var 01)', N'2025-06-21 13:54:47', N'Available', N'CUI Archive Cache', N'PSY313_Psychological Testing I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/214', N'https://0xghost-cui.vercel.app/api/download-paper/214'),
        (215, 236, 293, 4, 16, 6, N'01', N'PSY331 - Elementary Statistics (FA22 Mid Term Var 01)', N'2025-06-21 13:56:11', N'Available', N'CUI Archive Cache', N'PSY331_Elementary Statistics_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/215', N'https://0xghost-cui.vercel.app/api/download-paper/215'),
        (216, 235, 344, 4, 15, 6, N'01', N'PSY330 - Research Methods I (SP22 Mid Term Var 01)', N'2025-06-21 13:59:12', N'Available', N'CUI Archive Cache', N'PSY330_Research Methods I_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/216', N'https://0xghost-cui.vercel.app/api/download-paper/216'),
        (217, 232, 139, 4, 16, 6, N'01', N'PSY211 - Personality Theories II (FA22 Mid Term Var 01)', N'2025-06-21 14:03:21', N'Available', N'CUI Archive Cache', N'PSY211_Personality Theories II_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/217', N'https://0xghost-cui.vercel.app/api/download-paper/217'),
        (218, 228, 451, 4, 16, 6, N'01', N'PSY203 - Introduction to Psychopharmacology (FA22 Mid Term Var 01)', N'2025-06-21 14:04:50', N'Available', N'CUI Archive Cache', N'PSY203_Introduction to Psychopharmacology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/218', N'https://0xghost-cui.vercel.app/api/download-paper/218'),
        (219, 233, 447, 4, 16, 6, N'01', N'PSY312 - Mental Health and Psychopathology I (FA22 Mid Term Var 01)', N'2025-06-21 14:07:23', N'Available', N'CUI Archive Cache', N'PSY312_Mental Health and Psychopathology I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/219', N'https://0xghost-cui.vercel.app/api/download-paper/219'),
        (220, 175, 47, 4, 16, 6, N'01', N'MGT552 - Compensation Management (FA22 Mid Term Var 01)', N'2025-06-21 14:09:57', N'Available', N'CUI Archive Cache', N'MGT552_Compensation Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/220', N'https://0xghost-cui.vercel.app/api/download-paper/220'),
        (221, 176, 382, 4, 16, 6, N'01', N'MGT555 - Performance and Career Management (FA22 Mid Term Var 01)', N'2025-06-21 14:12:36', N'Available', N'CUI Archive Cache', N'MGT555_Performance and Career Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/221', N'https://0xghost-cui.vercel.app/api/download-paper/221'),
        (222, 161, 225, 4, 16, 6, N'01', N'MGT403 - Entrepreneurship (FA22 Mid Term Var 01)', N'2025-06-21 14:14:39', N'Available', N'CUI Archive Cache', N'MGT403_Entrepreneurship_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/222', N'https://0xghost-cui.vercel.app/api/download-paper/222'),
        (223, 37, 232, 4, 16, 6, N'01', N'CSC339 - Data Communication and Computer Networks (FA22 Mid Term Var 01)', N'2025-06-21 14:15:55', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/223', N'https://0xghost-cui.vercel.app/api/download-paper/223'),
        (224, 52, 270, 4, 16, 6, N'02', N'CSC475 - Numerical Computing (FA22 Mid Term Var 02)', N'2025-06-21 14:16:41', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/224', N'https://0xghost-cui.vercel.app/api/download-paper/224'),
        (225, 27, 288, 4, 16, 6, N'02', N'CSC303 - Mobile Application Development (FA22 Mid Term Var 02)', N'2025-06-21 14:17:21', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/225', N'https://0xghost-cui.vercel.app/api/download-paper/225'),
        (226, 49, 172, 4, 16, 6, N'01', N'CSC455 - Computer Vision (FA22 Mid Term Var 01)', N'2025-06-21 14:19:33', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/226', N'https://0xghost-cui.vercel.app/api/download-paper/226'),
        (227, 17, 156, 4, 16, 6, N'01', N'CSC110 - Professional Practices for IT (FA22 Mid Term Var 01)', N'2025-06-21 14:20:52', N'Available', N'CUI Archive Cache', N'CSC110_Professional Practices for IT_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/227', N'https://0xghost-cui.vercel.app/api/download-paper/227'),
        (228, 46, 9, 4, 16, 6, N'01', N'CSC432 - Information Security (FA22 Mid Term Var 01)', N'2025-06-21 14:21:21', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/228', N'https://0xghost-cui.vercel.app/api/download-paper/228'),
        (229, 231, 139, 4, 16, 6, N'01', N'PSY210 - Personality Theories I (FA22 Mid Term Var 01)', N'2025-06-21 14:22:05', N'Available', N'CUI Archive Cache', N'PSY210_Personality Theories I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/229', N'https://0xghost-cui.vercel.app/api/download-paper/229'),
        (230, 233, 379, 4, 16, 6, N'02', N'PSY312 - Mental Health and Psychopathology I (FA22 Mid Term Var 02)', N'2025-06-21 14:22:42', N'Available', N'CUI Archive Cache', N'PSY312_Mental Health and Psychopathology I_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/230', N'https://0xghost-cui.vercel.app/api/download-paper/230'),
        (231, 119, 354, 4, 16, 6, N'01', N'HUM106 - Basic Linguisitcs (FA22 Mid Term Var 01)', N'2025-06-21 14:30:31', N'Available', N'CUI Archive Cache', N'HUM106_Basic Linguisitcs_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/231', N'https://0xghost-cui.vercel.app/api/download-paper/231'),
        (232, 76, 194, 4, 16, 6, N'01', N'EEE241 - Digital Logic Design (FA22 Mid Term Var 01)', N'2025-06-21 14:31:56', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/232', N'https://0xghost-cui.vercel.app/api/download-paper/232'),
        (233, 198, 153, 4, 16, 6, N'01', N'MTH262 - Statistics and Probability Theory (FA22 Mid Term Var 01)', N'2025-06-21 14:32:59', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/233', N'https://0xghost-cui.vercel.app/api/download-paper/233'),
        (234, 20, 74, 4, 16, 6, N'01', N'CSC241 - Object Oriented Programming (FA22 Mid Term Var 01)', N'2025-06-21 14:36:40', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/234', N'https://0xghost-cui.vercel.app/api/download-paper/234'),
        (235, 120, 403, 4, 16, 6, N'03', N'HUM111 - Pakistan Studies (FA22 Mid Term Var 03)', N'2025-06-21 14:37:11', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/235', N'https://0xghost-cui.vercel.app/api/download-paper/235'),
        (236, 51, 34, 4, 16, 6, N'01', N'CSC462 - Artificial Intelligence (FA22 Mid Term Var 01)', N'2025-06-21 14:53:21', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/236', N'https://0xghost-cui.vercel.app/api/download-paper/236'),
        (237, 96, 99, 4, 16, 6, N'01', N'EPE663 - Renewable Energy Technologies (FA22 Mid Term Var 01)', N'2025-06-21 15:04:25', N'Available', N'CUI Archive Cache', N'EPE663_Renewable Energy Technologies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/237', N'https://0xghost-cui.vercel.app/api/download-paper/237'),
        (238, 139, 224, 4, 16, 6, N'01', N'MGT131 - Financial Accounting (FA22 Mid Term Var 01)', N'2025-06-21 15:05:26', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/238', N'https://0xghost-cui.vercel.app/api/download-paper/238'),
        (239, 194, 157, 4, 16, 6, N'03', N'MTH231 - Linear Algebra (FA22 Mid Term Var 03)', N'2025-06-21 15:06:12', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA22_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/239', N'https://0xghost-cui.vercel.app/api/download-paper/239'),
        (240, 41, 18, 4, 16, 6, N'01', N'CSC354 - Machine Learning (FA22 Mid Term Var 01)', N'2025-06-21 15:07:15', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/240', N'https://0xghost-cui.vercel.app/api/download-paper/240'),
        (241, 25, 44, 4, 16, 6, N'01', N'CSC291 - Software Engineering Concepts (FA22 Mid Term Var 01)', N'2025-06-21 15:17:10', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/241', N'https://0xghost-cui.vercel.app/api/download-paper/241'),
        (242, 26, 55, 4, 16, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (FA22 Mid Term Var 01)', N'2025-06-21 15:28:18', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/242', N'https://0xghost-cui.vercel.app/api/download-paper/242'),
        (243, 39, 45, 4, 16, 6, N'01', N'CSC350 - Topics in Software Engineering I (FA22 Mid Term Var 01)', N'2025-06-21 15:36:53', N'Available', N'CUI Archive Cache', N'CSC350_Topics in Software Engineering I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/243', N'https://0xghost-cui.vercel.app/api/download-paper/243'),
        (244, 54, 135, 4, 16, 5, N'01', N'CSC495 - Game Development (FA22 Mid Term Var 01)', N'2025-06-21 15:37:29', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/244', N'https://0xghost-cui.vercel.app/api/download-paper/244'),
        (245, 80, 191, 4, 16, 5, N'01', N'EEE324 - Digital Signal Processing (FA22 Mid Term Var 01)', N'2025-06-21 15:38:16', N'Available', N'CUI Archive Cache', N'EEE324_Digital Signal Processing_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/245', N'https://0xghost-cui.vercel.app/api/download-paper/245'),
        (246, 31, 327, 4, 20, 5, N'01', N'CSC322 - Operating Systems (FA24 Mid Term Var 01)', N'2025-06-21 15:38:50', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/246', N'https://0xghost-cui.vercel.app/api/download-paper/246'),
        (247, 14, 452, 4, 16, 6, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA22 Mid Term Var 01)', N'2025-06-21 15:47:15', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/247', N'https://0xghost-cui.vercel.app/api/download-paper/247'),
        (248, 58, 356, 4, 16, 5, N'01', N'CSE291 - Introduction to Software Engineering (FA22 Mid Term Var 01)', N'2025-06-21 15:47:55', N'Available', N'CUI Archive Cache', N'CSE291_Introduction to Software Engineering_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/248', N'https://0xghost-cui.vercel.app/api/download-paper/248'),
        (249, 62, 48, 4, 16, 6, N'01', N'CSE305 - Software Requirement Engineering (FA22 Mid Term Var 01)', N'2025-06-21 15:49:18', N'Available', N'CUI Archive Cache', N'CSE305_Software Requirement Engineering_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/249', N'https://0xghost-cui.vercel.app/api/download-paper/249'),
        (250, 20, 301, 4, 16, 5, N'01', N'CSC241 - Object Oriented Programming (FA22 Mid Term Var 01)', N'2025-06-21 15:50:00', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/250', N'https://0xghost-cui.vercel.app/api/download-paper/250'),
        (251, 31, 256, 4, 16, 5, N'01', N'CSC322 - Operating Systems (FA22 Mid Term Var 01)', N'2025-06-21 15:50:40', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/251', N'https://0xghost-cui.vercel.app/api/download-paper/251'),
        (252, 37, 144, 4, 16, 6, N'02', N'CSC339 - Data Communication and Computer Networks (FA22 Mid Term Var 02)', N'2025-06-21 15:51:43', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/252', N'https://0xghost-cui.vercel.app/api/download-paper/252'),
        (253, 132, 359, 4, 16, 6, N'01', N'HUM320 - Introduction to Sociology (FA22 Mid Term Var 01)', N'2025-06-21 15:52:16', N'Available', N'CUI Archive Cache', N'HUM320_Introduction to Sociology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/253', N'https://0xghost-cui.vercel.app/api/download-paper/253'),
        (254, 192, 418, 4, 16, 6, N'01', N'MTH161 - Introduction to Statistics (FA22 Mid Term Var 01)', N'2025-06-21 15:55:13', N'Available', N'CUI Archive Cache', N'MTH161_Introduction to Statistics_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/254', N'https://0xghost-cui.vercel.app/api/download-paper/254'),
        (255, 147, 197, 4, 16, 6, N'01', N'MGT231 - Cost Accounting (FA22 Mid Term Var 01)', N'2025-06-21 15:57:15', N'Available', N'CUI Archive Cache', N'MGT231_Cost Accounting_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/255', N'https://0xghost-cui.vercel.app/api/download-paper/255'),
        (256, 128, 143, 4, 16, 6, N'01', N'HUM200 - Business Communication Workshop (FA22 Mid Term Var 01)', N'2025-06-21 15:58:41', N'Available', N'CUI Archive Cache', N'HUM200_Business Communication Workshop_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/256', N'https://0xghost-cui.vercel.app/api/download-paper/256'),
        (257, 146, 219, 4, 16, 6, N'01', N'MGT210 - Fundamentals of Marketing (FA22 Mid Term Var 01)', N'2025-06-21 16:00:21', N'Available', N'CUI Archive Cache', N'MGT210_Fundamentals of Marketing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/257', N'https://0xghost-cui.vercel.app/api/download-paper/257'),
        (258, 31, 449, 4, 16, 3, N'01', N'CSC322 - Operating Systems (FA22 Final Term Var 01)', N'2025-06-21 16:01:14', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA22_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/258', N'https://0xghost-cui.vercel.app/api/download-paper/258'),
        (259, 37, 327, 4, 16, 4, N'01', N'CSC339 - Data Communication and Computer Networks (FA22 Final Term Var 01)', N'2025-06-21 16:02:55', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/259', N'https://0xghost-cui.vercel.app/api/download-paper/259'),
        (260, 132, 421, 4, 16, 4, N'01', N'HUM320 - Introduction to Sociology (FA22 Final Term Var 01)', N'2025-06-21 16:04:33', N'Available', N'CUI Archive Cache', N'HUM320_Introduction to Sociology_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/260', N'https://0xghost-cui.vercel.app/api/download-paper/260'),
        (261, 51, 34, 4, 16, 4, N'01', N'CSC462 - Artificial Intelligence (FA22 Final Term Var 01)', N'2025-06-21 16:05:17', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/261', N'https://0xghost-cui.vercel.app/api/download-paper/261'),
        (262, 51, 162, 4, 16, 3, N'01', N'CSC462 - Artificial Intelligence (FA22 Final Term Var 01)', N'2025-06-21 16:06:14', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA22_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/262', N'https://0xghost-cui.vercel.app/api/download-paper/262'),
        (263, 51, 162, 4, 16, 4, N'02', N'CSC462 - Artificial Intelligence (FA22 Final Term Var 02)', N'2025-06-21 16:10:48', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/263', N'https://0xghost-cui.vercel.app/api/download-paper/263'),
        (264, 51, 34, 4, 15, 6, N'02', N'CSC462 - Artificial Intelligence (SP22 Mid Term Var 02)', N'2025-06-21 16:12:54', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/264', N'https://0xghost-cui.vercel.app/api/download-paper/264'),
        (265, 185, 85, 4, 16, 4, N'01', N'MTH101 - Calculus I (FA22 Final Term Var 01)', N'2025-06-21 16:17:27', N'Available', N'CUI Archive Cache', N'MTH101_Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/265', N'https://0xghost-cui.vercel.app/api/download-paper/265'),
        (266, 46, 9, 4, 16, 4, N'01', N'CSC432 - Information Security (FA22 Final Term Var 01)', N'2025-06-21 16:18:19', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/266', N'https://0xghost-cui.vercel.app/api/download-paper/266'),
        (267, 34, 160, 4, 16, 4, N'01', N'CSC331 - Digital Image Processing (FA22 Final Term Var 01)', N'2025-06-21 16:18:58', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/267', N'https://0xghost-cui.vercel.app/api/download-paper/267'),
        (268, 4, 289, 4, 16, 4, N'01', N'ACC556 - Financial Statement Analysis and Valuation (FA22 Final Term Var 01)', N'2025-06-21 16:20:58', N'Available', N'CUI Archive Cache', N'ACC556_Financial Statement Analysis and Valuation_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/268', N'https://0xghost-cui.vercel.app/api/download-paper/268'),
        (269, 138, 186, 4, 16, 4, N'01', N'MGT101 - Introduction to Management (FA22 Final Term Var 01)', N'2025-06-21 16:21:39', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/269', N'https://0xghost-cui.vercel.app/api/download-paper/269'),
        (270, 185, 151, 4, 16, 4, N'02', N'MTH101 - Calculus I (FA22 Final Term Var 02)', N'2025-06-21 16:22:19', N'Available', N'CUI Archive Cache', N'MTH101_Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/270', N'https://0xghost-cui.vercel.app/api/download-paper/270'),
        (271, 117, 375, 4, 16, 4, N'01', N'HUM103 - Communication Skills (FA22 Final Term Var 01)', N'2025-06-21 16:22:52', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/271', N'https://0xghost-cui.vercel.app/api/download-paper/271'),
        (272, 60, 159, 4, 16, 4, N'01', N'CSE303 - Software Design and Architecture (FA22 Final Term Var 01)', N'2025-06-21 16:24:19', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/272', N'https://0xghost-cui.vercel.app/api/download-paper/272'),
        (273, 50, 452, 4, 16, 4, N'01', N'CSC461 - Introduction to Data Science (FA22 Final Term Var 01)', N'2025-06-21 19:42:26', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/273', N'https://0xghost-cui.vercel.app/api/download-paper/273'),
        (274, 120, 403, 4, 16, 4, N'01', N'HUM111 - Pakistan Studies (FA22 Final Term Var 01)', N'2025-06-27 14:36:06', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/274', N'https://0xghost-cui.vercel.app/api/download-paper/274'),
        (275, 20, 165, 4, 15, 4, N'01', N'CSC241 - Object Oriented Programming (SP22 Final Term Var 01)', N'2025-06-27 14:37:13', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/275', N'https://0xghost-cui.vercel.app/api/download-paper/275'),
        (276, 76, 194, 4, 16, 4, N'01', N'EEE241 - Digital Logic Design (FA22 Final Term Var 01)', N'2025-06-27 14:38:11', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/276', N'https://0xghost-cui.vercel.app/api/download-paper/276'),
        (277, 120, 223, 4, 16, 4, N'02', N'HUM111 - Pakistan Studies (FA22 Final Term Var 02)', N'2025-06-27 14:38:55', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/277', N'https://0xghost-cui.vercel.app/api/download-paper/277'),
        (278, 130, 322, 4, 16, 4, N'01', N'HUM220 - Introduction to Psychology (FA22 Final Term Var 01)', N'2025-06-27 14:39:49', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/278', N'https://0xghost-cui.vercel.app/api/download-paper/278'),
        (279, 130, 340, 4, 16, 4, N'02', N'HUM220 - Introduction to Psychology (FA22 Final Term Var 02)', N'2025-06-27 14:40:23', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/279', N'https://0xghost-cui.vercel.app/api/download-paper/279'),
        (280, 194, 324, 4, 16, 4, N'01', N'MTH231 - Linear Algebra (FA22 Final Term Var 01)', N'2025-06-27 14:41:05', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/280', N'https://0xghost-cui.vercel.app/api/download-paper/280'),
        (281, 30, 198, 4, 16, 4, N'01', N'CSC321 - Microprocessor and Assembly Language (FA22 Final Term Var 01)', N'2025-06-27 14:43:28', N'Available', N'CUI Archive Cache', N'CSC321_Microprocessor and Assembly Language_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/281', N'https://0xghost-cui.vercel.app/api/download-paper/281'),
        (282, 44, 53, 4, 16, 4, N'01', N'CSC371 - Database Systems I (FA22 Final Term Var 01)', N'2025-06-27 14:44:02', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/282', N'https://0xghost-cui.vercel.app/api/download-paper/282'),
        (283, 25, 44, 4, 16, 4, N'01', N'CSC291 - Software Engineering Concepts (FA22 Final Term Var 01)', N'2025-06-27 14:45:00', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/283', N'https://0xghost-cui.vercel.app/api/download-paper/283'),
        (284, 196, 101, 4, 16, 4, N'01', N'MTH242 - Differential Equations (FA22 Final Term Var 01)', N'2025-06-27 14:45:31', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/284', N'https://0xghost-cui.vercel.app/api/download-paper/284'),
        (285, 49, 172, 4, 16, 4, N'01', N'CSC455 - Computer Vision (FA22 Final Term Var 01)', N'2025-06-27 14:47:30', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/285', N'https://0xghost-cui.vercel.app/api/download-paper/285'),
        (286, 95, 69, 4, 16, 4, N'01', N'ENV101 - Fundamentals of Environment Science (FA22 Final Term Var 01)', N'2025-06-27 14:48:50', N'Available', N'CUI Archive Cache', N'ENV101_Fundamentals of Environment Science_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/286', N'https://0xghost-cui.vercel.app/api/download-paper/286'),
        (287, 194, 158, 4, 16, 4, N'02', N'MTH231 - Linear Algebra (FA22 Final Term Var 02)', N'2025-06-27 14:49:31', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/287', N'https://0xghost-cui.vercel.app/api/download-paper/287'),
        (288, 20, 281, 4, 16, 4, N'01', N'CSC241 - Object Oriented Programming (FA22 Final Term Var 01)', N'2025-06-27 14:51:47', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/288', N'https://0xghost-cui.vercel.app/api/download-paper/288'),
        (289, 212, 134, 4, 16, 4, N'01', N'PHY220 - Electric and Magnetic Field (FA22 Final Term Var 01)', N'2025-06-27 15:01:24', N'Available', N'CUI Archive Cache', N'PHY220_Electric and Magnetic Field_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/289', N'https://0xghost-cui.vercel.app/api/download-paper/289'),
        (290, 80, 191, 4, 16, 4, N'01', N'EEE324 - Digital Signal Processing (FA22 Final Term Var 01)', N'2025-06-27 15:02:32', N'Available', N'CUI Archive Cache', N'EEE324_Digital Signal Processing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/290', N'https://0xghost-cui.vercel.app/api/download-paper/290'),
        (291, 215, 16, 4, 16, 4, N'01', N'PHY229 - Modern Physics (FA22 Final Term Var 01)', N'2025-06-27 15:03:29', N'Available', N'CUI Archive Cache', N'PHY229_Modern Physics_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/291', N'https://0xghost-cui.vercel.app/api/download-paper/291'),
        (292, 20, 281, 4, 16, 3, N'02', N'CSC241 - Object Oriented Programming (FA22 Final Term Var 02)', N'2025-06-27 15:03:56', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA22_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/292', N'https://0xghost-cui.vercel.app/api/download-paper/292'),
        (293, 76, 152, 4, 16, 6, N'02', N'EEE241 - Digital Logic Design (FA22 Mid Term Var 02)', N'2025-06-27 15:05:05', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/293', N'https://0xghost-cui.vercel.app/api/download-paper/293'),
        (294, 52, 270, 4, 16, 4, N'01', N'CSC475 - Numerical Computing (FA22 Final Term Var 01)', N'2025-06-27 15:08:11', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/294', N'https://0xghost-cui.vercel.app/api/download-paper/294'),
        (295, 131, 440, 4, 16, 4, N'01', N'HUM221 - International Relations (FA22 Final Term Var 01)', N'2025-06-27 15:11:16', N'Available', N'CUI Archive Cache', N'HUM221_International Relations_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/295', N'https://0xghost-cui.vercel.app/api/download-paper/295'),
        (296, 42, 415, 4, 16, 4, N'01', N'CSC356 - Human Computer Interaction (FA22 Final Term Var 01)', N'2025-06-27 15:13:10', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/296', N'https://0xghost-cui.vercel.app/api/download-paper/296'),
        (297, 50, 93, 4, 16, 4, N'02', N'CSC461 - Introduction to Data Science (FA22 Final Term Var 02)', N'2025-06-27 15:15:09', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/297', N'https://0xghost-cui.vercel.app/api/download-paper/297'),
        (298, 50, 64, 4, 16, 4, N'03', N'CSC461 - Introduction to Data Science (FA22 Final Term Var 03)', N'2025-06-27 15:16:08', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/298', N'https://0xghost-cui.vercel.app/api/download-paper/298'),
        (299, 194, 157, 4, 16, 4, N'03', N'MTH231 - Linear Algebra (FA22 Final Term Var 03)', N'2025-06-27 15:17:21', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/299', N'https://0xghost-cui.vercel.app/api/download-paper/299'),
        (300, 26, 55, 4, 16, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (FA22 Final Term Var 01)', N'2025-06-27 15:18:49', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/300', N'https://0xghost-cui.vercel.app/api/download-paper/300'),
        (301, 31, 164, 4, 16, 4, N'01', N'CSC322 - Operating Systems (FA22 Final Term Var 01)', N'2025-06-27 15:19:40', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/301', N'https://0xghost-cui.vercel.app/api/download-paper/301'),
        (302, 27, 192, 4, 16, 4, N'01', N'CSC303 - Mobile Application Development (FA22 Final Term Var 01)', N'2025-06-27 15:21:00', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/302', N'https://0xghost-cui.vercel.app/api/download-paper/302'),
        (303, 37, 232, 4, 16, 4, N'02', N'CSC339 - Data Communication and Computer Networks (FA22 Final Term Var 02)', N'2025-06-27 15:21:45', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/303', N'https://0xghost-cui.vercel.app/api/download-paper/303'),
        (304, 198, 153, 4, 16, 4, N'01', N'MTH262 - Statistics and Probability Theory (FA22 Final Term Var 01)', N'2025-06-27 15:22:54', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/304', N'https://0xghost-cui.vercel.app/api/download-paper/304'),
        (305, 58, 356, 4, 16, 4, N'01', N'CSE291 - Introduction to Software Engineering (FA22 Final Term Var 01)', N'2025-06-27 15:24:20', N'Available', N'CUI Archive Cache', N'CSE291_Introduction to Software Engineering_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/305', N'https://0xghost-cui.vercel.app/api/download-paper/305'),
        (306, 30, 198, 4, 16, 5, N'01', N'CSC321 - Microprocessor and Assembly Language (FA22 Mid Term Var 01)', N'2025-06-27 15:25:52', N'Available', N'CUI Archive Cache', N'CSC321_Microprocessor and Assembly Language_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/306', N'https://0xghost-cui.vercel.app/api/download-paper/306'),
        (307, 44, 213, 4, 17, 5, N'01', N'CSC371 - Database Systems I (SP23 Mid Term Var 01)', N'2025-06-27 15:27:45', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/307', N'https://0xghost-cui.vercel.app/api/download-paper/307'),
        (308, 117, 4, 4, 17, 6, N'01', N'HUM103 - Communication Skills (SP23 Mid Term Var 01)', N'2025-06-27 15:30:14', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/308', N'https://0xghost-cui.vercel.app/api/download-paper/308'),
        (309, 93, 111, 4, 15, 6, N'01', N'EEE447 - Robotics (SP22 Mid Term Var 01)', N'2025-06-27 15:32:32', N'Available', N'CUI Archive Cache', N'EEE447_Robotics_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/309', N'https://0xghost-cui.vercel.app/api/download-paper/309'),
        (310, 189, 452, 4, 17, 6, N'01', N'MTH105 - Multivariable Calculus (SP23 Mid Term Var 01)', N'2025-06-27 15:35:00', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/310', N'https://0xghost-cui.vercel.app/api/download-paper/310'),
        (311, 67, 446, 4, 15, 6, N'02', N'CSE455 - Software Testing (SP22 Mid Term Var 02)', N'2025-06-27 15:36:16', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/311', N'https://0xghost-cui.vercel.app/api/download-paper/311'),
        (312, 59, 394, 4, 17, 6, N'01', N'CSE302 - Software Quality Engineering (SP23 Mid Term Var 01)', N'2025-06-27 15:37:41', N'Available', N'CUI Archive Cache', N'CSE302_Software Quality Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/312', N'https://0xghost-cui.vercel.app/api/download-paper/312'),
        (313, 196, 101, 4, 17, 6, N'01', N'MTH242 - Differential Equations (SP23 Mid Term Var 01)', N'2025-06-27 15:38:08', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/313', N'https://0xghost-cui.vercel.app/api/download-paper/313'),
        (314, 54, 399, 4, 14, 4, N'01', N'CSC495 - Game Development (FA21 Final Term Var 01)', N'2025-06-27 15:39:43', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/314', N'https://0xghost-cui.vercel.app/api/download-paper/314'),
        (315, 54, 275, 4, 14, 6, N'01', N'CSC495 - Game Development (FA21 Mid Term Var 01)', N'2025-06-27 15:40:48', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/315', N'https://0xghost-cui.vercel.app/api/download-paper/315'),
        (316, 54, 360, 4, 13, 2, N'01', N'CSC495 - Game Development (SP21 2nd Sessional Var 01)', N'2025-06-27 15:42:31', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP21_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/316', N'https://0xghost-cui.vercel.app/api/download-paper/316'),
        (317, 54, 360, 4, 13, 1, N'01', N'CSC495 - Game Development (SP21 1st Sessional Var 01)', N'2025-06-27 15:43:00', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP21_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/317', N'https://0xghost-cui.vercel.app/api/download-paper/317'),
        (318, 60, 159, 4, 17, 6, N'01', N'CSE303 - Software Design and Architecture (SP23 Mid Term Var 01)', N'2025-06-27 15:43:27', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/318', N'https://0xghost-cui.vercel.app/api/download-paper/318'),
        (319, 88, 99, 4, 15, 6, N'01', N'EEE381 - Power Transmission (SP22 Mid Term Var 01)', N'2025-06-27 15:45:09', N'Available', N'CUI Archive Cache', N'EEE381_Power Transmission_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/319', N'https://0xghost-cui.vercel.app/api/download-paper/319'),
        (320, 49, 172, 4, 17, 6, N'01', N'CSC455 - Computer Vision (SP23 Mid Term Var 01)', N'2025-06-27 15:46:11', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/320', N'https://0xghost-cui.vercel.app/api/download-paper/320'),
        (321, 93, 111, 4, 17, 6, N'01', N'EEE447 - Robotics (SP23 Mid Term Var 01)', N'2025-06-27 15:46:57', N'Available', N'CUI Archive Cache', N'EEE447_Robotics_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/321', N'https://0xghost-cui.vercel.app/api/download-paper/321'),
        (322, 60, 159, 4, 16, 6, N'01', N'CSE303 - Software Design and Architecture (FA22 Mid Term Var 01)', N'2025-06-27 15:47:25', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/322', N'https://0xghost-cui.vercel.app/api/download-paper/322'),
        (323, 66, 42, 4, 16, 6, N'01', N'CSE356 - Formal Methods (FA22 Mid Term Var 01)', N'2025-06-27 15:48:05', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/323', N'https://0xghost-cui.vercel.app/api/download-paper/323'),
        (324, 66, 42, 4, 15, 6, N'02', N'CSE356 - Formal Methods (SP22 Mid Term Var 02)', N'2025-06-27 15:48:47', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/324', N'https://0xghost-cui.vercel.app/api/download-paper/324'),
        (325, 26, 55, 4, 17, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (SP23 Mid Term Var 01)', N'2025-06-27 15:49:13', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/325', N'https://0xghost-cui.vercel.app/api/download-paper/325'),
        (326, 44, 182, 4, 17, 6, N'01', N'CSC371 - Database Systems I (SP23 Mid Term Var 01)', N'2025-06-27 15:49:57', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/326', N'https://0xghost-cui.vercel.app/api/download-paper/326'),
        (327, 117, 124, 4, 17, 6, N'02', N'HUM103 - Communication Skills (SP23 Mid Term Var 02)', N'2025-06-27 15:50:28', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/327', N'https://0xghost-cui.vercel.app/api/download-paper/327'),
        (328, 59, 394, 4, 17, 6, N'02', N'CSE302 - Software Quality Engineering (SP23 Mid Term Var 02)', N'2025-06-27 15:50:58', N'Available', N'CUI Archive Cache', N'CSE302_Software Quality Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/328', N'https://0xghost-cui.vercel.app/api/download-paper/328'),
        (329, 161, 306, 4, 13, 4, N'01', N'MGT403 - Entrepreneurship (SP21 Final Term Var 01)', N'2025-06-27 15:52:20', N'Available', N'CUI Archive Cache', N'MGT403_Entrepreneurship_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/329', N'https://0xghost-cui.vercel.app/api/download-paper/329'),
        (330, 36, 307, 4, 17, 6, N'01', N'CSC336 - Web Technologies (SP23 Mid Term Var 01)', N'2025-06-27 15:52:51', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/330', N'https://0xghost-cui.vercel.app/api/download-paper/330'),
        (331, 34, 160, 4, 17, 6, N'01', N'CSC331 - Digital Image Processing (SP23 Mid Term Var 01)', N'2025-06-27 15:53:28', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/331', N'https://0xghost-cui.vercel.app/api/download-paper/331'),
        (332, 27, 300, 4, 17, 6, N'01', N'CSC303 - Mobile Application Development (SP23 Mid Term Var 01)', N'2025-06-27 15:54:13', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/332', N'https://0xghost-cui.vercel.app/api/download-paper/332'),
        (333, 69, 342, 4, 17, 6, N'01', N'ECO300 - Engineering Economics (SP23 Mid Term Var 01)', N'2025-06-27 15:55:13', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/333', N'https://0xghost-cui.vercel.app/api/download-paper/333'),
        (334, 61, 356, 4, 17, 6, N'01', N'CSE304 - Object Oriented Software Engineering (SP23 Mid Term Var 01)', N'2025-06-27 15:55:35', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/334', N'https://0xghost-cui.vercel.app/api/download-paper/334'),
        (335, 19, 74, 4, 17, 6, N'01', N'CSC211 - Data Structures and Algorithms (SP23 Mid Term Var 01)', N'2025-06-27 15:56:05', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/335', N'https://0xghost-cui.vercel.app/api/download-paper/335'),
        (336, 130, 322, 4, 17, 6, N'01', N'HUM220 - Introduction to Psychology (SP23 Mid Term Var 01)', N'2025-06-27 15:56:52', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/336', N'https://0xghost-cui.vercel.app/api/download-paper/336'),
        (337, 31, 164, 4, 17, 6, N'01', N'CSC322 - Operating Systems (SP23 Mid Term Var 01)', N'2025-06-27 15:57:37', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/337', N'https://0xghost-cui.vercel.app/api/download-paper/337'),
        (338, 36, 307, 4, 17, 6, N'02', N'CSC336 - Web Technologies (SP23 Mid Term Var 02)', N'2025-06-27 15:58:51', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/338', N'https://0xghost-cui.vercel.app/api/download-paper/338'),
        (339, 30, 198, 4, 17, 6, N'01', N'CSC321 - Microprocessor and Assembly Language (SP23 Mid Term Var 01)', N'2025-06-27 15:59:37', N'Available', N'CUI Archive Cache', N'CSC321_Microprocessor and Assembly Language_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/339', N'https://0xghost-cui.vercel.app/api/download-paper/339'),
        (340, 34, 59, 4, 17, 6, N'02', N'CSC331 - Digital Image Processing (SP23 Mid Term Var 02)', N'2025-06-27 16:00:47', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/340', N'https://0xghost-cui.vercel.app/api/download-paper/340'),
        (341, 52, 131, 4, 17, 6, N'01', N'CSC475 - Numerical Computing (SP23 Mid Term Var 01)', N'2025-06-27 16:01:23', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/341', N'https://0xghost-cui.vercel.app/api/download-paper/341'),
        (342, 25, 452, 4, 17, 6, N'01', N'CSC291 - Software Engineering Concepts (SP23 Mid Term Var 01)', N'2025-06-27 16:03:03', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/342', N'https://0xghost-cui.vercel.app/api/download-paper/342'),
        (344, 120, 329, 4, 17, 6, N'01', N'HUM111 - Pakistan Studies (SP23 Mid Term Var 01)', N'2025-06-27 16:06:22', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/344', N'https://0xghost-cui.vercel.app/api/download-paper/344'),
        (345, 19, 74, 4, 17, 6, N'02', N'CSC211 - Data Structures and Algorithms (SP23 Mid Term Var 02)', N'2025-06-27 16:07:06', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/345', N'https://0xghost-cui.vercel.app/api/download-paper/345'),
        (346, 198, 153, 4, 17, 6, N'01', N'MTH262 - Statistics and Probability Theory (SP23 Mid Term Var 01)', N'2025-06-27 16:07:46', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/346', N'https://0xghost-cui.vercel.app/api/download-paper/346'),
        (347, 194, 107, 4, 15, 6, N'01', N'MTH231 - Linear Algebra (SP22 Mid Term Var 01)', N'2025-06-27 16:08:34', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/347', N'https://0xghost-cui.vercel.app/api/download-paper/347'),
        (348, 116, 452, 4, 17, 6, N'01', N'HUM102 - Report Writing Skills (SP23 Mid Term Var 01)', N'2025-06-27 16:10:11', N'Available', N'CUI Archive Cache', N'HUM102_Report Writing Skills_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/348', N'https://0xghost-cui.vercel.app/api/download-paper/348'),
        (349, 196, 132, 4, 17, 6, N'02', N'MTH242 - Differential Equations (SP23 Mid Term Var 02)', N'2025-06-27 16:11:11', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/349', N'https://0xghost-cui.vercel.app/api/download-paper/349'),
        (350, 37, 232, 4, 17, 6, N'02', N'CSC339 - Data Communication and Computer Networks (SP23 Mid Term Var 02)', N'2025-06-27 16:11:46', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/350', N'https://0xghost-cui.vercel.app/api/download-paper/350'),
        (351, 120, 200, 4, 17, 6, N'02', N'HUM111 - Pakistan Studies (SP23 Mid Term Var 02)', N'2025-06-27 16:13:37', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/351', N'https://0xghost-cui.vercel.app/api/download-paper/351'),
        (352, 31, 281, 4, 17, 6, N'02', N'CSC322 - Operating Systems (SP23 Mid Term Var 02)', N'2025-06-27 16:14:06', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/352', N'https://0xghost-cui.vercel.app/api/download-paper/352'),
        (353, 62, 159, 4, 17, 6, N'01', N'CSE305 - Software Requirement Engineering (SP23 Mid Term Var 01)', N'2025-06-27 16:14:35', N'Available', N'CUI Archive Cache', N'CSE305_Software Requirement Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/353', N'https://0xghost-cui.vercel.app/api/download-paper/353'),
        (354, 50, 97, 4, 17, 6, N'01', N'CSC461 - Introduction to Data Science (SP23 Mid Term Var 01)', N'2025-06-27 16:16:41', N'Available', N'CUI Archive Cache', N'CSC461_Introduction to Data Science_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/354', N'https://0xghost-cui.vercel.app/api/download-paper/354'),
        (355, 128, 385, 4, 16, 4, N'01', N'HUM200 - Business Communication Workshop (FA22 Final Term Var 01)', N'2025-06-27 16:17:32', N'Available', N'CUI Archive Cache', N'HUM200_Business Communication Workshop_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/355', N'https://0xghost-cui.vercel.app/api/download-paper/355'),
        (356, 147, 197, 4, 16, 4, N'01', N'MGT231 - Cost Accounting (FA22 Final Term Var 01)', N'2025-06-27 16:18:38', N'Available', N'CUI Archive Cache', N'MGT231_Cost Accounting_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/356', N'https://0xghost-cui.vercel.app/api/download-paper/356'),
        (357, 132, 359, 4, 16, 4, N'02', N'HUM320 - Introduction to Sociology (FA22 Final Term Var 02)', N'2025-06-27 16:19:08', N'Available', N'CUI Archive Cache', N'HUM320_Introduction to Sociology_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/357', N'https://0xghost-cui.vercel.app/api/download-paper/357'),
        (358, 134, 265, 4, 16, 4, N'01', N'LAW201 - Business Law (FA22 Final Term Var 01)', N'2025-06-27 16:21:57', N'Available', N'CUI Archive Cache', N'LAW201_Business Law_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/358', N'https://0xghost-cui.vercel.app/api/download-paper/358'),
        (359, 146, 219, 4, 16, 4, N'01', N'MGT210 - Fundamentals of Marketing (FA22 Final Term Var 01)', N'2025-06-27 16:22:31', N'Available', N'CUI Archive Cache', N'MGT210_Fundamentals of Marketing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/359', N'https://0xghost-cui.vercel.app/api/download-paper/359'),
        (360, 192, 334, 4, 16, 4, N'01', N'MTH161 - Introduction to Statistics (FA22 Final Term Var 01)', N'2025-06-27 16:25:18', N'Available', N'CUI Archive Cache', N'MTH161_Introduction to Statistics_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/360', N'https://0xghost-cui.vercel.app/api/download-paper/360'),
        (361, 152, 215, 4, 17, 6, N'01', N'MGT300 - Organizational Behaviour (SP23 Mid Term Var 01)', N'2025-06-27 16:26:52', N'Available', N'CUI Archive Cache', N'MGT300_Organizational Behaviour_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/361', N'https://0xghost-cui.vercel.app/api/download-paper/361'),
        (362, 130, 437, 4, 17, 6, N'02', N'HUM220 - Introduction to Psychology (SP23 Mid Term Var 02)', N'2025-06-27 16:27:42', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/362', N'https://0xghost-cui.vercel.app/api/download-paper/362'),
        (363, 148, 413, 4, 17, 6, N'01', N'MGT232 - Business Finance (SP23 Mid Term Var 01)', N'2025-06-27 16:29:00', N'Available', N'CUI Archive Cache', N'MGT232_Business Finance_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/363', N'https://0xghost-cui.vercel.app/api/download-paper/363'),
        (364, 44, 182, 4, 17, 3, N'01', N'CSC371 - Database Systems I (SP23 Final Term Var 01)', N'2025-06-27 16:30:11', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/364', N'https://0xghost-cui.vercel.app/api/download-paper/364'),
        (365, 31, 256, 4, 17, 3, N'01', N'CSC322 - Operating Systems (SP23 Final Term Var 01)', N'2025-06-27 16:31:32', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/365', N'https://0xghost-cui.vercel.app/api/download-paper/365'),
        (366, 51, 301, 4, 17, 3, N'01', N'CSC462 - Artificial Intelligence (SP23 Final Term Var 01)', N'2025-06-27 16:32:36', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/366', N'https://0xghost-cui.vercel.app/api/download-paper/366'),
        (367, 51, 301, 5, 17, 6, N'01', N'CSC462 - Artificial Intelligence (SP23 Mid Term Var 01)', N'2025-06-27 16:34:24', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/367', N'https://0xghost-cui.vercel.app/api/download-paper/367'),
        (368, 51, 162, 4, 17, 6, N'01', N'CSC462 - Artificial Intelligence (SP23 Mid Term Var 01)', N'2025-06-27 16:35:19', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/368', N'https://0xghost-cui.vercel.app/api/download-paper/368'),
        (369, 130, 437, 4, 17, 6, N'03', N'HUM220 - Introduction to Psychology (SP23 Mid Term Var 03)', N'2025-06-27 16:35:49', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP23_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/369', N'https://0xghost-cui.vercel.app/api/download-paper/369'),
        (370, 148, 413, 4, 17, 6, N'02', N'MGT232 - Business Finance (SP23 Mid Term Var 02)', N'2025-06-27 16:36:34', N'Available', N'CUI Archive Cache', N'MGT232_Business Finance_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/370', N'https://0xghost-cui.vercel.app/api/download-paper/370'),
        (371, 199, 37, 4, 17, 6, N'01', N'MTH264 - Statistical Inference (SP23 Mid Term Var 01)', N'2025-06-27 16:38:29', N'Available', N'CUI Archive Cache', N'MTH264_Statistical Inference_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/371', N'https://0xghost-cui.vercel.app/api/download-paper/371'),
        (372, 139, 197, 4, 17, 6, N'01', N'MGT131 - Financial Accounting (SP23 Mid Term Var 01)', N'2025-06-27 16:39:06', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/372', N'https://0xghost-cui.vercel.app/api/download-paper/372'),
        (373, 152, 215, 4, 17, 6, N'02', N'MGT300 - Organizational Behaviour (SP23 Mid Term Var 02)', N'2025-06-27 16:39:32', N'Available', N'CUI Archive Cache', N'MGT300_Organizational Behaviour_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/373', N'https://0xghost-cui.vercel.app/api/download-paper/373'),
        (374, 147, 197, 4, 14, 4, N'01', N'MGT231 - Cost Accounting (FA21 Final Term Var 01)', N'2025-06-27 16:40:16', N'Available', N'CUI Archive Cache', N'MGT231_Cost Accounting_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/374', N'https://0xghost-cui.vercel.app/api/download-paper/374'),
        (375, 61, 409, 4, 17, 4, N'01', N'CSE304 - Object Oriented Software Engineering (SP23 Final Term Var 01)', N'2025-06-27 16:41:38', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/375', N'https://0xghost-cui.vercel.app/api/download-paper/375'),
        (376, 60, 159, 4, 17, 4, N'01', N'CSE303 - Software Design and Architecture (SP23 Final Term Var 01)', N'2025-06-27 16:43:21', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/376', N'https://0xghost-cui.vercel.app/api/download-paper/376'),
        (377, 195, 425, 4, 17, 4, N'01', N'MTH241 - Ordinary Differential Equations (SP23 Final Term Var 01)', N'2025-06-27 16:45:39', N'Available', N'CUI Archive Cache', N'MTH241_Ordinary Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/377', N'https://0xghost-cui.vercel.app/api/download-paper/377'),
        (378, 61, 409, 4, 17, 4, N'02', N'CSE304 - Object Oriented Software Engineering (SP23 Final Term Var 02)', N'2025-06-27 16:46:25', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/378', N'https://0xghost-cui.vercel.app/api/download-paper/378'),
        (379, 196, 101, 4, 17, 4, N'01', N'MTH242 - Differential Equations (SP23 Final Term Var 01)', N'2025-06-27 16:46:58', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/379', N'https://0xghost-cui.vercel.app/api/download-paper/379'),
        (380, 28, 26, 4, 17, 4, N'01', N'CSC312 - Theory of Automata (SP23 Final Term Var 01)', N'2025-06-27 16:47:45', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/380', N'https://0xghost-cui.vercel.app/api/download-paper/380'),
        (381, 51, 162, 4, 17, 4, N'02', N'CSC462 - Artificial Intelligence (SP23 Final Term Var 02)', N'2025-06-27 16:48:17', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/381', N'https://0xghost-cui.vercel.app/api/download-paper/381'),
        (382, 31, 281, 4, 17, 4, N'01', N'CSC322 - Operating Systems (SP23 Final Term Var 01)', N'2025-06-27 16:48:53', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/382', N'https://0xghost-cui.vercel.app/api/download-paper/382'),
        (383, 196, 101, 4, 17, 4, N'02', N'MTH242 - Differential Equations (SP23 Final Term Var 02)', N'2025-06-27 16:49:26', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/383', N'https://0xghost-cui.vercel.app/api/download-paper/383'),
        (384, 27, 300, 4, 17, 4, N'01', N'CSC303 - Mobile Application Development (SP23 Final Term Var 01)', N'2025-06-27 16:50:09', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/384', N'https://0xghost-cui.vercel.app/api/download-paper/384'),
        (385, 193, 141, 4, 17, 4, N'01', N'MTH211 - Discrete Mathematics (SP23 Final Term Var 01)', N'2025-06-27 16:54:47', N'Available', N'CUI Archive Cache', N'MTH211_Discrete Mathematics_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/385', N'https://0xghost-cui.vercel.app/api/download-paper/385'),
        (386, 42, 198, 4, 15, 4, N'01', N'CSC356 - Human Computer Interaction (SP22 Final Term Var 01)', N'2025-06-27 16:55:08', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/386', N'https://0xghost-cui.vercel.app/api/download-paper/386'),
        (387, 42, 415, 4, 16, 6, N'02', N'CSC356 - Human Computer Interaction (FA22 Mid Term Var 02)', N'2025-06-27 16:56:10', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/387', N'https://0xghost-cui.vercel.app/api/download-paper/387'),
        (388, 42, 415, 4, 16, 4, N'02', N'CSC356 - Human Computer Interaction (FA22 Final Term Var 02)', N'2025-06-27 16:57:21', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/388', N'https://0xghost-cui.vercel.app/api/download-paper/388'),
        (389, 19, 230, 4, 17, 4, N'01', N'CSC211 - Data Structures and Algorithms (SP23 Final Term Var 01)', N'2025-06-27 16:58:12', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/389', N'https://0xghost-cui.vercel.app/api/download-paper/389'),
        (390, 42, 34, 4, 17, 4, N'01', N'CSC356 - Human Computer Interaction (SP23 Final Term Var 01)', N'2025-06-27 16:59:21', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/390', N'https://0xghost-cui.vercel.app/api/download-paper/390'),
        (391, 236, 196, 4, 17, 4, N'01', N'PSY331 - Elementary Statistics (SP23 Final Term Var 01)', N'2025-06-27 16:59:58', N'Available', N'CUI Archive Cache', N'PSY331_Elementary Statistics_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/391', N'https://0xghost-cui.vercel.app/api/download-paper/391'),
        (392, 49, 172, 4, 16, 4, N'02', N'CSC455 - Computer Vision (FA22 Final Term Var 02)', N'2025-06-27 17:00:40', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/392', N'https://0xghost-cui.vercel.app/api/download-paper/392'),
        (393, 25, 452, 4, 17, 4, N'01', N'CSC291 - Software Engineering Concepts (SP23 Final Term Var 01)', N'2025-06-27 17:01:29', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/393', N'https://0xghost-cui.vercel.app/api/download-paper/393'),
        (394, 66, 42, 4, 17, 4, N'01', N'CSE356 - Formal Methods (SP23 Final Term Var 01)', N'2025-06-27 17:02:03', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/394', N'https://0xghost-cui.vercel.app/api/download-paper/394'),
        (395, 38, 172, 4, 17, 4, N'01', N'CSC347 - Computational Intelligence (SP23 Final Term Var 01)', N'2025-06-27 17:02:32', N'Available', N'CUI Archive Cache', N'CSC347_Computational Intelligence_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/395', N'https://0xghost-cui.vercel.app/api/download-paper/395'),
        (396, 52, 332, 4, 16, 4, N'02', N'CSC475 - Numerical Computing (FA22 Final Term Var 02)', N'2025-06-27 17:03:37', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/396', N'https://0xghost-cui.vercel.app/api/download-paper/396'),
        (397, 120, 223, 4, 16, 4, N'03', N'HUM111 - Pakistan Studies (FA22 Final Term Var 03)', N'2025-06-27 17:03:55', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/397', N'https://0xghost-cui.vercel.app/api/download-paper/397'),
        (398, 62, 48, 4, 16, 4, N'01', N'CSE305 - Software Requirement Engineering (FA22 Final Term Var 01)', N'2025-06-27 17:04:28', N'Available', N'CUI Archive Cache', N'CSE305_Software Requirement Engineering_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/398', N'https://0xghost-cui.vercel.app/api/download-paper/398'),
        (399, 37, 232, 4, 16, 4, N'03', N'CSC339 - Data Communication and Computer Networks (FA22 Final Term Var 03)', N'2025-06-27 17:05:11', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/399', N'https://0xghost-cui.vercel.app/api/download-paper/399'),
        (400, 31, 164, 4, 16, 4, N'02', N'CSC322 - Operating Systems (FA22 Final Term Var 02)', N'2025-06-27 17:05:47', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/400', N'https://0xghost-cui.vercel.app/api/download-paper/400'),
        (401, 196, 120, 4, 16, 4, N'02', N'MTH242 - Differential Equations (FA22 Final Term Var 02)', N'2025-06-27 17:07:17', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/401', N'https://0xghost-cui.vercel.app/api/download-paper/401');
    INSERT INTO dbo.[papers] ([paper_id], [course_id], [instructor_id], [campus_id], [batch_id], [exam_type_id], [variant], [paper_title], [uploaded_at], [availability_status], [source_system], [file_name], [view_url], [download_url]) VALUES
        (402, 39, 45, 4, 17, 4, N'01', N'CSC350 - Topics in Software Engineering I (SP23 Final Term Var 01)', N'2025-06-27 17:08:05', N'Available', N'CUI Archive Cache', N'CSC350_Topics in Software Engineering I_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/402', N'https://0xghost-cui.vercel.app/api/download-paper/402'),
        (403, 34, 160, 4, 17, 4, N'01', N'CSC331 - Digital Image Processing (SP23 Final Term Var 01)', N'2025-06-27 17:08:28', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/403', N'https://0xghost-cui.vercel.app/api/download-paper/403'),
        (404, 196, 132, 4, 17, 4, N'03', N'MTH242 - Differential Equations (SP23 Final Term Var 03)', N'2025-06-27 17:09:04', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/404', N'https://0xghost-cui.vercel.app/api/download-paper/404'),
        (405, 25, 452, 4, 17, 4, N'02', N'CSC291 - Software Engineering Concepts (SP23 Final Term Var 02)', N'2025-06-27 17:09:53', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/405', N'https://0xghost-cui.vercel.app/api/download-paper/405'),
        (406, 19, 230, 4, 17, 4, N'02', N'CSC211 - Data Structures and Algorithms (SP23 Final Term Var 02)', N'2025-06-27 17:11:41', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/406', N'https://0xghost-cui.vercel.app/api/download-paper/406'),
        (407, 93, 111, 4, 17, 6, N'02', N'EEE447 - Robotics (SP23 Mid Term Var 02)', N'2025-06-27 17:12:22', N'Available', N'CUI Archive Cache', N'EEE447_Robotics_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/407', N'https://0xghost-cui.vercel.app/api/download-paper/407'),
        (408, 36, 307, 4, 17, 4, N'01', N'CSC336 - Web Technologies (SP23 Final Term Var 01)', N'2025-06-27 17:13:23', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/408', N'https://0xghost-cui.vercel.app/api/download-paper/408'),
        (409, 93, 111, 4, 17, 4, N'01', N'EEE447 - Robotics (SP23 Final Term Var 01)', N'2025-06-27 17:14:09', N'Available', N'CUI Archive Cache', N'EEE447_Robotics_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/409', N'https://0xghost-cui.vercel.app/api/download-paper/409'),
        (410, 36, 307, 4, 15, 4, N'02', N'CSC336 - Web Technologies (SP22 Final Term Var 02)', N'2025-06-27 17:15:21', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/410', N'https://0xghost-cui.vercel.app/api/download-paper/410'),
        (411, 36, 312, 4, 16, 4, N'01', N'CSC336 - Web Technologies (FA22 Final Term Var 01)', N'2025-06-27 17:16:40', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/411', N'https://0xghost-cui.vercel.app/api/download-paper/411'),
        (412, 36, 307, 4, 17, 4, N'02', N'CSC336 - Web Technologies (SP23 Final Term Var 02)', N'2025-06-27 17:17:14', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/412', N'https://0xghost-cui.vercel.app/api/download-paper/412'),
        (413, 130, 322, 4, 17, 4, N'01', N'HUM220 - Introduction to Psychology (SP23 Final Term Var 01)', N'2025-06-27 17:19:59', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/413', N'https://0xghost-cui.vercel.app/api/download-paper/413'),
        (414, 47, 381, 4, 17, 4, N'01', N'CSC441 - Compiler Construction (SP23 Final Term Var 01)', N'2025-06-27 17:20:45', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/414', N'https://0xghost-cui.vercel.app/api/download-paper/414'),
        (415, 26, 55, 4, 17, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (SP23 Final Term Var 01)', N'2025-06-27 17:21:07', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/415', N'https://0xghost-cui.vercel.app/api/download-paper/415'),
        (416, 198, 153, 4, 17, 4, N'01', N'MTH262 - Statistics and Probability Theory (SP23 Final Term Var 01)', N'2025-06-27 17:21:50', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/416', N'https://0xghost-cui.vercel.app/api/download-paper/416'),
        (417, 34, 160, 4, 17, 4, N'02', N'CSC331 - Digital Image Processing (SP23 Final Term Var 02)', N'2025-06-27 17:22:16', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/417', N'https://0xghost-cui.vercel.app/api/download-paper/417'),
        (418, 51, 452, 4, 18, 5, N'01', N'CSC462 - Artificial Intelligence (FA23 Mid Term Var 01)', N'2025-06-27 17:44:56', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/418', N'https://0xghost-cui.vercel.app/api/download-paper/418'),
        (419, 23, 182, 4, 18, 5, N'01', N'CSC270 - Database Systems (FA23 Mid Term Var 01)', N'2025-06-27 17:45:39', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/419', N'https://0xghost-cui.vercel.app/api/download-paper/419'),
        (420, 52, 270, 4, 18, 6, N'01', N'CSC475 - Numerical Computing (FA23 Mid Term Var 01)', N'2025-06-27 17:46:20', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/420', N'https://0xghost-cui.vercel.app/api/download-paper/420'),
        (421, 188, 85, 4, 18, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (FA23 Mid Term Var 01)', N'2025-06-27 17:47:02', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/421', N'https://0xghost-cui.vercel.app/api/download-paper/421'),
        (422, 47, 256, 4, 18, 5, N'01', N'CSC441 - Compiler Construction (FA23 Mid Term Var 01)', N'2025-06-27 17:50:53', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/422', N'https://0xghost-cui.vercel.app/api/download-paper/422'),
        (423, 62, 48, 4, 18, 6, N'01', N'CSE305 - Software Requirement Engineering (FA23 Mid Term Var 01)', N'2025-06-27 17:56:04', N'Available', N'CUI Archive Cache', N'CSE305_Software Requirement Engineering_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/423', N'https://0xghost-cui.vercel.app/api/download-paper/423'),
        (424, 24, 352, 4, 18, 5, N'01', N'CSC275 - Computer Networks (FA23 Mid Term Var 01)', N'2025-06-27 17:56:53', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/424', N'https://0xghost-cui.vercel.app/api/download-paper/424'),
        (425, 139, 265, 4, 17, 6, N'02', N'MGT131 - Financial Accounting (SP23 Mid Term Var 02)', N'2025-06-27 17:58:11', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/425', N'https://0xghost-cui.vercel.app/api/download-paper/425'),
        (426, 182, 425, 4, 16, 6, N'01', N'MTH091 - Pre-Calculus I (FA22 Mid Term Var 01)', N'2025-06-27 18:00:25', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/426', N'https://0xghost-cui.vercel.app/api/download-paper/426'),
        (427, 182, 425, 4, 16, 4, N'01', N'MTH091 - Pre-Calculus I (FA22 Final Term Var 01)', N'2025-06-27 18:02:55', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/427', N'https://0xghost-cui.vercel.app/api/download-paper/427'),
        (428, 138, 299, 4, 16, 4, N'02', N'MGT101 - Introduction to Management (FA22 Final Term Var 02)', N'2025-06-27 18:04:09', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/428', N'https://0xghost-cui.vercel.app/api/download-paper/428'),
        (429, 185, 85, 4, 16, 6, N'01', N'MTH101 - Calculus I (FA22 Mid Term Var 01)', N'2025-06-27 18:05:27', N'Available', N'CUI Archive Cache', N'MTH101_Calculus I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/429', N'https://0xghost-cui.vercel.app/api/download-paper/429'),
        (430, 185, 85, 4, 16, 4, N'03', N'MTH101 - Calculus I (FA22 Final Term Var 03)', N'2025-06-27 18:06:18', N'Available', N'CUI Archive Cache', N'MTH101_Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/430', N'https://0xghost-cui.vercel.app/api/download-paper/430'),
        (431, 227, 170, 4, 18, 6, N'01', N'PHY609 - Advanced Electromagnetic Fields and Waves (FA23 Mid Term Var 01)', N'2025-06-27 18:08:23', N'Available', N'CUI Archive Cache', N'PHY609_Advanced Electromagnetic Fields and Waves_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/431', N'https://0xghost-cui.vercel.app/api/download-paper/431'),
        (432, 46, 9, 4, 18, 6, N'01', N'CSC432 - Information Security (FA23 Mid Term Var 01)', N'2025-06-27 18:08:58', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/432', N'https://0xghost-cui.vercel.app/api/download-paper/432'),
        (433, 117, 375, 4, 16, 6, N'01', N'HUM103 - Communication Skills (FA22 Mid Term Var 01)', N'2025-06-27 18:10:00', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/433', N'https://0xghost-cui.vercel.app/api/download-paper/433'),
        (434, 51, 34, 4, 18, 6, N'01', N'CSC462 - Artificial Intelligence (FA23 Mid Term Var 01)', N'2025-06-27 18:16:00', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/434', N'https://0xghost-cui.vercel.app/api/download-paper/434'),
        (435, 188, 141, 4, 18, 6, N'02', N'MTH104 - Calculus and Analytic Geometry (FA23 Mid Term Var 02)', N'2025-06-27 18:16:52', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/435', N'https://0xghost-cui.vercel.app/api/download-paper/435'),
        (436, 37, 232, 4, 18, 6, N'03', N'CSC339 - Data Communication and Computer Networks (FA23 Mid Term Var 03)', N'2025-06-27 18:17:46', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA23_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/436', N'https://0xghost-cui.vercel.app/api/download-paper/436'),
        (437, 27, 192, 4, 18, 6, N'01', N'CSC303 - Mobile Application Development (FA23 Mid Term Var 01)', N'2025-06-27 18:19:39', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/437', N'https://0xghost-cui.vercel.app/api/download-paper/437'),
        (438, 165, 422, 4, 18, 6, N'01', N'MGT501 - Strategic Management (FA23 Mid Term Var 01)', N'2025-06-27 18:47:39', N'Available', N'CUI Archive Cache', N'MGT501_Strategic Management_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/438', N'https://0xghost-cui.vercel.app/api/download-paper/438'),
        (439, 226, 284, 4, 18, 6, N'01', N'PHY503 - Mathematical and Computational Methods in Physics (FA23 Mid Term Var 01)', N'2025-06-27 20:38:09', N'Available', N'CUI Archive Cache', N'PHY503_Mathematical and Computational Methods in Physics_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/439', N'https://0xghost-cui.vercel.app/api/download-paper/439'),
        (440, 130, 340, 4, 18, 6, N'01', N'HUM220 - Introduction to Psychology (FA23 Mid Term Var 01)', N'2025-06-27 20:38:53', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/440', N'https://0xghost-cui.vercel.app/api/download-paper/440'),
        (441, 130, 322, 4, 18, 6, N'02', N'HUM220 - Introduction to Psychology (FA23 Mid Term Var 02)', N'2025-06-27 20:39:30', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/441', N'https://0xghost-cui.vercel.app/api/download-paper/441'),
        (442, 36, 307, 4, 18, 6, N'01', N'CSC336 - Web Technologies (FA23 Mid Term Var 01)', N'2025-06-27 20:40:22', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/442', N'https://0xghost-cui.vercel.app/api/download-paper/442'),
        (443, 47, 210, 4, 18, 6, N'01', N'CSC441 - Compiler Construction (FA23 Mid Term Var 01)', N'2025-06-27 20:40:58', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/443', N'https://0xghost-cui.vercel.app/api/download-paper/443'),
        (444, 36, 307, 4, 18, 6, N'02', N'CSC336 - Web Technologies (FA23 Mid Term Var 02)', N'2025-06-27 20:42:31', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/444', N'https://0xghost-cui.vercel.app/api/download-paper/444'),
        (445, 137, 206, 4, 18, 6, N'01', N'MGT100 - Introduction to Business (FA23 Mid Term Var 01)', N'2025-06-27 20:52:58', N'Available', N'CUI Archive Cache', N'MGT100_Introduction to Business_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/445', N'https://0xghost-cui.vercel.app/api/download-paper/445'),
        (446, 135, 222, 4, 18, 6, N'01', N'LAW300 - Corporate Law (FA23 Mid Term Var 01)', N'2025-06-27 20:53:57', N'Available', N'CUI Archive Cache', N'LAW300_Corporate Law_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/446', N'https://0xghost-cui.vercel.app/api/download-paper/446'),
        (447, 160, 241, 4, 17, 6, N'01', N'MGT401 - Corporate Governance (SP23 Mid Term Var 01)', N'2025-06-27 20:56:33', N'Available', N'CUI Archive Cache', N'MGT401_Corporate Governance_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/447', N'https://0xghost-cui.vercel.app/api/download-paper/447'),
        (448, 31, 55, 4, 18, 6, N'01', N'CSC322 - Operating Systems (FA23 Mid Term Var 01)', N'2025-06-27 20:57:37', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/448', N'https://0xghost-cui.vercel.app/api/download-paper/448'),
        (449, 24, 144, 4, 18, 6, N'01', N'CSC275 - Computer Networks (FA23 Mid Term Var 01)', N'2025-06-27 21:23:49', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/449', N'https://0xghost-cui.vercel.app/api/download-paper/449'),
        (450, 41, 125, 4, 18, 6, N'01', N'CSC354 - Machine Learning (FA23 Mid Term Var 01)', N'2025-06-27 21:42:34', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/450', N'https://0xghost-cui.vercel.app/api/download-paper/450'),
        (451, 189, 58, 4, 18, 6, N'01', N'MTH105 - Multivariable Calculus (FA23 Mid Term Var 01)', N'2025-06-27 21:54:11', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/451', N'https://0xghost-cui.vercel.app/api/download-paper/451'),
        (452, 196, 101, 4, 18, 6, N'01', N'MTH242 - Differential Equations (FA23 Mid Term Var 01)', N'2025-06-27 21:54:49', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/452', N'https://0xghost-cui.vercel.app/api/download-paper/452'),
        (453, 196, 216, 4, 18, 6, N'02', N'MTH242 - Differential Equations (FA23 Mid Term Var 02)', N'2025-06-27 22:04:22', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/453', N'https://0xghost-cui.vercel.app/api/download-paper/453'),
        (454, 26, 5, 4, 18, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (FA23 Mid Term Var 01)', N'2025-06-27 22:09:38', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/454', N'https://0xghost-cui.vercel.app/api/download-paper/454'),
        (455, 34, 160, 4, 18, 6, N'01', N'CSC331 - Digital Image Processing (FA23 Mid Term Var 01)', N'2025-06-27 22:10:02', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/455', N'https://0xghost-cui.vercel.app/api/download-paper/455'),
        (456, 25, 44, 4, 18, 6, N'01', N'CSC291 - Software Engineering Concepts (FA23 Mid Term Var 01)', N'2025-06-27 22:10:57', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/456', N'https://0xghost-cui.vercel.app/api/download-paper/456'),
        (457, 198, 153, 4, 18, 6, N'01', N'MTH262 - Statistics and Probability Theory (FA23 Mid Term Var 01)', N'2025-06-27 22:12:47', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/457', N'https://0xghost-cui.vercel.app/api/download-paper/457'),
        (458, 188, 141, 4, 18, 6, N'03', N'MTH104 - Calculus and Analytic Geometry (FA23 Mid Term Var 03)', N'2025-06-27 22:13:15', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA23_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/458', N'https://0xghost-cui.vercel.app/api/download-paper/458'),
        (459, 19, 414, 4, 18, 6, N'01', N'CSC211 - Data Structures and Algorithms (FA23 Mid Term Var 01)', N'2025-06-27 22:13:53', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/459', N'https://0xghost-cui.vercel.app/api/download-paper/459'),
        (460, 47, 210, 4, 18, 6, N'02', N'CSC441 - Compiler Construction (FA23 Mid Term Var 02)', N'2025-06-27 22:14:34', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/460', N'https://0xghost-cui.vercel.app/api/download-paper/460'),
        (461, 33, 277, 4, 18, 6, N'01', N'CSC325 - Computer Organization and Assembly Language (FA23 Mid Term Var 01)', N'2025-06-27 22:15:34', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/461', N'https://0xghost-cui.vercel.app/api/download-paper/461'),
        (462, 117, 375, 4, 18, 6, N'01', N'HUM103 - Communication Skills (FA23 Mid Term Var 01)', N'2025-06-27 22:16:20', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/462', N'https://0xghost-cui.vercel.app/api/download-paper/462'),
        (463, 23, 182, 4, 18, 6, N'01', N'CSC270 - Database Systems (FA23 Mid Term Var 01)', N'2025-06-27 22:16:59', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/463', N'https://0xghost-cui.vercel.app/api/download-paper/463'),
        (464, 87, 384, 4, 18, 6, N'01', N'EEE375 - Power Distribution and Utilization (FA23 Mid Term Var 01)', N'2025-06-27 22:18:24', N'Available', N'CUI Archive Cache', N'EEE375_Power Distribution and Utilization_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/464', N'https://0xghost-cui.vercel.app/api/download-paper/464'),
        (465, 94, 1, 4, 18, 6, N'01', N'EEE488 - Renewable and Alternate Energy Systems (FA23 Mid Term Var 01)', N'2025-06-27 22:19:49', N'Available', N'CUI Archive Cache', N'EEE488_Renewable and Alternate Energy Systems_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/465', N'https://0xghost-cui.vercel.app/api/download-paper/465'),
        (466, 42, 426, 4, 18, 5, N'01', N'CSC356 - Human Computer Interaction (FA23 Mid Term Var 01)', N'2025-06-27 22:20:42', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/466', N'https://0xghost-cui.vercel.app/api/download-paper/466'),
        (467, 16, 372, 4, 18, 3, N'01', N'CSC103 - Programming Fundamentals (FA23 Final Term Var 01)', N'2025-06-27 22:21:48', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/467', N'https://0xghost-cui.vercel.app/api/download-paper/467'),
        (468, 47, 210, 4, 18, 3, N'01', N'CSC441 - Compiler Construction (FA23 Final Term Var 01)', N'2025-06-27 22:22:47', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/468', N'https://0xghost-cui.vercel.app/api/download-paper/468'),
        (469, 31, 281, 4, 18, 3, N'01', N'CSC322 - Operating Systems (FA23 Final Term Var 01)', N'2025-06-27 22:23:25', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/469', N'https://0xghost-cui.vercel.app/api/download-paper/469'),
        (470, 31, 281, 4, 18, 3, N'02', N'CSC322 - Operating Systems (FA23 Final Term Var 02)', N'2025-06-27 22:24:04', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA23_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/470', N'https://0xghost-cui.vercel.app/api/download-paper/470'),
        (471, 44, 182, 4, 18, 3, N'01', N'CSC371 - Database Systems I (FA23 Final Term Var 01)', N'2025-06-27 22:24:41', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/471', N'https://0xghost-cui.vercel.app/api/download-paper/471'),
        (472, 33, 277, 4, 18, 3, N'01', N'CSC325 - Computer Organization and Assembly Language (FA23 Final Term Var 01)', N'2025-06-27 22:25:33', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/472', N'https://0xghost-cui.vercel.app/api/download-paper/472'),
        (473, 24, 234, 4, 18, 4, N'01', N'CSC275 - Computer Networks (FA23 Final Term Var 01)', N'2025-06-27 22:26:45', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/473', N'https://0xghost-cui.vercel.app/api/download-paper/473'),
        (474, 40, 363, 4, 18, 3, N'01', N'CSC353 - Computer Graphics (FA23 Final Term Var 01)', N'2025-06-27 22:27:41', N'Available', N'CUI Archive Cache', N'CSC353_Computer Graphics_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/474', N'https://0xghost-cui.vercel.app/api/download-paper/474'),
        (475, 42, 426, 4, 18, 3, N'01', N'CSC356 - Human Computer Interaction (FA23 Final Term Var 01)', N'2025-06-27 22:28:03', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/475', N'https://0xghost-cui.vercel.app/api/download-paper/475'),
        (476, 16, 275, 4, 18, 3, N'02', N'CSC103 - Programming Fundamentals (FA23 Final Term Var 02)', N'2025-06-27 22:28:38', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA23_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/476', N'https://0xghost-cui.vercel.app/api/download-paper/476'),
        (477, 27, 300, 4, 18, 4, N'01', N'CSC303 - Mobile Application Development (FA23 Final Term Var 01)', N'2025-06-27 22:29:38', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/477', N'https://0xghost-cui.vercel.app/api/download-paper/477'),
        (478, 40, 363, 4, 18, 3, N'02', N'CSC353 - Computer Graphics (FA23 Final Term Var 02)', N'2025-06-27 22:30:19', N'Available', N'CUI Archive Cache', N'CSC353_Computer Graphics_FA23_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/478', N'https://0xghost-cui.vercel.app/api/download-paper/478'),
        (479, 26, 5, 4, 18, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (FA23 Final Term Var 01)', N'2025-06-27 22:30:48', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/479', N'https://0xghost-cui.vercel.app/api/download-paper/479'),
        (480, 19, 230, 4, 18, 4, N'01', N'CSC211 - Data Structures and Algorithms (FA23 Final Term Var 01)', N'2025-06-27 22:31:33', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/480', N'https://0xghost-cui.vercel.app/api/download-paper/480'),
        (481, 34, 160, 4, 18, 4, N'01', N'CSC331 - Digital Image Processing (FA23 Final Term Var 01)', N'2025-06-27 22:32:03', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/481', N'https://0xghost-cui.vercel.app/api/download-paper/481'),
        (482, 42, 198, 4, 18, 4, N'01', N'CSC356 - Human Computer Interaction (FA23 Final Term Var 01)', N'2025-06-27 22:32:40', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/482', N'https://0xghost-cui.vercel.app/api/download-paper/482'),
        (483, 153, 75, 4, 18, 4, N'01', N'MGT301 - Research Tools and Techniques (FA23 Final Term Var 01)', N'2025-06-27 22:34:36', N'Available', N'CUI Archive Cache', N'MGT301_Research Tools and Techniques_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/483', N'https://0xghost-cui.vercel.app/api/download-paper/483'),
        (484, 36, 307, 4, 18, 4, N'01', N'CSC336 - Web Technologies (FA23 Final Term Var 01)', N'2025-06-27 22:35:17', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/484', N'https://0xghost-cui.vercel.app/api/download-paper/484'),
        (485, 140, 289, 4, 18, 4, N'01', N'MGT132 - Principles of Accounting (FA23 Final Term Var 01)', N'2025-06-27 22:35:36', N'Available', N'CUI Archive Cache', N'MGT132_Principles of Accounting_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/485', N'https://0xghost-cui.vercel.app/api/download-paper/485'),
        (486, 52, 270, 4, 18, 4, N'01', N'CSC475 - Numerical Computing (FA23 Final Term Var 01)', N'2025-06-27 22:36:02', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/486', N'https://0xghost-cui.vercel.app/api/download-paper/486'),
        (487, 49, 18, 4, 18, 4, N'01', N'CSC455 - Computer Vision (FA23 Final Term Var 01)', N'2025-06-27 22:36:27', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/487', N'https://0xghost-cui.vercel.app/api/download-paper/487'),
        (488, 211, 253, 4, 18, 4, N'01', N'PHY124 - Applied Physics (FA23 Final Term Var 01)', N'2025-06-27 22:37:31', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/488', N'https://0xghost-cui.vercel.app/api/download-paper/488'),
        (489, 57, 326, 4, 18, 4, N'01', N'CSC573 - Business Management Information Systems (FA23 Final Term Var 01)', N'2025-06-27 22:38:02', N'Available', N'CUI Archive Cache', N'CSC573_Business Management Information Systems_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/489', N'https://0xghost-cui.vercel.app/api/download-paper/489'),
        (490, 154, 32, 4, 18, 4, N'01', N'MGT315 - Financial Reporting (FA23 Final Term Var 01)', N'2025-06-27 22:38:31', N'Available', N'CUI Archive Cache', N'MGT315_Financial Reporting_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/490', N'https://0xghost-cui.vercel.app/api/download-paper/490'),
        (491, 166, 243, 4, 18, 4, N'01', N'MGT502 - Accounting Information System (FA23 Final Term Var 01)', N'2025-06-27 22:39:13', N'Available', N'CUI Archive Cache', N'MGT502_Accounting Information System_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/491', N'https://0xghost-cui.vercel.app/api/download-paper/491'),
        (492, 31, 55, 4, 18, 4, N'01', N'CSC322 - Operating Systems (FA23 Final Term Var 01)', N'2025-06-27 22:40:02', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/492', N'https://0xghost-cui.vercel.app/api/download-paper/492'),
        (493, 117, 375, 4, 18, 4, N'01', N'HUM103 - Communication Skills (FA23 Final Term Var 01)', N'2025-06-27 22:40:26', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/493', N'https://0xghost-cui.vercel.app/api/download-paper/493'),
        (494, 121, 421, 4, 18, 4, N'01', N'HUM112 - Islamic Studies (FA23 Final Term Var 01)', N'2025-06-27 22:41:47', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/494', N'https://0xghost-cui.vercel.app/api/download-paper/494'),
        (495, 14, 239, 4, 18, 6, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA23 Mid Term Var 01)', N'2025-06-27 22:42:58', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/495', N'https://0xghost-cui.vercel.app/api/download-paper/495'),
        (496, 121, 57, 4, 18, 4, N'02', N'HUM112 - Islamic Studies (FA23 Final Term Var 02)', N'2025-06-27 22:43:32', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/496', N'https://0xghost-cui.vercel.app/api/download-paper/496'),
        (497, 182, 319, 4, 18, 4, N'01', N'MTH091 - Pre-Calculus I (FA23 Final Term Var 01)', N'2025-06-27 22:44:05', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/497', N'https://0xghost-cui.vercel.app/api/download-paper/497'),
        (498, 211, 134, 4, 18, 4, N'02', N'PHY124 - Applied Physics (FA23 Final Term Var 02)', N'2025-06-27 22:44:48', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/498', N'https://0xghost-cui.vercel.app/api/download-paper/498'),
        (499, 226, 284, 4, 18, 4, N'01', N'PHY503 - Mathematical and Computational Methods in Physics (FA23 Final Term Var 01)', N'2025-06-27 22:48:13', N'Available', N'CUI Archive Cache', N'PHY503_Mathematical and Computational Methods in Physics_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/499', N'https://0xghost-cui.vercel.app/api/download-paper/499'),
        (500, 121, 221, 4, 18, 4, N'03', N'HUM112 - Islamic Studies (FA23 Final Term Var 03)', N'2025-06-27 22:49:16', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA23_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/500', N'https://0xghost-cui.vercel.app/api/download-paper/500'),
        (501, 47, 210, 4, 18, 4, N'01', N'CSC441 - Compiler Construction (FA23 Final Term Var 01)', N'2025-06-27 22:49:46', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/501', N'https://0xghost-cui.vercel.app/api/download-paper/501'),
        (502, 28, 26, 4, 18, 4, N'01', N'CSC312 - Theory of Automata (FA23 Final Term Var 01)', N'2025-06-27 22:51:18', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/502', N'https://0xghost-cui.vercel.app/api/download-paper/502'),
        (503, 14, 400, 4, 18, 4, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA23 Final Term Var 01)', N'2025-06-27 22:56:17', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/503', N'https://0xghost-cui.vercel.app/api/download-paper/503'),
        (504, 49, 18, 4, 18, 4, N'02', N'CSC455 - Computer Vision (FA23 Final Term Var 02)', N'2025-06-27 22:56:44', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/504', N'https://0xghost-cui.vercel.app/api/download-paper/504'),
        (505, 196, 101, 4, 18, 4, N'01', N'MTH242 - Differential Equations (FA23 Final Term Var 01)', N'2025-06-27 22:57:05', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/505', N'https://0xghost-cui.vercel.app/api/download-paper/505'),
        (506, 135, 265, 4, 18, 4, N'01', N'LAW300 - Corporate Law (FA23 Final Term Var 01)', N'2025-06-27 22:57:47', N'Available', N'CUI Archive Cache', N'LAW300_Corporate Law_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/506', N'https://0xghost-cui.vercel.app/api/download-paper/506'),
        (507, 168, 452, 4, 18, 4, N'01', N'MGT516 - Service Marketing (FA23 Final Term Var 01)', N'2025-06-27 23:00:37', N'Available', N'CUI Archive Cache', N'MGT516_Service Marketing_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/507', N'https://0xghost-cui.vercel.app/api/download-paper/507'),
        (508, 24, 144, 4, 18, 4, N'02', N'CSC275 - Computer Networks (FA23 Final Term Var 02)', N'2025-06-27 23:01:03', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/508', N'https://0xghost-cui.vercel.app/api/download-paper/508'),
        (509, 138, 318, 4, 18, 4, N'01', N'MGT101 - Introduction to Management (FA23 Final Term Var 01)', N'2025-06-27 23:01:48', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/509', N'https://0xghost-cui.vercel.app/api/download-paper/509'),
        (510, 211, 16, 4, 18, 4, N'03', N'PHY124 - Applied Physics (FA23 Final Term Var 03)', N'2025-06-27 23:03:23', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA23_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/510', N'https://0xghost-cui.vercel.app/api/download-paper/510'),
        (511, 54, 399, 4, 19, 5, N'01', N'CSC495 - Game Development (SP24 Mid Term Var 01)', N'2025-06-27 23:06:24', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/511', N'https://0xghost-cui.vercel.app/api/download-paper/511'),
        (512, 36, 300, 4, 19, 5, N'01', N'CSC336 - Web Technologies (SP24 Mid Term Var 01)', N'2025-06-27 23:10:39', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/512', N'https://0xghost-cui.vercel.app/api/download-paper/512'),
        (513, 32, 281, 4, 19, 5, N'01', N'CSC323 - Principles of Operating Systems (SP24 Mid Term Var 01)', N'2025-06-27 23:12:12', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/513', N'https://0xghost-cui.vercel.app/api/download-paper/513'),
        (514, 47, 210, 4, 19, 5, N'01', N'CSC441 - Compiler Construction (SP24 Mid Term Var 01)', N'2025-06-27 23:14:02', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/514', N'https://0xghost-cui.vercel.app/api/download-paper/514'),
        (515, 51, 330, 4, 19, 5, N'01', N'CSC462 - Artificial Intelligence (SP24 Mid Term Var 01)', N'2025-06-27 23:22:41', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/515', N'https://0xghost-cui.vercel.app/api/download-paper/515'),
        (516, 20, 313, 4, 19, 5, N'01', N'CSC241 - Object Oriented Programming (SP24 Mid Term Var 01)', N'2025-06-27 23:23:30', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/516', N'https://0xghost-cui.vercel.app/api/download-paper/516'),
        (517, 51, 330, 4, 19, 5, N'02', N'CSC462 - Artificial Intelligence (SP24 Mid Term Var 02)', N'2025-06-27 23:23:51', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/517', N'https://0xghost-cui.vercel.app/api/download-paper/517'),
        (518, 51, 330, 4, 19, 5, N'03', N'CSC462 - Artificial Intelligence (SP24 Mid Term Var 03)', N'2025-06-27 23:24:31', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Mid Term_Lab_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/518', N'https://0xghost-cui.vercel.app/api/download-paper/518'),
        (519, 47, 345, 4, 19, 5, N'02', N'CSC441 - Compiler Construction (SP24 Mid Term Var 02)', N'2025-06-27 23:25:16', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/519', N'https://0xghost-cui.vercel.app/api/download-paper/519'),
        (520, 23, 452, 4, 19, 5, N'01', N'CSC270 - Database Systems (SP24 Mid Term Var 01)', N'2025-06-27 23:41:55', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/520', N'https://0xghost-cui.vercel.app/api/download-paper/520'),
        (521, 36, 193, 4, 19, 5, N'02', N'CSC336 - Web Technologies (SP24 Mid Term Var 02)', N'2025-06-27 23:42:36', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/521', N'https://0xghost-cui.vercel.app/api/download-paper/521'),
        (522, 16, 74, 4, 19, 5, N'01', N'CSC103 - Programming Fundamentals (SP24 Mid Term Var 01)', N'2025-06-27 23:43:33', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/522', N'https://0xghost-cui.vercel.app/api/download-paper/522'),
        (523, 14, 239, 4, 19, 5, N'01', N'CSC101 - Applications of Information and Communication Technologies (SP24 Mid Term Var 01)', N'2025-06-27 23:43:58', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/523', N'https://0xghost-cui.vercel.app/api/download-paper/523'),
        (524, 14, 239, 4, 19, 5, N'02', N'CSC101 - Applications of Information and Communication Technologies (SP24 Mid Term Var 02)', N'2025-06-27 23:44:40', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/524', N'https://0xghost-cui.vercel.app/api/download-paper/524'),
        (525, 211, 226, 4, 18, 6, N'01', N'PHY124 - Applied Physics (FA23 Mid Term Var 01)', N'2025-06-27 23:45:29', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/525', N'https://0xghost-cui.vercel.app/api/download-paper/525'),
        (526, 14, 239, 4, 18, 6, N'02', N'CSC101 - Applications of Information and Communication Technologies (FA23 Mid Term Var 02)', N'2025-06-27 23:46:16', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/526', N'https://0xghost-cui.vercel.app/api/download-paper/526'),
        (527, 182, 319, 4, 18, 4, N'02', N'MTH091 - Pre-Calculus I (FA23 Final Term Var 02)', N'2025-06-27 23:48:36', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/527', N'https://0xghost-cui.vercel.app/api/download-paper/527'),
        (528, 211, 81, 4, 18, 6, N'02', N'PHY124 - Applied Physics (FA23 Mid Term Var 02)', N'2025-06-27 23:49:01', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/528', N'https://0xghost-cui.vercel.app/api/download-paper/528'),
        (529, 118, 333, 4, 17, 6, N'01', N'HUM104 - Functional English (SP23 Mid Term Var 01)', N'2025-06-27 23:51:34', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/529', N'https://0xghost-cui.vercel.app/api/download-paper/529'),
        (530, 20, 230, 4, 18, 6, N'01', N'CSC241 - Object Oriented Programming (FA23 Mid Term Var 01)', N'2025-06-28 00:01:14', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/530', N'https://0xghost-cui.vercel.app/api/download-paper/530'),
        (531, 86, 1, 4, 19, 6, N'01', N'EEE374 - Electrical Measurements and Instrumentation (SP24 Mid Term Var 01)', N'2025-06-28 00:02:35', N'Available', N'CUI Archive Cache', N'EEE374_Electrical Measurements and Instrumentation_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/531', N'https://0xghost-cui.vercel.app/api/download-paper/531'),
        (532, 46, 9, 4, 19, 6, N'01', N'CSC432 - Information Security (SP24 Mid Term Var 01)', N'2025-06-28 00:03:04', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/532', N'https://0xghost-cui.vercel.app/api/download-paper/532'),
        (533, 47, 345, 4, 19, 6, N'01', N'CSC441 - Compiler Construction (SP24 Mid Term Var 01)', N'2025-06-28 00:08:28', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/533', N'https://0xghost-cui.vercel.app/api/download-paper/533'),
        (534, 118, 333, 4, 19, 6, N'01', N'HUM104 - Functional English (SP24 Mid Term Var 01)', N'2025-06-28 00:09:59', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/534', N'https://0xghost-cui.vercel.app/api/download-paper/534'),
        (535, 155, 209, 4, 19, 6, N'01', N'MGT330 - Financial Management (SP24 Mid Term Var 01)', N'2025-06-28 00:11:53', N'Available', N'CUI Archive Cache', N'MGT330_Financial Management_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/535', N'https://0xghost-cui.vercel.app/api/download-paper/535'),
        (536, 34, 160, 4, 19, 6, N'01', N'CSC331 - Digital Image Processing (SP24 Mid Term Var 01)', N'2025-06-28 00:12:48', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/536', N'https://0xghost-cui.vercel.app/api/download-paper/536'),
        (537, 118, 440, 4, 19, 6, N'02', N'HUM104 - Functional English (SP24 Mid Term Var 02)', N'2025-06-28 00:13:14', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/537', N'https://0xghost-cui.vercel.app/api/download-paper/537'),
        (538, 130, 322, 4, 19, 6, N'01', N'HUM220 - Introduction to Psychology (SP24 Mid Term Var 01)', N'2025-06-28 00:14:41', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/538', N'https://0xghost-cui.vercel.app/api/download-paper/538'),
        (539, 194, 119, 4, 19, 6, N'01', N'MTH231 - Linear Algebra (SP24 Mid Term Var 01)', N'2025-06-28 00:15:24', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/539', N'https://0xghost-cui.vercel.app/api/download-paper/539'),
        (540, 68, 356, 4, 19, 6, N'01', N'CSE494 - Software Project Management (SP24 Mid Term Var 01)', N'2025-06-28 00:15:51', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/540', N'https://0xghost-cui.vercel.app/api/download-paper/540'),
        (541, 42, 402, 4, 19, 5, N'01', N'CSC356 - Human Computer Interaction (SP24 Mid Term Var 01)', N'2025-06-28 00:17:47', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/541', N'https://0xghost-cui.vercel.app/api/download-paper/541'),
        (542, 194, 107, 4, 19, 6, N'02', N'MTH231 - Linear Algebra (SP24 Mid Term Var 02)', N'2025-06-28 00:18:12', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/542', N'https://0xghost-cui.vercel.app/api/download-paper/542'),
        (543, 28, 26, 4, 19, 6, N'01', N'CSC312 - Theory of Automata (SP24 Mid Term Var 01)', N'2025-06-28 00:19:14', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/543', N'https://0xghost-cui.vercel.app/api/download-paper/543'),
        (544, 211, 226, 4, 19, 6, N'01', N'PHY124 - Applied Physics (SP24 Mid Term Var 01)', N'2025-06-28 00:21:03', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/544', N'https://0xghost-cui.vercel.app/api/download-paper/544'),
        (545, 36, 307, 4, 19, 6, N'01', N'CSC336 - Web Technologies (SP24 Mid Term Var 01)', N'2025-06-28 00:21:34', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/545', N'https://0xghost-cui.vercel.app/api/download-paper/545'),
        (546, 36, 193, 4, 19, 6, N'01', N'CSC336 - Web Technologies (SP24 Mid Term Var 01)', N'2025-06-28 00:22:03', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/546', N'https://0xghost-cui.vercel.app/api/download-paper/546'),
        (547, 230, 339, 4, 19, 6, N'01', N'PSY209 - Social Psychology (SP24 Mid Term Var 01)', N'2025-06-28 00:24:11', N'Available', N'CUI Archive Cache', N'PSY209_Social Psychology_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/547', N'https://0xghost-cui.vercel.app/api/download-paper/547'),
        (548, 49, 74, 4, 19, 6, N'01', N'CSC455 - Computer Vision (SP24 Mid Term Var 01)', N'2025-06-28 00:24:51', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/548', N'https://0xghost-cui.vercel.app/api/download-paper/548'),
        (549, 23, 182, 4, 19, 6, N'01', N'CSC270 - Database Systems (SP24 Mid Term Var 01)', N'2025-06-28 00:25:22', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/549', N'https://0xghost-cui.vercel.app/api/download-paper/549'),
        (550, 121, 189, 4, 19, 6, N'01', N'HUM112 - Islamic Studies (SP24 Mid Term Var 01)', N'2025-06-28 00:25:48', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/550', N'https://0xghost-cui.vercel.app/api/download-paper/550'),
        (551, 36, 204, 4, 19, 6, N'02', N'CSC336 - Web Technologies (SP24 Mid Term Var 02)', N'2025-06-28 00:26:21', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/551', N'https://0xghost-cui.vercel.app/api/download-paper/551'),
        (552, 32, 281, 4, 19, 6, N'01', N'CSC323 - Principles of Operating Systems (SP24 Mid Term Var 01)', N'2025-06-28 00:26:56', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/552', N'https://0xghost-cui.vercel.app/api/download-paper/552'),
        (553, 51, 172, 4, 19, 6, N'01', N'CSC462 - Artificial Intelligence (SP24 Mid Term Var 01)', N'2025-06-28 00:27:20', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/553', N'https://0xghost-cui.vercel.app/api/download-paper/553'),
        (554, 51, 330, 4, 19, 6, N'02', N'CSC462 - Artificial Intelligence (SP24 Mid Term Var 02)', N'2025-06-28 00:27:46', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/554', N'https://0xghost-cui.vercel.app/api/download-paper/554'),
        (555, 60, 159, 4, 19, 6, N'01', N'CSE303 - Software Design and Architecture (SP24 Mid Term Var 01)', N'2025-06-28 00:28:13', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/555', N'https://0xghost-cui.vercel.app/api/download-paper/555'),
        (556, 18, 244, 4, 19, 6, N'02', N'CSC210 - Professional Practices (SP24 Mid Term Var 02)', N'2025-06-28 00:29:26', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/556', N'https://0xghost-cui.vercel.app/api/download-paper/556'),
        (557, 36, 300, 4, 19, 6, N'03', N'CSC336 - Web Technologies (SP24 Mid Term Var 03)', N'2025-06-28 00:30:10', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/557', N'https://0xghost-cui.vercel.app/api/download-paper/557'),
        (558, 122, 452, 4, 19, 6, N'01', N'HUM113 - Ideology and Constitution of Pakistan (SP24 Mid Term Var 01)', N'2025-06-28 00:31:03', N'Available', N'CUI Archive Cache', N'HUM113_Ideology and Constitution of Pakistan_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/558', N'https://0xghost-cui.vercel.app/api/download-paper/558'),
        (559, 203, 151, 4, 19, 6, N'01', N'MTH343 - Partial Differential Equations (SP24 Mid Term Var 01)', N'2025-06-28 00:32:00', N'Available', N'CUI Archive Cache', N'MTH343_Partial Differential Equations_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/559', N'https://0xghost-cui.vercel.app/api/download-paper/559'),
        (560, 123, 452, 4, 19, 6, N'01', N'HUM120 - Expository Writing (SP24 Mid Term Var 01)', N'2025-06-28 00:32:42', N'Available', N'CUI Archive Cache', N'HUM120_Expository Writing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/560', N'https://0xghost-cui.vercel.app/api/download-paper/560'),
        (561, 52, 91, 4, 19, 6, N'01', N'CSC475 - Numerical Computing (SP24 Mid Term Var 01)', N'2025-06-28 00:33:12', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/561', N'https://0xghost-cui.vercel.app/api/download-paper/561'),
        (562, 78, 87, 4, 19, 6, N'01', N'EEE261 - Electromagnetic Theory (SP24 Mid Term Var 01)', N'2025-06-28 00:35:27', N'Available', N'CUI Archive Cache', N'EEE261_Electromagnetic Theory_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/562', N'https://0xghost-cui.vercel.app/api/download-paper/562'),
        (563, 67, 446, 4, 19, 6, N'01', N'CSE455 - Software Testing (SP24 Mid Term Var 01)', N'2025-06-28 00:35:54', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/563', N'https://0xghost-cui.vercel.app/api/download-paper/563'),
        (564, 18, 326, 4, 19, 6, N'01', N'CSC210 - Professional Practices (SP24 Mid Term Var 01)', N'2025-06-28 00:36:26', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/564', N'https://0xghost-cui.vercel.app/api/download-paper/564'),
        (565, 188, 85, 4, 19, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (SP24 Mid Term Var 01)', N'2025-06-28 00:36:45', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/565', N'https://0xghost-cui.vercel.app/api/download-paper/565'),
        (566, 28, 26, 4, 19, 6, N'02', N'CSC312 - Theory of Automata (SP24 Mid Term Var 02)', N'2025-06-28 00:38:13', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/566', N'https://0xghost-cui.vercel.app/api/download-paper/566'),
        (567, 51, 172, 4, 19, 6, N'03', N'CSC462 - Artificial Intelligence (SP24 Mid Term Var 03)', N'2025-06-28 00:38:32', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/567', N'https://0xghost-cui.vercel.app/api/download-paper/567'),
        (568, 129, 403, 4, 19, 6, N'01', N'HUM208 - Civics and Community Engagement (SP24 Mid Term Var 01)', N'2025-06-28 00:38:53', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/568', N'https://0xghost-cui.vercel.app/api/download-paper/568'),
        (569, 11, 6, 4, 19, 6, N'01', N'CPE342 - Microprocessor Systems and Interfacing (SP24 Mid Term Var 01)', N'2025-06-28 00:40:45', N'Available', N'CUI Archive Cache', N'CPE342_Microprocessor Systems and Interfacing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/569', N'https://0xghost-cui.vercel.app/api/download-paper/569'),
        (570, 16, 373, 4, 19, 6, N'01', N'CSC103 - Programming Fundamentals (SP24 Mid Term Var 01)', N'2025-06-28 00:42:16', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/570', N'https://0xghost-cui.vercel.app/api/download-paper/570'),
        (571, 182, 120, 4, 19, 6, N'01', N'MTH091 - Pre-Calculus I (SP24 Mid Term Var 01)', N'2025-06-28 00:42:33', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/571', N'https://0xghost-cui.vercel.app/api/download-paper/571'),
        (572, 121, 221, 4, 19, 6, N'02', N'HUM112 - Islamic Studies (SP24 Mid Term Var 02)', N'2025-06-28 00:45:03', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/572', N'https://0xghost-cui.vercel.app/api/download-paper/572'),
        (573, 211, 16, 4, 19, 6, N'02', N'PHY124 - Applied Physics (SP24 Mid Term Var 02)', N'2025-06-28 00:46:14', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/573', N'https://0xghost-cui.vercel.app/api/download-paper/573'),
        (574, 138, 318, 4, 19, 6, N'01', N'MGT101 - Introduction to Management (SP24 Mid Term Var 01)', N'2025-06-28 00:46:35', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/574', N'https://0xghost-cui.vercel.app/api/download-paper/574'),
        (575, 57, 452, 4, 19, 6, N'01', N'CSC573 - Business Management Information Systems (SP24 Mid Term Var 01)', N'2025-06-28 01:02:00', N'Available', N'CUI Archive Cache', N'CSC573_Business Management Information Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/575', N'https://0xghost-cui.vercel.app/api/download-paper/575'),
        (576, 166, 397, 4, 19, 6, N'01', N'MGT502 - Accounting Information System (SP24 Mid Term Var 01)', N'2025-06-28 01:23:27', N'Available', N'CUI Archive Cache', N'MGT502_Accounting Information System_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/576', N'https://0xghost-cui.vercel.app/api/download-paper/576'),
        (577, 166, 397, 4, 19, 5, N'01', N'MGT502 - Accounting Information System (SP24 Mid Term Var 01)', N'2025-06-28 01:24:34', N'Available', N'CUI Archive Cache', N'MGT502_Accounting Information System_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/577', N'https://0xghost-cui.vercel.app/api/download-paper/577'),
        (578, 19, 358, 4, 19, 3, N'01', N'CSC211 - Data Structures and Algorithms (SP24 Final Term Var 01)', N'2025-06-28 01:27:37', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/578', N'https://0xghost-cui.vercel.app/api/download-paper/578'),
        (579, 36, 193, 4, 19, 3, N'01', N'CSC336 - Web Technologies (SP24 Final Term Var 01)', N'2025-06-28 01:28:08', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/579', N'https://0xghost-cui.vercel.app/api/download-paper/579'),
        (580, 34, 160, 4, 19, 4, N'02', N'CSC331 - Digital Image Processing (SP24 Final Term Var 02)', N'2025-06-28 01:28:31', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/580', N'https://0xghost-cui.vercel.app/api/download-paper/580'),
        (581, 36, 193, 4, 19, 4, N'01', N'CSC336 - Web Technologies (SP24 Final Term Var 01)', N'2025-06-28 01:29:54', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/581', N'https://0xghost-cui.vercel.app/api/download-paper/581'),
        (582, 36, 204, 4, 19, 4, N'02', N'CSC336 - Web Technologies (SP24 Final Term Var 02)', N'2025-06-28 01:31:00', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/582', N'https://0xghost-cui.vercel.app/api/download-paper/582'),
        (583, 194, 68, 4, 19, 6, N'03', N'MTH231 - Linear Algebra (SP24 Mid Term Var 03)', N'2025-06-28 01:31:31', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/583', N'https://0xghost-cui.vercel.app/api/download-paper/583'),
        (584, 23, 182, 4, 19, 6, N'02', N'CSC270 - Database Systems (SP24 Mid Term Var 02)', N'2025-06-28 01:31:56', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/584', N'https://0xghost-cui.vercel.app/api/download-paper/584'),
        (585, 36, 288, 4, 19, 4, N'03', N'CSC336 - Web Technologies (SP24 Final Term Var 03)', N'2025-06-28 01:33:45', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Final Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/585', N'https://0xghost-cui.vercel.app/api/download-paper/585'),
        (586, 24, 156, 4, 19, 6, N'01', N'CSC275 - Computer Networks (SP24 Mid Term Var 01)', N'2025-06-28 01:34:03', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/586', N'https://0xghost-cui.vercel.app/api/download-paper/586'),
        (587, 24, 352, 4, 19, 6, N'02', N'CSC275 - Computer Networks (SP24 Mid Term Var 02)', N'2025-06-28 01:34:31', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/587', N'https://0xghost-cui.vercel.app/api/download-paper/587'),
        (588, 36, 193, 4, 19, 6, N'04', N'CSC336 - Web Technologies (SP24 Mid Term Var 04)', N'2025-06-28 01:35:11', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_04.pdf', N'https://0xghost-cui.vercel.app/api/view/588', N'https://0xghost-cui.vercel.app/api/download-paper/588'),
        (589, 76, 205, 4, 16, 6, N'01', N'EEE241 - Digital Logic Design (FA22 Mid Term Var 01)', N'2025-06-28 01:37:31', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/589', N'https://0xghost-cui.vercel.app/api/download-paper/589'),
        (590, 76, 171, 4, 16, 6, N'04', N'EEE241 - Digital Logic Design (FA22 Mid Term Var 04)', N'2025-06-28 01:39:43', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_04.pdf', N'https://0xghost-cui.vercel.app/api/view/590', N'https://0xghost-cui.vercel.app/api/download-paper/590'),
        (591, 68, 356, 4, 19, 4, N'01', N'CSE494 - Software Project Management (SP24 Final Term Var 01)', N'2025-06-28 01:40:12', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/591', N'https://0xghost-cui.vercel.app/api/download-paper/591'),
        (592, 92, 65, 4, 19, 4, N'01', N'EEE440 - Computer Architecture (SP24 Final Term Var 01)', N'2025-06-28 01:42:42', N'Available', N'CUI Archive Cache', N'EEE440_Computer Architecture_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/592', N'https://0xghost-cui.vercel.app/api/download-paper/592'),
        (593, 60, 409, 4, 19, 4, N'01', N'CSE303 - Software Design and Architecture (SP24 Final Term Var 01)', N'2025-06-28 01:44:31', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/593', N'https://0xghost-cui.vercel.app/api/download-paper/593'),
        (594, 211, 452, 4, 19, 4, N'01', N'PHY124 - Applied Physics (SP24 Final Term Var 01)', N'2025-06-28 01:48:02', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/594', N'https://0xghost-cui.vercel.app/api/download-paper/594'),
        (595, 46, 9, 4, 19, 4, N'01', N'CSC432 - Information Security (SP24 Final Term Var 01)', N'2025-06-28 01:48:48', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/595', N'https://0xghost-cui.vercel.app/api/download-paper/595'),
        (596, 189, 102, 4, 19, 4, N'01', N'MTH105 - Multivariable Calculus (SP24 Final Term Var 01)', N'2025-06-28 01:55:46', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/596', N'https://0xghost-cui.vercel.app/api/download-paper/596'),
        (597, 69, 41, 4, 19, 4, N'01', N'ECO300 - Engineering Economics (SP24 Final Term Var 01)', N'2025-06-28 01:56:08', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/597', N'https://0xghost-cui.vercel.app/api/download-paper/597'),
        (598, 51, 34, 4, 19, 4, N'01', N'CSC462 - Artificial Intelligence (SP24 Final Term Var 01)', N'2025-06-28 01:56:38', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/598', N'https://0xghost-cui.vercel.app/api/download-paper/598'),
        (599, 18, 275, 4, 19, 4, N'01', N'CSC210 - Professional Practices (SP24 Final Term Var 01)', N'2025-06-28 01:57:11', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/599', N'https://0xghost-cui.vercel.app/api/download-paper/599'),
        (600, 26, 55, 4, 19, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (SP24 Final Term Var 01)', N'2025-06-28 01:57:51', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/600', N'https://0xghost-cui.vercel.app/api/download-paper/600'),
        (601, 138, 318, 4, 19, 4, N'01', N'MGT101 - Introduction to Management (SP24 Final Term Var 01)', N'2025-06-28 01:58:17', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/601', N'https://0xghost-cui.vercel.app/api/download-paper/601');
    INSERT INTO dbo.[papers] ([paper_id], [course_id], [instructor_id], [campus_id], [batch_id], [exam_type_id], [variant], [paper_title], [uploaded_at], [availability_status], [source_system], [file_name], [view_url], [download_url]) VALUES
        (602, 118, 333, 4, 19, 4, N'01', N'HUM104 - Functional English (SP24 Final Term Var 01)', N'2025-06-28 01:58:50', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/602', N'https://0xghost-cui.vercel.app/api/download-paper/602'),
        (603, 194, 107, 4, 19, 4, N'01', N'MTH231 - Linear Algebra (SP24 Final Term Var 01)', N'2025-06-28 01:59:30', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/603', N'https://0xghost-cui.vercel.app/api/download-paper/603'),
        (604, 129, 403, 4, 19, 4, N'01', N'HUM208 - Civics and Community Engagement (SP24 Final Term Var 01)', N'2025-06-28 02:00:00', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/604', N'https://0xghost-cui.vercel.app/api/download-paper/604'),
        (605, 66, 42, 4, 20, 4, N'01', N'CSE356 - Formal Methods (FA24 Final Term Var 01)', N'2025-06-28 02:00:34', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/605', N'https://0xghost-cui.vercel.app/api/download-paper/605'),
        (606, 47, 345, 4, 20, 4, N'01', N'CSC441 - Compiler Construction (FA24 Final Term Var 01)', N'2025-06-28 02:03:45', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/606', N'https://0xghost-cui.vercel.app/api/download-paper/606'),
        (607, 121, 221, 4, 19, 4, N'01', N'HUM112 - Islamic Studies (SP24 Final Term Var 01)', N'2025-06-28 02:04:22', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/607', N'https://0xghost-cui.vercel.app/api/download-paper/607'),
        (608, 16, 74, 4, 19, 3, N'01', N'CSC103 - Programming Fundamentals (SP24 Final Term Var 01)', N'2025-06-28 02:07:17', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/608', N'https://0xghost-cui.vercel.app/api/download-paper/608'),
        (609, 194, 119, 4, 19, 4, N'02', N'MTH231 - Linear Algebra (SP24 Final Term Var 02)', N'2025-06-28 02:07:35', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/609', N'https://0xghost-cui.vercel.app/api/download-paper/609'),
        (610, 54, 399, 4, 19, 6, N'01', N'CSC495 - Game Development (SP24 Mid Term Var 01)', N'2025-06-28 02:08:12', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/610', N'https://0xghost-cui.vercel.app/api/download-paper/610'),
        (611, 20, 296, 4, 18, 6, N'02', N'CSC241 - Object Oriented Programming (FA23 Mid Term Var 02)', N'2025-06-28 02:09:30', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/611', N'https://0xghost-cui.vercel.app/api/download-paper/611'),
        (612, 68, 356, 4, 20, 5, N'01', N'CSE494 - Software Project Management (FA24 Mid Term Var 01)', N'2025-06-28 02:10:14', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/612', N'https://0xghost-cui.vercel.app/api/download-paper/612'),
        (613, 19, 358, 4, 20, 5, N'01', N'CSC211 - Data Structures and Algorithms (FA24 Mid Term Var 01)', N'2025-06-28 02:11:39', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/613', N'https://0xghost-cui.vercel.app/api/download-paper/613'),
        (614, 60, 434, 4, 20, 5, N'01', N'CSE303 - Software Design and Architecture (FA24 Mid Term Var 01)', N'2025-06-28 02:12:49', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/614', N'https://0xghost-cui.vercel.app/api/download-paper/614'),
        (615, 19, 358, 4, 20, 5, N'02', N'CSC211 - Data Structures and Algorithms (FA24 Mid Term Var 02)', N'2025-06-28 02:14:39', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/615', N'https://0xghost-cui.vercel.app/api/download-paper/615'),
        (616, 27, 275, 4, 20, 5, N'01', N'CSC303 - Mobile Application Development (FA24 Mid Term Var 01)', N'2025-06-28 02:14:58', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/616', N'https://0xghost-cui.vercel.app/api/download-paper/616'),
        (617, 24, 234, 4, 20, 5, N'01', N'CSC275 - Computer Networks (FA24 Mid Term Var 01)', N'2025-06-28 02:16:20', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/617', N'https://0xghost-cui.vercel.app/api/download-paper/617'),
        (618, 47, 210, 4, 20, 5, N'01', N'CSC441 - Compiler Construction (FA24 Mid Term Var 01)', N'2025-06-28 02:17:32', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/618', N'https://0xghost-cui.vercel.app/api/download-paper/618'),
        (619, 51, 364, 4, 20, 5, N'01', N'CSC462 - Artificial Intelligence (FA24 Mid Term Var 01)', N'2025-06-28 02:18:52', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/619', N'https://0xghost-cui.vercel.app/api/download-paper/619'),
        (620, 68, 412, 4, 20, 6, N'01', N'CSE494 - Software Project Management (FA24 Mid Term Var 01)', N'2025-06-28 02:20:21', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/620', N'https://0xghost-cui.vercel.app/api/download-paper/620'),
        (621, 79, 108, 4, 20, 6, N'01', N'EEE281 - Introduction to Power Engineering (FA24 Mid Term Var 01)', N'2025-06-28 02:20:50', N'Available', N'CUI Archive Cache', N'EEE281_Introduction to Power Engineering_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/621', N'https://0xghost-cui.vercel.app/api/download-paper/621'),
        (622, 38, 326, 4, 20, 6, N'01', N'CSC347 - Computational Intelligence (FA24 Mid Term Var 01)', N'2025-06-28 02:22:06', N'Available', N'CUI Archive Cache', N'CSC347_Computational Intelligence_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/622', N'https://0xghost-cui.vercel.app/api/download-paper/622'),
        (623, 83, 443, 4, 20, 6, N'01', N'EEE344 - Digital System Design (FA24 Mid Term Var 01)', N'2025-06-28 02:22:54', N'Available', N'CUI Archive Cache', N'EEE344_Digital System Design_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/623', N'https://0xghost-cui.vercel.app/api/download-paper/623'),
        (624, 13, 6, 4, 20, 6, N'01', N'CPE445 - Internet of Things (FA24 Mid Term Var 01)', N'2025-06-28 02:24:17', N'Available', N'CUI Archive Cache', N'CPE445_Internet of Things_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/624', N'https://0xghost-cui.vercel.app/api/download-paper/624'),
        (625, 158, 452, 4, 20, 6, N'01', N'MGT370 - Auditing (FA24 Mid Term Var 01)', N'2025-06-28 02:26:07', N'Available', N'CUI Archive Cache', N'MGT370_Auditing_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/625', N'https://0xghost-cui.vercel.app/api/download-paper/625'),
        (626, 177, 136, 4, 20, 6, N'01', N'MGT582 - International Financial Management (FA24 Mid Term Var 01)', N'2025-06-28 02:29:41', N'Available', N'CUI Archive Cache', N'MGT582_International Financial Management_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/626', N'https://0xghost-cui.vercel.app/api/download-paper/626'),
        (627, 147, 227, 4, 20, 6, N'01', N'MGT231 - Cost Accounting (FA24 Mid Term Var 01)', N'2025-06-28 02:30:16', N'Available', N'CUI Archive Cache', N'MGT231_Cost Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/627', N'https://0xghost-cui.vercel.app/api/download-paper/627'),
        (628, 139, 380, 4, 20, 6, N'01', N'MGT131 - Financial Accounting (FA24 Mid Term Var 01)', N'2025-06-28 02:32:23', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/628', N'https://0xghost-cui.vercel.app/api/download-paper/628'),
        (629, 34, 378, 4, 20, 6, N'01', N'CSC331 - Digital Image Processing (FA24 Mid Term Var 01)', N'2025-06-28 02:35:01', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/629', N'https://0xghost-cui.vercel.app/api/download-paper/629'),
        (630, 44, 274, 4, 20, 6, N'01', N'CSC371 - Database Systems I (FA24 Mid Term Var 01)', N'2025-06-28 02:35:48', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/630', N'https://0xghost-cui.vercel.app/api/download-paper/630'),
        (631, 47, 210, 4, 20, 6, N'01', N'CSC441 - Compiler Construction (FA24 Mid Term Var 01)', N'2025-06-28 02:37:57', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/631', N'https://0xghost-cui.vercel.app/api/download-paper/631'),
        (632, 63, 249, 4, 20, 6, N'01', N'CSE327 - Software Re-Engineering (FA24 Mid Term Var 01)', N'2025-06-28 02:38:38', N'Available', N'CUI Archive Cache', N'CSE327_Software Re-Engineering_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/632', N'https://0xghost-cui.vercel.app/api/download-paper/632'),
        (633, 25, 335, 4, 20, 6, N'01', N'CSC291 - Software Engineering Concepts (FA24 Mid Term Var 01)', N'2025-06-28 02:39:10', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/633', N'https://0xghost-cui.vercel.app/api/download-paper/633'),
        (634, 71, 70, 4, 17, 6, N'01', N'EEE121 - Electrical Circuit Analysis I (SP23 Mid Term Var 01)', N'2025-06-28 02:39:49', N'Available', N'CUI Archive Cache', N'EEE121_Electrical Circuit Analysis I_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/634', N'https://0xghost-cui.vercel.app/api/download-paper/634'),
        (635, 73, 27, 4, 18, 4, N'01', N'EEE231 - Electronics I (FA23 Final Term Var 01)', N'2025-06-28 02:40:42', N'Available', N'CUI Archive Cache', N'EEE231_Electronics I_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/635', N'https://0xghost-cui.vercel.app/api/download-paper/635'),
        (636, 72, 110, 4, 18, 4, N'01', N'EEE222 - Electric Circuits Analysis II (FA23 Final Term Var 01)', N'2025-06-28 02:42:12', N'Available', N'CUI Archive Cache', N'EEE222_Electric Circuits Analysis II_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/636', N'https://0xghost-cui.vercel.app/api/download-paper/636'),
        (637, 72, 110, 4, 18, 6, N'01', N'EEE222 - Electric Circuits Analysis II (FA23 Mid Term Var 01)', N'2025-06-28 02:43:42', N'Available', N'CUI Archive Cache', N'EEE222_Electric Circuits Analysis II_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/637', N'https://0xghost-cui.vercel.app/api/download-paper/637'),
        (638, 194, 157, 4, 18, 6, N'01', N'MTH231 - Linear Algebra (FA23 Mid Term Var 01)', N'2025-06-28 02:43:52', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/638', N'https://0xghost-cui.vercel.app/api/download-paper/638'),
        (639, 73, 27, 4, 18, 6, N'01', N'EEE231 - Electronics I (FA23 Mid Term Var 01)', N'2025-06-28 02:45:02', N'Available', N'CUI Archive Cache', N'EEE231_Electronics I_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/639', N'https://0xghost-cui.vercel.app/api/download-paper/639'),
        (640, 189, 105, 4, 17, 6, N'02', N'MTH105 - Multivariable Calculus (SP23 Mid Term Var 02)', N'2025-06-28 02:45:37', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/640', N'https://0xghost-cui.vercel.app/api/download-paper/640'),
        (641, 76, 115, 4, 17, 6, N'01', N'EEE241 - Digital Logic Design (SP23 Mid Term Var 01)', N'2025-06-28 02:46:55', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/641', N'https://0xghost-cui.vercel.app/api/download-paper/641'),
        (642, 195, 425, 4, 17, 6, N'01', N'MTH241 - Ordinary Differential Equations (SP23 Mid Term Var 01)', N'2025-06-28 02:47:31', N'Available', N'CUI Archive Cache', N'MTH241_Ordinary Differential Equations_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/642', N'https://0xghost-cui.vercel.app/api/download-paper/642'),
        (643, 195, 425, 4, 17, 4, N'02', N'MTH241 - Ordinary Differential Equations (SP23 Final Term Var 02)', N'2025-06-28 02:48:14', N'Available', N'CUI Archive Cache', N'MTH241_Ordinary Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/643', N'https://0xghost-cui.vercel.app/api/download-paper/643'),
        (644, 76, 115, 4, 17, 4, N'01', N'EEE241 - Digital Logic Design (SP23 Final Term Var 01)', N'2025-06-28 02:48:44', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/644', N'https://0xghost-cui.vercel.app/api/download-paper/644'),
        (645, 71, 70, 4, 20, 4, N'01', N'EEE121 - Electrical Circuit Analysis I (FA24 Final Term Var 01)', N'2025-06-28 02:49:33', N'Available', N'CUI Archive Cache', N'EEE121_Electrical Circuit Analysis I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/645', N'https://0xghost-cui.vercel.app/api/download-paper/645'),
        (646, 86, 1, 4, 19, 6, N'02', N'EEE374 - Electrical Measurements and Instrumentation (SP24 Mid Term Var 02)', N'2025-06-28 02:50:22', N'Available', N'CUI Archive Cache', N'EEE374_Electrical Measurements and Instrumentation_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/646', N'https://0xghost-cui.vercel.app/api/download-paper/646'),
        (647, 77, 171, 4, 19, 4, N'01', N'EEE251 - Probability Methods in Engineering (SP24 Final Term Var 01)', N'2025-06-28 02:52:19', N'Available', N'CUI Archive Cache', N'EEE251_Probability Methods in Engineering_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/647', N'https://0xghost-cui.vercel.app/api/download-paper/647'),
        (648, 10, 25, 4, 19, 6, N'01', N'CPE223 - Signals and Systems (SP24 Mid Term Var 01)', N'2025-06-28 02:54:41', N'Available', N'CUI Archive Cache', N'CPE223_Signals and Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/648', N'https://0xghost-cui.vercel.app/api/download-paper/648'),
        (649, 74, 27, 4, 19, 6, N'01', N'EEE232 - Electronics II (SP24 Mid Term Var 01)', N'2025-06-28 02:55:28', N'Available', N'CUI Archive Cache', N'EEE232_Electronics II_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/649', N'https://0xghost-cui.vercel.app/api/download-paper/649'),
        (650, 78, 87, 4, 19, 6, N'02', N'EEE261 - Electromagnetic Theory (SP24 Mid Term Var 02)', N'2025-06-28 02:55:58', N'Available', N'CUI Archive Cache', N'EEE261_Electromagnetic Theory_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/650', N'https://0xghost-cui.vercel.app/api/download-paper/650'),
        (651, 16, 179, 4, 20, 6, N'01', N'CSC103 - Programming Fundamentals (FA24 Mid Term Var 01)', N'2025-06-28 02:58:24', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/651', N'https://0xghost-cui.vercel.app/api/download-paper/651'),
        (652, 205, 104, 4, 20, 6, N'01', N'MTH467 - Operations Research (FA24 Mid Term Var 01)', N'2025-06-28 02:59:57', N'Available', N'CUI Archive Cache', N'MTH467_Operations Research_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/652', N'https://0xghost-cui.vercel.app/api/download-paper/652'),
        (653, 35, 377, 4, 20, 5, N'01', N'CSC334 - Parallel and Distributed Computing (FA24 Mid Term Var 01)', N'2025-06-28 03:00:35', N'Available', N'CUI Archive Cache', N'CSC334_Parallel and Distributed Computing_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/653', N'https://0xghost-cui.vercel.app/api/download-paper/653'),
        (654, 27, 192, 4, 20, 6, N'01', N'CSC303 - Mobile Application Development (FA24 Mid Term Var 01)', N'2025-06-28 03:01:42', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/654', N'https://0xghost-cui.vercel.app/api/download-paper/654'),
        (655, 46, 33, 4, 20, 6, N'01', N'CSC432 - Information Security (FA24 Mid Term Var 01)', N'2025-06-28 03:02:39', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/655', N'https://0xghost-cui.vercel.app/api/download-paper/655'),
        (656, 75, 191, 4, 20, 6, N'01', N'EEE240 - Fundamentals of Digital Logic Design (FA24 Mid Term Var 01)', N'2025-06-28 03:03:24', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/656', N'https://0xghost-cui.vercel.app/api/download-paper/656'),
        (657, 32, 55, 4, 20, 6, N'02', N'CSC323 - Principles of Operating Systems (FA24 Mid Term Var 02)', N'2025-06-28 03:04:04', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/657', N'https://0xghost-cui.vercel.app/api/download-paper/657'),
        (658, 196, 102, 4, 20, 6, N'01', N'MTH242 - Differential Equations (FA24 Mid Term Var 01)', N'2025-06-28 03:09:00', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/658', N'https://0xghost-cui.vercel.app/api/download-paper/658'),
        (659, 121, 398, 4, 20, 6, N'01', N'HUM112 - Islamic Studies (FA24 Mid Term Var 01)', N'2025-06-28 03:09:42', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/659', N'https://0xghost-cui.vercel.app/api/download-paper/659'),
        (660, 42, 402, 4, 20, 6, N'01', N'CSC356 - Human Computer Interaction (FA24 Mid Term Var 01)', N'2025-06-28 03:10:18', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/660', N'https://0xghost-cui.vercel.app/api/download-paper/660'),
        (661, 130, 407, 4, 20, 6, N'01', N'HUM220 - Introduction to Psychology (FA24 Mid Term Var 01)', N'2025-06-28 03:10:47', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/661', N'https://0xghost-cui.vercel.app/api/download-paper/661'),
        (662, 188, 85, 4, 20, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (FA24 Mid Term Var 01)', N'2025-06-28 03:11:47', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/662', N'https://0xghost-cui.vercel.app/api/download-paper/662'),
        (663, 51, 34, 4, 20, 6, N'01', N'CSC462 - Artificial Intelligence (FA24 Mid Term Var 01)', N'2025-06-28 03:12:32', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/663', N'https://0xghost-cui.vercel.app/api/download-paper/663'),
        (664, 32, 55, 4, 20, 6, N'01', N'CSC323 - Principles of Operating Systems (FA24 Mid Term Var 01)', N'2025-06-28 03:12:53', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/664', N'https://0xghost-cui.vercel.app/api/download-paper/664'),
        (665, 139, 380, 4, 20, 6, N'02', N'MGT131 - Financial Accounting (FA24 Mid Term Var 02)', N'2025-06-28 03:14:46', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/665', N'https://0xghost-cui.vercel.app/api/download-paper/665'),
        (666, 19, 373, 4, 20, 6, N'01', N'CSC211 - Data Structures and Algorithms (FA24 Mid Term Var 01)', N'2025-06-28 03:16:20', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/666', N'https://0xghost-cui.vercel.app/api/download-paper/666'),
        (667, 173, 452, 4, 20, 6, N'01', N'MGT540 - Seminar in Finance (FA24 Mid Term Var 01)', N'2025-06-28 03:18:36', N'Available', N'CUI Archive Cache', N'MGT540_Seminar in Finance_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/667', N'https://0xghost-cui.vercel.app/api/download-paper/667'),
        (668, 135, 258, 4, 20, 6, N'01', N'LAW300 - Corporate Law (FA24 Mid Term Var 01)', N'2025-06-28 03:19:03', N'Available', N'CUI Archive Cache', N'LAW300_Corporate Law_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/668', N'https://0xghost-cui.vercel.app/api/download-paper/668'),
        (669, 189, 68, 4, 20, 6, N'01', N'MTH105 - Multivariable Calculus (FA24 Mid Term Var 01)', N'2025-06-28 03:19:31', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/669', N'https://0xghost-cui.vercel.app/api/download-paper/669'),
        (670, 36, 193, 4, 20, 6, N'01', N'CSC336 - Web Technologies (FA24 Mid Term Var 01)', N'2025-06-28 03:19:54', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/670', N'https://0xghost-cui.vercel.app/api/download-paper/670'),
        (671, 138, 206, 4, 20, 6, N'01', N'MGT101 - Introduction to Management (FA24 Mid Term Var 01)', N'2025-06-28 03:20:12', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/671', N'https://0xghost-cui.vercel.app/api/download-paper/671'),
        (672, 178, 427, 4, 20, 6, N'01', N'MGT621 - Management Accounting and Control (FA24 Mid Term Var 01)', N'2025-06-28 03:21:50', N'Available', N'CUI Archive Cache', N'MGT621_Management Accounting and Control_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/672', N'https://0xghost-cui.vercel.app/api/download-paper/672'),
        (673, 62, 369, 4, 20, 6, N'02', N'CSE305 - Software Requirement Engineering (FA24 Mid Term Var 02)', N'2025-06-28 03:22:12', N'Available', N'CUI Archive Cache', N'CSE305_Software Requirement Engineering_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/673', N'https://0xghost-cui.vercel.app/api/download-paper/673'),
        (674, 206, 24, 4, 20, 6, N'01', N'PHM101 - Pharmaceutical Chemistry I (FA24 Mid Term Var 01)', N'2025-06-28 03:24:40', N'Available', N'CUI Archive Cache', N'PHM101_Pharmaceutical Chemistry I_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/674', N'https://0xghost-cui.vercel.app/api/download-paper/674'),
        (675, 207, 61, 4, 20, 6, N'01', N'PHM109 - Pharmaceutics I (FA24 Mid Term Var 01)', N'2025-06-28 03:28:11', N'Available', N'CUI Archive Cache', N'PHM109_Pharmaceutics I_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/675', N'https://0xghost-cui.vercel.app/api/download-paper/675'),
        (676, 208, 82, 4, 20, 6, N'01', N'PHM113 - Physiology A (FA24 Mid Term Var 01)', N'2025-06-28 03:32:52', N'Available', N'CUI Archive Cache', N'PHM113_Physiology A_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/676', N'https://0xghost-cui.vercel.app/api/download-paper/676'),
        (677, 97, 452, 4, 20, 6, N'01', N'FIN300 - Financial Institution and Markets (FA24 Mid Term Var 01)', N'2025-06-28 03:33:17', N'Available', N'CUI Archive Cache', N'FIN300_Financial Institution and Markets_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/677', N'https://0xghost-cui.vercel.app/api/download-paper/677'),
        (678, 49, 172, 4, 20, 6, N'01', N'CSC455 - Computer Vision (FA24 Mid Term Var 01)', N'2025-06-28 03:33:51', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/678', N'https://0xghost-cui.vercel.app/api/download-paper/678'),
        (679, 44, 274, 4, 20, 6, N'02', N'CSC371 - Database Systems I (FA24 Mid Term Var 02)', N'2025-06-28 03:34:35', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/679', N'https://0xghost-cui.vercel.app/api/download-paper/679'),
        (680, 69, 41, 4, 20, 6, N'01', N'ECO300 - Engineering Economics (FA24 Mid Term Var 01)', N'2025-06-28 03:34:53', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/680', N'https://0xghost-cui.vercel.app/api/download-paper/680'),
        (681, 12, 88, 3, 20, 6, N'01', N'CPE343 - Computer Organization and Architecture (FA24 Mid Term Var 01)', N'2025-06-28 03:36:19', N'Available', N'CUI Archive Cache', N'CPE343_Computer Organization and Architecture_FA24_Mid Term_Theory_Campus_Islamabad_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/681', N'https://0xghost-cui.vercel.app/api/download-paper/681'),
        (682, 67, 446, 4, 20, 6, N'01', N'CSE455 - Software Testing (FA24 Mid Term Var 01)', N'2025-06-28 03:37:54', N'Available', N'CUI Archive Cache', N'CSE455_Software Testing_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/682', N'https://0xghost-cui.vercel.app/api/download-paper/682'),
        (683, 126, 419, 4, 20, 6, N'01', N'HUM123 - Fundamentals of Philosophy (FA24 Mid Term Var 01)', N'2025-06-28 03:39:51', N'Available', N'CUI Archive Cache', N'HUM123_Fundamentals of Philosophy_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/683', N'https://0xghost-cui.vercel.app/api/download-paper/683'),
        (684, 195, 101, 4, 20, 6, N'01', N'MTH241 - Ordinary Differential Equations (FA24 Mid Term Var 01)', N'2025-06-28 03:40:30', N'Available', N'CUI Archive Cache', N'MTH241_Ordinary Differential Equations_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/684', N'https://0xghost-cui.vercel.app/api/download-paper/684'),
        (685, 126, 14, 4, 20, 6, N'02', N'HUM123 - Fundamentals of Philosophy (FA24 Mid Term Var 02)', N'2025-06-28 03:41:18', N'Available', N'CUI Archive Cache', N'HUM123_Fundamentals of Philosophy_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/685', N'https://0xghost-cui.vercel.app/api/download-paper/685'),
        (686, 213, 253, 4, 20, 6, N'01', N'PHY221 - Circuit Theory (FA24 Mid Term Var 01)', N'2025-06-28 03:44:27', N'Available', N'CUI Archive Cache', N'PHY221_Circuit Theory_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/686', N'https://0xghost-cui.vercel.app/api/download-paper/686'),
        (687, 27, 192, 4, 20, 6, N'02', N'CSC303 - Mobile Application Development (FA24 Mid Term Var 02)', N'2025-06-28 03:44:56', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/687', N'https://0xghost-cui.vercel.app/api/download-paper/687'),
        (688, 40, 345, 4, 20, 6, N'01', N'CSC353 - Computer Graphics (FA24 Mid Term Var 01)', N'2025-06-28 03:45:17', N'Available', N'CUI Archive Cache', N'CSC353_Computer Graphics_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/688', N'https://0xghost-cui.vercel.app/api/download-paper/688'),
        (689, 139, 452, 4, 20, 6, N'03', N'MGT131 - Financial Accounting (FA24 Mid Term Var 03)', N'2025-06-28 03:45:39', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/689', N'https://0xghost-cui.vercel.app/api/download-paper/689'),
        (690, 28, 26, 4, 20, 6, N'01', N'CSC312 - Theory of Automata (FA24 Mid Term Var 01)', N'2025-06-28 03:46:03', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/690', N'https://0xghost-cui.vercel.app/api/download-paper/690'),
        (691, 180, 222, 4, 20, 6, N'01', N'MGT789 - Legal and Regulatory Framework for Business (FA24 Mid Term Var 01)', N'2025-06-28 03:48:31', N'Available', N'CUI Archive Cache', N'MGT789_Legal and Regulatory Framework for Business_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/691', N'https://0xghost-cui.vercel.app/api/download-paper/691'),
        (692, 69, 342, 4, 20, 6, N'02', N'ECO300 - Engineering Economics (FA24 Mid Term Var 02)', N'2025-06-28 03:50:50', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/692', N'https://0xghost-cui.vercel.app/api/download-paper/692'),
        (693, 60, 434, 4, 20, 6, N'01', N'CSE303 - Software Design and Architecture (FA24 Mid Term Var 01)', N'2025-06-28 03:51:16', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/693', N'https://0xghost-cui.vercel.app/api/download-paper/693'),
        (694, 57, 193, 4, 20, 6, N'01', N'CSC573 - Business Management Information Systems (FA24 Mid Term Var 01)', N'2025-06-28 03:51:46', N'Available', N'CUI Archive Cache', N'CSC573_Business Management Information Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/694', N'https://0xghost-cui.vercel.app/api/download-paper/694'),
        (695, 1, 222, 4, 20, 6, N'01', N'ACC300 - Contemporary Taxation (FA24 Mid Term Var 01)', N'2025-06-28 03:52:08', N'Available', N'CUI Archive Cache', N'ACC300_Contemporary Taxation_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/695', N'https://0xghost-cui.vercel.app/api/download-paper/695'),
        (696, 147, 227, 4, 20, 6, N'02', N'MGT231 - Cost Accounting (FA24 Mid Term Var 02)', N'2025-06-28 03:53:00', N'Available', N'CUI Archive Cache', N'MGT231_Cost Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/696', N'https://0xghost-cui.vercel.app/api/download-paper/696'),
        (697, 32, 281, 4, 20, 5, N'01', N'CSC323 - Principles of Operating Systems (FA24 Mid Term Var 01)', N'2025-06-28 03:53:29', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/697', N'https://0xghost-cui.vercel.app/api/download-paper/697'),
        (698, 68, 356, 4, 20, 3, N'01', N'CSE494 - Software Project Management (FA24 Final Term Var 01)', N'2025-06-28 03:55:54', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/698', N'https://0xghost-cui.vercel.app/api/download-paper/698'),
        (699, 19, 373, 4, 20, 3, N'01', N'CSC211 - Data Structures and Algorithms (FA24 Final Term Var 01)', N'2025-06-28 03:57:14', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/699', N'https://0xghost-cui.vercel.app/api/download-paper/699'),
        (700, 33, 198, 4, 20, 3, N'01', N'CSC325 - Computer Organization and Assembly Language (FA24 Final Term Var 01)', N'2025-06-28 03:57:52', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/700', N'https://0xghost-cui.vercel.app/api/download-paper/700'),
        (701, 42, 256, 4, 20, 3, N'01', N'CSC356 - Human Computer Interaction (FA24 Final Term Var 01)', N'2025-06-28 03:58:26', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/701', N'https://0xghost-cui.vercel.app/api/download-paper/701'),
        (702, 207, 61, 4, 20, 3, N'01', N'PHM109 - Pharmaceutics I (FA24 Final Term Var 01)', N'2025-06-28 04:00:15', N'Available', N'CUI Archive Cache', N'PHM109_Pharmaceutics I_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/702', N'https://0xghost-cui.vercel.app/api/download-paper/702'),
        (703, 47, 210, 4, 20, 3, N'01', N'CSC441 - Compiler Construction (FA24 Final Term Var 01)', N'2025-06-28 04:00:43', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/703', N'https://0xghost-cui.vercel.app/api/download-paper/703'),
        (704, 51, 269, 4, 20, 3, N'01', N'CSC462 - Artificial Intelligence (FA24 Final Term Var 01)', N'2025-06-28 04:01:13', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/704', N'https://0xghost-cui.vercel.app/api/download-paper/704'),
        (705, 32, 238, 4, 20, 3, N'01', N'CSC323 - Principles of Operating Systems (FA24 Final Term Var 01)', N'2025-06-28 04:02:31', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/705', N'https://0xghost-cui.vercel.app/api/download-paper/705'),
        (706, 150, 295, 4, 20, 4, N'01', N'MGT250 - Introduction to Entrepreneurship (FA24 Final Term Var 01)', N'2025-06-28 04:03:24', N'Available', N'CUI Archive Cache', N'MGT250_Introduction to Entrepreneurship_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/706', N'https://0xghost-cui.vercel.app/api/download-paper/706'),
        (707, 19, 373, 4, 20, 4, N'01', N'CSC211 - Data Structures and Algorithms (FA24 Final Term Var 01)', N'2025-06-28 04:04:12', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/707', N'https://0xghost-cui.vercel.app/api/download-paper/707'),
        (708, 34, 378, 4, 20, 4, N'01', N'CSC331 - Digital Image Processing (FA24 Final Term Var 01)', N'2025-06-28 04:16:23', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/708', N'https://0xghost-cui.vercel.app/api/download-paper/708'),
        (709, 27, 192, 4, 20, 4, N'01', N'CSC303 - Mobile Application Development (FA24 Final Term Var 01)', N'2025-06-28 04:16:49', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/709', N'https://0xghost-cui.vercel.app/api/download-paper/709'),
        (710, 31, 188, 4, 20, 4, N'01', N'CSC322 - Operating Systems (FA24 Final Term Var 01)', N'2025-06-28 04:17:53', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/710', N'https://0xghost-cui.vercel.app/api/download-paper/710'),
        (711, 28, 26, 4, 20, 4, N'01', N'CSC312 - Theory of Automata (FA24 Final Term Var 01)', N'2025-06-28 04:18:40', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/711', N'https://0xghost-cui.vercel.app/api/download-paper/711'),
        (712, 23, 182, 4, 20, 4, N'01', N'CSC270 - Database Systems (FA24 Final Term Var 01)', N'2025-06-28 04:24:08', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/712', N'https://0xghost-cui.vercel.app/api/download-paper/712'),
        (713, 23, 53, 4, 20, 4, N'02', N'CSC270 - Database Systems (FA24 Final Term Var 02)', N'2025-06-28 04:24:57', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/713', N'https://0xghost-cui.vercel.app/api/download-paper/713'),
        (714, 33, 198, 4, 20, 3, N'02', N'CSC325 - Computer Organization and Assembly Language (FA24 Final Term Var 02)', N'2025-06-28 04:26:38', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_FA24_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/714', N'https://0xghost-cui.vercel.app/api/download-paper/714'),
        (715, 161, 225, 4, 20, 4, N'01', N'MGT403 - Entrepreneurship (FA24 Final Term Var 01)', N'2025-06-28 04:27:37', N'Available', N'CUI Archive Cache', N'MGT403_Entrepreneurship_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/715', N'https://0xghost-cui.vercel.app/api/download-paper/715'),
        (716, 73, 87, 4, 20, 4, N'01', N'EEE231 - Electronics I (FA24 Final Term Var 01)', N'2025-06-28 04:28:12', N'Available', N'CUI Archive Cache', N'EEE231_Electronics I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/716', N'https://0xghost-cui.vercel.app/api/download-paper/716'),
        (717, 205, 104, 4, 20, 4, N'01', N'MTH467 - Operations Research (FA24 Final Term Var 01)', N'2025-06-28 04:28:58', N'Available', N'CUI Archive Cache', N'MTH467_Operations Research_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/717', N'https://0xghost-cui.vercel.app/api/download-paper/717'),
        (718, 25, 343, 4, 20, 4, N'01', N'CSC291 - Software Engineering Concepts (FA24 Final Term Var 01)', N'2025-06-28 04:31:39', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/718', N'https://0xghost-cui.vercel.app/api/download-paper/718'),
        (719, 63, 249, 4, 20, 4, N'01', N'CSE327 - Software Re-Engineering (FA24 Final Term Var 01)', N'2025-06-28 04:36:27', N'Available', N'CUI Archive Cache', N'CSE327_Software Re-Engineering_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/719', N'https://0xghost-cui.vercel.app/api/download-paper/719'),
        (720, 189, 68, 4, 20, 4, N'01', N'MTH105 - Multivariable Calculus (FA24 Final Term Var 01)', N'2025-06-28 04:37:07', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/720', N'https://0xghost-cui.vercel.app/api/download-paper/720'),
        (721, 49, 174, 4, 20, 4, N'01', N'CSC455 - Computer Vision (FA24 Final Term Var 01)', N'2025-06-28 04:37:38', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/721', N'https://0xghost-cui.vercel.app/api/download-paper/721'),
        (722, 60, 434, 4, 20, 3, N'01', N'CSE303 - Software Design and Architecture (FA24 Final Term Var 01)', N'2025-06-28 04:38:25', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/722', N'https://0xghost-cui.vercel.app/api/download-paper/722'),
        (723, 36, 204, 4, 20, 4, N'01', N'CSC336 - Web Technologies (FA24 Final Term Var 01)', N'2025-06-28 04:43:00', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/723', N'https://0xghost-cui.vercel.app/api/download-paper/723'),
        (724, 68, 356, 4, 20, 4, N'01', N'CSE494 - Software Project Management (FA24 Final Term Var 01)', N'2025-06-28 04:43:55', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/724', N'https://0xghost-cui.vercel.app/api/download-paper/724'),
        (725, 68, 356, 4, 20, 4, N'02', N'CSE494 - Software Project Management (FA24 Final Term Var 02)', N'2025-06-28 04:44:46', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/725', N'https://0xghost-cui.vercel.app/api/download-paper/725'),
        (726, 130, 322, 4, 20, 4, N'01', N'HUM220 - Introduction to Psychology (FA24 Final Term Var 01)', N'2025-06-28 04:45:06', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/726', N'https://0xghost-cui.vercel.app/api/download-paper/726'),
        (727, 27, 192, 4, 19, 6, N'01', N'CSC303 - Mobile Application Development (SP24 Mid Term Var 01)', N'2025-06-28 04:47:00', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/727', N'https://0xghost-cui.vercel.app/api/download-paper/727'),
        (728, 27, 192, 4, 20, 4, N'02', N'CSC303 - Mobile Application Development (FA24 Final Term Var 02)', N'2025-06-28 04:47:24', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/728', N'https://0xghost-cui.vercel.app/api/download-paper/728'),
        (729, 69, 41, 4, 20, 4, N'01', N'ECO300 - Engineering Economics (FA24 Final Term Var 01)', N'2025-06-28 04:47:51', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/729', N'https://0xghost-cui.vercel.app/api/download-paper/729'),
        (730, 26, 33, 4, 20, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (FA24 Final Term Var 01)', N'2025-06-28 04:49:30', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/730', N'https://0xghost-cui.vercel.app/api/download-paper/730'),
        (731, 198, 77, 4, 20, 4, N'01', N'MTH262 - Statistics and Probability Theory (FA24 Final Term Var 01)', N'2025-06-28 04:57:10', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/731', N'https://0xghost-cui.vercel.app/api/download-paper/731'),
        (732, 35, 377, 4, 20, 4, N'01', N'CSC334 - Parallel and Distributed Computing (FA24 Final Term Var 01)', N'2025-06-28 04:57:40', N'Available', N'CUI Archive Cache', N'CSC334_Parallel and Distributed Computing_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/732', N'https://0xghost-cui.vercel.app/api/download-paper/732'),
        (733, 171, 229, 4, 20, 6, N'01', N'MGT535 - Corporate Finance (FA24 Mid Term Var 01)', N'2025-06-28 04:58:05', N'Available', N'CUI Archive Cache', N'MGT535_Corporate Finance_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/733', N'https://0xghost-cui.vercel.app/api/download-paper/733'),
        (734, 3, 32, 4, 20, 4, N'01', N'ACC530 - Issues in Financial Accounting (FA24 Final Term Var 01)', N'2025-06-28 04:59:37', N'Available', N'CUI Archive Cache', N'ACC530_Issues in Financial Accounting_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/734', N'https://0xghost-cui.vercel.app/api/download-paper/734'),
        (735, 3, 32, 4, 20, 4, N'02', N'ACC530 - Issues in Financial Accounting (FA24 Final Term Var 02)', N'2025-06-28 05:00:19', N'Available', N'CUI Archive Cache', N'ACC530_Issues in Financial Accounting_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/735', N'https://0xghost-cui.vercel.app/api/download-paper/735'),
        (736, 171, 229, 4, 20, 4, N'01', N'MGT535 - Corporate Finance (FA24 Final Term Var 01)', N'2025-06-28 05:00:44', N'Available', N'CUI Archive Cache', N'MGT535_Corporate Finance_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/736', N'https://0xghost-cui.vercel.app/api/download-paper/736'),
        (737, 139, 247, 4, 20, 4, N'01', N'MGT131 - Financial Accounting (FA24 Final Term Var 01)', N'2025-06-28 05:01:19', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/737', N'https://0xghost-cui.vercel.app/api/download-paper/737'),
        (738, 129, 329, 4, 20, 6, N'01', N'HUM208 - Civics and Community Engagement (FA24 Mid Term Var 01)', N'2025-06-28 05:01:48', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/738', N'https://0xghost-cui.vercel.app/api/download-paper/738'),
        (739, 129, 329, 4, 20, 4, N'01', N'HUM208 - Civics and Community Engagement (FA24 Final Term Var 01)', N'2025-06-28 05:02:52', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/739', N'https://0xghost-cui.vercel.app/api/download-paper/739'),
        (740, 44, 370, 4, 20, 4, N'01', N'CSC371 - Database Systems I (FA24 Final Term Var 01)', N'2025-06-28 05:04:05', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/740', N'https://0xghost-cui.vercel.app/api/download-paper/740'),
        (741, 75, 448, 4, 20, 5, N'02', N'EEE240 - Fundamentals of Digital Logic Design (FA24 Mid Term Var 02)', N'2025-06-28 05:09:58', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/741', N'https://0xghost-cui.vercel.app/api/download-paper/741'),
        (742, 31, 238, 4, 21, 5, N'01', N'CSC322 - Operating Systems (SP25 Mid Term Var 01)', N'2025-06-28 05:15:10', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/742', N'https://0xghost-cui.vercel.app/api/download-paper/742'),
        (743, 23, 182, 4, 21, 5, N'01', N'CSC270 - Database Systems (SP25 Mid Term Var 01)', N'2025-06-28 05:22:58', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/743', N'https://0xghost-cui.vercel.app/api/download-paper/743'),
        (744, 19, 357, 4, 21, 5, N'01', N'CSC211 - Data Structures and Algorithms (SP25 Mid Term Var 01)', N'2025-06-28 05:24:06', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/744', N'https://0xghost-cui.vercel.app/api/download-paper/744'),
        (745, 15, 372, 4, 20, 6, N'01', N'CSC102 - Discrete Structures (FA24 Mid Term Var 01)', N'2025-06-28 05:24:48', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/745', N'https://0xghost-cui.vercel.app/api/download-paper/745'),
        (746, 51, 317, 4, 21, 5, N'01', N'CSC462 - Artificial Intelligence (SP25 Mid Term Var 01)', N'2025-06-28 05:26:14', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/746', N'https://0xghost-cui.vercel.app/api/download-paper/746'),
        (747, 129, 259, 4, 21, 6, N'01', N'HUM208 - Civics and Community Engagement (SP25 Mid Term Var 01)', N'2025-06-28 05:27:41', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/747', N'https://0xghost-cui.vercel.app/api/download-paper/747'),
        (748, 205, 104, 4, 21, 6, N'01', N'MTH467 - Operations Research (SP25 Mid Term Var 01)', N'2025-06-28 05:28:11', N'Available', N'CUI Archive Cache', N'MTH467_Operations Research_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/748', N'https://0xghost-cui.vercel.app/api/download-paper/748'),
        (749, 194, 60, 4, 21, 6, N'01', N'MTH231 - Linear Algebra (SP25 Mid Term Var 01)', N'2025-06-28 05:28:48', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/749', N'https://0xghost-cui.vercel.app/api/download-paper/749'),
        (750, 41, 59, 4, 17, 6, N'01', N'CSC354 - Machine Learning (SP23 Mid Term Var 01)', N'2025-06-28 05:29:43', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/750', N'https://0xghost-cui.vercel.app/api/download-paper/750'),
        (751, 194, 107, 4, 21, 6, N'02', N'MTH231 - Linear Algebra (SP25 Mid Term Var 02)', N'2025-06-28 05:30:09', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/751', N'https://0xghost-cui.vercel.app/api/download-paper/751'),
        (752, 181, 129, 4, 21, 6, N'01', N'MKT776 - Marketing in Service Sector (SP25 Mid Term Var 01)', N'2025-06-28 05:31:49', N'Available', N'CUI Archive Cache', N'MKT776_Marketing in Service Sector_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/752', N'https://0xghost-cui.vercel.app/api/download-paper/752'),
        (753, 144, 266, 4, 21, 6, N'01', N'MGT174 - Business Data Analysis (SP25 Mid Term Var 01)', N'2025-06-28 05:38:44', N'Available', N'CUI Archive Cache', N'MGT174_Business Data Analysis_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/753', N'https://0xghost-cui.vercel.app/api/download-paper/753'),
        (754, 41, 59, 4, 21, 6, N'01', N'CSC354 - Machine Learning (SP25 Mid Term Var 01)', N'2025-06-28 05:39:29', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/754', N'https://0xghost-cui.vercel.app/api/download-paper/754'),
        (755, 130, 322, 4, 21, 6, N'01', N'HUM220 - Introduction to Psychology (SP25 Mid Term Var 01)', N'2025-06-28 05:39:57', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/755', N'https://0xghost-cui.vercel.app/api/download-paper/755'),
        (756, 41, 97, 4, 21, 6, N'02', N'CSC354 - Machine Learning (SP25 Mid Term Var 02)', N'2025-06-28 05:40:29', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/756', N'https://0xghost-cui.vercel.app/api/download-paper/756'),
        (757, 2, 32, 4, 21, 6, N'01', N'ACC301 - Intermediate Financial Accounting (SP25 Mid Term Var 01)', N'2025-06-28 05:41:56', N'Available', N'CUI Archive Cache', N'ACC301_Intermediate Financial Accounting_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/757', N'https://0xghost-cui.vercel.app/api/download-paper/757'),
        (758, 151, 113, 4, 21, 6, N'01', N'MGT272 - Advanced Mathematics for Business Analytics (SP25 Mid Term Var 01)', N'2025-06-28 05:44:17', N'Available', N'CUI Archive Cache', N'MGT272_Advanced Mathematics for Business Analytics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/758', N'https://0xghost-cui.vercel.app/api/download-paper/758'),
        (759, 198, 153, 4, 21, 6, N'01', N'MTH262 - Statistics and Probability Theory (SP25 Mid Term Var 01)', N'2025-06-28 05:44:50', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/759', N'https://0xghost-cui.vercel.app/api/download-paper/759'),
        (760, 188, 119, 4, 21, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (SP25 Mid Term Var 01)', N'2025-06-28 05:45:16', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/760', N'https://0xghost-cui.vercel.app/api/download-paper/760'),
        (761, 49, 174, 4, 21, 6, N'01', N'CSC455 - Computer Vision (SP25 Mid Term Var 01)', N'2025-06-28 05:45:53', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/761', N'https://0xghost-cui.vercel.app/api/download-paper/761'),
        (762, 138, 78, 4, 21, 6, N'01', N'MGT101 - Introduction to Management (SP25 Mid Term Var 01)', N'2025-06-28 05:46:31', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/762', N'https://0xghost-cui.vercel.app/api/download-paper/762'),
        (763, 26, 33, 4, 21, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (SP25 Mid Term Var 01)', N'2025-06-28 05:46:56', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/763', N'https://0xghost-cui.vercel.app/api/download-paper/763'),
        (764, 118, 432, 4, 21, 6, N'01', N'HUM104 - Functional English (SP25 Mid Term Var 01)', N'2025-06-28 05:47:27', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/764', N'https://0xghost-cui.vercel.app/api/download-paper/764'),
        (765, 129, 181, 4, 21, 6, N'02', N'HUM208 - Civics and Community Engagement (SP25 Mid Term Var 02)', N'2025-06-28 05:47:57', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/765', N'https://0xghost-cui.vercel.app/api/download-paper/765'),
        (766, 18, 261, 4, 21, 6, N'01', N'CSC210 - Professional Practices (SP25 Mid Term Var 01)', N'2025-06-28 05:48:56', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/766', N'https://0xghost-cui.vercel.app/api/download-paper/766'),
        (767, 179, 169, 4, 21, 6, N'01', N'MGT785 - Organizational Behavior and Leadership (SP25 Mid Term Var 01)', N'2025-06-28 05:52:14', N'Available', N'CUI Archive Cache', N'MGT785_Organizational Behavior and Leadership_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/767', N'https://0xghost-cui.vercel.app/api/download-paper/767'),
        (768, 23, 182, 4, 21, 6, N'01', N'CSC270 - Database Systems (SP25 Mid Term Var 01)', N'2025-06-28 05:52:47', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/768', N'https://0xghost-cui.vercel.app/api/download-paper/768'),
        (769, 34, 273, 4, 21, 6, N'01', N'CSC331 - Digital Image Processing (SP25 Mid Term Var 01)', N'2025-06-28 05:53:40', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/769', N'https://0xghost-cui.vercel.app/api/download-paper/769'),
        (770, 217, 121, 4, 21, 6, N'01', N'PHY264 - Mathematical Methods in Physics (SP25 Mid Term Var 01)', N'2025-06-28 05:55:17', N'Available', N'CUI Archive Cache', N'PHY264_Mathematical Methods in Physics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/770', N'https://0xghost-cui.vercel.app/api/download-paper/770'),
        (771, 191, 325, 4, 21, 6, N'01', N'MTH114 - Tools for Quantitative Reasoning (SP25 Mid Term Var 01)', N'2025-06-28 05:56:13', N'Available', N'CUI Archive Cache', N'MTH114_Tools for Quantitative Reasoning_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/771', N'https://0xghost-cui.vercel.app/api/download-paper/771'),
        (772, 194, 35, 4, 21, 4, N'01', N'MTH231 - Linear Algebra (SP25 Final Term Var 01)', N'2025-06-28 05:57:05', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/772', N'https://0xghost-cui.vercel.app/api/download-paper/772'),
        (773, 214, 73, 4, 21, 6, N'01', N'PHY226 - Electromagnetic Theory I (SP25 Mid Term Var 01)', N'2025-06-28 05:57:39', N'Available', N'CUI Archive Cache', N'PHY226_Electromagnetic Theory I_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/773', N'https://0xghost-cui.vercel.app/api/download-paper/773'),
        (774, 22, 34, 4, 21, 6, N'01', N'CSC262 - Artificial Intelligence Fundamentals (SP25 Mid Term Var 01)', N'2025-06-28 05:58:33', N'Available', N'CUI Archive Cache', N'CSC262_Artificial Intelligence Fundamentals_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/774', N'https://0xghost-cui.vercel.app/api/download-paper/774'),
        (775, 19, 144, 4, 21, 6, N'01', N'CSC211 - Data Structures and Algorithms (SP25 Mid Term Var 01)', N'2025-06-28 05:59:21', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/775', N'https://0xghost-cui.vercel.app/api/download-paper/775'),
        (776, 47, 345, 4, 21, 6, N'01', N'CSC441 - Compiler Construction (SP25 Mid Term Var 01)', N'2025-06-28 06:00:20', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/776', N'https://0xghost-cui.vercel.app/api/download-paper/776'),
        (777, 118, 333, 4, 21, 6, N'02', N'HUM104 - Functional English (SP25 Mid Term Var 02)', N'2025-06-28 06:01:50', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/777', N'https://0xghost-cui.vercel.app/api/download-paper/777'),
        (778, 150, 114, 4, 21, 6, N'01', N'MGT250 - Introduction to Entrepreneurship (SP25 Mid Term Var 01)', N'2025-06-28 06:05:31', N'Available', N'CUI Archive Cache', N'MGT250_Introduction to Entrepreneurship_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/778', N'https://0xghost-cui.vercel.app/api/download-paper/778'),
        (779, 32, 281, 4, 21, 6, N'01', N'CSC323 - Principles of Operating Systems (SP25 Mid Term Var 01)', N'2025-06-28 06:07:23', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/779', N'https://0xghost-cui.vercel.app/api/download-paper/779'),
        (780, 27, 300, 4, 21, 6, N'01', N'CSC303 - Mobile Application Development (SP25 Mid Term Var 01)', N'2025-06-28 06:09:37', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/780', N'https://0xghost-cui.vercel.app/api/download-paper/780'),
        (781, 69, 41, 4, 21, 6, N'01', N'ECO300 - Engineering Economics (SP25 Mid Term Var 01)', N'2025-06-28 06:09:57', N'Available', N'CUI Archive Cache', N'ECO300_Engineering Economics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/781', N'https://0xghost-cui.vercel.app/api/download-paper/781'),
        (782, 32, 281, 4, 21, 5, N'01', N'CSC323 - Principles of Operating Systems (SP25 Mid Term Var 01)', N'2025-06-28 06:10:55', N'Available', N'CUI Archive Cache', N'CSC323_Principles of Operating Systems_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/782', N'https://0xghost-cui.vercel.app/api/download-paper/782'),
        (783, 46, 93, 4, 21, 6, N'01', N'CSC432 - Information Security (SP25 Mid Term Var 01)', N'2025-06-28 06:11:28', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/783', N'https://0xghost-cui.vercel.app/api/download-paper/783'),
        (784, 66, 42, 4, 21, 6, N'01', N'CSE356 - Formal Methods (SP25 Mid Term Var 01)', N'2025-06-28 06:12:17', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/784', N'https://0xghost-cui.vercel.app/api/download-paper/784'),
        (785, 211, 69, 4, 20, 6, N'01', N'PHY124 - Applied Physics (FA24 Mid Term Var 01)', N'2025-06-28 16:57:32', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/785', N'https://0xghost-cui.vercel.app/api/download-paper/785'),
        (786, 211, 452, 4, 23, 6, N'01', N'PHY124 - Applied Physics (Unknown Mid Term Var 01)', N'2025-06-28 17:07:51', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_UNKNOWN_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/786', N'https://0xghost-cui.vercel.app/api/download-paper/786'),
        (788, 76, 260, 6, 9, 4, N'01', N'EEE241 - Digital Logic Design (SP19 Final Term Var 01)', N'2025-06-28 17:17:12', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP19_Final Term_Theory_Campus_Vehaari_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/788', N'https://0xghost-cui.vercel.app/api/download-paper/788'),
        (789, 75, 15, 5, 19, 6, N'01', N'EEE240 - Fundamentals of Digital Logic Design (SP24 Mid Term Var 01)', N'2025-06-28 17:17:54', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/789', N'https://0xghost-cui.vercel.app/api/download-paper/789'),
        (790, 76, 260, 6, 9, 1, N'01', N'EEE241 - Digital Logic Design (SP19 1st Sessional Var 01)', N'2025-06-28 17:28:23', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP19_1st Sessional_Theory_Campus_Vehaari_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/790', N'https://0xghost-cui.vercel.app/api/download-paper/790'),
        (791, 76, 260, 6, 9, 2, N'01', N'EEE241 - Digital Logic Design (SP19 2nd Sessional Var 01)', N'2025-06-28 17:29:15', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP19_2nd Sessional_Theory_Campus_Vehaari_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/791', N'https://0xghost-cui.vercel.app/api/download-paper/791'),
        (792, 76, 452, 8, 10, 4, N'01', N'EEE241 - Digital Logic Design (FA19 Final Term Var 01)', N'2025-06-28 17:34:22', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA19_Final Term_Theory_Campus_Unknown_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/792', N'https://0xghost-cui.vercel.app/api/download-paper/792'),
        (793, 76, 452, 8, 10, 2, N'01', N'EEE241 - Digital Logic Design (FA19 2nd Sessional Var 01)', N'2025-06-28 17:36:33', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA19_2nd Sessional_Theory_Campus_Unknown_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/793', N'https://0xghost-cui.vercel.app/api/download-paper/793'),
        (794, 76, 452, 8, 14, 6, N'01', N'EEE241 - Digital Logic Design (FA21 Mid Term Var 01)', N'2025-06-28 17:37:36', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA21_Mid Term_Theory_Campus_Unknown_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/794', N'https://0xghost-cui.vercel.app/api/download-paper/794'),
        (795, 76, 452, 8, 11, 1, N'01', N'EEE241 - Digital Logic Design (SP20 1st Sessional Var 01)', N'2025-06-28 17:39:15', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_SP20_1st Sessional_Theory_Campus_Unknown_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/795', N'https://0xghost-cui.vercel.app/api/download-paper/795'),
        (796, 16, 452, 4, 23, 6, N'01', N'CSC103 - Programming Fundamentals (Unknown Mid Term Var 01)', N'2025-06-28 17:52:55', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_UNKNOWN_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/796', N'https://0xghost-cui.vercel.app/api/download-paper/796'),
        (797, 124, 337, 5, 20, 6, N'01', N'HUM121 - Technical and Business Writing (FA24 Mid Term Var 01)', N'2025-06-28 17:58:31', N'Available', N'CUI Archive Cache', N'HUM121_Technical and Business Writing_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/797', N'https://0xghost-cui.vercel.app/api/download-paper/797'),
        (798, 16, 179, 4, 12, 4, N'01', N'CSC103 - Programming Fundamentals (FA20 Final Term Var 01)', N'2025-06-28 17:59:11', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/798', N'https://0xghost-cui.vercel.app/api/download-paper/798'),
        (799, 16, 452, 4, 23, 4, N'01', N'CSC103 - Programming Fundamentals (Unknown Final Term Var 01)', N'2025-06-28 17:59:42', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_UNKNOWN_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/799', N'https://0xghost-cui.vercel.app/api/download-paper/799'),
        (800, 211, 83, 4, 20, 3, N'01', N'PHY124 - Applied Physics (FA24 Final Term Var 01)', N'2025-06-28 18:00:58', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/800', N'https://0xghost-cui.vercel.app/api/download-paper/800'),
        (801, 211, 83, 4, 20, 5, N'01', N'PHY124 - Applied Physics (FA24 Mid Term Var 01)', N'2025-06-28 18:01:26', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/801', N'https://0xghost-cui.vercel.app/api/download-paper/801'),
        (802, 16, 179, 4, 20, 5, N'01', N'CSC103 - Programming Fundamentals (FA24 Mid Term Var 01)', N'2025-06-28 18:38:37', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/802', N'https://0xghost-cui.vercel.app/api/download-paper/802');
    INSERT INTO dbo.[papers] ([paper_id], [course_id], [instructor_id], [campus_id], [batch_id], [exam_type_id], [variant], [paper_title], [uploaded_at], [availability_status], [source_system], [file_name], [view_url], [download_url]) VALUES
        (803, 16, 179, 4, 20, 5, N'02', N'CSC103 - Programming Fundamentals (FA24 Mid Term Var 02)', N'2025-06-28 18:38:58', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/803', N'https://0xghost-cui.vercel.app/api/download-paper/803'),
        (804, 16, 63, 5, 16, 4, N'01', N'CSC103 - Programming Fundamentals (FA22 Final Term Var 01)', N'2025-06-28 18:39:50', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/804', N'https://0xghost-cui.vercel.app/api/download-paper/804'),
        (805, 16, 308, 5, 15, 4, N'01', N'CSC103 - Programming Fundamentals (SP22 Final Term Var 01)', N'2025-06-28 18:40:29', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/805', N'https://0xghost-cui.vercel.app/api/download-paper/805'),
        (806, 30, 426, 4, 15, 4, N'01', N'CSC321 - Microprocessor and Assembly Language (SP22 Final Term Var 01)', N'2025-06-28 18:41:49', N'Available', N'CUI Archive Cache', N'CSC321_Microprocessor and Assembly Language_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/806', N'https://0xghost-cui.vercel.app/api/download-paper/806'),
        (807, 46, 20, 4, 13, 1, N'01', N'CSC432 - Information Security (SP21 1st Sessional Var 01)', N'2025-06-28 18:42:20', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP21_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/807', N'https://0xghost-cui.vercel.app/api/download-paper/807'),
        (808, 42, 280, 4, 13, 3, N'01', N'CSC356 - Human Computer Interaction (SP21 Final Term Var 01)', N'2025-06-28 18:42:54', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP21_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/808', N'https://0xghost-cui.vercel.app/api/download-paper/808'),
        (809, 43, 256, 4, 14, 3, N'01', N'CSC365 - HCI and Computer Graphics (FA21 Final Term Var 01)', N'2025-06-28 18:43:44', N'Available', N'CUI Archive Cache', N'CSC365_HCI and Computer Graphics_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/809', N'https://0xghost-cui.vercel.app/api/download-paper/809'),
        (810, 49, 18, 4, 12, 4, N'01', N'CSC455 - Computer Vision (FA20 Final Term Var 01)', N'2025-06-28 18:44:59', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/810', N'https://0xghost-cui.vercel.app/api/download-paper/810'),
        (811, 37, 232, 4, 11, 4, N'01', N'CSC339 - Data Communication and Computer Networks (SP20 Final Term Var 01)', N'2025-06-28 18:46:06', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/811', N'https://0xghost-cui.vercel.app/api/download-paper/811'),
        (812, 64, 300, 4, 13, 4, N'01', N'CSE330 - E-Commerce (SP21 Final Term Var 01)', N'2025-06-28 18:47:12', N'Available', N'CUI Archive Cache', N'CSE330_E-Commerce_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/812', N'https://0xghost-cui.vercel.app/api/download-paper/812'),
        (813, 33, 178, 4, 4, 4, N'01', N'CSC325 - Computer Organization and Assembly Language (FA16 Final Term Var 01)', N'2025-06-28 18:54:43', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_FA16_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/813', N'https://0xghost-cui.vercel.app/api/download-paper/813'),
        (814, 55, 452, 4, 15, 5, N'01', N'CSC496 - Data Warehousing and Data Mining (SP22 Mid Term Var 01)', N'2025-06-28 18:59:29', N'Available', N'CUI Archive Cache', N'CSC496_Data Warehousing and Data Mining_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/814', N'https://0xghost-cui.vercel.app/api/download-paper/814'),
        (815, 31, 417, 4, 11, 4, N'01', N'CSC322 - Operating Systems (SP20 Final Term Var 01)', N'2025-06-28 19:00:11', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/815', N'https://0xghost-cui.vercel.app/api/download-paper/815'),
        (816, 54, 288, 4, 11, 4, N'01', N'CSC495 - Game Development (SP20 Final Term Var 01)', N'2025-06-28 19:00:41', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/816', N'https://0xghost-cui.vercel.app/api/download-paper/816'),
        (817, 27, 275, 4, 20, 5, N'02', N'CSC303 - Mobile Application Development (FA24 Mid Term Var 02)', N'2025-06-28 19:01:01', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/817', N'https://0xghost-cui.vercel.app/api/download-paper/817'),
        (818, 27, 288, 4, 13, 4, N'01', N'CSC303 - Mobile Application Development (SP21 Final Term Var 01)', N'2025-06-28 19:02:03', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/818', N'https://0xghost-cui.vercel.app/api/download-paper/818'),
        (819, 42, 256, 4, 12, 3, N'01', N'CSC356 - Human Computer Interaction (FA20 Final Term Var 01)', N'2025-06-28 19:02:54', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA20_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/819', N'https://0xghost-cui.vercel.app/api/download-paper/819'),
        (820, 46, 20, 4, 13, 4, N'01', N'CSC432 - Information Security (SP21 Final Term Var 01)', N'2025-06-28 19:06:27', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/820', N'https://0xghost-cui.vercel.app/api/download-paper/820'),
        (821, 44, 53, 4, 14, 3, N'02', N'CSC371 - Database Systems I (FA21 Final Term Var 02)', N'2025-06-28 19:07:05', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/821', N'https://0xghost-cui.vercel.app/api/download-paper/821'),
        (822, 27, 288, 4, 21, 4, N'01', N'CSC303 - Mobile Application Development (SP25 Final Term Var 01)', N'2025-06-28 19:07:46', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/822', N'https://0xghost-cui.vercel.app/api/download-paper/822'),
        (823, 23, 213, 4, 20, 6, N'01', N'CSC270 - Database Systems (FA24 Mid Term Var 01)', N'2025-06-28 19:08:35', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/823', N'https://0xghost-cui.vercel.app/api/download-paper/823'),
        (824, 203, 151, 4, 13, 4, N'01', N'MTH343 - Partial Differential Equations (SP21 Final Term Var 01)', N'2025-06-28 19:09:01', N'Available', N'CUI Archive Cache', N'MTH343_Partial Differential Equations_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/824', N'https://0xghost-cui.vercel.app/api/download-paper/824'),
        (825, 36, 452, 4, 7, 2, N'01', N'CSC336 - Web Technologies (SP18 2nd Sessional Var 01)', N'2025-06-28 19:19:30', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP18_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/825', N'https://0xghost-cui.vercel.app/api/download-paper/825'),
        (826, 17, 198, 4, 12, 2, N'01', N'CSC110 - Professional Practices for IT (FA20 2nd Sessional Var 01)', N'2025-06-28 19:20:09', N'Available', N'CUI Archive Cache', N'CSC110_Professional Practices for IT_FA20_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/826', N'https://0xghost-cui.vercel.app/api/download-paper/826'),
        (827, 42, 239, 4, 20, 3, N'02', N'CSC356 - Human Computer Interaction (FA24 Final Term Var 02)', N'2025-06-28 19:21:40', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA24_Final Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/827', N'https://0xghost-cui.vercel.app/api/download-paper/827'),
        (828, 197, 60, 4, 13, 4, N'01', N'MTH251 - Set Topology (SP21 Final Term Var 01)', N'2025-06-28 19:23:09', N'Available', N'CUI Archive Cache', N'MTH251_Set Topology_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/828', N'https://0xghost-cui.vercel.app/api/download-paper/828'),
        (829, 46, 20, 4, 13, 2, N'01', N'CSC432 - Information Security (SP21 2nd Sessional Var 01)', N'2025-06-28 19:23:57', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP21_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/829', N'https://0xghost-cui.vercel.app/api/download-paper/829'),
        (830, 27, 288, 4, 13, 4, N'02', N'CSC303 - Mobile Application Development (SP21 Final Term Var 02)', N'2025-06-28 19:24:38', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_SP21_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/830', N'https://0xghost-cui.vercel.app/api/download-paper/830'),
        (831, 237, 184, 4, 13, 4, N'01', N'SED304 - Design Patterns (SP21 Final Term Var 01)', N'2025-06-28 19:27:11', N'Available', N'CUI Archive Cache', N'SED304_Design Patterns_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/831', N'https://0xghost-cui.vercel.app/api/download-paper/831'),
        (832, 17, 156, 4, 12, 4, N'01', N'CSC110 - Professional Practices for IT (FA20 Final Term Var 01)', N'2025-06-28 19:28:11', N'Available', N'CUI Archive Cache', N'CSC110_Professional Practices for IT_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/832', N'https://0xghost-cui.vercel.app/api/download-paper/832'),
        (833, 42, 198, 4, 13, 4, N'01', N'CSC356 - Human Computer Interaction (SP21 Final Term Var 01)', N'2025-06-28 19:28:39', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/833', N'https://0xghost-cui.vercel.app/api/download-paper/833'),
        (834, 54, 275, 4, 12, 4, N'01', N'CSC495 - Game Development (FA20 Final Term Var 01)', N'2025-06-28 19:29:19', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/834', N'https://0xghost-cui.vercel.app/api/download-paper/834'),
        (835, 33, 178, 4, 5, 4, N'01', N'CSC325 - Computer Organization and Assembly Language (SP17 Final Term Var 01)', N'2025-06-28 19:31:30', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_SP17_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/835', N'https://0xghost-cui.vercel.app/api/download-paper/835'),
        (836, 172, 347, 4, 11, 4, N'01', N'MGT538 - Business Taxation (SP20 Final Term Var 01)', N'2025-06-28 19:34:13', N'Available', N'CUI Archive Cache', N'MGT538_Business Taxation_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/836', N'https://0xghost-cui.vercel.app/api/download-paper/836'),
        (837, 155, 21, 4, 11, 4, N'01', N'MGT330 - Financial Management (SP20 Final Term Var 01)', N'2025-06-28 19:35:21', N'Available', N'CUI Archive Cache', N'MGT330_Financial Management_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/837', N'https://0xghost-cui.vercel.app/api/download-paper/837'),
        (838, 170, 21, 4, 11, 4, N'01', N'MGT534 - Credit Management (SP20 Final Term Var 01)', N'2025-06-28 19:37:21', N'Available', N'CUI Archive Cache', N'MGT534_Credit Management_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/838', N'https://0xghost-cui.vercel.app/api/download-paper/838'),
        (839, 200, 149, 4, 12, 4, N'01', N'MTH282 - Tensor Analysis (FA20 Final Term Var 01)', N'2025-06-28 19:38:52', N'Available', N'CUI Archive Cache', N'MTH282_Tensor Analysis_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/839', N'https://0xghost-cui.vercel.app/api/download-paper/839'),
        (840, 21, 296, 4, 2, 4, N'01', N'CSC244 - Object Oriented Concepts and Programming (FA14 Final Term Var 01)', N'2025-06-28 19:45:15', N'Available', N'CUI Archive Cache', N'CSC244_Object Oriented Concepts and Programming_FA14_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/840', N'https://0xghost-cui.vercel.app/api/download-paper/840'),
        (841, 47, 210, 4, 19, 4, N'01', N'CSC441 - Compiler Construction (SP24 Final Term Var 01)', N'2025-06-28 19:46:01', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/841', N'https://0xghost-cui.vercel.app/api/download-paper/841'),
        (842, 17, 156, 4, 11, 1, N'01', N'CSC110 - Professional Practices for IT (SP20 1st Sessional Var 01)', N'2025-06-28 19:46:30', N'Available', N'CUI Archive Cache', N'CSC110_Professional Practices for IT_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/842', N'https://0xghost-cui.vercel.app/api/download-paper/842'),
        (843, 55, 310, 4, 20, 4, N'01', N'CSC496 - Data Warehousing and Data Mining (FA24 Final Term Var 01)', N'2025-06-28 19:47:12', N'Available', N'CUI Archive Cache', N'CSC496_Data Warehousing and Data Mining_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/843', N'https://0xghost-cui.vercel.app/api/download-paper/843'),
        (844, 59, 430, 4, 14, 4, N'01', N'CSE302 - Software Quality Engineering (FA21 Final Term Var 01)', N'2025-06-28 19:50:24', N'Available', N'CUI Archive Cache', N'CSE302_Software Quality Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/844', N'https://0xghost-cui.vercel.app/api/download-paper/844'),
        (845, 60, 292, 4, 13, 4, N'01', N'CSE303 - Software Design and Architecture (SP21 Final Term Var 01)', N'2025-06-28 19:54:29', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/845', N'https://0xghost-cui.vercel.app/api/download-paper/845'),
        (846, 73, 228, 2, 1, 2, N'01', N'EEE231 - Electronics I (SP14 2nd Sessional Var 01)', N'2025-06-28 19:57:15', N'Available', N'CUI Archive Cache', N'EEE231_Electronics I_SP14_2nd Sessional_Theory_Campus_Attock_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/846', N'https://0xghost-cui.vercel.app/api/download-paper/846'),
        (847, 26, 452, 2, 3, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (SP15 Final Term Var 01)', N'2025-06-28 19:58:50', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP15_Final Term_Theory_Campus_Attock_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/847', N'https://0xghost-cui.vercel.app/api/download-paper/847'),
        (848, 116, 452, 2, 1, 2, N'01', N'HUM102 - Report Writing Skills (SP14 2nd Sessional Var 01)', N'2025-06-28 19:59:29', N'Available', N'CUI Archive Cache', N'HUM102_Report Writing Skills_SP14_2nd Sessional_Theory_Campus_Attock_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/848', N'https://0xghost-cui.vercel.app/api/download-paper/848'),
        (849, 117, 452, 2, 2, 1, N'01', N'HUM103 - Communication Skills (FA14 1st Sessional Var 01)', N'2025-06-28 20:00:33', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_FA14_1st Sessional_Theory_Campus_Attock_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/849', N'https://0xghost-cui.vercel.app/api/download-paper/849'),
        (850, 189, 452, 2, 2, 2, N'01', N'MTH105 - Multivariable Calculus (FA14 2nd Sessional Var 01)', N'2025-06-28 20:01:10', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA14_2nd Sessional_Theory_Campus_Attock_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/850', N'https://0xghost-cui.vercel.app/api/download-paper/850'),
        (851, 153, 50, 5, 16, 6, N'01', N'MGT301 - Research Tools and Techniques (FA22 Mid Term Var 01)', N'2025-06-28 20:02:28', N'Available', N'CUI Archive Cache', N'MGT301_Research Tools and Techniques_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/851', N'https://0xghost-cui.vercel.app/api/download-paper/851'),
        (852, 167, 123, 5, 16, 6, N'01', N'MGT513 - New Product Development (FA22 Mid Term Var 01)', N'2025-06-28 20:03:56', N'Available', N'CUI Archive Cache', N'MGT513_New Product Development_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/852', N'https://0xghost-cui.vercel.app/api/download-paper/852'),
        (853, 188, 146, 5, 19, 4, N'01', N'MTH104 - Calculus and Analytic Geometry (SP24 Final Term Var 01)', N'2025-06-28 20:04:44', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_SP24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/853', N'https://0xghost-cui.vercel.app/api/download-paper/853'),
        (854, 44, 304, 5, 15, 4, N'01', N'CSC371 - Database Systems I (SP22 Final Term Var 01)', N'2025-06-28 20:05:20', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/854', N'https://0xghost-cui.vercel.app/api/download-paper/854'),
        (855, 44, 304, 5, 14, 6, N'03', N'CSC371 - Database Systems I (FA21 Mid Term Var 03)', N'2025-06-28 20:07:11', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Sahiwal_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/855', N'https://0xghost-cui.vercel.app/api/download-paper/855'),
        (856, 44, 304, 5, 14, 6, N'01', N'CSC371 - Database Systems I (FA21 Mid Term Var 01)', N'2025-06-28 20:07:19', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/856', N'https://0xghost-cui.vercel.app/api/download-paper/856'),
        (857, 44, 304, 5, 16, 6, N'01', N'CSC371 - Database Systems I (FA22 Mid Term Var 01)', N'2025-06-28 20:08:45', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/857', N'https://0xghost-cui.vercel.app/api/download-paper/857'),
        (858, 121, 452, 5, 23, 6, N'01', N'HUM112 - Islamic Studies (Unknown Mid Term Var 01)', N'2025-06-28 20:09:42', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_UNKNOWN_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/858', N'https://0xghost-cui.vercel.app/api/download-paper/858'),
        (859, 120, 452, 5, 14, 6, N'01', N'HUM111 - Pakistan Studies (FA21 Mid Term Var 01)', N'2025-06-28 20:10:16', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/859', N'https://0xghost-cui.vercel.app/api/download-paper/859'),
        (860, 120, 452, 5, 23, 6, N'01', N'HUM111 - Pakistan Studies (Unknown Mid Term Var 01)', N'2025-06-28 20:11:01', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_UNKNOWN_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/860', N'https://0xghost-cui.vercel.app/api/download-paper/860'),
        (861, 121, 452, 5, 13, 1, N'01', N'HUM112 - Islamic Studies (SP21 1st Sessional Var 01)', N'2025-06-28 20:12:21', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_SP21_1st Sessional_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/861', N'https://0xghost-cui.vercel.app/api/download-paper/861'),
        (862, 121, 452, 5, 23, 4, N'01', N'HUM112 - Islamic Studies (Unknown Final Term Var 01)', N'2025-06-28 20:14:12', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_UNKNOWN_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/862', N'https://0xghost-cui.vercel.app/api/download-paper/862'),
        (863, 120, 452, 5, 23, 1, N'01', N'HUM111 - Pakistan Studies (Unknown 1st Sessional Var 01)', N'2025-06-28 20:15:16', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_UNKNOWN_1st Sessional_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/863', N'https://0xghost-cui.vercel.app/api/download-paper/863'),
        (864, 121, 452, 5, 15, 4, N'01', N'HUM112 - Islamic Studies (SP22 Final Term Var 01)', N'2025-06-28 20:16:45', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/864', N'https://0xghost-cui.vercel.app/api/download-paper/864'),
        (865, 121, 452, 5, 16, 6, N'01', N'HUM112 - Islamic Studies (FA22 Mid Term Var 01)', N'2025-06-28 20:17:10', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/865', N'https://0xghost-cui.vercel.app/api/download-paper/865'),
        (866, 121, 452, 5, 16, 6, N'02', N'HUM112 - Islamic Studies (FA22 Mid Term Var 02)', N'2025-06-28 20:20:33', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/866', N'https://0xghost-cui.vercel.app/api/download-paper/866'),
        (867, 121, 452, 5, 23, 4, N'02', N'HUM112 - Islamic Studies (Unknown Final Term Var 02)', N'2025-06-28 20:22:02', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_UNKNOWN_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/867', N'https://0xghost-cui.vercel.app/api/download-paper/867'),
        (868, 121, 452, 5, 23, 4, N'03', N'HUM112 - Islamic Studies (Unknown Final Term Var 03)', N'2025-06-28 20:23:35', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_UNKNOWN_Final Term_Theory_Campus_Sahiwal_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/868', N'https://0xghost-cui.vercel.app/api/download-paper/868'),
        (869, 46, 264, 5, 16, 4, N'01', N'CSC432 - Information Security (FA22 Final Term Var 01)', N'2025-06-28 20:24:14', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/869', N'https://0xghost-cui.vercel.app/api/download-paper/869'),
        (870, 46, 264, 5, 15, 6, N'01', N'CSC432 - Information Security (SP22 Mid Term Var 01)', N'2025-06-28 20:24:43', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/870', N'https://0xghost-cui.vercel.app/api/download-paper/870'),
        (871, 189, 29, 4, 16, 6, N'01', N'MTH105 - Multivariable Calculus (FA22 Mid Term Var 01)', N'2025-06-28 20:25:35', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/871', N'https://0xghost-cui.vercel.app/api/download-paper/871'),
        (872, 52, 321, 5, 18, 6, N'01', N'CSC475 - Numerical Computing (FA23 Mid Term Var 01)', N'2025-06-28 20:26:04', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/872', N'https://0xghost-cui.vercel.app/api/download-paper/872'),
        (873, 52, 321, 5, 18, 4, N'01', N'CSC475 - Numerical Computing (FA23 Final Term Var 01)', N'2025-06-28 20:26:35', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/873', N'https://0xghost-cui.vercel.app/api/download-paper/873'),
        (874, 42, 202, 5, 18, 4, N'01', N'CSC356 - Human Computer Interaction (FA23 Final Term Var 01)', N'2025-06-28 20:27:04', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/874', N'https://0xghost-cui.vercel.app/api/download-paper/874'),
        (875, 36, 436, 5, 16, 6, N'01', N'CSC336 - Web Technologies (FA22 Mid Term Var 01)', N'2025-06-28 20:27:36', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/875', N'https://0xghost-cui.vercel.app/api/download-paper/875'),
        (876, 196, 106, 4, 10, 1, N'01', N'MTH242 - Differential Equations (FA19 1st Sessional Var 01)', N'2025-06-28 20:28:16', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/876', N'https://0xghost-cui.vercel.app/api/download-paper/876'),
        (877, 14, 154, 5, 16, 6, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA22 Mid Term Var 01)', N'2025-06-28 20:30:52', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/877', N'https://0xghost-cui.vercel.app/api/download-paper/877'),
        (878, 14, 267, 5, 16, 4, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA22 Final Term Var 01)', N'2025-06-28 20:31:27', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/878', N'https://0xghost-cui.vercel.app/api/download-paper/878'),
        (879, 14, 267, 5, 14, 4, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA21 Final Term Var 01)', N'2025-06-28 20:32:04', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/879', N'https://0xghost-cui.vercel.app/api/download-paper/879'),
        (880, 14, 154, 5, 16, 4, N'02', N'CSC101 - Applications of Information and Communication Technologies (FA22 Final Term Var 02)', N'2025-06-28 20:32:46', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/880', N'https://0xghost-cui.vercel.app/api/download-paper/880'),
        (881, 92, 155, 5, 16, 6, N'01', N'EEE440 - Computer Architecture (FA22 Mid Term Var 01)', N'2025-06-28 20:33:15', N'Available', N'CUI Archive Cache', N'EEE440_Computer Architecture_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/881', N'https://0xghost-cui.vercel.app/api/download-paper/881'),
        (882, 37, 72, 5, 16, 4, N'01', N'CSC339 - Data Communication and Computer Networks (FA22 Final Term Var 01)', N'2025-06-28 20:33:46', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/882', N'https://0xghost-cui.vercel.app/api/download-paper/882'),
        (883, 42, 190, 5, 15, 4, N'01', N'CSC356 - Human Computer Interaction (SP22 Final Term Var 01)', N'2025-06-28 20:35:23', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/883', N'https://0xghost-cui.vercel.app/api/download-paper/883'),
        (884, 49, 95, 5, 18, 6, N'01', N'CSC455 - Computer Vision (FA23 Mid Term Var 01)', N'2025-06-28 20:38:16', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/884', N'https://0xghost-cui.vercel.app/api/download-paper/884'),
        (885, 41, 163, 5, 17, 4, N'01', N'CSC354 - Machine Learning (SP23 Final Term Var 01)', N'2025-06-28 20:38:55', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/885', N'https://0xghost-cui.vercel.app/api/download-paper/885'),
        (886, 36, 436, 5, 16, 4, N'01', N'CSC336 - Web Technologies (FA22 Final Term Var 01)', N'2025-06-28 20:39:15', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/886', N'https://0xghost-cui.vercel.app/api/download-paper/886'),
        (887, 41, 163, 5, 18, 6, N'01', N'CSC354 - Machine Learning (FA23 Mid Term Var 01)', N'2025-06-28 20:39:55', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/887', N'https://0xghost-cui.vercel.app/api/download-paper/887'),
        (888, 49, 95, 5, 16, 6, N'01', N'CSC455 - Computer Vision (FA22 Mid Term Var 01)', N'2025-06-28 20:40:22', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/888', N'https://0xghost-cui.vercel.app/api/download-paper/888'),
        (889, 52, 119, 5, 18, 4, N'02', N'CSC475 - Numerical Computing (FA23 Final Term Var 02)', N'2025-06-28 20:40:55', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_FA23_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/889', N'https://0xghost-cui.vercel.app/api/download-paper/889'),
        (890, 54, 195, 5, 16, 4, N'01', N'CSC495 - Game Development (FA22 Final Term Var 01)', N'2025-06-28 20:41:34', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/890', N'https://0xghost-cui.vercel.app/api/download-paper/890'),
        (891, 15, 145, 5, 16, 6, N'01', N'CSC102 - Discrete Structures (FA22 Mid Term Var 01)', N'2025-06-28 20:43:55', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/891', N'https://0xghost-cui.vercel.app/api/download-paper/891'),
        (892, 194, 117, 5, 17, 6, N'01', N'MTH231 - Linear Algebra (SP23 Mid Term Var 01)', N'2025-06-28 20:44:42', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/892', N'https://0xghost-cui.vercel.app/api/download-paper/892'),
        (893, 188, 146, 5, 17, 4, N'01', N'MTH104 - Calculus and Analytic Geometry (SP23 Final Term Var 01)', N'2025-06-28 20:45:11', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/893', N'https://0xghost-cui.vercel.app/api/download-paper/893'),
        (894, 138, 302, 5, 17, 6, N'01', N'MGT101 - Introduction to Management (SP23 Mid Term Var 01)', N'2025-06-28 20:45:54', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/894', N'https://0xghost-cui.vercel.app/api/download-paper/894'),
        (895, 20, 63, 5, 17, 6, N'01', N'CSC241 - Object Oriented Programming (SP23 Mid Term Var 01)', N'2025-06-28 20:46:24', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/895', N'https://0xghost-cui.vercel.app/api/download-paper/895'),
        (896, 15, 411, 5, 17, 6, N'01', N'CSC102 - Discrete Structures (SP23 Mid Term Var 01)', N'2025-06-28 20:47:06', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/896', N'https://0xghost-cui.vercel.app/api/download-paper/896'),
        (897, 52, 52, 5, 17, 4, N'01', N'CSC475 - Numerical Computing (SP23 Final Term Var 01)', N'2025-06-28 20:48:51', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/897', N'https://0xghost-cui.vercel.app/api/download-paper/897'),
        (898, 16, 246, 5, 15, 3, N'01', N'CSC103 - Programming Fundamentals (SP22 Final Term Var 01)', N'2025-06-28 20:49:41', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP22_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/898', N'https://0xghost-cui.vercel.app/api/download-paper/898'),
        (899, 15, 411, 5, 17, 4, N'01', N'CSC102 - Discrete Structures (SP23 Final Term Var 01)', N'2025-06-28 20:56:15', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/899', N'https://0xghost-cui.vercel.app/api/download-paper/899'),
        (900, 17, 287, 5, 16, 4, N'01', N'CSC110 - Professional Practices for IT (FA22 Final Term Var 01)', N'2025-06-28 20:57:58', N'Available', N'CUI Archive Cache', N'CSC110_Professional Practices for IT_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/900', N'https://0xghost-cui.vercel.app/api/download-paper/900'),
        (901, 25, 309, 5, 17, 6, N'01', N'CSC291 - Software Engineering Concepts (SP23 Mid Term Var 01)', N'2025-06-28 21:00:55', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/901', N'https://0xghost-cui.vercel.app/api/download-paper/901'),
        (902, 15, 145, 5, 15, 4, N'01', N'CSC102 - Discrete Structures (SP22 Final Term Var 01)', N'2025-06-28 21:02:23', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/902', N'https://0xghost-cui.vercel.app/api/download-paper/902'),
        (903, 14, 295, 5, 16, 4, N'03', N'CSC101 - Applications of Information and Communication Technologies (FA22 Final Term Var 03)', N'2025-06-28 21:02:51', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/903', N'https://0xghost-cui.vercel.app/api/download-paper/903'),
        (904, 137, 431, 5, 16, 4, N'01', N'MGT100 - Introduction to Business (FA22 Final Term Var 01)', N'2025-06-28 21:03:33', N'Available', N'CUI Archive Cache', N'MGT100_Introduction to Business_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/904', N'https://0xghost-cui.vercel.app/api/download-paper/904'),
        (905, 188, 146, 5, 17, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (SP23 Mid Term Var 01)', N'2025-06-28 21:05:05', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/905', N'https://0xghost-cui.vercel.app/api/download-paper/905'),
        (906, 137, 431, 5, 16, 6, N'01', N'MGT100 - Introduction to Business (FA22 Mid Term Var 01)', N'2025-06-28 21:11:59', N'Available', N'CUI Archive Cache', N'MGT100_Introduction to Business_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/906', N'https://0xghost-cui.vercel.app/api/download-paper/906'),
        (907, 15, 411, 5, 16, 6, N'02', N'CSC102 - Discrete Structures (FA22 Mid Term Var 02)', N'2025-06-28 21:12:54', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_FA22_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/907', N'https://0xghost-cui.vercel.app/api/download-paper/907'),
        (908, 138, 302, 5, 17, 4, N'01', N'MGT101 - Introduction to Management (SP23 Final Term Var 01)', N'2025-06-28 21:13:25', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/908', N'https://0xghost-cui.vercel.app/api/download-paper/908'),
        (909, 188, 12, 5, 14, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (FA21 Mid Term Var 01)', N'2025-06-28 21:14:11', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/909', N'https://0xghost-cui.vercel.app/api/download-paper/909'),
        (910, 25, 309, 5, 17, 4, N'01', N'CSC291 - Software Engineering Concepts (SP23 Final Term Var 01)', N'2025-06-28 21:14:57', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/910', N'https://0xghost-cui.vercel.app/api/download-paper/910'),
        (911, 115, 416, 5, 15, 4, N'01', N'HUM100 - English Comprehension and Composition (SP22 Final Term Var 01)', N'2025-06-28 21:15:24', N'Available', N'CUI Archive Cache', N'HUM100_English Comprehension and Composition_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/911', N'https://0xghost-cui.vercel.app/api/download-paper/911'),
        (913, 20, 63, 5, 17, 4, N'01', N'CSC241 - Object Oriented Programming (SP23 Final Term Var 01)', N'2025-06-28 21:17:16', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/913', N'https://0xghost-cui.vercel.app/api/download-paper/913'),
        (914, 138, 302, 5, 17, 6, N'02', N'MGT101 - Introduction to Management (SP23 Mid Term Var 02)', N'2025-06-28 21:18:30', N'Available', N'CUI Archive Cache', N'MGT101_Introduction to Management_SP23_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/914', N'https://0xghost-cui.vercel.app/api/download-paper/914'),
        (915, 210, 383, 5, 15, 4, N'01', N'PHY121 - Applied Physics for Engineers (SP22 Final Term Var 01)', N'2025-06-28 21:19:35', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/915', N'https://0xghost-cui.vercel.app/api/download-paper/915'),
        (916, 54, 195, 5, 15, 6, N'01', N'CSC495 - Game Development (SP22 Mid Term Var 01)', N'2025-06-28 21:20:16', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/916', N'https://0xghost-cui.vercel.app/api/download-paper/916'),
        (917, 194, 117, 5, 14, 4, N'01', N'MTH231 - Linear Algebra (FA21 Final Term Var 01)', N'2025-06-28 21:20:45', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/917', N'https://0xghost-cui.vercel.app/api/download-paper/917'),
        (918, 194, 117, 5, 14, 6, N'01', N'MTH231 - Linear Algebra (FA21 Mid Term Var 01)', N'2025-06-28 21:21:27', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/918', N'https://0xghost-cui.vercel.app/api/download-paper/918'),
        (919, 54, 195, 5, 16, 4, N'02', N'CSC495 - Game Development (FA22 Final Term Var 02)', N'2025-06-28 21:22:05', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/919', N'https://0xghost-cui.vercel.app/api/download-paper/919'),
        (920, 54, 195, 5, 16, 4, N'03', N'CSC495 - Game Development (FA22 Final Term Var 03)', N'2025-06-28 21:22:22', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_FA22_Final Term_Theory_Campus_Sahiwal_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/920', N'https://0xghost-cui.vercel.app/api/download-paper/920'),
        (921, 45, 190, 5, 15, 4, N'01', N'CSC392 - Software Design Methodologies (SP22 Final Term Var 01)', N'2025-06-28 21:23:42', N'Available', N'CUI Archive Cache', N'CSC392_Software Design Methodologies_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/921', N'https://0xghost-cui.vercel.app/api/download-paper/921'),
        (922, 25, 287, 5, 14, 6, N'01', N'CSC291 - Software Engineering Concepts (FA21 Mid Term Var 01)', N'2025-06-28 21:24:25', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/922', N'https://0xghost-cui.vercel.app/api/download-paper/922'),
        (923, 37, 438, 5, 15, 4, N'01', N'CSC339 - Data Communication and Computer Networks (SP22 Final Term Var 01)', N'2025-06-28 21:25:14', N'Available', N'CUI Archive Cache', N'CSC339_Data Communication and Computer Networks_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/923', N'https://0xghost-cui.vercel.app/api/download-paper/923'),
        (924, 92, 155, 5, 15, 6, N'01', N'EEE440 - Computer Architecture (SP22 Mid Term Var 01)', N'2025-06-28 21:25:53', N'Available', N'CUI Archive Cache', N'EEE440_Computer Architecture_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/924', N'https://0xghost-cui.vercel.app/api/download-paper/924'),
        (925, 14, 154, 5, 15, 6, N'01', N'CSC101 - Applications of Information and Communication Technologies (SP22 Mid Term Var 01)', N'2025-06-28 21:26:54', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/925', N'https://0xghost-cui.vercel.app/api/download-paper/925'),
        (926, 30, 180, 5, 14, 6, N'01', N'CSC321 - Microprocessor and Assembly Language (FA21 Mid Term Var 01)', N'2025-06-28 21:27:27', N'Available', N'CUI Archive Cache', N'CSC321_Microprocessor and Assembly Language_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/926', N'https://0xghost-cui.vercel.app/api/download-paper/926'),
        (927, 14, 154, 5, 16, 4, N'04', N'CSC101 - Applications of Information and Communication Technologies (FA22 Final Term Var 04)', N'2025-06-28 21:27:58', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_04.pdf', N'https://0xghost-cui.vercel.app/api/view/927', N'https://0xghost-cui.vercel.app/api/download-paper/927'),
        (928, 31, 263, 5, 15, 6, N'01', N'CSC322 - Operating Systems (SP22 Mid Term Var 01)', N'2025-06-28 21:28:38', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/928', N'https://0xghost-cui.vercel.app/api/download-paper/928'),
        (929, 198, 214, 5, 14, 6, N'01', N'MTH262 - Statistics and Probability Theory (FA21 Mid Term Var 01)', N'2025-06-28 21:29:26', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/929', N'https://0xghost-cui.vercel.app/api/download-paper/929'),
        (930, 52, 321, 5, 15, 6, N'01', N'CSC475 - Numerical Computing (SP22 Mid Term Var 01)', N'2025-06-28 21:30:08', N'Available', N'CUI Archive Cache', N'CSC475_Numerical Computing_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/930', N'https://0xghost-cui.vercel.app/api/download-paper/930'),
        (931, 204, 321, 5, 15, 6, N'01', N'MTH375 - Numerical Computation (SP22 Mid Term Var 01)', N'2025-06-28 21:30:40', N'Available', N'CUI Archive Cache', N'MTH375_Numerical Computation_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/931', N'https://0xghost-cui.vercel.app/api/download-paper/931'),
        (933, 54, 195, 5, 15, 4, N'01', N'CSC495 - Game Development (SP22 Final Term Var 01)', N'2025-06-28 21:32:30', N'Available', N'CUI Archive Cache', N'CSC495_Game Development_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/933', N'https://0xghost-cui.vercel.app/api/download-paper/933'),
        (934, 30, 180, 5, 14, 4, N'01', N'CSC321 - Microprocessor and Assembly Language (FA21 Final Term Var 01)', N'2025-06-28 21:33:40', N'Available', N'CUI Archive Cache', N'CSC321_Microprocessor and Assembly Language_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/934', N'https://0xghost-cui.vercel.app/api/download-paper/934'),
        (935, 66, 438, 5, 15, 4, N'01', N'CSE356 - Formal Methods (SP22 Final Term Var 01)', N'2025-06-28 21:34:23', N'Available', N'CUI Archive Cache', N'CSE356_Formal Methods_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/935', N'https://0xghost-cui.vercel.app/api/download-paper/935'),
        (936, 68, 366, 5, 16, 4, N'01', N'CSE494 - Software Project Management (FA22 Final Term Var 01)', N'2025-06-28 21:37:11', N'Available', N'CUI Archive Cache', N'CSE494_Software Project Management_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/936', N'https://0xghost-cui.vercel.app/api/download-paper/936'),
        (937, 45, 190, 5, 15, 4, N'02', N'CSC392 - Software Design Methodologies (SP22 Final Term Var 02)', N'2025-06-28 21:37:40', N'Available', N'CUI Archive Cache', N'CSC392_Software Design Methodologies_SP22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/937', N'https://0xghost-cui.vercel.app/api/download-paper/937'),
        (938, 60, 190, 5, 15, 4, N'01', N'CSE303 - Software Design and Architecture (SP22 Final Term Var 01)', N'2025-06-28 21:38:29', N'Available', N'CUI Archive Cache', N'CSE303_Software Design and Architecture_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/938', N'https://0xghost-cui.vercel.app/api/download-paper/938'),
        (939, 14, 154, 5, 15, 4, N'01', N'CSC101 - Applications of Information and Communication Technologies (SP22 Final Term Var 01)', N'2025-06-28 21:39:04', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/939', N'https://0xghost-cui.vercel.app/api/download-paper/939'),
        (940, 20, 250, 5, 19, 6, N'01', N'CSC241 - Object Oriented Programming (SP24 Mid Term Var 01)', N'2025-06-28 21:40:53', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/940', N'https://0xghost-cui.vercel.app/api/download-paper/940'),
        (941, 182, 126, 5, 18, 4, N'01', N'MTH091 - Pre-Calculus I (FA23 Final Term Var 01)', N'2025-06-28 21:41:31', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/941', N'https://0xghost-cui.vercel.app/api/download-paper/941'),
        (942, 102, 109, 4, 16, 4, N'01', N'FSN123 - Food Analysis (FA22 Final Term Var 01)', N'2025-06-28 21:44:01', N'Available', N'CUI Archive Cache', N'FSN123_Food Analysis_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/942', N'https://0xghost-cui.vercel.app/api/download-paper/942'),
        (943, 198, 387, 5, 14, 6, N'02', N'MTH262 - Statistics and Probability Theory (FA21 Mid Term Var 02)', N'2025-06-28 21:47:55', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/943', N'https://0xghost-cui.vercel.app/api/download-paper/943'),
        (944, 198, 387, 5, 14, 4, N'01', N'MTH262 - Statistics and Probability Theory (FA21 Final Term Var 01)', N'2025-06-28 21:49:02', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/944', N'https://0xghost-cui.vercel.app/api/download-paper/944'),
        (945, 210, 393, 5, 10, 2, N'01', N'PHY121 - Applied Physics for Engineers (FA19 2nd Sessional Var 01)', N'2025-06-28 21:49:38', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_FA19_2nd Sessional_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/945', N'https://0xghost-cui.vercel.app/api/download-paper/945'),
        (946, 210, 393, 5, 10, 1, N'01', N'PHY121 - Applied Physics for Engineers (FA19 1st Sessional Var 01)', N'2025-06-28 21:50:49', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_FA19_1st Sessional_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/946', N'https://0xghost-cui.vercel.app/api/download-paper/946'),
        (947, 210, 395, 5, 10, 4, N'01', N'PHY121 - Applied Physics for Engineers (FA19 Final Term Var 01)', N'2025-06-28 21:51:29', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_FA19_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/947', N'https://0xghost-cui.vercel.app/api/download-paper/947'),
        (948, 196, 145, 5, 20, 4, N'01', N'MTH242 - Differential Equations (FA24 Final Term Var 01)', N'2025-06-28 21:52:16', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/948', N'https://0xghost-cui.vercel.app/api/download-paper/948'),
        (949, 112, 11, 5, 16, 4, N'01', N'FSN365 - Nutritional Counselling (FA22 Final Term Var 01)', N'2025-06-28 22:00:49', N'Available', N'CUI Archive Cache', N'FSN365_Nutritional Counselling_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/949', N'https://0xghost-cui.vercel.app/api/download-paper/949'),
        (950, 101, 8, 8, 16, 6, N'01', N'FSN122 - Principles of Human Nutrition (FA22 Mid Term Var 01)', N'2025-06-28 22:01:51', N'Available', N'CUI Archive Cache', N'FSN122_Principles of Human Nutrition_FA22_Mid Term_Theory_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/950', N'https://0xghost-cui.vercel.app/api/download-paper/950'),
        (951, 106, 28, 5, 16, 6, N'01', N'FSN242 - Processing of Fruits and Vegetables (FA22 Mid Term Var 01)', N'2025-06-28 22:17:57', N'Available', N'CUI Archive Cache', N'FSN242_Processing of Fruits and Vegetables_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/951', N'https://0xghost-cui.vercel.app/api/download-paper/951'),
        (952, 110, 76, 5, 16, 4, N'01', N'FSN363 - Sea Food Resources and Processing (FA22 Final Term Var 01)', N'2025-06-28 22:19:00', N'Available', N'CUI Archive Cache', N'FSN363_Sea Food Resources and Processing_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/952', N'https://0xghost-cui.vercel.app/api/download-paper/952'),
        (953, 98, 11, 5, 16, 6, N'01', N'FSN111 - Introduction to Food Science and Nutrition (FA22 Mid Term Var 01)', N'2025-06-28 22:21:09', N'Available', N'CUI Archive Cache', N'FSN111_Introduction to Food Science and Nutrition_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/953', N'https://0xghost-cui.vercel.app/api/download-paper/953'),
        (954, 99, 122, 5, 16, 6, N'01', N'FSN112 - Introduction to Food Chemistry (FA22 Mid Term Var 01)', N'2025-06-28 22:22:15', N'Available', N'CUI Archive Cache', N'FSN112_Introduction to Food Chemistry_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/954', N'https://0xghost-cui.vercel.app/api/download-paper/954'),
        (955, 111, 56, 5, 16, 6, N'01', N'FSN364 - Minerals and Vitamins (FA22 Mid Term Var 01)', N'2025-06-28 22:23:29', N'Available', N'CUI Archive Cache', N'FSN364_Minerals and Vitamins_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/955', N'https://0xghost-cui.vercel.app/api/download-paper/955'),
        (956, 114, 109, 5, 16, 6, N'01', N'FSN472 - Food Fermentation and Biotechnology (FA22 Mid Term Var 01)', N'2025-06-28 22:24:28', N'Available', N'CUI Archive Cache', N'FSN472_Food Fermentation and Biotechnology_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/956', N'https://0xghost-cui.vercel.app/api/download-paper/956'),
        (957, 105, 43, 5, 16, 6, N'01', N'FSN241 - Confectionery and Snack Foods (FA22 Mid Term Var 01)', N'2025-06-28 22:27:44', N'Available', N'CUI Archive Cache', N'FSN241_Confectionery and Snack Foods_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/957', N'https://0xghost-cui.vercel.app/api/download-paper/957'),
        (958, 104, 323, 5, 16, 3, N'01', N'FSN233 - Techniques in Food Processing & Preservation (FA22 Final Term Var 01)', N'2025-06-28 22:29:24', N'Available', N'CUI Archive Cache', N'FSN233_Techniques in Food Processing & Preservation_FA22_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/958', N'https://0xghost-cui.vercel.app/api/download-paper/958'),
        (959, 101, 8, 5, 15, 6, N'01', N'FSN122 - Principles of Human Nutrition (SP22 Mid Term Var 01)', N'2025-06-28 22:29:52', N'Available', N'CUI Archive Cache', N'FSN122_Principles of Human Nutrition_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/959', N'https://0xghost-cui.vercel.app/api/download-paper/959'),
        (960, 111, 56, 5, 16, 4, N'01', N'FSN364 - Minerals and Vitamins (FA22 Final Term Var 01)', N'2025-06-28 22:30:40', N'Available', N'CUI Archive Cache', N'FSN364_Minerals and Vitamins_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/960', N'https://0xghost-cui.vercel.app/api/download-paper/960'),
        (961, 114, 231, 5, 23, 5, N'01', N'FSN472 - Food Fermentation and Biotechnology (Unknown Mid Term Var 01)', N'2025-06-28 22:31:58', N'Available', N'CUI Archive Cache', N'FSN472_Food Fermentation and Biotechnology_UNKNOWN_Mid Term_Lab_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/961', N'https://0xghost-cui.vercel.app/api/download-paper/961'),
        (962, 114, 109, 5, 16, 4, N'01', N'FSN472 - Food Fermentation and Biotechnology (FA22 Final Term Var 01)', N'2025-06-28 22:32:46', N'Available', N'CUI Archive Cache', N'FSN472_Food Fermentation and Biotechnology_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/962', N'https://0xghost-cui.vercel.app/api/download-paper/962'),
        (963, 107, 80, 5, 16, 4, N'01', N'FSN354 - Nutritional Quality Management (FA22 Final Term Var 01)', N'2025-06-28 22:33:40', N'Available', N'CUI Archive Cache', N'FSN354_Nutritional Quality Management_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/963', N'https://0xghost-cui.vercel.app/api/download-paper/963'),
        (964, 114, 231, 5, 16, 3, N'01', N'FSN472 - Food Fermentation and Biotechnology (FA22 Final Term Var 01)', N'2025-06-28 22:34:27', N'Available', N'CUI Archive Cache', N'FSN472_Food Fermentation and Biotechnology_FA22_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/964', N'https://0xghost-cui.vercel.app/api/download-paper/964'),
        (965, 104, 86, 5, 16, 4, N'01', N'FSN233 - Techniques in Food Processing & Preservation (FA22 Final Term Var 01)', N'2025-06-28 22:35:27', N'Available', N'CUI Archive Cache', N'FSN233_Techniques in Food Processing & Preservation_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/965', N'https://0xghost-cui.vercel.app/api/download-paper/965'),
        (966, 100, 439, 5, 16, 6, N'01', N'FSN121 - Food Safety and Security (FA22 Mid Term Var 01)', N'2025-06-28 22:36:14', N'Available', N'CUI Archive Cache', N'FSN121_Food Safety and Security_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/966', N'https://0xghost-cui.vercel.app/api/download-paper/966'),
        (967, 184, 130, 5, 14, 4, N'01', N'MTH100 - Mathematics I (FA21 Final Term Var 01)', N'2025-06-28 22:40:48', N'Available', N'CUI Archive Cache', N'MTH100_Mathematics I_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/967', N'https://0xghost-cui.vercel.app/api/download-paper/967'),
        (968, 184, 130, 5, 16, 6, N'01', N'MTH100 - Mathematics I (FA22 Mid Term Var 01)', N'2025-06-28 22:41:59', N'Available', N'CUI Archive Cache', N'MTH100_Mathematics I_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/968', N'https://0xghost-cui.vercel.app/api/download-paper/968'),
        (969, 98, 166, 5, 15, 4, N'01', N'FSN111 - Introduction to Food Science and Nutrition (SP22 Final Term Var 01)', N'2025-06-28 22:42:56', N'Available', N'CUI Archive Cache', N'FSN111_Introduction to Food Science and Nutrition_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/969', N'https://0xghost-cui.vercel.app/api/download-paper/969'),
        (970, 109, 28, 4, 16, 4, N'01', N'FSN361 - Community Nutrition (FA22 Final Term Var 01)', N'2025-06-28 22:44:24', N'Available', N'CUI Archive Cache', N'FSN361_Community Nutrition_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/970', N'https://0xghost-cui.vercel.app/api/download-paper/970'),
        (971, 184, 130, 5, 15, 4, N'01', N'MTH100 - Mathematics I (SP22 Final Term Var 01)', N'2025-06-28 22:44:57', N'Available', N'CUI Archive Cache', N'MTH100_Mathematics I_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/971', N'https://0xghost-cui.vercel.app/api/download-paper/971'),
        (972, 108, 147, 5, 16, 4, N'01', N'FSN355 - Nutritional Requirements at Different Ages (FA22 Final Term Var 01)', N'2025-06-28 22:46:14', N'Available', N'CUI Archive Cache', N'FSN355_Nutritional Requirements at Different Ages_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/972', N'https://0xghost-cui.vercel.app/api/download-paper/972'),
        (973, 7, 439, 5, 16, 4, N'01', N'BSC302 - Fundamentals of Biotechnology (FA22 Final Term Var 01)', N'2025-06-28 22:47:29', N'Available', N'CUI Archive Cache', N'BSC302_Fundamentals of Biotechnology_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/973', N'https://0xghost-cui.vercel.app/api/download-paper/973'),
        (974, 103, 166, 5, 16, 6, N'01', N'FSN232 - Cereal Science (FA22 Mid Term Var 01)', N'2025-06-28 22:48:26', N'Available', N'CUI Archive Cache', N'FSN232_Cereal Science_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/974', N'https://0xghost-cui.vercel.app/api/download-paper/974'),
        (975, 120, 315, 5, 16, 4, N'01', N'HUM111 - Pakistan Studies (FA22 Final Term Var 01)', N'2025-06-28 22:49:17', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/975', N'https://0xghost-cui.vercel.app/api/download-paper/975'),
        (976, 113, 109, 5, 16, 6, N'01', N'FSN366 - Global Food Issues (FA22 Mid Term Var 01)', N'2025-06-28 22:50:18', N'Available', N'CUI Archive Cache', N'FSN366_Global Food Issues_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/976', N'https://0xghost-cui.vercel.app/api/download-paper/976'),
        (977, 98, 166, 5, 16, 6, N'02', N'FSN111 - Introduction to Food Science and Nutrition (FA22 Mid Term Var 02)', N'2025-06-28 22:51:02', N'Available', N'CUI Archive Cache', N'FSN111_Introduction to Food Science and Nutrition_FA22_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/977', N'https://0xghost-cui.vercel.app/api/download-paper/977'),
        (978, 14, 154, 5, 19, 6, N'01', N'CSC101 - Applications of Information and Communication Technologies (SP24 Mid Term Var 01)', N'2025-06-28 22:51:54', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/978', N'https://0xghost-cui.vercel.app/api/download-paper/978'),
        (979, 101, 8, 5, 15, 4, N'01', N'FSN122 - Principles of Human Nutrition (SP22 Final Term Var 01)', N'2025-06-28 22:52:24', N'Available', N'CUI Archive Cache', N'FSN122_Principles of Human Nutrition_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/979', N'https://0xghost-cui.vercel.app/api/download-paper/979'),
        (980, 104, 86, 5, 16, 4, N'02', N'FSN233 - Techniques in Food Processing & Preservation (FA22 Final Term Var 02)', N'2025-06-28 22:53:07', N'Available', N'CUI Archive Cache', N'FSN233_Techniques in Food Processing & Preservation_FA22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/980', N'https://0xghost-cui.vercel.app/api/download-paper/980'),
        (981, 36, 252, 5, 18, 6, N'01', N'CSC336 - Web Technologies (FA23 Mid Term Var 01)', N'2025-06-28 22:53:41', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/981', N'https://0xghost-cui.vercel.app/api/download-paper/981'),
        (982, 36, 252, 5, 18, 4, N'01', N'CSC336 - Web Technologies (FA23 Final Term Var 01)', N'2025-06-28 22:54:47', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/982', N'https://0xghost-cui.vercel.app/api/download-paper/982'),
        (983, 196, 145, 5, 17, 6, N'01', N'MTH242 - Differential Equations (SP23 Mid Term Var 01)', N'2025-06-28 22:55:29', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/983', N'https://0xghost-cui.vercel.app/api/download-paper/983'),
        (984, 36, 233, 5, 18, 4, N'02', N'CSC336 - Web Technologies (FA23 Final Term Var 02)', N'2025-06-28 22:59:06', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA23_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/984', N'https://0xghost-cui.vercel.app/api/download-paper/984'),
        (985, 41, 95, 5, 19, 4, N'01', N'CSC354 - Machine Learning (SP24 Final Term Var 01)', N'2025-06-28 22:59:36', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/985', N'https://0xghost-cui.vercel.app/api/download-paper/985'),
        (987, 51, 187, 5, 20, 4, N'01', N'CSC462 - Artificial Intelligence (FA24 Final Term Var 01)', N'2025-06-28 23:01:02', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/987', N'https://0xghost-cui.vercel.app/api/download-paper/987'),
        (988, 28, 264, 5, 19, 6, N'01', N'CSC312 - Theory of Automata (SP24 Mid Term Var 01)', N'2025-06-28 23:01:58', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/988', N'https://0xghost-cui.vercel.app/api/download-paper/988'),
        (989, 28, 264, 5, 17, 4, N'01', N'CSC312 - Theory of Automata (SP23 Final Term Var 01)', N'2025-06-28 23:02:28', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/989', N'https://0xghost-cui.vercel.app/api/download-paper/989'),
        (990, 36, 103, 7, 15, 6, N'01', N'CSC336 - Web Technologies (SP22 Mid Term Var 01)', N'2025-06-28 23:07:46', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/990', N'https://0xghost-cui.vercel.app/api/download-paper/990'),
        (991, 34, 452, 7, 23, 6, N'01', N'CSC331 - Digital Image Processing (Unknown Mid Term Var 01)', N'2025-06-28 23:09:28', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_UNKNOWN_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/991', N'https://0xghost-cui.vercel.app/api/download-paper/991'),
        (992, 34, 452, 7, 23, 6, N'02', N'CSC331 - Digital Image Processing (Unknown Mid Term Var 02)', N'2025-06-28 23:10:59', N'Available', N'CUI Archive Cache', N'CSC331_Digital Image Processing_UNKNOWN_Mid Term_Theory_Campus_Wah_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/992', N'https://0xghost-cui.vercel.app/api/download-paper/992'),
        (993, 26, 150, 7, 15, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (SP22 Mid Term Var 01)', N'2025-06-28 23:11:25', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/993', N'https://0xghost-cui.vercel.app/api/download-paper/993'),
        (994, 65, 290, 7, 15, 6, N'01', N'CSE331 - Software Engineering Economics (SP22 Mid Term Var 01)', N'2025-06-28 23:13:36', N'Available', N'CUI Archive Cache', N'CSE331_Software Engineering Economics_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/994', N'https://0xghost-cui.vercel.app/api/download-paper/994'),
        (995, 188, 51, 7, 14, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (FA21 Mid Term Var 01)', N'2025-06-28 23:14:20', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/995', N'https://0xghost-cui.vercel.app/api/download-paper/995'),
        (996, 120, 452, 7, 15, 6, N'01', N'HUM111 - Pakistan Studies (SP22 Mid Term Var 01)', N'2025-06-28 23:17:29', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/996', N'https://0xghost-cui.vercel.app/api/download-paper/996'),
        (997, 117, 346, 7, 15, 6, N'01', N'HUM103 - Communication Skills (SP22 Mid Term Var 01)', N'2025-06-28 23:22:16', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/997', N'https://0xghost-cui.vercel.app/api/download-paper/997'),
        (998, 189, 10, 7, 15, 6, N'03', N'MTH105 - Multivariable Calculus (SP22 Mid Term Var 03)', N'2025-06-28 23:23:26', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP22_Mid Term_Theory_Campus_Wah_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/998', N'https://0xghost-cui.vercel.app/api/download-paper/998'),
        (999, 49, 62, 7, 15, 6, N'01', N'CSC455 - Computer Vision (SP22 Mid Term Var 01)', N'2025-06-28 23:24:25', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/999', N'https://0xghost-cui.vercel.app/api/download-paper/999'),
        (1000, 41, 67, 7, 15, 6, N'01', N'CSC354 - Machine Learning (SP22 Mid Term Var 01)', N'2025-06-28 23:26:22', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1000', N'https://0xghost-cui.vercel.app/api/download-paper/1000'),
        (1001, 61, 371, 7, 14, 4, N'01', N'CSE304 - Object Oriented Software Engineering (FA21 Final Term Var 01)', N'2025-06-28 23:36:05', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1001', N'https://0xghost-cui.vercel.app/api/download-paper/1001'),
        (1002, 121, 365, 4, 20, 4, N'01', N'HUM112 - Islamic Studies (FA24 Final Term Var 01)', N'2025-06-30 18:07:02', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1002', N'https://0xghost-cui.vercel.app/api/download-paper/1002'),
        (1003, 18, 314, 5, 21, 4, N'01', N'CSC210 - Professional Practices (SP25 Final Term Var 01)', N'2025-06-30 18:08:27', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1003', N'https://0xghost-cui.vercel.app/api/download-paper/1003'),
        (1004, 123, 423, 4, 20, 4, N'01', N'HUM120 - Expository Writing (FA24 Final Term Var 01)', N'2025-07-01 17:16:14', N'Available', N'CUI Archive Cache', N'HUM120_Expository Writing_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1004', N'https://0xghost-cui.vercel.app/api/download-paper/1004'),
        (1005, 183, 203, 5, 21, 4, N'01', N'MTH092 - Pre-Calculus II (SP25 Final Term Var 01)', N'2025-07-02 12:39:17', N'Available', N'CUI Archive Cache', N'MTH092_Pre-Calculus II_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1005', N'https://0xghost-cui.vercel.app/api/download-paper/1005');
    INSERT INTO dbo.[papers] ([paper_id], [course_id], [instructor_id], [campus_id], [batch_id], [exam_type_id], [variant], [paper_title], [uploaded_at], [availability_status], [source_system], [file_name], [view_url], [download_url]) VALUES
        (1006, 75, 15, 5, 21, 4, N'01', N'EEE240 - Fundamentals of Digital Logic Design (SP25 Final Term Var 01)', N'2025-07-03 17:33:18', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1006', N'https://0xghost-cui.vercel.app/api/download-paper/1006'),
        (1007, 61, 371, 7, 14, 6, N'01', N'CSE304 - Object Oriented Software Engineering (FA21 Mid Term Var 01)', N'2025-07-06 15:42:04', N'Available', N'CUI Archive Cache', N'CSE304_Object Oriented Software Engineering_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1007', N'https://0xghost-cui.vercel.app/api/download-paper/1007'),
        (1008, 31, 138, 7, 13, 6, N'01', N'CSC322 - Operating Systems (SP21 Mid Term Var 01)', N'2025-07-06 15:44:11', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP21_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1008', N'https://0xghost-cui.vercel.app/api/download-paper/1008'),
        (1009, 49, 62, 7, 14, 4, N'01', N'CSC455 - Computer Vision (FA21 Final Term Var 01)', N'2025-07-06 15:45:36', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1009', N'https://0xghost-cui.vercel.app/api/download-paper/1009'),
        (1010, 44, 336, 7, 14, 3, N'02', N'CSC371 - Database Systems I (FA21 Final Term Var 02)', N'2025-07-06 15:45:41', N'Available', N'CUI Archive Cache', N'CSC371_Database Systems I_FA21_Final Term_Lab_Campus_Wah_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1010', N'https://0xghost-cui.vercel.app/api/download-paper/1010'),
        (1011, 42, 445, 7, 15, 6, N'01', N'CSC356 - Human Computer Interaction (SP22 Mid Term Var 01)', N'2025-07-06 15:46:35', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1011', N'https://0xghost-cui.vercel.app/api/download-paper/1011'),
        (1012, 26, 150, 7, 14, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (FA21 Final Term Var 01)', N'2025-07-06 15:47:25', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1012', N'https://0xghost-cui.vercel.app/api/download-paper/1012'),
        (1013, 28, 311, 7, 14, 4, N'01', N'CSC312 - Theory of Automata (FA21 Final Term Var 01)', N'2025-07-06 15:53:54', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1013', N'https://0xghost-cui.vercel.app/api/download-paper/1013'),
        (1014, 28, 311, 7, 14, 6, N'01', N'CSC312 - Theory of Automata (FA21 Mid Term Var 01)', N'2025-07-06 15:55:21', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1014', N'https://0xghost-cui.vercel.app/api/download-paper/1014'),
        (1015, 42, 248, 7, 14, 6, N'01', N'CSC356 - Human Computer Interaction (FA21 Mid Term Var 01)', N'2025-07-06 15:56:20', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1015', N'https://0xghost-cui.vercel.app/api/download-paper/1015'),
        (1016, 42, 248, 7, 14, 4, N'01', N'CSC356 - Human Computer Interaction (FA21 Final Term Var 01)', N'2025-07-06 15:57:08', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1016', N'https://0xghost-cui.vercel.app/api/download-paper/1016'),
        (1017, 49, 62, 7, 15, 4, N'02', N'CSC455 - Computer Vision (SP22 Final Term Var 02)', N'2025-07-06 15:58:04', N'Available', N'CUI Archive Cache', N'CSC455_Computer Vision_SP22_Final Term_Theory_Campus_Wah_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1017', N'https://0xghost-cui.vercel.app/api/download-paper/1017'),
        (1018, 136, 17, 7, 15, 4, N'01', N'MEE120 - Thermodynamics I (SP22 Final Term Var 01)', N'2025-07-06 16:01:10', N'Available', N'CUI Archive Cache', N'MEE120_Thermodynamics I_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1018', N'https://0xghost-cui.vercel.app/api/download-paper/1018'),
        (1019, 42, 248, 7, 15, 4, N'01', N'CSC356 - Human Computer Interaction (SP22 Final Term Var 01)', N'2025-07-06 16:02:15', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1019', N'https://0xghost-cui.vercel.app/api/download-paper/1019'),
        (1020, 120, 452, 7, 15, 4, N'01', N'HUM111 - Pakistan Studies (SP22 Final Term Var 01)', N'2025-07-06 16:10:25', N'Available', N'CUI Archive Cache', N'HUM111_Pakistan Studies_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1020', N'https://0xghost-cui.vercel.app/api/download-paper/1020'),
        (1021, 8, 433, 7, 15, 4, N'01', N'CEE203 - Elementary Fluid Mechanics (SP22 Final Term Var 01)', N'2025-07-06 16:14:39', N'Available', N'CUI Archive Cache', N'CEE203_Elementary Fluid Mechanics_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1021', N'https://0xghost-cui.vercel.app/api/download-paper/1021'),
        (1022, 117, 257, 7, 15, 4, N'01', N'HUM103 - Communication Skills (SP22 Final Term Var 01)', N'2025-07-06 16:15:08', N'Available', N'CUI Archive Cache', N'HUM103_Communication Skills_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1022', N'https://0xghost-cui.vercel.app/api/download-paper/1022'),
        (1023, 210, 85, 7, 15, 4, N'01', N'PHY121 - Applied Physics for Engineers (SP22 Final Term Var 01)', N'2025-07-06 16:16:11', N'Available', N'CUI Archive Cache', N'PHY121_Applied Physics for Engineers_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1023', N'https://0xghost-cui.vercel.app/api/download-paper/1023'),
        (1024, 26, 278, 7, 15, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (SP22 Final Term Var 01)', N'2025-07-06 16:17:22', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1024', N'https://0xghost-cui.vercel.app/api/download-paper/1024'),
        (1025, 41, 133, 7, 14, 4, N'01', N'CSC354 - Machine Learning (FA21 Final Term Var 01)', N'2025-07-06 16:20:18', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1025', N'https://0xghost-cui.vercel.app/api/download-paper/1025'),
        (1026, 28, 311, 7, 15, 4, N'01', N'CSC312 - Theory of Automata (SP22 Final Term Var 01)', N'2025-07-06 16:20:59', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1026', N'https://0xghost-cui.vercel.app/api/download-paper/1026'),
        (1027, 58, 452, 7, 15, 4, N'01', N'CSE291 - Introduction to Software Engineering (SP22 Final Term Var 01)', N'2025-07-06 16:28:21', N'Available', N'CUI Archive Cache', N'CSE291_Introduction to Software Engineering_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1027', N'https://0xghost-cui.vercel.app/api/download-paper/1027'),
        (1028, 36, 452, 7, 15, 4, N'01', N'CSC336 - Web Technologies (SP22 Final Term Var 01)', N'2025-07-06 16:38:15', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1028', N'https://0xghost-cui.vercel.app/api/download-paper/1028'),
        (1029, 58, 452, 7, 15, 4, N'02', N'CSE291 - Introduction to Software Engineering (SP22 Final Term Var 02)', N'2025-07-06 18:03:06', N'Available', N'CUI Archive Cache', N'CSE291_Introduction to Software Engineering_SP22_Final Term_Theory_Campus_Wah_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1029', N'https://0xghost-cui.vercel.app/api/download-paper/1029'),
        (1030, 129, 420, 5, 21, 4, N'01', N'HUM208 - Civics and Community Engagement (SP25 Final Term Var 01)', N'2025-07-06 18:04:36', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1030', N'https://0xghost-cui.vercel.app/api/download-paper/1030'),
        (1031, 15, 145, 5, 21, 4, N'01', N'CSC102 - Discrete Structures (SP25 Final Term Var 01)', N'2025-07-06 18:05:18', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1031', N'https://0xghost-cui.vercel.app/api/download-paper/1031'),
        (1032, 129, 338, 5, 21, 4, N'02', N'HUM208 - Civics and Community Engagement (SP25 Final Term Var 02)', N'2025-07-06 18:06:33', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_SP25_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1032', N'https://0xghost-cui.vercel.app/api/download-paper/1032'),
        (1033, 15, 372, 4, 20, 4, N'01', N'CSC102 - Discrete Structures (FA24 Final Term Var 01)', N'2025-07-06 18:21:16', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1033', N'https://0xghost-cui.vercel.app/api/download-paper/1033'),
        (1034, 182, 19, 4, 20, 4, N'01', N'MTH091 - Pre-Calculus I (FA24 Final Term Var 01)', N'2025-07-06 18:39:13', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1034', N'https://0xghost-cui.vercel.app/api/download-paper/1034'),
        (1035, 23, 441, 5, 22, 5, N'01', N'CSC270 - Database Systems (FA25 Mid Term Var 01)', N'2025-10-26 22:25:06', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA25_Mid Term_Lab_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1035', N'https://0xghost-cui.vercel.app/api/download-paper/1035'),
        (1036, 19, 358, 4, 22, 5, N'02', N'CSC211 - Data Structures and Algorithms (FA25 Mid Term Var 02)', N'2025-11-02 14:17:53', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Lab_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1036', N'https://0xghost-cui.vercel.app/api/download-paper/1036'),
        (1037, 19, 144, 4, 22, 5, N'01', N'CSC211 - Data Structures and Algorithms (FA25 Mid Term Var 01)', N'2025-11-02 14:19:31', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1037', N'https://0xghost-cui.vercel.app/api/download-paper/1037'),
        (1038, 211, 69, 4, 20, 4, N'01', N'PHY124 - Applied Physics (FA24 Final Term Var 01)', N'2025-11-02 21:25:03', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1038', N'https://0xghost-cui.vercel.app/api/download-paper/1038'),
        (1039, 19, 358, 4, 21, 4, N'01', N'CSC211 - Data Structures and Algorithms (SP25 Final Term Var 01)', N'2025-11-02 21:26:58', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1039', N'https://0xghost-cui.vercel.app/api/download-paper/1039'),
        (1040, 194, 117, 4, 18, 6, N'02', N'MTH231 - Linear Algebra (FA23 Mid Term Var 02)', N'2025-11-02 21:28:45', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1040', N'https://0xghost-cui.vercel.app/api/download-paper/1040'),
        (1041, 16, 314, 5, 21, 4, N'01', N'CSC103 - Programming Fundamentals (SP25 Final Term Var 01)', N'2025-11-02 21:29:28', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1041', N'https://0xghost-cui.vercel.app/api/download-paper/1041'),
        (1042, 118, 333, 4, 21, 6, N'03', N'HUM104 - Functional English (SP25 Mid Term Var 03)', N'2025-11-02 21:30:10', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP25_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/1042', N'https://0xghost-cui.vercel.app/api/download-paper/1042'),
        (1043, 121, 13, 4, 20, 6, N'02', N'HUM112 - Islamic Studies (FA24 Mid Term Var 02)', N'2025-11-02 21:30:51', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1043', N'https://0xghost-cui.vercel.app/api/download-paper/1043'),
        (1044, 25, 436, 5, 22, 6, N'01', N'CSC291 - Software Engineering Concepts (FA25 Mid Term Var 01)', N'2025-11-03 16:04:54', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1044', N'https://0xghost-cui.vercel.app/api/download-paper/1044'),
        (1045, 16, 254, 5, 22, 6, N'01', N'CSC103 - Programming Fundamentals (FA25 Mid Term Var 01)', N'2025-11-03 16:06:29', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1045', N'https://0xghost-cui.vercel.app/api/download-paper/1045'),
        (1046, 16, 63, 5, 22, 6, N'02', N'CSC103 - Programming Fundamentals (FA25 Mid Term Var 02)', N'2025-11-03 16:07:16', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA25_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1046', N'https://0xghost-cui.vercel.app/api/download-paper/1046'),
        (1047, 183, 325, 4, 22, 6, N'01', N'MTH092 - Pre-Calculus II (FA25 Mid Term Var 01)', N'2025-11-03 16:29:46', N'Available', N'CUI Archive Cache', N'MTH092_Pre-Calculus II_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1047', N'https://0xghost-cui.vercel.app/api/download-paper/1047'),
        (1048, 188, 31, 5, 22, 6, N'03', N'MTH104 - Calculus and Analytic Geometry (FA25 Mid Term Var 03)', N'2025-11-04 19:18:10', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Sahiwal_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/1048', N'https://0xghost-cui.vercel.app/api/download-paper/1048'),
        (1049, 188, 411, 5, 22, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (FA25 Mid Term Var 01)', N'2025-11-04 19:18:57', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1049', N'https://0xghost-cui.vercel.app/api/download-paper/1049'),
        (1050, 188, 15, 5, 22, 6, N'02', N'MTH104 - Calculus and Analytic Geometry (FA25 Mid Term Var 02)', N'2025-11-04 19:19:29', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1050', N'https://0xghost-cui.vercel.app/api/download-paper/1050'),
        (1051, 193, 450, 5, 22, 6, N'01', N'MTH211 - Discrete Mathematics (FA25 Mid Term Var 01)', N'2025-11-04 19:20:39', N'Available', N'CUI Archive Cache', N'MTH211_Discrete Mathematics_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1051', N'https://0xghost-cui.vercel.app/api/download-paper/1051'),
        (1052, 42, 391, 5, 22, 6, N'01', N'CSC356 - Human Computer Interaction (FA25 Mid Term Var 01)', N'2025-11-04 19:25:49', N'Available', N'CUI Archive Cache', N'CSC356_Human Computer Interaction_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1052', N'https://0xghost-cui.vercel.app/api/download-paper/1052'),
        (1053, 25, 142, 4, 22, 6, N'01', N'CSC291 - Software Engineering Concepts (FA25 Mid Term Var 01)', N'2025-11-04 20:12:43', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1053', N'https://0xghost-cui.vercel.app/api/download-paper/1053'),
        (1054, 198, 40, 5, 22, 6, N'01', N'MTH262 - Statistics and Probability Theory (FA25 Mid Term Var 01)', N'2025-11-07 20:32:13', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1054', N'https://0xghost-cui.vercel.app/api/download-paper/1054'),
        (1055, 25, 316, 5, 20, 4, N'01', N'CSC291 - Software Engineering Concepts (FA24 Final Term Var 01)', N'2026-01-01 01:10:55', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1055', N'https://0xghost-cui.vercel.app/api/download-paper/1055'),
        (1056, 196, 452, 4, 21, 4, N'01', N'MTH242 - Differential Equations (SP25 Final Term Var 01)', N'2026-04-01 18:24:22', N'Available', N'CUI Archive Cache', N'MTH242_Differential Equations_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1056', N'https://0xghost-cui.vercel.app/api/download-paper/1056'),
        (1057, 76, 65, 4, 22, 4, N'01', N'EEE241 - Digital Logic Design (FA25 Final Term Var 01)', N'2026-04-01 22:45:02', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1057', N'https://0xghost-cui.vercel.app/api/download-paper/1057'),
        (1058, 211, 54, 4, 22, 6, N'01', N'PHY124 - Applied Physics (FA25 Mid Term Var 01)', N'2026-04-01 22:53:00', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1058', N'https://0xghost-cui.vercel.app/api/download-paper/1058'),
        (1059, 118, 396, 4, 22, 4, N'01', N'HUM104 - Functional English (FA25 Final Term Var 01)', N'2026-04-01 23:00:34', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1059', N'https://0xghost-cui.vercel.app/api/download-paper/1059'),
        (1060, 121, 220, 4, 22, 4, N'01', N'HUM112 - Islamic Studies (FA25 Final Term Var 01)', N'2026-04-01 23:05:05', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1060', N'https://0xghost-cui.vercel.app/api/download-paper/1060'),
        (1061, 188, 85, 4, 22, 4, N'01', N'MTH104 - Calculus and Analytic Geometry (FA25 Final Term Var 01)', N'2026-04-02 15:21:46', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1061', N'https://0xghost-cui.vercel.app/api/download-paper/1061'),
        (1062, 188, 85, 4, 22, 6, N'01', N'MTH104 - Calculus and Analytic Geometry (FA25 Mid Term Var 01)', N'2026-04-02 15:37:58', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1062', N'https://0xghost-cui.vercel.app/api/download-paper/1062'),
        (1063, 187, 151, 4, 22, 4, N'01', N'MTH103 - Exploring Quantitative Skills (FA25 Final Term Var 01)', N'2026-04-02 15:42:56', N'Available', N'CUI Archive Cache', N'MTH103_Exploring Quantitative Skills_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1063', N'https://0xghost-cui.vercel.app/api/download-paper/1063'),
        (1064, 187, 151, 4, 22, 6, N'01', N'MTH103 - Exploring Quantitative Skills (FA25 Mid Term Var 01)', N'2026-04-02 15:46:41', N'Available', N'CUI Archive Cache', N'MTH103_Exploring Quantitative Skills_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1064', N'https://0xghost-cui.vercel.app/api/download-paper/1064'),
        (1065, 123, 439, 5, 22, 4, N'01', N'HUM120 - Expository Writing (FA25 Final Term Var 01)', N'2026-04-02 16:04:39', N'Available', N'CUI Archive Cache', N'HUM120_Expository Writing_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1065', N'https://0xghost-cui.vercel.app/api/download-paper/1065'),
        (1066, 239, 37, 4, 22, 4, N'01', N'STA242 - Mathematical Tools for Statistics (FA25 Final Term Var 01)', N'2026-04-02 16:14:57', N'Available', N'CUI Archive Cache', N'STA242_Mathematical Tools for Statistics_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1066', N'https://0xghost-cui.vercel.app/api/download-paper/1066'),
        (1067, 240, 272, 4, 22, 4, N'01', N'STA322 - Probability and Probability Distribution (FA25 Final Term Var 01)', N'2026-04-02 16:30:49', N'Available', N'CUI Archive Cache', N'STA322_Probability and Probability Distribution_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1067', N'https://0xghost-cui.vercel.app/api/download-paper/1067'),
        (1068, 241, 386, 4, 22, 4, N'01', N'STA351 - Computing Statistics I (FA25 Final Term Var 01)', N'2026-04-02 16:43:20', N'Available', N'CUI Archive Cache', N'STA351_Computing Statistics I_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1068', N'https://0xghost-cui.vercel.app/api/download-paper/1068'),
        (1069, 199, 89, 4, 22, 4, N'01', N'MTH264 - Statistical Inference (FA25 Final Term Var 01)', N'2026-04-02 17:03:23', N'Available', N'CUI Archive Cache', N'MTH264_Statistical Inference_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1069', N'https://0xghost-cui.vercel.app/api/download-paper/1069'),
        (1070, 188, 12, 4, 22, 4, N'02', N'MTH104 - Calculus and Analytic Geometry (FA25 Final Term Var 02)', N'2026-04-02 17:07:32', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Final Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1070', N'https://0xghost-cui.vercel.app/api/download-paper/1070'),
        (1071, 75, 171, 4, 22, 4, N'01', N'EEE240 - Fundamentals of Digital Logic Design (FA25 Final Term Var 01)', N'2026-04-02 17:14:05', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1071', N'https://0xghost-cui.vercel.app/api/download-paper/1071'),
        (1072, 25, 402, 4, 22, 4, N'01', N'CSC291 - Software Engineering Concepts (FA25 Final Term Var 01)', N'2026-04-02 17:20:24', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1072', N'https://0xghost-cui.vercel.app/api/download-paper/1072'),
        (1073, 198, 153, 4, 22, 4, N'01', N'MTH262 - Statistics and Probability Theory (FA25 Final Term Var 01)', N'2026-04-02 17:25:22', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1073', N'https://0xghost-cui.vercel.app/api/download-paper/1073'),
        (1074, 19, 357, 4, 22, 6, N'01', N'CSC211 - Data Structures and Algorithms (FA25 Mid Term Var 01)', N'2026-04-02 17:43:58', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1074', N'https://0xghost-cui.vercel.app/api/download-paper/1074'),
        (1075, 75, 171, 4, 22, 6, N'01', N'EEE240 - Fundamentals of Digital Logic Design (FA25 Mid Term Var 01)', N'2026-04-02 17:46:28', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1075', N'https://0xghost-cui.vercel.app/api/download-paper/1075'),
        (1076, 188, 12, 4, 22, 6, N'02', N'MTH104 - Calculus and Analytic Geometry (FA25 Mid Term Var 02)', N'2026-04-02 17:49:56', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1076', N'https://0xghost-cui.vercel.app/api/download-paper/1076'),
        (1077, 198, 153, 4, 22, 6, N'01', N'MTH262 - Statistics and Probability Theory (FA25 Mid Term Var 01)', N'2026-04-02 17:53:37', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1077', N'https://0xghost-cui.vercel.app/api/download-paper/1077'),
        (1078, 36, 204, 4, 22, 4, N'01', N'CSC336 - Web Technologies (FA25 Final Term Var 01)', N'2026-04-02 19:20:13', N'Available', N'CUI Archive Cache', N'CSC336_Web Technologies_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1078', N'https://0xghost-cui.vercel.app/api/download-paper/1078'),
        (1079, 133, 255, 4, 22, 4, N'01', N'HUM431 - German (FA25 Final Term Var 01)', N'2026-04-02 19:32:47', N'Available', N'CUI Archive Cache', N'HUM431_German_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1079', N'https://0xghost-cui.vercel.app/api/download-paper/1079'),
        (1080, 56, 42, 4, 22, 6, N'01', N'CSC543 - Formal Methods and Semantics (FA25 Mid Term Var 01)', N'2026-04-02 19:37:48', N'Available', N'CUI Archive Cache', N'CSC543_Formal Methods and Semantics_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1080', N'https://0xghost-cui.vercel.app/api/download-paper/1080'),
        (1081, 16, 452, 3, 21, 4, N'01', N'CSC103 - Programming Fundamentals (SP25 Final Term Var 01)', N'2026-04-02 19:42:20', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP25_Final Term_Theory_Campus_Islamabad_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1081', N'https://0xghost-cui.vercel.app/api/download-paper/1081'),
        (1082, 194, 331, 4, 22, 4, N'01', N'MTH231 - Linear Algebra (FA25 Final Term Var 01)', N'2026-04-02 19:45:59', N'Available', N'CUI Archive Cache', N'MTH231_Linear Algebra_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1082', N'https://0xghost-cui.vercel.app/api/download-paper/1082'),
        (1083, 157, 285, 4, 22, 6, N'01', N'MGT362 - Production and Operations Management (FA25 Mid Term Var 01)', N'2026-04-03 10:11:13', N'Available', N'CUI Archive Cache', N'MGT362_Production and Operations Management_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1083', N'https://0xghost-cui.vercel.app/api/download-paper/1083'),
        (1084, 143, 291, 4, 22, 4, N'01', N'MGT173 - Programming Language for Business Analytics (FA25 Final Term Var 01)', N'2026-04-03 10:17:19', N'Available', N'CUI Archive Cache', N'MGT173_Programming Language for Business Analytics_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1084', N'https://0xghost-cui.vercel.app/api/download-paper/1084'),
        (1085, 185, 149, 4, 22, 4, N'01', N'MTH101 - Calculus I (FA25 Final Term Var 01)', N'2026-04-03 10:32:28', N'Available', N'CUI Archive Cache', N'MTH101_Calculus I_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1085', N'https://0xghost-cui.vercel.app/api/download-paper/1085'),
        (1086, 46, 368, 5, 22, 4, N'01', N'CSC432 - Information Security (FA25 Final Term Var 01)', N'2026-04-03 10:43:09', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1086', N'https://0xghost-cui.vercel.app/api/download-paper/1086'),
        (1087, 189, 22, 5, 22, 4, N'01', N'MTH105 - Multivariable Calculus (FA25 Final Term Var 01)', N'2026-04-03 12:32:07', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1087', N'https://0xghost-cui.vercel.app/api/download-paper/1087'),
        (1088, 18, 128, 4, 21, 4, N'01', N'CSC210 - Professional Practices (SP25 Final Term Var 01)', N'2026-04-03 12:56:20', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1088', N'https://0xghost-cui.vercel.app/api/download-paper/1088'),
        (1089, 188, 31, 5, 22, 4, N'01', N'MTH104 - Calculus and Analytic Geometry (FA25 Final Term Var 01)', N'2026-04-03 13:03:48', N'Available', N'CUI Archive Cache', N'MTH104_Calculus and Analytic Geometry_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1089', N'https://0xghost-cui.vercel.app/api/download-paper/1089'),
        (1090, 206, 24, 4, 20, 4, N'01', N'PHM101 - Pharmaceutical Chemistry I (FA24 Final Term Var 01)', N'2026-04-03 13:08:14', N'Available', N'CUI Archive Cache', N'PHM101_Pharmaceutical Chemistry I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1090', N'https://0xghost-cui.vercel.app/api/download-paper/1090'),
        (1091, 20, 296, 4, 20, 5, N'01', N'CSC241 - Object Oriented Programming (FA24 Mid Term Var 01)', N'2026-04-03 13:11:52', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1091', N'https://0xghost-cui.vercel.app/api/download-paper/1091'),
        (1092, 15, 199, 4, 22, 6, N'01', N'CSC102 - Discrete Structures (FA25 Mid Term Var 01)', N'2026-04-03 13:18:12', N'Available', N'CUI Archive Cache', N'CSC102_Discrete Structures_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1092', N'https://0xghost-cui.vercel.app/api/download-paper/1092'),
        (1093, 149, 361, 4, 21, 6, N'01', N'MGT240 - Statistics for Business Analytics (SP25 Mid Term Var 01)', N'2026-04-03 15:11:20', N'Available', N'CUI Archive Cache', N'MGT240_Statistics for Business Analytics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1093', N'https://0xghost-cui.vercel.app/api/download-paper/1093'),
        (1094, 20, 230, 4, 22, 6, N'01', N'CSC241 - Object Oriented Programming (FA25 Mid Term Var 01)', N'2026-04-03 15:25:17', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1094', N'https://0xghost-cui.vercel.app/api/download-paper/1094'),
        (1095, 124, 276, 4, 22, 6, N'01', N'HUM121 - Technical and Business Writing (FA25 Mid Term Var 01)', N'2026-04-03 15:35:45', N'Available', N'CUI Archive Cache', N'HUM121_Technical and Business Writing_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1095', N'https://0xghost-cui.vercel.app/api/download-paper/1095'),
        (1097, 115, 294, 4, 22, 6, N'01', N'HUM100 - English Comprehension and Composition (FA25 Mid Term Var 01)', N'2026-04-03 15:50:27', N'Available', N'CUI Archive Cache', N'HUM100_English Comprehension and Composition_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1097', N'https://0xghost-cui.vercel.app/api/download-paper/1097'),
        (1098, 195, 101, 4, 19, 6, N'01', N'MTH241 - Ordinary Differential Equations (SP24 Mid Term Var 01)', N'2026-04-03 16:05:27', N'Available', N'CUI Archive Cache', N'MTH241_Ordinary Differential Equations_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1098', N'https://0xghost-cui.vercel.app/api/download-paper/1098'),
        (1099, 78, 87, 4, 22, 6, N'01', N'EEE261 - Electromagnetic Theory (FA25 Mid Term Var 01)', N'2026-04-03 16:12:46', N'Available', N'CUI Archive Cache', N'EEE261_Electromagnetic Theory_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1099', N'https://0xghost-cui.vercel.app/api/download-paper/1099'),
        (1100, 89, 99, 4, 22, 6, N'01', N'EEE382 - Power Generation (FA25 Mid Term Var 01)', N'2026-04-03 16:28:21', N'Available', N'CUI Archive Cache', N'EEE382_Power Generation_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1100', N'https://0xghost-cui.vercel.app/api/download-paper/1100'),
        (1101, 122, 351, 4, 22, 6, N'01', N'HUM113 - Ideology and Constitution of Pakistan (FA25 Mid Term Var 01)', N'2026-04-03 16:37:52', N'Available', N'CUI Archive Cache', N'HUM113_Ideology and Constitution of Pakistan_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1101', N'https://0xghost-cui.vercel.app/api/download-paper/1101'),
        (1102, 22, 211, 5, 19, 6, N'01', N'CSC262 - Artificial Intelligence Fundamentals (SP24 Mid Term Var 01)', N'2026-04-03 16:42:56', N'Available', N'CUI Archive Cache', N'CSC262_Artificial Intelligence Fundamentals_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1102', N'https://0xghost-cui.vercel.app/api/download-paper/1102'),
        (1103, 19, 173, 5, 22, 6, N'01', N'CSC211 - Data Structures and Algorithms (FA25 Mid Term Var 01)', N'2026-04-03 16:47:14', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1103', N'https://0xghost-cui.vercel.app/api/download-paper/1103'),
        (1104, 35, 377, 4, 22, 6, N'01', N'CSC334 - Parallel and Distributed Computing (FA25 Mid Term Var 01)', N'2026-04-03 16:52:20', N'Available', N'CUI Archive Cache', N'CSC334_Parallel and Distributed Computing_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1104', N'https://0xghost-cui.vercel.app/api/download-paper/1104'),
        (1105, 143, 129, 4, 21, 6, N'01', N'MGT173 - Programming Language for Business Analytics (SP25 Mid Term Var 01)', N'2026-04-03 16:57:03', N'Available', N'CUI Archive Cache', N'MGT173_Programming Language for Business Analytics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1105', N'https://0xghost-cui.vercel.app/api/download-paper/1105'),
        (1106, 205, 104, 4, 22, 6, N'01', N'MTH467 - Operations Research (FA25 Mid Term Var 01)', N'2026-04-03 17:08:24', N'Available', N'CUI Archive Cache', N'MTH467_Operations Research_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1106', N'https://0xghost-cui.vercel.app/api/download-paper/1106'),
        (1107, 142, 235, 4, 22, 6, N'01', N'MGT171 - Computing Technologies for Business (FA25 Mid Term Var 01)', N'2026-04-03 17:16:57', N'Available', N'CUI Archive Cache', N'MGT171_Computing Technologies for Business_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1107', N'https://0xghost-cui.vercel.app/api/download-paper/1107'),
        (1108, 199, 196, 4, 22, 6, N'01', N'MTH264 - Statistical Inference (FA25 Mid Term Var 01)', N'2026-04-03 17:23:58', N'Available', N'CUI Archive Cache', N'MTH264_Statistical Inference_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1108', N'https://0xghost-cui.vercel.app/api/download-paper/1108'),
        (1109, 147, 397, 4, 20, 6, N'03', N'MGT231 - Cost Accounting (FA24 Mid Term Var 03)', N'2026-04-03 17:29:48', N'Available', N'CUI Archive Cache', N'MGT231_Cost Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/1109', N'https://0xghost-cui.vercel.app/api/download-paper/1109'),
        (1110, 31, 264, 5, 22, 6, N'01', N'CSC322 - Operating Systems (FA25 Mid Term Var 01)', N'2026-04-03 17:33:57', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1110', N'https://0xghost-cui.vercel.app/api/download-paper/1110'),
        (1111, 125, 428, 4, 22, 6, N'01', N'HUM122 - Fundamentals of Psychology (FA25 Mid Term Var 01)', N'2026-04-03 17:46:39', N'Available', N'CUI Archive Cache', N'HUM122_Fundamentals of Psychology_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1111', N'https://0xghost-cui.vercel.app/api/download-paper/1111'),
        (1112, 27, 268, 5, 22, 6, N'01', N'CSC303 - Mobile Application Development (FA25 Mid Term Var 01)', N'2026-04-03 17:54:33', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1112', N'https://0xghost-cui.vercel.app/api/download-paper/1112'),
        (1113, 183, 185, 4, 22, 6, N'02', N'MTH092 - Pre-Calculus II (FA25 Mid Term Var 02)', N'2026-04-03 18:01:26', N'Available', N'CUI Archive Cache', N'MTH092_Pre-Calculus II_FA25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1113', N'https://0xghost-cui.vercel.app/api/download-paper/1113'),
        (1114, 20, 355, 5, 22, 6, N'01', N'CSC241 - Object Oriented Programming (FA25 Mid Term Var 01)', N'2026-04-03 18:33:32', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1114', N'https://0xghost-cui.vercel.app/api/download-paper/1114'),
        (1115, 16, 179, 4, 21, 6, N'01', N'CSC103 - Programming Fundamentals (SP25 Mid Term Var 01)', N'2026-04-06 00:04:36', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1115', N'https://0xghost-cui.vercel.app/api/download-paper/1115'),
        (1116, 31, 168, 5, 17, 6, N'01', N'CSC322 - Operating Systems (SP23 Mid Term Var 01)', N'2026-04-10 13:14:41', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1116', N'https://0xghost-cui.vercel.app/api/download-paper/1116'),
        (1117, 31, 168, 5, 17, 4, N'01', N'CSC322 - Operating Systems (SP23 Final Term Var 01)', N'2026-04-10 13:15:44', N'Available', N'CUI Archive Cache', N'CSC322_Operating Systems_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1117', N'https://0xghost-cui.vercel.app/api/download-paper/1117'),
        (1118, 41, 389, 5, 16, 4, N'01', N'CSC354 - Machine Learning (FA22 Final Term Var 01)', N'2026-04-10 14:05:18', N'Available', N'CUI Archive Cache', N'CSC354_Machine Learning_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1118', N'https://0xghost-cui.vercel.app/api/download-paper/1118'),
        (1119, 23, 283, 5, 10, 2, N'01', N'CSC270 - Database Systems (FA19 2nd Sessional Var 01)', N'2026-04-10 15:53:25', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA19_2nd Sessional_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1119', N'https://0xghost-cui.vercel.app/api/download-paper/1119'),
        (1120, 46, 264, 5, 20, 6, N'01', N'CSC432 - Information Security (FA24 Mid Term Var 01)', N'2026-04-10 16:26:04', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1120', N'https://0xghost-cui.vercel.app/api/download-paper/1120'),
        (1121, 28, 167, 5, 20, 6, N'01', N'CSC312 - Theory of Automata (FA24 Mid Term Var 01)', N'2026-04-10 16:30:11', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1121', N'https://0xghost-cui.vercel.app/api/download-paper/1121'),
        (1122, 28, 167, 5, 13, 4, N'01', N'CSC312 - Theory of Automata (SP21 Final Term Var 01)', N'2026-04-10 16:35:47', N'Available', N'CUI Archive Cache', N'CSC312_Theory of Automata_SP21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1122', N'https://0xghost-cui.vercel.app/api/download-paper/1122'),
        (1123, 46, 167, 5, 12, 2, N'01', N'CSC432 - Information Security (FA20 2nd Sessional Var 01)', N'2026-04-10 16:37:18', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_FA20_2nd Sessional_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1123', N'https://0xghost-cui.vercel.app/api/download-paper/1123'),
        (1124, 33, 72, 5, 21, 6, N'01', N'CSC325 - Computer Organization and Assembly Language (SP25 Mid Term Var 01)', N'2026-04-10 16:58:17', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1124', N'https://0xghost-cui.vercel.app/api/download-paper/1124'),
        (1125, 189, 126, 5, 21, 6, N'01', N'MTH105 - Multivariable Calculus (SP25 Mid Term Var 01)', N'2026-04-10 17:04:51', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1125', N'https://0xghost-cui.vercel.app/api/download-paper/1125'),
        (1126, 24, 309, 5, 19, 6, N'01', N'CSC275 - Computer Networks (SP24 Mid Term Var 01)', N'2026-04-10 17:26:35', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1126', N'https://0xghost-cui.vercel.app/api/download-paper/1126'),
        (1127, 130, 340, 4, 22, 6, N'01', N'HUM220 - Introduction to Psychology (FA25 Mid Term Var 01)', N'2026-04-10 21:12:11', N'Available', N'CUI Archive Cache', N'HUM220_Introduction to Psychology_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1127', N'https://0xghost-cui.vercel.app/api/download-paper/1127'),
        (1128, 51, 389, 5, 20, 6, N'01', N'CSC462 - Artificial Intelligence (FA24 Mid Term Var 01)', N'2026-04-10 21:56:30', N'Available', N'CUI Archive Cache', N'CSC462_Artificial Intelligence_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1128', N'https://0xghost-cui.vercel.app/api/download-paper/1128'),
        (1129, 182, 92, 5, 22, 4, N'01', N'MTH091 - Pre-Calculus I (FA25 Final Term Var 01)', N'2026-04-10 22:04:45', N'Available', N'CUI Archive Cache', N'MTH091_Pre-Calculus I_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1129', N'https://0xghost-cui.vercel.app/api/download-paper/1129'),
        (1138, 76, 242, 5, 16, 4, N'01', N'EEE241 - Digital Logic Design (FA22 Final Term Var 01)', N'2026-04-11 13:06:40', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1138', N'https://0xghost-cui.vercel.app/api/download-paper/1138'),
        (1139, 76, 242, 5, 20, 6, N'01', N'EEE241 - Digital Logic Design (FA24 Mid Term Var 01)', N'2026-04-11 13:35:16', N'Available', N'CUI Archive Cache', N'EEE241_Digital Logic Design_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1139', N'https://0xghost-cui.vercel.app/api/download-paper/1139'),
        (1140, 29, 38, 3, 21, 6, N'01', N'CSC316 - Advance Database Systems (SP25 Mid Term Var 01)', N'2026-04-11 14:37:57', N'Available', N'CUI Archive Cache', N'CSC316_Advance Database Systems_SP25_Mid Term_Theory_Campus_Islamabad_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1140', N'https://0xghost-cui.vercel.app/api/download-paper/1140'),
        (1141, 29, 452, 3, 23, 4, N'01', N'CSC316 - Advance Database Systems (Unknown Final Term Var 01)', N'2026-04-11 14:43:36', N'Available', N'CUI Archive Cache', N'CSC316_Advance Database Systems_UNKNOWN_Final Term_Theory_Campus_Islamabad_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1141', N'https://0xghost-cui.vercel.app/api/download-paper/1141'),
        (1142, 29, 452, 3, 23, 4, N'02', N'CSC316 - Advance Database Systems (Unknown Final Term Var 02)', N'2026-04-11 14:48:54', N'Available', N'CUI Archive Cache', N'CSC316_Advance Database Systems_UNKNOWN_Final Term_Theory_Campus_Islamabad_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1142', N'https://0xghost-cui.vercel.app/api/download-paper/1142'),
        (1143, 29, 452, 3, 23, 4, N'03', N'CSC316 - Advance Database Systems (Unknown Final Term Var 03)', N'2026-04-11 14:52:05', N'Available', N'CUI Archive Cache', N'CSC316_Advance Database Systems_UNKNOWN_Final Term_Theory_Campus_Islamabad_Var_03.pdf', N'https://0xghost-cui.vercel.app/api/view/1143', N'https://0xghost-cui.vercel.app/api/download-paper/1143'),
        (1144, 46, 264, 5, 21, 6, N'01', N'CSC432 - Information Security (SP25 Mid Term Var 01)', N'2026-04-11 15:03:56', N'Available', N'CUI Archive Cache', N'CSC432_Information Security_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1144', N'https://0xghost-cui.vercel.app/api/download-paper/1144'),
        (1145, 47, 218, 5, 22, 6, N'01', N'CSC441 - Compiler Construction (FA25 Mid Term Var 01)', N'2026-04-11 15:41:02', N'Available', N'CUI Archive Cache', N'CSC441_Compiler Construction_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1145', N'https://0xghost-cui.vercel.app/api/download-paper/1145'),
        (1146, 156, 388, 5, 22, 6, N'01', N'MGT350 - Human Resource Management (FA25 Mid Term Var 01)', N'2026-04-11 15:43:12', N'Available', N'CUI Archive Cache', N'MGT350_Human Resource Management_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1146', N'https://0xghost-cui.vercel.app/api/download-paper/1146'),
        (1147, 14, 328, 5, 20, 4, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA24 Final Term Var 01)', N'2026-04-11 17:42:16', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1147', N'https://0xghost-cui.vercel.app/api/download-paper/1147'),
        (1148, 20, 179, 4, 23, 5, N'01', N'CSC241 - Object Oriented Programming (Unknown Mid Term Var 01)', N'2026-04-12 22:56:45', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_Mid Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1148', N'https://0xghost-cui.vercel.app/api/download-paper/1148'),
        (1149, 118, 309, 5, 20, 6, N'01', N'HUM104 - Functional English (FA24 Mid Term Var 01)', N'2026-04-13 16:22:59', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1149', N'https://0xghost-cui.vercel.app/api/download-paper/1149'),
        (1150, 121, 267, 5, 22, 4, N'01', N'HUM112 - Islamic Studies (FA25 Final Term Var 01)', N'2026-04-13 16:44:14', N'Available', N'CUI Archive Cache', N'HUM112_Islamic Studies_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1150', N'https://0xghost-cui.vercel.app/api/download-paper/1150'),
        (1151, 164, 303, 4, 12, 4, N'01', N'MGT461 - Project Management (FA20 Final Term Var 01)', N'2026-04-13 22:12:31', N'Available', N'CUI Archive Cache', N'MGT461_Project Management_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1151', N'https://0xghost-cui.vercel.app/api/download-paper/1151'),
        (1152, 164, 303, 4, 11, 4, N'01', N'MGT461 - Project Management (SP20 Final Term Var 01)', N'2026-04-13 22:19:11', N'Available', N'CUI Archive Cache', N'MGT461_Project Management_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1152', N'https://0xghost-cui.vercel.app/api/download-paper/1152'),
        (1153, 211, 298, 5, 20, 6, N'01', N'PHY124 - Applied Physics (FA24 Mid Term Var 01)', N'2026-04-14 15:31:30', N'Available', N'CUI Archive Cache', N'PHY124_Applied Physics_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1153', N'https://0xghost-cui.vercel.app/api/download-paper/1153'),
        (1154, 24, 232, 4, 21, 6, N'01', N'CSC275 - Computer Networks (SP25 Mid Term Var 01)', N'2026-04-14 16:26:09', N'Available', N'CUI Archive Cache', N'CSC275_Computer Networks_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1154', N'https://0xghost-cui.vercel.app/api/download-paper/1154'),
        (1155, 139, 435, 4, 22, 6, N'01', N'MGT131 - Financial Accounting (FA25 Mid Term Var 01)', N'2026-04-14 17:26:27', N'Available', N'CUI Archive Cache', N'MGT131_Financial Accounting_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1155', N'https://0xghost-cui.vercel.app/api/download-paper/1155'),
        (1156, 125, 408, 5, 22, 6, N'01', N'HUM122 - Fundamentals of Psychology (FA25 Mid Term Var 01)', N'2026-04-14 17:46:52', N'Available', N'CUI Archive Cache', N'HUM122_Fundamentals of Psychology_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1156', N'https://0xghost-cui.vercel.app/api/download-paper/1156'),
        (1157, 23, 201, 5, 22, 6, N'01', N'CSC270 - Database Systems (FA25 Mid Term Var 01)', N'2026-04-14 17:47:54', N'Available', N'CUI Archive Cache', N'CSC270_Database Systems_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1157', N'https://0xghost-cui.vercel.app/api/download-paper/1157'),
        (1158, 198, 40, 5, 22, 6, N'02', N'MTH262 - Statistics and Probability Theory (FA25 Mid Term Var 02)', N'2026-04-14 17:48:47', N'Available', N'CUI Archive Cache', N'MTH262_Statistics and Probability Theory_FA25_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', N'https://0xghost-cui.vercel.app/api/view/1158', N'https://0xghost-cui.vercel.app/api/download-paper/1158'),
        (1159, 122, 404, 5, 21, 6, N'01', N'HUM113 - Ideology and Constitution of Pakistan (SP25 Mid Term Var 01)', N'2026-04-14 18:02:33', N'Available', N'CUI Archive Cache', N'HUM113_Ideology and Constitution of Pakistan_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1159', N'https://0xghost-cui.vercel.app/api/download-paper/1159'),
        (1160, 6, 452, 3, 19, 6, N'01', N'BIO100 - Fundamentals of Biology (SP24 Mid Term Var 01)', N'2026-04-14 20:16:53', N'Available', N'CUI Archive Cache', N'BIO100_Fundamentals of Biology_SP24_Mid Term_Theory_Campus_Islamabad_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1160', N'https://0xghost-cui.vercel.app/api/download-paper/1160'),
        (1161, 19, 390, 5, 21, 6, N'01', N'CSC211 - Data Structures and Algorithms (SP25 Mid Term Var 01)', N'2026-04-18 11:22:35', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1161', N'https://0xghost-cui.vercel.app/api/download-paper/1161'),
        (1162, 22, 252, 5, 20, 6, N'01', N'CSC262 - Artificial Intelligence Fundamentals (FA24 Mid Term Var 01)', N'2026-04-18 11:44:15', N'Available', N'CUI Archive Cache', N'CSC262_Artificial Intelligence Fundamentals_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1162', N'https://0xghost-cui.vercel.app/api/download-paper/1162'),
        (1163, 22, 271, 5, 21, 4, N'01', N'CSC262 - Artificial Intelligence Fundamentals (SP25 Final Term Var 01)', N'2026-04-18 11:49:05', N'Available', N'CUI Archive Cache', N'CSC262_Artificial Intelligence Fundamentals_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1163', N'https://0xghost-cui.vercel.app/api/download-paper/1163'),
        (1164, 197, 452, 8, 23, 4, N'01', N'MTH251 - Set Topology (Unknown Final Term Var 01)', N'2026-04-18 22:28:01', N'Available', N'CUI Archive Cache', N'MTH251_Set Topology_UNKNOWN_Final Term_Theory_Campus_Unknown_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1164', N'https://0xghost-cui.vercel.app/api/download-paper/1164'),
        (1165, 123, 262, 4, 22, 6, N'01', N'HUM120 - Expository Writing (FA25 Mid Term Var 01)', N'2026-04-18 22:47:51', N'Available', N'CUI Archive Cache', N'HUM120_Expository Writing_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1165', N'https://0xghost-cui.vercel.app/api/download-paper/1165'),
        (1166, 18, 186, 4, 22, 4, N'01', N'CSC210 - Professional Practices (FA25 Final Term Var 01)', N'2026-04-19 09:25:34', N'Available', N'CUI Archive Cache', N'CSC210_Professional Practices_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1166', N'https://0xghost-cui.vercel.app/api/download-paper/1166'),
        (1167, 186, 49, 4, 13, 1, N'01', N'MTH102 - Calculus II (SP21 1st Sessional Var 01)', N'2026-04-19 11:21:17', N'Available', N'CUI Archive Cache', N'MTH102_Calculus II_SP21_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1167', N'https://0xghost-cui.vercel.app/api/download-paper/1167'),
        (1168, 14, 410, 4, 20, 3, N'01', N'CSC101 - Applications of Information and Communication Technologies (FA24 Final Term Var 01)', N'2026-05-09 17:50:45', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1168', N'https://0xghost-cui.vercel.app/api/download-paper/1168'),
        (1169, 149, 282, 4, 21, 4, N'01', N'MGT240 - Statistics for Business Analytics (SP25 Final Term Var 01)', N'2026-05-14 21:46:45', N'Available', N'CUI Archive Cache', N'MGT240_Statistics for Business Analytics_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1169', N'https://0xghost-cui.vercel.app/api/download-paper/1169'),
        (1170, 151, 113, 4, 21, 4, N'01', N'MGT272 - Advanced Mathematics for Business Analytics (SP25 Final Term Var 01)', N'2026-05-15 15:19:45', N'Available', N'CUI Archive Cache', N'MGT272_Advanced Mathematics for Business Analytics_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1170', N'https://0xghost-cui.vercel.app/api/download-paper/1170'),
        (1171, 27, 202, 5, 20, 4, N'01', N'CSC303 - Mobile Application Development (FA24 Final Term Var 01)', N'2026-05-24 21:21:02', N'Available', N'CUI Archive Cache', N'CSC303_Mobile Application Development_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1171', N'https://0xghost-cui.vercel.app/api/download-paper/1171'),
        (1172, 33, 321, 5, 21, 4, N'01', N'CSC325 - Computer Organization and Assembly Language (SP25 Final Term Var 01)', N'2026-05-31 03:52:50', N'Available', N'CUI Archive Cache', N'CSC325_Computer Organization and Assembly Language_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1172', N'https://0xghost-cui.vercel.app/api/download-paper/1172'),
        (1173, 189, 90, 5, 18, 4, N'01', N'MTH105 - Multivariable Calculus (FA23 Final Term Var 01)', N'2026-05-31 17:02:26', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1173', N'https://0xghost-cui.vercel.app/api/download-paper/1173'),
        (1174, 189, 22, 5, 19, 4, N'01', N'MTH105 - Multivariable Calculus (SP24 Final Term Var 01)', N'2026-05-31 17:06:36', N'Available', N'CUI Archive Cache', N'MTH105_Multivariable Calculus_SP24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1174', N'https://0xghost-cui.vercel.app/api/download-paper/1174'),
        (1175, 123, 392, 4, 21, 4, N'01', N'HUM120 - Expository Writing (SP25 Final Term Var 01)', N'2026-05-31 17:13:31', N'Available', N'CUI Archive Cache', N'HUM120_Expository Writing_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1175', N'https://0xghost-cui.vercel.app/api/download-paper/1175'),
        (1176, 122, 419, 4, 23, 6, N'01', N'HUM113 - Ideology and Constitution of Pakistan (Unknown Mid Term Var 01)', N'2026-05-31 20:27:22', N'Available', N'CUI Archive Cache', N'HUM113_Ideology and Constitution of Pakistan_Mid Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1176', N'https://0xghost-cui.vercel.app/api/download-paper/1176'),
        (1177, 144, 98, 4, 21, 4, N'01', N'MGT174 - Business Data Analysis (SP25 Final Term Var 01)', N'2026-05-31 23:26:52', N'Available', N'CUI Archive Cache', N'MGT174_Business Data Analysis_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1177', N'https://0xghost-cui.vercel.app/api/download-paper/1177'),
        (1178, 75, 236, 4, 20, 4, N'01', N'EEE240 - Fundamentals of Digital Logic Design (FA24 Final Term Var 01)', N'2026-06-01 13:47:00', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1178', N'https://0xghost-cui.vercel.app/api/download-paper/1178'),
        (1179, 141, 452, 3, 12, 4, N'01', N'MGT162 - Quantitative Analysis for Management II (FA20 Final Term Var 01)', N'2026-06-01 14:18:26', N'Available', N'CUI Archive Cache', N'MGT162_Quantitative Analysis for Management II_FA20_Final Term_Theory_Campus_Islamabad_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1179', N'https://0xghost-cui.vercel.app/api/download-paper/1179'),
        (1180, 122, 404, 5, 21, 4, N'01', N'HUM113 - Ideology and Constitution of Pakistan (SP25 Final Term Var 01)', N'2026-06-02 16:21:38', N'Available', N'CUI Archive Cache', N'HUM113_Ideology and Constitution of Pakistan_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1180', N'https://0xghost-cui.vercel.app/api/download-paper/1180'),
        (1181, 75, 286, 4, 5, 4, N'01', N'EEE240 - Fundamentals of Digital Logic Design (SP17 Final Term Var 01)', N'2026-06-02 22:33:35', N'Available', N'CUI Archive Cache', N'EEE240_Fundamentals of Digital Logic Design_SP17_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1181', N'https://0xghost-cui.vercel.app/api/download-paper/1181'),
        (1182, 20, 355, 5, 22, 4, N'01', N'CSC241 - Object Oriented Programming (FA25 Final Term Var 01)', N'2026-06-03 19:37:36', N'Available', N'CUI Archive Cache', N'CSC241_Object Oriented Programming_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1182', N'https://0xghost-cui.vercel.app/api/download-paper/1182'),
        (1183, 202, 452, 4, 15, 4, N'01', N'MTH324 - Complex Analysis (SP22 Final Term Var 01)', N'2026-06-03 22:46:56', N'Available', N'CUI Archive Cache', N'MTH324_Complex Analysis_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1183', N'https://0xghost-cui.vercel.app/api/download-paper/1183'),
        (1184, 25, 436, 5, 22, 4, N'01', N'CSC291 - Software Engineering Concepts (FA25 Final Term Var 01)', N'2026-06-07 00:15:55', N'Available', N'CUI Archive Cache', N'CSC291_Software Engineering Concepts_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1184', N'https://0xghost-cui.vercel.app/api/download-paper/1184'),
        (1185, 129, 181, 4, 22, 4, N'01', N'HUM208 - Civics and Community Engagement (FA25 Final Term Var 01)', N'2026-06-09 15:35:52', N'Available', N'CUI Archive Cache', N'HUM208_Civics and Community Engagement_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1185', N'https://0xghost-cui.vercel.app/api/download-paper/1185'),
        (1186, 19, 144, 4, 22, 4, N'01', N'CSC211 - Data Structures and Algorithms (FA25 Final Term Var 01)', N'2026-06-09 20:36:13', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1186', N'https://0xghost-cui.vercel.app/api/download-paper/1186'),
        (1189, 118, 251, 5, 21, 4, N'01', N'HUM104 - Functional English (SP25 Final Term Var 01)', N'2026-06-11 14:05:17', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1189', N'https://0xghost-cui.vercel.app/api/download-paper/1189'),
        (1190, 118, 401, 5, 20, 4, N'01', N'HUM104 - Functional English (FA24 Final Term Var 01)', N'2026-06-11 14:06:47', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1190', N'https://0xghost-cui.vercel.app/api/download-paper/1190'),
        (1191, 118, 444, 5, 22, 4, N'01', N'HUM104 - Functional English (FA25 Final Term Var 01)', N'2026-06-11 14:38:51', N'Available', N'CUI Archive Cache', N'HUM104_Functional English_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1191', N'https://0xghost-cui.vercel.app/api/download-paper/1191'),
        (1192, 19, 173, 5, 22, 4, N'01', N'CSC211 - Data Structures and Algorithms (FA25 Final Term Var 01)', N'2026-06-12 18:49:37', N'Available', N'CUI Archive Cache', N'CSC211_Data Structures and Algorithms_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1192', N'https://0xghost-cui.vercel.app/api/download-paper/1192'),
        (1193, 127, 175, 5, 20, 6, N'01', N'HUM130 - Fundamentals of Sociology (FA24 Mid Term Var 01)', N'2026-06-13 15:19:21', N'Available', N'CUI Archive Cache', N'HUM130_Fundamentals of Sociology_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1193', N'https://0xghost-cui.vercel.app/api/download-paper/1193'),
        (1194, 127, 175, 5, 20, 4, N'01', N'HUM130 - Fundamentals of Sociology (FA24 Final Term Var 01)', N'2026-06-13 15:20:01', N'Available', N'CUI Archive Cache', N'HUM130_Fundamentals of Sociology_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1194', N'https://0xghost-cui.vercel.app/api/download-paper/1194'),
        (1195, 26, 429, 5, 20, 6, N'01', N'CSC301 - Design and Analysis of Algorithm (FA24 Mid Term Var 01)', N'2026-06-14 17:38:26', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1195', N'https://0xghost-cui.vercel.app/api/download-paper/1195'),
        (1196, 26, 429, 5, 20, 4, N'01', N'CSC301 - Design and Analysis of Algorithm (FA24 Final Term Var 01)', N'2026-06-14 17:38:59', N'Available', N'CUI Archive Cache', N'CSC301_Design and Analysis of Algorithm_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1196', N'https://0xghost-cui.vercel.app/api/download-paper/1196'),
        (1197, 22, 212, 5, 22, 4, N'01', N'CSC262 - Artificial Intelligence Fundamentals (FA25 Final Term Var 01)', N'2026-06-15 17:06:50', N'Available', N'CUI Archive Cache', N'CSC262_Artificial Intelligence Fundamentals_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1197', N'https://0xghost-cui.vercel.app/api/download-paper/1197'),
        (1198, 16, 217, 5, 20, 4, N'01', N'CSC103 - Programming Fundamentals (FA24 Final Term Var 01)', N'2026-06-16 20:14:12', N'Available', N'CUI Archive Cache', N'CSC103_Programming Fundamentals_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1198', N'https://0xghost-cui.vercel.app/api/download-paper/1198'),
        (1199, 14, 348, 5, 21, 3, N'01', N'CSC101 - Applications of Information and Communication Technologies (SP25 Final Term Var 01)', N'2026-06-16 20:28:30', N'Available', N'CUI Archive Cache', N'CSC101_Applications of Information and Communication Technologies_SP25_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1199', N'https://0xghost-cui.vercel.app/api/download-paper/1199'),
        (1200, 201, 46, 4, 21, 4, N'01', N'MTH321 - Real Analysis I (SP25 Final Term Var 01)', N'2026-06-17 17:10:33', N'Available', N'CUI Archive Cache', N'MTH321_Real Analysis I_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', N'https://0xghost-cui.vercel.app/api/view/1200', N'https://0xghost-cui.vercel.app/api/download-paper/1200');
END
GO

-- Seed dbo.users (16 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[users])
BEGIN
    SET IDENTITY_INSERT dbo.[users] ON;
    INSERT INTO dbo.[users] ([user_id], [username], [full_name], [email], [role_name], [campus_id], [is_active], [created_at]) VALUES
        (1, N'sannan.admin', N'Sannan Tariq', N'sannan.admin@example.edu.pk', N'admin', 4, 1, N'2025-06-15 09:00:00'),
        (2, N'ayesha.editor', N'Ayesha Noor', N'ayesha.editor@example.edu.pk', N'editor', 3, 1, N'2025-06-16 10:15:00'),
        (3, N'hamza.editor', N'Hamza Ali', N'hamza.editor@example.edu.pk', N'editor', 4, 1, N'2025-06-18 11:30:00'),
        (4, N'zainab.std', N'Zainab Fatima', N'zainab.std@example.edu.pk', N'student', 4, 1, N'2025-07-01 08:45:00'),
        (5, N'bilal.std', N'Bilal Raza', N'bilal.std@example.edu.pk', N'student', 3, 1, N'2025-07-03 14:20:00'),
        (6, N'usman.std', N'Usman Farooq', N'usman.std@example.edu.pk', N'student', 7, 1, N'2025-07-05 16:05:00'),
        (7, N'hira.std', N'Hira Mahmood', N'hira.std@example.edu.pk', N'student', 2, 1, N'2025-07-09 12:10:00'),
        (8, N'saad.std', N'Saad Qureshi', N'saad.std@example.edu.pk', N'student', 5, 1, N'2025-07-11 09:50:00'),
        (9, N'mariam.std', N'Mariam Zahid', N'mariam.std@example.edu.pk', N'student', 6, 1, N'2025-07-14 15:40:00'),
        (10, N'daniyal.std', N'Daniyal Sheikh', N'daniyal.std@example.edu.pk', N'student', 4, 1, N'2025-08-01 10:00:00'),
        (11, N'iqra.viewer', N'Iqra Shah', N'iqra.viewer@example.edu.pk', N'viewer', 3, 1, N'2025-08-04 11:25:00'),
        (12, N'omer.viewer', N'Omer Javed', N'omer.viewer@example.edu.pk', N'viewer', 7, 1, N'2025-08-08 13:15:00'),
        (13, N'nida.std', N'Nida Akhtar', N'nida.std@example.edu.pk', N'student', 1, 1, N'2025-08-12 09:30:00'),
        (14, N'talha.inactive', N'Talha Siddiqui', N'talha.inactive@example.edu.pk', N'student', 4, 0, N'2025-08-15 17:00:00'),
        (15, N'farah.inactive', N'Farah Gillani', N'farah.inactive@example.edu.pk', N'viewer', 5, 0, N'2025-08-20 18:10:00'),
        (16, N'guest.archive', N'Archive Guest', N'guest.archive@example.edu.pk', N'viewer', 8, 1, N'2025-09-01 08:00:00');
    SET IDENTITY_INSERT dbo.[users] OFF;
END
GO

-- Seed dbo.bookmarks (8 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[bookmarks])
BEGIN
    SET IDENTITY_INSERT dbo.[bookmarks] ON;
    INSERT INTO dbo.[bookmarks] ([bookmark_id], [user_id], [paper_id], [priority], [note], [created_at]) VALUES
        (1, 1, 2, N'High', N'Sample: Key Database Systems midterm for lab prep', N'2026-03-01 09:15:00'),
        (2, 1, 14, N'Medium', N'Sample: Practice dynamic programming questions', N'2026-03-02 14:30:00'),
        (3, 2, 7, N'High', N'Sample: Review HTML/JS and REST API section', N'2026-03-03 11:05:00'),
        (4, 3, 1, N'Medium', N'Sample: Good EDA and regression examples', N'2026-03-04 16:45:00'),
        (5, 4, 5, N'High', N'Sample: Must revise subnetting and TCP before final', N'2026-03-05 10:20:00'),
        (6, 4, 10, N'Low', N'Sample: Compare Variant 02 against Variant 01', N'2026-03-06 18:10:00'),
        (7, 5, 4, N'Medium', N'Sample: Helpful probability distribution problems', N'2026-03-07 13:00:00'),
        (8, 6, 12, N'Low', N'Sample: Optional extra practice for root finding', N'2026-03-08 08:40:00');
    SET IDENTITY_INSERT dbo.[bookmarks] OFF;
END
GO

-- Seed dbo.download_logs (80 rows)
IF NOT EXISTS (SELECT 1 FROM dbo.[download_logs])
BEGIN
    SET IDENTITY_INSERT dbo.[download_logs] ON;
    INSERT INTO dbo.[download_logs] ([log_id], [paper_id], [user_id], [action_type], [export_format], [status], [client_ip], [logged_at]) VALUES
        (1, 46, 1, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2025-07-19 12:17:00'),
        (2, 91, 2, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2025-07-23 15:24:00'),
        (3, 136, 3, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-07-27 18:31:00'),
        (4, 181, 4, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-07-31 21:38:00'),
        (5, 226, 5, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-08-05 00:45:00'),
        (6, 271, 6, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-08-09 03:52:00'),
        (7, 316, 7, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2025-08-13 06:59:00'),
        (8, 362, 8, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2025-08-16 10:06:00'),
        (9, 407, 9, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-08-20 12:13:00'),
        (10, 452, 10, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-08-24 15:20:00'),
        (11, 497, 11, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-08-28 18:27:00'),
        (12, 542, 12, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-09-01 21:34:00'),
        (13, 587, 13, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2025-09-06 00:41:00'),
        (14, 632, 1, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2025-09-10 03:48:00'),
        (15, 677, 2, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-09-14 06:55:00'),
        (16, 722, 3, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-09-17 10:02:00'),
        (17, 767, 4, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-09-21 13:09:00'),
        (18, 813, 5, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-09-25 15:16:00'),
        (19, 858, 6, N'VIEW', N'JSON', N'SUCCESS', N'192.0.2.10', N'2025-09-29 18:23:00'),
        (20, 903, 7, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2025-10-03 21:30:00'),
        (21, 950, 8, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-10-08 00:37:00'),
        (22, 996, 9, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-10-12 03:44:00'),
        (23, 1041, 10, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-10-16 06:51:00'),
        (24, 1086, 11, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-10-19 09:58:00'),
        (25, 1140, 12, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2025-10-23 13:05:00'),
        (26, 1185, 13, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2025-10-27 15:12:00'),
        (27, 31, 1, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-10-31 18:19:00'),
        (28, 76, 2, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-11-04 21:26:00'),
        (29, 121, 3, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-11-09 00:33:00'),
        (30, 166, 4, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-11-13 03:40:00'),
        (31, 211, 5, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2025-11-17 06:47:00'),
        (32, 256, 6, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2025-11-20 09:54:00'),
        (33, 301, 7, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-11-24 13:01:00'),
        (34, 347, 8, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-11-28 16:08:00'),
        (35, 392, 9, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-12-02 18:15:00'),
        (36, 437, 10, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-12-06 21:22:00'),
        (37, 482, 11, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2025-12-11 00:29:00'),
        (38, 527, 12, N'DOWNLOAD', N'JSON', N'SUCCESS', N'192.0.2.42', N'2025-12-15 03:36:00'),
        (39, 572, 13, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2025-12-19 06:43:00'),
        (40, 617, 1, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2025-12-22 09:50:00'),
        (41, 662, 2, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2025-12-26 12:57:00'),
        (42, 707, 3, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2025-12-30 16:04:00'),
        (43, 752, 4, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-01-03 18:11:00'),
        (44, 798, 5, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-01-07 21:18:00'),
        (45, 843, 6, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2026-01-12 00:25:00'),
        (46, 888, 7, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2026-01-16 03:32:00'),
        (47, 935, 8, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2026-01-20 06:39:00'),
        (48, 980, 9, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2026-01-23 09:46:00'),
        (49, 1026, 10, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-01-27 12:53:00'),
        (50, 1071, 11, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-01-31 16:00:00'),
        (51, 1117, 12, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2026-02-04 19:07:00'),
        (52, 1170, 13, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2026-02-08 21:14:00'),
        (53, 16, 1, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2026-02-13 00:21:00'),
        (54, 61, 2, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2026-02-17 03:28:00'),
        (55, 106, 3, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-02-21 06:35:00'),
        (56, 151, 4, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-02-24 09:42:00'),
        (57, 196, 5, N'ZIP_EXPORT', N'JSON', N'SUCCESS', N'198.51.100.17', N'2026-02-28 12:49:00'),
        (58, 241, 6, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2026-03-04 15:56:00'),
        (59, 286, 7, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2026-03-08 19:03:00'),
        (60, 331, 8, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2026-03-12 21:10:00'),
        (61, 377, 9, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-03-17 00:17:00'),
        (62, 422, 10, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-03-21 03:24:00'),
        (63, 467, 11, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2026-03-25 06:31:00'),
        (64, 512, 12, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2026-03-28 09:38:00'),
        (65, 557, 13, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2026-04-01 12:45:00'),
        (66, 602, 1, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2026-04-05 15:52:00'),
        (67, 647, 2, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-04-09 18:59:00'),
        (68, 692, 3, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-04-13 22:06:00'),
        (69, 737, 4, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2026-04-18 00:13:00'),
        (70, 782, 5, N'VIEW', N'PDF', N'SUCCESS', N'198.51.100.88', N'2026-04-22 03:20:00'),
        (71, 828, 6, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2026-04-26 06:27:00'),
        (72, 873, 7, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2026-04-29 09:34:00'),
        (73, 919, 8, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-05-03 12:41:00'),
        (74, 965, 9, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-05-07 15:48:00'),
        (75, 1011, NULL, N'ZIP_EXPORT', N'ZIP', N'SUCCESS', N'198.51.100.17', N'2026-05-11 18:55:00'),
        (76, 1056, NULL, N'VIEW', N'JSON', N'SUCCESS', N'198.51.100.88', N'2026-05-15 22:02:00'),
        (77, NULL, 12, N'DOWNLOAD', N'PDF', N'FAILED', N'203.0.113.5', N'2026-05-20 01:09:00'),
        (78, NULL, 13, N'ZIP_EXPORT', N'ZIP', N'RATE_LIMITED', N'203.0.113.99', N'2026-05-24 03:16:00'),
        (79, 1, NULL, N'VIEW', N'PDF', N'SUCCESS', N'192.0.2.10', N'2026-05-28 06:23:00'),
        (80, 46, NULL, N'DOWNLOAD', N'PDF', N'SUCCESS', N'192.0.2.42', N'2026-05-31 09:30:00');
    SET IDENTITY_INSERT dbo.[download_logs] OFF;
END
GO

-- Sync file columns on existing dbo.papers rows (matched by paper_id)
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1' WHERE [paper_id] = 1;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/2', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/2' WHERE [paper_id] = 2;
UPDATE dbo.[papers] SET [file_name] = N'ACC300_Contemporary Taxation_UNKNOWN_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/3', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/3' WHERE [paper_id] = 3;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/4', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/4' WHERE [paper_id] = 4;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/5', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/5' WHERE [paper_id] = 5;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA17_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/6', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/6' WHERE [paper_id] = 6;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/7', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/7' WHERE [paper_id] = 7;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/8', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/8' WHERE [paper_id] = 8;
UPDATE dbo.[papers] SET [file_name] = N'FIN300_Financial Institution and Markets_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/9', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/9' WHERE [paper_id] = 9;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/10', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/10' WHERE [paper_id] = 10;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/11', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/11' WHERE [paper_id] = 11;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/12', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/12' WHERE [paper_id] = 12;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/13', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/13' WHERE [paper_id] = 13;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/14', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/14' WHERE [paper_id] = 14;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/15', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/15' WHERE [paper_id] = 15;
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/16', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/16' WHERE [paper_id] = 16;
UPDATE dbo.[papers] SET [file_name] = N'CSC316_Advance Database Systems_UNKNOWN_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/17', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/17' WHERE [paper_id] = 17;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/18', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/18' WHERE [paper_id] = 18;
UPDATE dbo.[papers] SET [file_name] = N'PHY229_Modern Physics_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/19', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/19' WHERE [paper_id] = 19;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/20', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/20' WHERE [paper_id] = 20;
UPDATE dbo.[papers] SET [file_name] = N'PHY341_Relativity_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/21', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/21' WHERE [paper_id] = 21;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/22', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/22' WHERE [paper_id] = 22;
UPDATE dbo.[papers] SET [file_name] = N'MGT407_Contemporary Issues in Management_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/23', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/23' WHERE [paper_id] = 23;
UPDATE dbo.[papers] SET [file_name] = N'EEE121_Electrical Circuit Analysis I_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/24', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/24' WHERE [paper_id] = 24;
UPDATE dbo.[papers] SET [file_name] = N'EEE121_Electrical Circuit Analysis I_FA19_1st Sessional_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/25', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/25' WHERE [paper_id] = 25;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/26', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/26' WHERE [paper_id] = 26;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/27', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/27' WHERE [paper_id] = 27;
UPDATE dbo.[papers] SET [file_name] = N'MGT232_Business Finance_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/28', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/28' WHERE [paper_id] = 28;
UPDATE dbo.[papers] SET [file_name] = N'PHY343_Quantum Mechanics II_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/29', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/29' WHERE [paper_id] = 29;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/30', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/30' WHERE [paper_id] = 30;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/31', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/31' WHERE [paper_id] = 31;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/32', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/32' WHERE [paper_id] = 32;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/33', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/33' WHERE [paper_id] = 33;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/34', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/34' WHERE [paper_id] = 34;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/35', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/35' WHERE [paper_id] = 35;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/36', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/36' WHERE [paper_id] = 36;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/37', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/37' WHERE [paper_id] = 37;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/38', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/38' WHERE [paper_id] = 38;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/39', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/39' WHERE [paper_id] = 39;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/40', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/40' WHERE [paper_id] = 40;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/41', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/41' WHERE [paper_id] = 41;
UPDATE dbo.[papers] SET [file_name] = N'PHY226_Electromagnetic Theory I_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/42', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/42' WHERE [paper_id] = 42;
UPDATE dbo.[papers] SET [file_name] = N'PHY433_Nuclear Physics_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/43', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/43' WHERE [paper_id] = 43;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/44', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/44' WHERE [paper_id] = 44;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/45', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/45' WHERE [paper_id] = 45;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/46', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/46' WHERE [paper_id] = 46;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/47', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/47' WHERE [paper_id] = 47;
UPDATE dbo.[papers] SET [file_name] = N'ACC300_Contemporary Taxation_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/48', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/48' WHERE [paper_id] = 48;
UPDATE dbo.[papers] SET [file_name] = N'EEE281_Introduction to Power Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/49', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/49' WHERE [paper_id] = 49;
UPDATE dbo.[papers] SET [file_name] = N'CHE111_Introduction to Chemical Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/50', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/50' WHERE [paper_id] = 50;
UPDATE dbo.[papers] SET [file_name] = N'PHY229_Modern Physics_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/51', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/51' WHERE [paper_id] = 51;
UPDATE dbo.[papers] SET [file_name] = N'MGT380_Global Business Management_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/52', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/52' WHERE [paper_id] = 52;
UPDATE dbo.[papers] SET [file_name] = N'EEE338_Power Electronics_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/53', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/53' WHERE [paper_id] = 53;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/54', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/54' WHERE [paper_id] = 54;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/55', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/55' WHERE [paper_id] = 55;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/56', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/56' WHERE [paper_id] = 56;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/57', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/57' WHERE [paper_id] = 57;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/58', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/58' WHERE [paper_id] = 58;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/59', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/59' WHERE [paper_id] = 59;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/60', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/60' WHERE [paper_id] = 60;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/61', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/61' WHERE [paper_id] = 61;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/62', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/62' WHERE [paper_id] = 62;
UPDATE dbo.[papers] SET [file_name] = N'EEE325_Control Systems_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/63', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/63' WHERE [paper_id] = 63;
UPDATE dbo.[papers] SET [file_name] = N'EEE351_Principles of Communication Systems_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/64', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/64' WHERE [paper_id] = 64;
UPDATE dbo.[papers] SET [file_name] = N'MGT501_Strategic Management_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/65', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/65' WHERE [paper_id] = 65;
UPDATE dbo.[papers] SET [file_name] = N'MGT407_Contemporary Issues in Management_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/66', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/66' WHERE [paper_id] = 66;
UPDATE dbo.[papers] SET [file_name] = N'MGT232_Business Finance_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/67', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/67' WHERE [paper_id] = 67;
UPDATE dbo.[papers] SET [file_name] = N'MGT200_Management Practices_FA19_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/68', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/68' WHERE [paper_id] = 68;
UPDATE dbo.[papers] SET [file_name] = N'MGT519_Strategic Marketing_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/69', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/69' WHERE [paper_id] = 69;
UPDATE dbo.[papers] SET [file_name] = N'MGT519_Strategic Marketing_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/70', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/70' WHERE [paper_id] = 70;
UPDATE dbo.[papers] SET [file_name] = N'MGT370_Auditing_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/71', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/71' WHERE [paper_id] = 71;
UPDATE dbo.[papers] SET [file_name] = N'FIN300_Financial Institution and Markets_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/72', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/72' WHERE [paper_id] = 72;
UPDATE dbo.[papers] SET [file_name] = N'MGT551_Human Resource Development_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/73', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/73' WHERE [paper_id] = 73;
UPDATE dbo.[papers] SET [file_name] = N'MGT433_Financial Institutions_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/74', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/74' WHERE [paper_id] = 74;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/75', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/75' WHERE [paper_id] = 75;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/76', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/76' WHERE [paper_id] = 76;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/77', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/77' WHERE [paper_id] = 77;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/78', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/78' WHERE [paper_id] = 78;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/79', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/79' WHERE [paper_id] = 79;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/80', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/80' WHERE [paper_id] = 80;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/81', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/81' WHERE [paper_id] = 81;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/82', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/82' WHERE [paper_id] = 82;
UPDATE dbo.[papers] SET [file_name] = N'CPE223_Signals and Systems_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/83', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/83' WHERE [paper_id] = 83;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/84', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/84' WHERE [paper_id] = 84;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/85', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/85' WHERE [paper_id] = 85;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/86', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/86' WHERE [paper_id] = 86;
UPDATE dbo.[papers] SET [file_name] = N'CSC347_Computational Intelligence_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/87', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/87' WHERE [paper_id] = 87;
UPDATE dbo.[papers] SET [file_name] = N'MGT535_Corporate Finance_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/88', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/88' WHERE [paper_id] = 88;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/89', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/89' WHERE [paper_id] = 89;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/90', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/90' WHERE [paper_id] = 90;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/91', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/91' WHERE [paper_id] = 91;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/92', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/92' WHERE [paper_id] = 92;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/93', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/93' WHERE [paper_id] = 93;
UPDATE dbo.[papers] SET [file_name] = N'ECO501_Econometrics Theory and Applications_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/94', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/94' WHERE [paper_id] = 94;
UPDATE dbo.[papers] SET [file_name] = N'LAW300_Corporate Law_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/95', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/95' WHERE [paper_id] = 95;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/96', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/96' WHERE [paper_id] = 96;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/97', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/97' WHERE [paper_id] = 97;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/98', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/98' WHERE [paper_id] = 98;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/99', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/99' WHERE [paper_id] = 99;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA21_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/100', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/100' WHERE [paper_id] = 100;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/101', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/101' WHERE [paper_id] = 101;
UPDATE dbo.[papers] SET [file_name] = N'PHY120_Electricity, Magnetism and Optics_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/102', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/102' WHERE [paper_id] = 102;
UPDATE dbo.[papers] SET [file_name] = N'CSE291_Introduction to Software Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/103', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/103' WHERE [paper_id] = 103;
UPDATE dbo.[papers] SET [file_name] = N'EEE434_VLSI Design_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/104', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/104' WHERE [paper_id] = 104;
UPDATE dbo.[papers] SET [file_name] = N'CSE291_Introduction to Software Engineering_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/105', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/105' WHERE [paper_id] = 105;
UPDATE dbo.[papers] SET [file_name] = N'EEE324_Digital Signal Processing_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/106', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/106' WHERE [paper_id] = 106;
UPDATE dbo.[papers] SET [file_name] = N'EEE371_Electric Machines_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/107', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/107' WHERE [paper_id] = 107;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/108', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/108' WHERE [paper_id] = 108;
UPDATE dbo.[papers] SET [file_name] = N'MGT232_Business Finance_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/109', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/109' WHERE [paper_id] = 109;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/110', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/110' WHERE [paper_id] = 110;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/111', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/111' WHERE [paper_id] = 111;
UPDATE dbo.[papers] SET [file_name] = N'CSC110_Professional Practices for IT_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/112', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/112' WHERE [paper_id] = 112;
UPDATE dbo.[papers] SET [file_name] = N'MGT502_Accounting Information System_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/113', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/113' WHERE [paper_id] = 113;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/114', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/114' WHERE [paper_id] = 114;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/115', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/115' WHERE [paper_id] = 115;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/116', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/116' WHERE [paper_id] = 116;
UPDATE dbo.[papers] SET [file_name] = N'PHY350_Solid State Physics II_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/117', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/117' WHERE [paper_id] = 117;
UPDATE dbo.[papers] SET [file_name] = N'PHY234_Electronics_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/118', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/118' WHERE [paper_id] = 118;
UPDATE dbo.[papers] SET [file_name] = N'PHY462_Introduction to Nanoscience and Technology_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/119', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/119' WHERE [paper_id] = 119;
UPDATE dbo.[papers] SET [file_name] = N'PHY467_Statistical Physics II_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/120', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/120' WHERE [paper_id] = 120;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/121', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/121' WHERE [paper_id] = 121;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/122', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/122' WHERE [paper_id] = 122;
UPDATE dbo.[papers] SET [file_name] = N'EEE324_Digital Signal Processing_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/123', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/123' WHERE [paper_id] = 123;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/124', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/124' WHERE [paper_id] = 124;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/125', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/125' WHERE [paper_id] = 125;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/126', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/126' WHERE [paper_id] = 126;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/127', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/127' WHERE [paper_id] = 127;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/128', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/128' WHERE [paper_id] = 128;
UPDATE dbo.[papers] SET [file_name] = N'PHY369_Optics_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/129', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/129' WHERE [paper_id] = 129;
UPDATE dbo.[papers] SET [file_name] = N'CSC573_Business Management Information Systems_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/130', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/130' WHERE [paper_id] = 130;
UPDATE dbo.[papers] SET [file_name] = N'PHY120_Electricity, Magnetism and Optics_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/131', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/131' WHERE [paper_id] = 131;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/132', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/132' WHERE [paper_id] = 132;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/133', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/133' WHERE [paper_id] = 133;
UPDATE dbo.[papers] SET [file_name] = N'LAW300_Corporate Law_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/134', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/134' WHERE [paper_id] = 134;
UPDATE dbo.[papers] SET [file_name] = N'CSE305_Software Requirement Engineering_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/135', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/135' WHERE [paper_id] = 135;
UPDATE dbo.[papers] SET [file_name] = N'MGT538_Business Taxation_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/136', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/136' WHERE [paper_id] = 136;
UPDATE dbo.[papers] SET [file_name] = N'MGT132_Principles of Accounting_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/137', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/137' WHERE [paper_id] = 137;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/138', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/138' WHERE [paper_id] = 138;
UPDATE dbo.[papers] SET [file_name] = N'MGT502_Accounting Information System_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/139', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/139' WHERE [paper_id] = 139;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/140', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/140' WHERE [paper_id] = 140;
UPDATE dbo.[papers] SET [file_name] = N'EEE435_Industrial Electroncis_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/141', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/141' WHERE [paper_id] = 141;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/142', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/142' WHERE [paper_id] = 142;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/143', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/143' WHERE [paper_id] = 143;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/144', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/144' WHERE [paper_id] = 144;
UPDATE dbo.[papers] SET [file_name] = N'EEE261_Electromagnetic Theory_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/145', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/145' WHERE [paper_id] = 145;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/146', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/146' WHERE [paper_id] = 146;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP22_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/147', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/147' WHERE [paper_id] = 147;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/148', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/148' WHERE [paper_id] = 148;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP22_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/149', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/149' WHERE [paper_id] = 149;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/150', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/150' WHERE [paper_id] = 150;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/151', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/151' WHERE [paper_id] = 151;
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/152', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/152' WHERE [paper_id] = 152;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP22_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/153', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/153' WHERE [paper_id] = 153;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/154', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/154' WHERE [paper_id] = 154;
UPDATE dbo.[papers] SET [file_name] = N'MGT315_Financial Reporting_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/155', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/155' WHERE [paper_id] = 155;
UPDATE dbo.[papers] SET [file_name] = N'CSC573_Business Management Information Systems_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/156', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/156' WHERE [paper_id] = 156;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/157', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/157' WHERE [paper_id] = 157;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/158', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/158' WHERE [paper_id] = 158;
UPDATE dbo.[papers] SET [file_name] = N'CSC573_Business Management Information Systems_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/159', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/159' WHERE [paper_id] = 159;
UPDATE dbo.[papers] SET [file_name] = N'MGT330_Financial Management_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/160', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/160' WHERE [paper_id] = 160;
UPDATE dbo.[papers] SET [file_name] = N'HUM320_Introduction to Sociology_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/161', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/161' WHERE [paper_id] = 161;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/162', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/162' WHERE [paper_id] = 162;
UPDATE dbo.[papers] SET [file_name] = N'HUM102_Report Writing Skills_SP18_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/163', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/163' WHERE [paper_id] = 163;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/164', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/164' WHERE [paper_id] = 164;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/165', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/165' WHERE [paper_id] = 165;
UPDATE dbo.[papers] SET [file_name] = N'CSC448_Data Visualization_FA18_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/166', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/166' WHERE [paper_id] = 166;
UPDATE dbo.[papers] SET [file_name] = N'MGT403_Entrepreneurship_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/167', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/167' WHERE [paper_id] = 167;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/168', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/168' WHERE [paper_id] = 168;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/169', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/169' WHERE [paper_id] = 169;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/170', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/170' WHERE [paper_id] = 170;
UPDATE dbo.[papers] SET [file_name] = N'MTH375_Numerical Computation_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/171', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/171' WHERE [paper_id] = 171;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/172', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/172' WHERE [paper_id] = 172;
UPDATE dbo.[papers] SET [file_name] = N'HUM320_Introduction to Sociology_FA19_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/173', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/173' WHERE [paper_id] = 173;
UPDATE dbo.[papers] SET [file_name] = N'EEE351_Principles of Communication Systems_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/174', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/174' WHERE [paper_id] = 174;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA19_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/175', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/175' WHERE [paper_id] = 175;
UPDATE dbo.[papers] SET [file_name] = N'CSC479_Data Mining_SP19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/176', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/176' WHERE [paper_id] = 176;
UPDATE dbo.[papers] SET [file_name] = N'CSC479_Data Mining_FA18_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/177', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/177' WHERE [paper_id] = 177;
UPDATE dbo.[papers] SET [file_name] = N'MGT100_Introduction to Business_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/178', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/178' WHERE [paper_id] = 178;
UPDATE dbo.[papers] SET [file_name] = N'MTH108_Business Mathematics I_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/179', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/179' WHERE [paper_id] = 179;
UPDATE dbo.[papers] SET [file_name] = N'HUM100_English Comprehension and Composition_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/180', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/180' WHERE [paper_id] = 180;
UPDATE dbo.[papers] SET [file_name] = N'HUM102_Report Writing Skills_FA20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/181', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/181' WHERE [paper_id] = 181;
UPDATE dbo.[papers] SET [file_name] = N'HUM431_German_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/182', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/182' WHERE [paper_id] = 182;
UPDATE dbo.[papers] SET [file_name] = N'PHY234_Electronics_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/183', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/183' WHERE [paper_id] = 183;
UPDATE dbo.[papers] SET [file_name] = N'PHY451_Semiconductor Devices_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/184', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/184' WHERE [paper_id] = 184;
UPDATE dbo.[papers] SET [file_name] = N'MTH101_Calculus I_FA18_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/185', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/185' WHERE [paper_id] = 185;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/186', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/186' WHERE [paper_id] = 186;
UPDATE dbo.[papers] SET [file_name] = N'ACC300_Contemporary Taxation_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/187', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/187' WHERE [paper_id] = 187;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/188', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/188' WHERE [paper_id] = 188;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/189', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/189' WHERE [paper_id] = 189;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/190', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/190' WHERE [paper_id] = 190;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/191', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/191' WHERE [paper_id] = 191;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/192', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/192' WHERE [paper_id] = 192;
UPDATE dbo.[papers] SET [file_name] = N'MTH375_Numerical Computation_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/193', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/193' WHERE [paper_id] = 193;
UPDATE dbo.[papers] SET [file_name] = N'EEE344_Digital System Design_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/194', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/194' WHERE [paper_id] = 194;
UPDATE dbo.[papers] SET [file_name] = N'PSY204_Experimental Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/195', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/195' WHERE [paper_id] = 195;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/196', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/196' WHERE [paper_id] = 196;
UPDATE dbo.[papers] SET [file_name] = N'STA233_Sampling and Sampling Distributions_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/197', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/197' WHERE [paper_id] = 197;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/198', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/198' WHERE [paper_id] = 198;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/199', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/199' WHERE [paper_id] = 199;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/200', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/200' WHERE [paper_id] = 200;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/201', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/201' WHERE [paper_id] = 201;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/202', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/202' WHERE [paper_id] = 202;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/203', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/203' WHERE [paper_id] = 203;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/204', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/204' WHERE [paper_id] = 204;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA22_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/205', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/205' WHERE [paper_id] = 205;
UPDATE dbo.[papers] SET [file_name] = N'EEE324_Digital Signal Processing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/206', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/206' WHERE [paper_id] = 206;
UPDATE dbo.[papers] SET [file_name] = N'CSC353_Computer Graphics_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/207', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/207' WHERE [paper_id] = 207;
UPDATE dbo.[papers] SET [file_name] = N'MGT350_Human Resource Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/208', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/208' WHERE [paper_id] = 208;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/209', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/209' WHERE [paper_id] = 209;
UPDATE dbo.[papers] SET [file_name] = N'MGT350_Human Resource Management_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/210', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/210' WHERE [paper_id] = 210;
UPDATE dbo.[papers] SET [file_name] = N'MGT370_Auditing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/211', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/211' WHERE [paper_id] = 211;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/212', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/212' WHERE [paper_id] = 212;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/213', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/213' WHERE [paper_id] = 213;
UPDATE dbo.[papers] SET [file_name] = N'PSY313_Psychological Testing I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/214', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/214' WHERE [paper_id] = 214;
UPDATE dbo.[papers] SET [file_name] = N'PSY331_Elementary Statistics_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/215', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/215' WHERE [paper_id] = 215;
UPDATE dbo.[papers] SET [file_name] = N'PSY330_Research Methods I_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/216', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/216' WHERE [paper_id] = 216;
UPDATE dbo.[papers] SET [file_name] = N'PSY211_Personality Theories II_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/217', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/217' WHERE [paper_id] = 217;
UPDATE dbo.[papers] SET [file_name] = N'PSY203_Introduction to Psychopharmacology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/218', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/218' WHERE [paper_id] = 218;
UPDATE dbo.[papers] SET [file_name] = N'PSY312_Mental Health and Psychopathology I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/219', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/219' WHERE [paper_id] = 219;
UPDATE dbo.[papers] SET [file_name] = N'MGT552_Compensation Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/220', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/220' WHERE [paper_id] = 220;
UPDATE dbo.[papers] SET [file_name] = N'MGT555_Performance and Career Management_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/221', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/221' WHERE [paper_id] = 221;
UPDATE dbo.[papers] SET [file_name] = N'MGT403_Entrepreneurship_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/222', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/222' WHERE [paper_id] = 222;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/223', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/223' WHERE [paper_id] = 223;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/224', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/224' WHERE [paper_id] = 224;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/225', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/225' WHERE [paper_id] = 225;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/226', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/226' WHERE [paper_id] = 226;
UPDATE dbo.[papers] SET [file_name] = N'CSC110_Professional Practices for IT_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/227', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/227' WHERE [paper_id] = 227;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/228', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/228' WHERE [paper_id] = 228;
UPDATE dbo.[papers] SET [file_name] = N'PSY210_Personality Theories I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/229', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/229' WHERE [paper_id] = 229;
UPDATE dbo.[papers] SET [file_name] = N'PSY312_Mental Health and Psychopathology I_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/230', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/230' WHERE [paper_id] = 230;
UPDATE dbo.[papers] SET [file_name] = N'HUM106_Basic Linguisitcs_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/231', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/231' WHERE [paper_id] = 231;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/232', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/232' WHERE [paper_id] = 232;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/233', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/233' WHERE [paper_id] = 233;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/234', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/234' WHERE [paper_id] = 234;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/235', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/235' WHERE [paper_id] = 235;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/236', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/236' WHERE [paper_id] = 236;
UPDATE dbo.[papers] SET [file_name] = N'EPE663_Renewable Energy Technologies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/237', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/237' WHERE [paper_id] = 237;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/238', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/238' WHERE [paper_id] = 238;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA22_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/239', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/239' WHERE [paper_id] = 239;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/240', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/240' WHERE [paper_id] = 240;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/241', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/241' WHERE [paper_id] = 241;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/242', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/242' WHERE [paper_id] = 242;
UPDATE dbo.[papers] SET [file_name] = N'CSC350_Topics in Software Engineering I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/243', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/243' WHERE [paper_id] = 243;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/244', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/244' WHERE [paper_id] = 244;
UPDATE dbo.[papers] SET [file_name] = N'EEE324_Digital Signal Processing_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/245', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/245' WHERE [paper_id] = 245;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/246', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/246' WHERE [paper_id] = 246;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/247', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/247' WHERE [paper_id] = 247;
UPDATE dbo.[papers] SET [file_name] = N'CSE291_Introduction to Software Engineering_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/248', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/248' WHERE [paper_id] = 248;
UPDATE dbo.[papers] SET [file_name] = N'CSE305_Software Requirement Engineering_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/249', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/249' WHERE [paper_id] = 249;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/250', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/250' WHERE [paper_id] = 250;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/251', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/251' WHERE [paper_id] = 251;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/252', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/252' WHERE [paper_id] = 252;
UPDATE dbo.[papers] SET [file_name] = N'HUM320_Introduction to Sociology_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/253', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/253' WHERE [paper_id] = 253;
UPDATE dbo.[papers] SET [file_name] = N'MTH161_Introduction to Statistics_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/254', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/254' WHERE [paper_id] = 254;
UPDATE dbo.[papers] SET [file_name] = N'MGT231_Cost Accounting_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/255', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/255' WHERE [paper_id] = 255;
UPDATE dbo.[papers] SET [file_name] = N'HUM200_Business Communication Workshop_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/256', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/256' WHERE [paper_id] = 256;
UPDATE dbo.[papers] SET [file_name] = N'MGT210_Fundamentals of Marketing_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/257', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/257' WHERE [paper_id] = 257;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA22_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/258', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/258' WHERE [paper_id] = 258;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/259', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/259' WHERE [paper_id] = 259;
UPDATE dbo.[papers] SET [file_name] = N'HUM320_Introduction to Sociology_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/260', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/260' WHERE [paper_id] = 260;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/261', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/261' WHERE [paper_id] = 261;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA22_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/262', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/262' WHERE [paper_id] = 262;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/263', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/263' WHERE [paper_id] = 263;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/264', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/264' WHERE [paper_id] = 264;
UPDATE dbo.[papers] SET [file_name] = N'MTH101_Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/265', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/265' WHERE [paper_id] = 265;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/266', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/266' WHERE [paper_id] = 266;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/267', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/267' WHERE [paper_id] = 267;
UPDATE dbo.[papers] SET [file_name] = N'ACC556_Financial Statement Analysis and Valuation_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/268', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/268' WHERE [paper_id] = 268;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/269', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/269' WHERE [paper_id] = 269;
UPDATE dbo.[papers] SET [file_name] = N'MTH101_Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/270', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/270' WHERE [paper_id] = 270;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/271', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/271' WHERE [paper_id] = 271;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/272', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/272' WHERE [paper_id] = 272;
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/273', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/273' WHERE [paper_id] = 273;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/274', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/274' WHERE [paper_id] = 274;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/275', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/275' WHERE [paper_id] = 275;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/276', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/276' WHERE [paper_id] = 276;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/277', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/277' WHERE [paper_id] = 277;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/278', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/278' WHERE [paper_id] = 278;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/279', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/279' WHERE [paper_id] = 279;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/280', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/280' WHERE [paper_id] = 280;
UPDATE dbo.[papers] SET [file_name] = N'CSC321_Microprocessor and Assembly Language_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/281', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/281' WHERE [paper_id] = 281;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/282', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/282' WHERE [paper_id] = 282;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/283', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/283' WHERE [paper_id] = 283;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/284', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/284' WHERE [paper_id] = 284;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/285', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/285' WHERE [paper_id] = 285;
UPDATE dbo.[papers] SET [file_name] = N'ENV101_Fundamentals of Environment Science_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/286', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/286' WHERE [paper_id] = 286;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/287', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/287' WHERE [paper_id] = 287;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/288', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/288' WHERE [paper_id] = 288;
UPDATE dbo.[papers] SET [file_name] = N'PHY220_Electric and Magnetic Field_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/289', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/289' WHERE [paper_id] = 289;
UPDATE dbo.[papers] SET [file_name] = N'EEE324_Digital Signal Processing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/290', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/290' WHERE [paper_id] = 290;
UPDATE dbo.[papers] SET [file_name] = N'PHY229_Modern Physics_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/291', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/291' WHERE [paper_id] = 291;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA22_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/292', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/292' WHERE [paper_id] = 292;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/293', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/293' WHERE [paper_id] = 293;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/294', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/294' WHERE [paper_id] = 294;
UPDATE dbo.[papers] SET [file_name] = N'HUM221_International Relations_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/295', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/295' WHERE [paper_id] = 295;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/296', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/296' WHERE [paper_id] = 296;
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/297', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/297' WHERE [paper_id] = 297;
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/298', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/298' WHERE [paper_id] = 298;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/299', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/299' WHERE [paper_id] = 299;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/300', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/300' WHERE [paper_id] = 300;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/301', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/301' WHERE [paper_id] = 301;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/302', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/302' WHERE [paper_id] = 302;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/303', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/303' WHERE [paper_id] = 303;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/304', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/304' WHERE [paper_id] = 304;
UPDATE dbo.[papers] SET [file_name] = N'CSE291_Introduction to Software Engineering_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/305', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/305' WHERE [paper_id] = 305;
UPDATE dbo.[papers] SET [file_name] = N'CSC321_Microprocessor and Assembly Language_FA22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/306', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/306' WHERE [paper_id] = 306;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/307', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/307' WHERE [paper_id] = 307;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/308', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/308' WHERE [paper_id] = 308;
UPDATE dbo.[papers] SET [file_name] = N'EEE447_Robotics_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/309', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/309' WHERE [paper_id] = 309;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/310', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/310' WHERE [paper_id] = 310;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/311', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/311' WHERE [paper_id] = 311;
UPDATE dbo.[papers] SET [file_name] = N'CSE302_Software Quality Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/312', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/312' WHERE [paper_id] = 312;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/313', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/313' WHERE [paper_id] = 313;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/314', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/314' WHERE [paper_id] = 314;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA21_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/315', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/315' WHERE [paper_id] = 315;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP21_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/316', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/316' WHERE [paper_id] = 316;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP21_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/317', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/317' WHERE [paper_id] = 317;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/318', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/318' WHERE [paper_id] = 318;
UPDATE dbo.[papers] SET [file_name] = N'EEE381_Power Transmission_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/319', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/319' WHERE [paper_id] = 319;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/320', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/320' WHERE [paper_id] = 320;
UPDATE dbo.[papers] SET [file_name] = N'EEE447_Robotics_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/321', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/321' WHERE [paper_id] = 321;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/322', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/322' WHERE [paper_id] = 322;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/323', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/323' WHERE [paper_id] = 323;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_SP22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/324', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/324' WHERE [paper_id] = 324;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/325', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/325' WHERE [paper_id] = 325;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/326', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/326' WHERE [paper_id] = 326;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/327', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/327' WHERE [paper_id] = 327;
UPDATE dbo.[papers] SET [file_name] = N'CSE302_Software Quality Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/328', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/328' WHERE [paper_id] = 328;
UPDATE dbo.[papers] SET [file_name] = N'MGT403_Entrepreneurship_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/329', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/329' WHERE [paper_id] = 329;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/330', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/330' WHERE [paper_id] = 330;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/331', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/331' WHERE [paper_id] = 331;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/332', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/332' WHERE [paper_id] = 332;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/333', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/333' WHERE [paper_id] = 333;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/334', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/334' WHERE [paper_id] = 334;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/335', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/335' WHERE [paper_id] = 335;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/336', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/336' WHERE [paper_id] = 336;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/337', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/337' WHERE [paper_id] = 337;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/338', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/338' WHERE [paper_id] = 338;
UPDATE dbo.[papers] SET [file_name] = N'CSC321_Microprocessor and Assembly Language_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/339', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/339' WHERE [paper_id] = 339;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/340', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/340' WHERE [paper_id] = 340;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/341', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/341' WHERE [paper_id] = 341;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/342', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/342' WHERE [paper_id] = 342;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/344', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/344' WHERE [paper_id] = 344;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/345', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/345' WHERE [paper_id] = 345;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/346', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/346' WHERE [paper_id] = 346;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/347', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/347' WHERE [paper_id] = 347;
UPDATE dbo.[papers] SET [file_name] = N'HUM102_Report Writing Skills_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/348', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/348' WHERE [paper_id] = 348;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/349', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/349' WHERE [paper_id] = 349;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/350', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/350' WHERE [paper_id] = 350;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/351', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/351' WHERE [paper_id] = 351;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/352', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/352' WHERE [paper_id] = 352;
UPDATE dbo.[papers] SET [file_name] = N'CSE305_Software Requirement Engineering_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/353', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/353' WHERE [paper_id] = 353;
UPDATE dbo.[papers] SET [file_name] = N'CSC461_Introduction to Data Science_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/354', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/354' WHERE [paper_id] = 354;
UPDATE dbo.[papers] SET [file_name] = N'HUM200_Business Communication Workshop_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/355', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/355' WHERE [paper_id] = 355;
UPDATE dbo.[papers] SET [file_name] = N'MGT231_Cost Accounting_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/356', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/356' WHERE [paper_id] = 356;
UPDATE dbo.[papers] SET [file_name] = N'HUM320_Introduction to Sociology_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/357', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/357' WHERE [paper_id] = 357;
UPDATE dbo.[papers] SET [file_name] = N'LAW201_Business Law_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/358', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/358' WHERE [paper_id] = 358;
UPDATE dbo.[papers] SET [file_name] = N'MGT210_Fundamentals of Marketing_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/359', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/359' WHERE [paper_id] = 359;
UPDATE dbo.[papers] SET [file_name] = N'MTH161_Introduction to Statistics_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/360', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/360' WHERE [paper_id] = 360;
UPDATE dbo.[papers] SET [file_name] = N'MGT300_Organizational Behaviour_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/361', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/361' WHERE [paper_id] = 361;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/362', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/362' WHERE [paper_id] = 362;
UPDATE dbo.[papers] SET [file_name] = N'MGT232_Business Finance_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/363', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/363' WHERE [paper_id] = 363;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/364', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/364' WHERE [paper_id] = 364;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/365', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/365' WHERE [paper_id] = 365;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/366', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/366' WHERE [paper_id] = 366;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/367', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/367' WHERE [paper_id] = 367;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/368', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/368' WHERE [paper_id] = 368;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP23_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/369', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/369' WHERE [paper_id] = 369;
UPDATE dbo.[papers] SET [file_name] = N'MGT232_Business Finance_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/370', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/370' WHERE [paper_id] = 370;
UPDATE dbo.[papers] SET [file_name] = N'MTH264_Statistical Inference_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/371', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/371' WHERE [paper_id] = 371;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/372', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/372' WHERE [paper_id] = 372;
UPDATE dbo.[papers] SET [file_name] = N'MGT300_Organizational Behaviour_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/373', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/373' WHERE [paper_id] = 373;
UPDATE dbo.[papers] SET [file_name] = N'MGT231_Cost Accounting_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/374', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/374' WHERE [paper_id] = 374;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/375', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/375' WHERE [paper_id] = 375;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/376', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/376' WHERE [paper_id] = 376;
UPDATE dbo.[papers] SET [file_name] = N'MTH241_Ordinary Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/377', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/377' WHERE [paper_id] = 377;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/378', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/378' WHERE [paper_id] = 378;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/379', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/379' WHERE [paper_id] = 379;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/380', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/380' WHERE [paper_id] = 380;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/381', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/381' WHERE [paper_id] = 381;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/382', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/382' WHERE [paper_id] = 382;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/383', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/383' WHERE [paper_id] = 383;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/384', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/384' WHERE [paper_id] = 384;
UPDATE dbo.[papers] SET [file_name] = N'MTH211_Discrete Mathematics_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/385', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/385' WHERE [paper_id] = 385;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/386', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/386' WHERE [paper_id] = 386;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA22_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/387', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/387' WHERE [paper_id] = 387;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/388', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/388' WHERE [paper_id] = 388;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/389', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/389' WHERE [paper_id] = 389;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/390', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/390' WHERE [paper_id] = 390;
UPDATE dbo.[papers] SET [file_name] = N'PSY331_Elementary Statistics_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/391', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/391' WHERE [paper_id] = 391;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/392', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/392' WHERE [paper_id] = 392;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/393', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/393' WHERE [paper_id] = 393;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/394', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/394' WHERE [paper_id] = 394;
UPDATE dbo.[papers] SET [file_name] = N'CSC347_Computational Intelligence_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/395', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/395' WHERE [paper_id] = 395;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/396', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/396' WHERE [paper_id] = 396;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/397', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/397' WHERE [paper_id] = 397;
UPDATE dbo.[papers] SET [file_name] = N'CSE305_Software Requirement Engineering_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/398', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/398' WHERE [paper_id] = 398;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/399', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/399' WHERE [paper_id] = 399;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/400', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/400' WHERE [paper_id] = 400;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/401', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/401' WHERE [paper_id] = 401;
UPDATE dbo.[papers] SET [file_name] = N'CSC350_Topics in Software Engineering I_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/402', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/402' WHERE [paper_id] = 402;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/403', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/403' WHERE [paper_id] = 403;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/404', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/404' WHERE [paper_id] = 404;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/405', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/405' WHERE [paper_id] = 405;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/406', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/406' WHERE [paper_id] = 406;
UPDATE dbo.[papers] SET [file_name] = N'EEE447_Robotics_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/407', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/407' WHERE [paper_id] = 407;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/408', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/408' WHERE [paper_id] = 408;
UPDATE dbo.[papers] SET [file_name] = N'EEE447_Robotics_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/409', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/409' WHERE [paper_id] = 409;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/410', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/410' WHERE [paper_id] = 410;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/411', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/411' WHERE [paper_id] = 411;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/412', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/412' WHERE [paper_id] = 412;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/413', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/413' WHERE [paper_id] = 413;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/414', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/414' WHERE [paper_id] = 414;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/415', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/415' WHERE [paper_id] = 415;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/416', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/416' WHERE [paper_id] = 416;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/417', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/417' WHERE [paper_id] = 417;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/418', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/418' WHERE [paper_id] = 418;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/419', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/419' WHERE [paper_id] = 419;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/420', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/420' WHERE [paper_id] = 420;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/421', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/421' WHERE [paper_id] = 421;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/422', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/422' WHERE [paper_id] = 422;
UPDATE dbo.[papers] SET [file_name] = N'CSE305_Software Requirement Engineering_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/423', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/423' WHERE [paper_id] = 423;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/424', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/424' WHERE [paper_id] = 424;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/425', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/425' WHERE [paper_id] = 425;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/426', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/426' WHERE [paper_id] = 426;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/427', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/427' WHERE [paper_id] = 427;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA22_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/428', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/428' WHERE [paper_id] = 428;
UPDATE dbo.[papers] SET [file_name] = N'MTH101_Calculus I_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/429', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/429' WHERE [paper_id] = 429;
UPDATE dbo.[papers] SET [file_name] = N'MTH101_Calculus I_FA22_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/430', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/430' WHERE [paper_id] = 430;
UPDATE dbo.[papers] SET [file_name] = N'PHY609_Advanced Electromagnetic Fields and Waves_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/431', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/431' WHERE [paper_id] = 431;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/432', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/432' WHERE [paper_id] = 432;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/433', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/433' WHERE [paper_id] = 433;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/434', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/434' WHERE [paper_id] = 434;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/435', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/435' WHERE [paper_id] = 435;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA23_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/436', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/436' WHERE [paper_id] = 436;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/437', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/437' WHERE [paper_id] = 437;
UPDATE dbo.[papers] SET [file_name] = N'MGT501_Strategic Management_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/438', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/438' WHERE [paper_id] = 438;
UPDATE dbo.[papers] SET [file_name] = N'PHY503_Mathematical and Computational Methods in Physics_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/439', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/439' WHERE [paper_id] = 439;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/440', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/440' WHERE [paper_id] = 440;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/441', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/441' WHERE [paper_id] = 441;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/442', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/442' WHERE [paper_id] = 442;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/443', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/443' WHERE [paper_id] = 443;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/444', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/444' WHERE [paper_id] = 444;
UPDATE dbo.[papers] SET [file_name] = N'MGT100_Introduction to Business_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/445', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/445' WHERE [paper_id] = 445;
UPDATE dbo.[papers] SET [file_name] = N'LAW300_Corporate Law_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/446', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/446' WHERE [paper_id] = 446;
UPDATE dbo.[papers] SET [file_name] = N'MGT401_Corporate Governance_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/447', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/447' WHERE [paper_id] = 447;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/448', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/448' WHERE [paper_id] = 448;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/449', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/449' WHERE [paper_id] = 449;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/450', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/450' WHERE [paper_id] = 450;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/451', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/451' WHERE [paper_id] = 451;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/452', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/452' WHERE [paper_id] = 452;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/453', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/453' WHERE [paper_id] = 453;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/454', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/454' WHERE [paper_id] = 454;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/455', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/455' WHERE [paper_id] = 455;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/456', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/456' WHERE [paper_id] = 456;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/457', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/457' WHERE [paper_id] = 457;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA23_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/458', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/458' WHERE [paper_id] = 458;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/459', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/459' WHERE [paper_id] = 459;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/460', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/460' WHERE [paper_id] = 460;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/461', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/461' WHERE [paper_id] = 461;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/462', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/462' WHERE [paper_id] = 462;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/463', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/463' WHERE [paper_id] = 463;
UPDATE dbo.[papers] SET [file_name] = N'EEE375_Power Distribution and Utilization_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/464', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/464' WHERE [paper_id] = 464;
UPDATE dbo.[papers] SET [file_name] = N'EEE488_Renewable and Alternate Energy Systems_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/465', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/465' WHERE [paper_id] = 465;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA23_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/466', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/466' WHERE [paper_id] = 466;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/467', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/467' WHERE [paper_id] = 467;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/468', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/468' WHERE [paper_id] = 468;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/469', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/469' WHERE [paper_id] = 469;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA23_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/470', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/470' WHERE [paper_id] = 470;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/471', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/471' WHERE [paper_id] = 471;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/472', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/472' WHERE [paper_id] = 472;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/473', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/473' WHERE [paper_id] = 473;
UPDATE dbo.[papers] SET [file_name] = N'CSC353_Computer Graphics_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/474', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/474' WHERE [paper_id] = 474;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA23_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/475', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/475' WHERE [paper_id] = 475;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA23_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/476', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/476' WHERE [paper_id] = 476;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/477', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/477' WHERE [paper_id] = 477;
UPDATE dbo.[papers] SET [file_name] = N'CSC353_Computer Graphics_FA23_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/478', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/478' WHERE [paper_id] = 478;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/479', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/479' WHERE [paper_id] = 479;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/480', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/480' WHERE [paper_id] = 480;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/481', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/481' WHERE [paper_id] = 481;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/482', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/482' WHERE [paper_id] = 482;
UPDATE dbo.[papers] SET [file_name] = N'MGT301_Research Tools and Techniques_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/483', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/483' WHERE [paper_id] = 483;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/484', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/484' WHERE [paper_id] = 484;
UPDATE dbo.[papers] SET [file_name] = N'MGT132_Principles of Accounting_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/485', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/485' WHERE [paper_id] = 485;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/486', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/486' WHERE [paper_id] = 486;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/487', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/487' WHERE [paper_id] = 487;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/488', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/488' WHERE [paper_id] = 488;
UPDATE dbo.[papers] SET [file_name] = N'CSC573_Business Management Information Systems_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/489', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/489' WHERE [paper_id] = 489;
UPDATE dbo.[papers] SET [file_name] = N'MGT315_Financial Reporting_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/490', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/490' WHERE [paper_id] = 490;
UPDATE dbo.[papers] SET [file_name] = N'MGT502_Accounting Information System_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/491', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/491' WHERE [paper_id] = 491;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/492', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/492' WHERE [paper_id] = 492;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/493', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/493' WHERE [paper_id] = 493;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/494', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/494' WHERE [paper_id] = 494;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/495', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/495' WHERE [paper_id] = 495;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/496', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/496' WHERE [paper_id] = 496;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/497', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/497' WHERE [paper_id] = 497;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/498', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/498' WHERE [paper_id] = 498;
UPDATE dbo.[papers] SET [file_name] = N'PHY503_Mathematical and Computational Methods in Physics_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/499', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/499' WHERE [paper_id] = 499;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA23_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/500', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/500' WHERE [paper_id] = 500;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/501', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/501' WHERE [paper_id] = 501;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/502', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/502' WHERE [paper_id] = 502;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/503', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/503' WHERE [paper_id] = 503;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/504', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/504' WHERE [paper_id] = 504;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/505', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/505' WHERE [paper_id] = 505;
UPDATE dbo.[papers] SET [file_name] = N'LAW300_Corporate Law_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/506', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/506' WHERE [paper_id] = 506;
UPDATE dbo.[papers] SET [file_name] = N'MGT516_Service Marketing_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/507', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/507' WHERE [paper_id] = 507;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/508', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/508' WHERE [paper_id] = 508;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/509', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/509' WHERE [paper_id] = 509;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA23_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/510', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/510' WHERE [paper_id] = 510;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/511', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/511' WHERE [paper_id] = 511;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/512', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/512' WHERE [paper_id] = 512;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/513', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/513' WHERE [paper_id] = 513;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/514', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/514' WHERE [paper_id] = 514;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/515', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/515' WHERE [paper_id] = 515;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/516', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/516' WHERE [paper_id] = 516;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/517', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/517' WHERE [paper_id] = 517;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Mid Term_Lab_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/518', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/518' WHERE [paper_id] = 518;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/519', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/519' WHERE [paper_id] = 519;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/520', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/520' WHERE [paper_id] = 520;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/521', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/521' WHERE [paper_id] = 521;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/522', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/522' WHERE [paper_id] = 522;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/523', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/523' WHERE [paper_id] = 523;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_SP24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/524', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/524' WHERE [paper_id] = 524;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/525', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/525' WHERE [paper_id] = 525;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/526', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/526' WHERE [paper_id] = 526;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/527', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/527' WHERE [paper_id] = 527;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/528', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/528' WHERE [paper_id] = 528;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/529', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/529' WHERE [paper_id] = 529;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/530', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/530' WHERE [paper_id] = 530;
UPDATE dbo.[papers] SET [file_name] = N'EEE374_Electrical Measurements and Instrumentation_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/531', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/531' WHERE [paper_id] = 531;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/532', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/532' WHERE [paper_id] = 532;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/533', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/533' WHERE [paper_id] = 533;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/534', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/534' WHERE [paper_id] = 534;
UPDATE dbo.[papers] SET [file_name] = N'MGT330_Financial Management_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/535', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/535' WHERE [paper_id] = 535;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/536', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/536' WHERE [paper_id] = 536;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/537', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/537' WHERE [paper_id] = 537;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/538', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/538' WHERE [paper_id] = 538;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/539', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/539' WHERE [paper_id] = 539;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/540', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/540' WHERE [paper_id] = 540;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/541', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/541' WHERE [paper_id] = 541;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/542', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/542' WHERE [paper_id] = 542;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/543', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/543' WHERE [paper_id] = 543;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/544', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/544' WHERE [paper_id] = 544;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/545', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/545' WHERE [paper_id] = 545;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/546', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/546' WHERE [paper_id] = 546;
UPDATE dbo.[papers] SET [file_name] = N'PSY209_Social Psychology_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/547', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/547' WHERE [paper_id] = 547;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/548', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/548' WHERE [paper_id] = 548;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/549', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/549' WHERE [paper_id] = 549;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/550', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/550' WHERE [paper_id] = 550;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/551', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/551' WHERE [paper_id] = 551;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/552', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/552' WHERE [paper_id] = 552;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/553', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/553' WHERE [paper_id] = 553;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/554', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/554' WHERE [paper_id] = 554;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/555', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/555' WHERE [paper_id] = 555;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/556', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/556' WHERE [paper_id] = 556;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/557', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/557' WHERE [paper_id] = 557;
UPDATE dbo.[papers] SET [file_name] = N'HUM113_Ideology and Constitution of Pakistan_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/558', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/558' WHERE [paper_id] = 558;
UPDATE dbo.[papers] SET [file_name] = N'MTH343_Partial Differential Equations_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/559', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/559' WHERE [paper_id] = 559;
UPDATE dbo.[papers] SET [file_name] = N'HUM120_Expository Writing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/560', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/560' WHERE [paper_id] = 560;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/561', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/561' WHERE [paper_id] = 561;
UPDATE dbo.[papers] SET [file_name] = N'EEE261_Electromagnetic Theory_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/562', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/562' WHERE [paper_id] = 562;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/563', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/563' WHERE [paper_id] = 563;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/564', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/564' WHERE [paper_id] = 564;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/565', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/565' WHERE [paper_id] = 565;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/566', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/566' WHERE [paper_id] = 566;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/567', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/567' WHERE [paper_id] = 567;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/568', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/568' WHERE [paper_id] = 568;
UPDATE dbo.[papers] SET [file_name] = N'CPE342_Microprocessor Systems and Interfacing_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/569', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/569' WHERE [paper_id] = 569;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/570', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/570' WHERE [paper_id] = 570;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/571', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/571' WHERE [paper_id] = 571;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/572', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/572' WHERE [paper_id] = 572;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/573', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/573' WHERE [paper_id] = 573;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/574', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/574' WHERE [paper_id] = 574;
UPDATE dbo.[papers] SET [file_name] = N'CSC573_Business Management Information Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/575', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/575' WHERE [paper_id] = 575;
UPDATE dbo.[papers] SET [file_name] = N'MGT502_Accounting Information System_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/576', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/576' WHERE [paper_id] = 576;
UPDATE dbo.[papers] SET [file_name] = N'MGT502_Accounting Information System_SP24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/577', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/577' WHERE [paper_id] = 577;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/578', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/578' WHERE [paper_id] = 578;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/579', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/579' WHERE [paper_id] = 579;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/580', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/580' WHERE [paper_id] = 580;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/581', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/581' WHERE [paper_id] = 581;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/582', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/582' WHERE [paper_id] = 582;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/583', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/583' WHERE [paper_id] = 583;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/584', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/584' WHERE [paper_id] = 584;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Final Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/585', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/585' WHERE [paper_id] = 585;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/586', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/586' WHERE [paper_id] = 586;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/587', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/587' WHERE [paper_id] = 587;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP24_Mid Term_Theory_Campus_Lahore_Var_04.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/588', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/588' WHERE [paper_id] = 588;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/589', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/589' WHERE [paper_id] = 589;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA22_Mid Term_Theory_Campus_Lahore_Var_04.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/590', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/590' WHERE [paper_id] = 590;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/591', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/591' WHERE [paper_id] = 591;
UPDATE dbo.[papers] SET [file_name] = N'EEE440_Computer Architecture_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/592', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/592' WHERE [paper_id] = 592;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/593', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/593' WHERE [paper_id] = 593;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/594', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/594' WHERE [paper_id] = 594;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/595', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/595' WHERE [paper_id] = 595;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/596', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/596' WHERE [paper_id] = 596;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/597', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/597' WHERE [paper_id] = 597;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/598', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/598' WHERE [paper_id] = 598;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/599', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/599' WHERE [paper_id] = 599;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/600', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/600' WHERE [paper_id] = 600;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/601', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/601' WHERE [paper_id] = 601;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/602', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/602' WHERE [paper_id] = 602;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/603', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/603' WHERE [paper_id] = 603;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/604', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/604' WHERE [paper_id] = 604;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/605', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/605' WHERE [paper_id] = 605;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/606', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/606' WHERE [paper_id] = 606;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/607', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/607' WHERE [paper_id] = 607;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/608', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/608' WHERE [paper_id] = 608;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/609', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/609' WHERE [paper_id] = 609;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/610', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/610' WHERE [paper_id] = 610;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/611', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/611' WHERE [paper_id] = 611;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/612', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/612' WHERE [paper_id] = 612;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/613', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/613' WHERE [paper_id] = 613;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/614', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/614' WHERE [paper_id] = 614;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/615', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/615' WHERE [paper_id] = 615;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/616', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/616' WHERE [paper_id] = 616;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/617', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/617' WHERE [paper_id] = 617;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/618', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/618' WHERE [paper_id] = 618;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/619', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/619' WHERE [paper_id] = 619;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/620', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/620' WHERE [paper_id] = 620;
UPDATE dbo.[papers] SET [file_name] = N'EEE281_Introduction to Power Engineering_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/621', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/621' WHERE [paper_id] = 621;
UPDATE dbo.[papers] SET [file_name] = N'CSC347_Computational Intelligence_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/622', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/622' WHERE [paper_id] = 622;
UPDATE dbo.[papers] SET [file_name] = N'EEE344_Digital System Design_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/623', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/623' WHERE [paper_id] = 623;
UPDATE dbo.[papers] SET [file_name] = N'CPE445_Internet of Things_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/624', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/624' WHERE [paper_id] = 624;
UPDATE dbo.[papers] SET [file_name] = N'MGT370_Auditing_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/625', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/625' WHERE [paper_id] = 625;
UPDATE dbo.[papers] SET [file_name] = N'MGT582_International Financial Management_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/626', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/626' WHERE [paper_id] = 626;
UPDATE dbo.[papers] SET [file_name] = N'MGT231_Cost Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/627', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/627' WHERE [paper_id] = 627;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/628', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/628' WHERE [paper_id] = 628;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/629', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/629' WHERE [paper_id] = 629;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/630', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/630' WHERE [paper_id] = 630;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/631', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/631' WHERE [paper_id] = 631;
UPDATE dbo.[papers] SET [file_name] = N'CSE327_Software Re-Engineering_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/632', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/632' WHERE [paper_id] = 632;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/633', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/633' WHERE [paper_id] = 633;
UPDATE dbo.[papers] SET [file_name] = N'EEE121_Electrical Circuit Analysis I_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/634', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/634' WHERE [paper_id] = 634;
UPDATE dbo.[papers] SET [file_name] = N'EEE231_Electronics I_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/635', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/635' WHERE [paper_id] = 635;
UPDATE dbo.[papers] SET [file_name] = N'EEE222_Electric Circuits Analysis II_FA23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/636', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/636' WHERE [paper_id] = 636;
UPDATE dbo.[papers] SET [file_name] = N'EEE222_Electric Circuits Analysis II_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/637', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/637' WHERE [paper_id] = 637;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/638', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/638' WHERE [paper_id] = 638;
UPDATE dbo.[papers] SET [file_name] = N'EEE231_Electronics I_FA23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/639', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/639' WHERE [paper_id] = 639;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/640', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/640' WHERE [paper_id] = 640;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/641', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/641' WHERE [paper_id] = 641;
UPDATE dbo.[papers] SET [file_name] = N'MTH241_Ordinary Differential Equations_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/642', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/642' WHERE [paper_id] = 642;
UPDATE dbo.[papers] SET [file_name] = N'MTH241_Ordinary Differential Equations_SP23_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/643', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/643' WHERE [paper_id] = 643;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP23_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/644', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/644' WHERE [paper_id] = 644;
UPDATE dbo.[papers] SET [file_name] = N'EEE121_Electrical Circuit Analysis I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/645', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/645' WHERE [paper_id] = 645;
UPDATE dbo.[papers] SET [file_name] = N'EEE374_Electrical Measurements and Instrumentation_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/646', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/646' WHERE [paper_id] = 646;
UPDATE dbo.[papers] SET [file_name] = N'EEE251_Probability Methods in Engineering_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/647', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/647' WHERE [paper_id] = 647;
UPDATE dbo.[papers] SET [file_name] = N'CPE223_Signals and Systems_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/648', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/648' WHERE [paper_id] = 648;
UPDATE dbo.[papers] SET [file_name] = N'EEE232_Electronics II_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/649', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/649' WHERE [paper_id] = 649;
UPDATE dbo.[papers] SET [file_name] = N'EEE261_Electromagnetic Theory_SP24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/650', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/650' WHERE [paper_id] = 650;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/651', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/651' WHERE [paper_id] = 651;
UPDATE dbo.[papers] SET [file_name] = N'MTH467_Operations Research_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/652', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/652' WHERE [paper_id] = 652;
UPDATE dbo.[papers] SET [file_name] = N'CSC334_Parallel and Distributed Computing_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/653', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/653' WHERE [paper_id] = 653;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/654', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/654' WHERE [paper_id] = 654;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/655', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/655' WHERE [paper_id] = 655;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/656', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/656' WHERE [paper_id] = 656;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/657', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/657' WHERE [paper_id] = 657;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/658', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/658' WHERE [paper_id] = 658;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/659', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/659' WHERE [paper_id] = 659;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/660', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/660' WHERE [paper_id] = 660;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/661', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/661' WHERE [paper_id] = 661;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/662', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/662' WHERE [paper_id] = 662;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/663', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/663' WHERE [paper_id] = 663;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/664', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/664' WHERE [paper_id] = 664;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/665', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/665' WHERE [paper_id] = 665;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/666', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/666' WHERE [paper_id] = 666;
UPDATE dbo.[papers] SET [file_name] = N'MGT540_Seminar in Finance_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/667', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/667' WHERE [paper_id] = 667;
UPDATE dbo.[papers] SET [file_name] = N'LAW300_Corporate Law_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/668', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/668' WHERE [paper_id] = 668;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/669', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/669' WHERE [paper_id] = 669;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/670', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/670' WHERE [paper_id] = 670;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/671', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/671' WHERE [paper_id] = 671;
UPDATE dbo.[papers] SET [file_name] = N'MGT621_Management Accounting and Control_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/672', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/672' WHERE [paper_id] = 672;
UPDATE dbo.[papers] SET [file_name] = N'CSE305_Software Requirement Engineering_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/673', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/673' WHERE [paper_id] = 673;
UPDATE dbo.[papers] SET [file_name] = N'PHM101_Pharmaceutical Chemistry I_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/674', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/674' WHERE [paper_id] = 674;
UPDATE dbo.[papers] SET [file_name] = N'PHM109_Pharmaceutics I_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/675', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/675' WHERE [paper_id] = 675;
UPDATE dbo.[papers] SET [file_name] = N'PHM113_Physiology A_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/676', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/676' WHERE [paper_id] = 676;
UPDATE dbo.[papers] SET [file_name] = N'FIN300_Financial Institution and Markets_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/677', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/677' WHERE [paper_id] = 677;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/678', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/678' WHERE [paper_id] = 678;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/679', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/679' WHERE [paper_id] = 679;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/680', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/680' WHERE [paper_id] = 680;
UPDATE dbo.[papers] SET [file_name] = N'CPE343_Computer Organization and Architecture_FA24_Mid Term_Theory_Campus_Islamabad_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/681', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/681' WHERE [paper_id] = 681;
UPDATE dbo.[papers] SET [file_name] = N'CSE455_Software Testing_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/682', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/682' WHERE [paper_id] = 682;
UPDATE dbo.[papers] SET [file_name] = N'HUM123_Fundamentals of Philosophy_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/683', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/683' WHERE [paper_id] = 683;
UPDATE dbo.[papers] SET [file_name] = N'MTH241_Ordinary Differential Equations_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/684', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/684' WHERE [paper_id] = 684;
UPDATE dbo.[papers] SET [file_name] = N'HUM123_Fundamentals of Philosophy_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/685', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/685' WHERE [paper_id] = 685;
UPDATE dbo.[papers] SET [file_name] = N'PHY221_Circuit Theory_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/686', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/686' WHERE [paper_id] = 686;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/687', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/687' WHERE [paper_id] = 687;
UPDATE dbo.[papers] SET [file_name] = N'CSC353_Computer Graphics_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/688', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/688' WHERE [paper_id] = 688;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/689', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/689' WHERE [paper_id] = 689;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/690', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/690' WHERE [paper_id] = 690;
UPDATE dbo.[papers] SET [file_name] = N'MGT789_Legal and Regulatory Framework for Business_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/691', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/691' WHERE [paper_id] = 691;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/692', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/692' WHERE [paper_id] = 692;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/693', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/693' WHERE [paper_id] = 693;
UPDATE dbo.[papers] SET [file_name] = N'CSC573_Business Management Information Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/694', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/694' WHERE [paper_id] = 694;
UPDATE dbo.[papers] SET [file_name] = N'ACC300_Contemporary Taxation_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/695', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/695' WHERE [paper_id] = 695;
UPDATE dbo.[papers] SET [file_name] = N'MGT231_Cost Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/696', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/696' WHERE [paper_id] = 696;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/697', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/697' WHERE [paper_id] = 697;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/698', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/698' WHERE [paper_id] = 698;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/699', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/699' WHERE [paper_id] = 699;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/700', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/700' WHERE [paper_id] = 700;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/701', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/701' WHERE [paper_id] = 701;
UPDATE dbo.[papers] SET [file_name] = N'PHM109_Pharmaceutics I_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/702', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/702' WHERE [paper_id] = 702;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/703', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/703' WHERE [paper_id] = 703;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/704', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/704' WHERE [paper_id] = 704;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/705', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/705' WHERE [paper_id] = 705;
UPDATE dbo.[papers] SET [file_name] = N'MGT250_Introduction to Entrepreneurship_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/706', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/706' WHERE [paper_id] = 706;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/707', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/707' WHERE [paper_id] = 707;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/708', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/708' WHERE [paper_id] = 708;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/709', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/709' WHERE [paper_id] = 709;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/710', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/710' WHERE [paper_id] = 710;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/711', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/711' WHERE [paper_id] = 711;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/712', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/712' WHERE [paper_id] = 712;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/713', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/713' WHERE [paper_id] = 713;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_FA24_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/714', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/714' WHERE [paper_id] = 714;
UPDATE dbo.[papers] SET [file_name] = N'MGT403_Entrepreneurship_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/715', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/715' WHERE [paper_id] = 715;
UPDATE dbo.[papers] SET [file_name] = N'EEE231_Electronics I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/716', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/716' WHERE [paper_id] = 716;
UPDATE dbo.[papers] SET [file_name] = N'MTH467_Operations Research_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/717', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/717' WHERE [paper_id] = 717;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/718', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/718' WHERE [paper_id] = 718;
UPDATE dbo.[papers] SET [file_name] = N'CSE327_Software Re-Engineering_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/719', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/719' WHERE [paper_id] = 719;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/720', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/720' WHERE [paper_id] = 720;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/721', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/721' WHERE [paper_id] = 721;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/722', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/722' WHERE [paper_id] = 722;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/723', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/723' WHERE [paper_id] = 723;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/724', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/724' WHERE [paper_id] = 724;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/725', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/725' WHERE [paper_id] = 725;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/726', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/726' WHERE [paper_id] = 726;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/727', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/727' WHERE [paper_id] = 727;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/728', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/728' WHERE [paper_id] = 728;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/729', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/729' WHERE [paper_id] = 729;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/730', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/730' WHERE [paper_id] = 730;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/731', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/731' WHERE [paper_id] = 731;
UPDATE dbo.[papers] SET [file_name] = N'CSC334_Parallel and Distributed Computing_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/732', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/732' WHERE [paper_id] = 732;
UPDATE dbo.[papers] SET [file_name] = N'MGT535_Corporate Finance_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/733', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/733' WHERE [paper_id] = 733;
UPDATE dbo.[papers] SET [file_name] = N'ACC530_Issues in Financial Accounting_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/734', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/734' WHERE [paper_id] = 734;
UPDATE dbo.[papers] SET [file_name] = N'ACC530_Issues in Financial Accounting_FA24_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/735', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/735' WHERE [paper_id] = 735;
UPDATE dbo.[papers] SET [file_name] = N'MGT535_Corporate Finance_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/736', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/736' WHERE [paper_id] = 736;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/737', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/737' WHERE [paper_id] = 737;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/738', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/738' WHERE [paper_id] = 738;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/739', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/739' WHERE [paper_id] = 739;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/740', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/740' WHERE [paper_id] = 740;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/741', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/741' WHERE [paper_id] = 741;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/742', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/742' WHERE [paper_id] = 742;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/743', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/743' WHERE [paper_id] = 743;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/744', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/744' WHERE [paper_id] = 744;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/745', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/745' WHERE [paper_id] = 745;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/746', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/746' WHERE [paper_id] = 746;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/747', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/747' WHERE [paper_id] = 747;
UPDATE dbo.[papers] SET [file_name] = N'MTH467_Operations Research_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/748', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/748' WHERE [paper_id] = 748;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/749', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/749' WHERE [paper_id] = 749;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP23_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/750', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/750' WHERE [paper_id] = 750;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/751', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/751' WHERE [paper_id] = 751;
UPDATE dbo.[papers] SET [file_name] = N'MKT776_Marketing in Service Sector_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/752', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/752' WHERE [paper_id] = 752;
UPDATE dbo.[papers] SET [file_name] = N'MGT174_Business Data Analysis_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/753', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/753' WHERE [paper_id] = 753;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/754', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/754' WHERE [paper_id] = 754;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/755', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/755' WHERE [paper_id] = 755;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/756', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/756' WHERE [paper_id] = 756;
UPDATE dbo.[papers] SET [file_name] = N'ACC301_Intermediate Financial Accounting_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/757', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/757' WHERE [paper_id] = 757;
UPDATE dbo.[papers] SET [file_name] = N'MGT272_Advanced Mathematics for Business Analytics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/758', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/758' WHERE [paper_id] = 758;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/759', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/759' WHERE [paper_id] = 759;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/760', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/760' WHERE [paper_id] = 760;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/761', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/761' WHERE [paper_id] = 761;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/762', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/762' WHERE [paper_id] = 762;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/763', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/763' WHERE [paper_id] = 763;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/764', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/764' WHERE [paper_id] = 764;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/765', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/765' WHERE [paper_id] = 765;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/766', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/766' WHERE [paper_id] = 766;
UPDATE dbo.[papers] SET [file_name] = N'MGT785_Organizational Behavior and Leadership_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/767', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/767' WHERE [paper_id] = 767;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/768', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/768' WHERE [paper_id] = 768;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/769', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/769' WHERE [paper_id] = 769;
UPDATE dbo.[papers] SET [file_name] = N'PHY264_Mathematical Methods in Physics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/770', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/770' WHERE [paper_id] = 770;
UPDATE dbo.[papers] SET [file_name] = N'MTH114_Tools for Quantitative Reasoning_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/771', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/771' WHERE [paper_id] = 771;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/772', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/772' WHERE [paper_id] = 772;
UPDATE dbo.[papers] SET [file_name] = N'PHY226_Electromagnetic Theory I_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/773', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/773' WHERE [paper_id] = 773;
UPDATE dbo.[papers] SET [file_name] = N'CSC262_Artificial Intelligence Fundamentals_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/774', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/774' WHERE [paper_id] = 774;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/775', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/775' WHERE [paper_id] = 775;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/776', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/776' WHERE [paper_id] = 776;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/777', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/777' WHERE [paper_id] = 777;
UPDATE dbo.[papers] SET [file_name] = N'MGT250_Introduction to Entrepreneurship_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/778', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/778' WHERE [paper_id] = 778;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/779', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/779' WHERE [paper_id] = 779;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/780', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/780' WHERE [paper_id] = 780;
UPDATE dbo.[papers] SET [file_name] = N'ECO300_Engineering Economics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/781', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/781' WHERE [paper_id] = 781;
UPDATE dbo.[papers] SET [file_name] = N'CSC323_Principles of Operating Systems_SP25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/782', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/782' WHERE [paper_id] = 782;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/783', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/783' WHERE [paper_id] = 783;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/784', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/784' WHERE [paper_id] = 784;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/785', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/785' WHERE [paper_id] = 785;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_UNKNOWN_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/786', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/786' WHERE [paper_id] = 786;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP19_Final Term_Theory_Campus_Vehaari_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/788', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/788' WHERE [paper_id] = 788;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/789', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/789' WHERE [paper_id] = 789;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP19_1st Sessional_Theory_Campus_Vehaari_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/790', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/790' WHERE [paper_id] = 790;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP19_2nd Sessional_Theory_Campus_Vehaari_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/791', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/791' WHERE [paper_id] = 791;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA19_Final Term_Theory_Campus_Unknown_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/792', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/792' WHERE [paper_id] = 792;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA19_2nd Sessional_Theory_Campus_Unknown_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/793', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/793' WHERE [paper_id] = 793;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA21_Mid Term_Theory_Campus_Unknown_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/794', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/794' WHERE [paper_id] = 794;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_SP20_1st Sessional_Theory_Campus_Unknown_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/795', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/795' WHERE [paper_id] = 795;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_UNKNOWN_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/796', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/796' WHERE [paper_id] = 796;
UPDATE dbo.[papers] SET [file_name] = N'HUM121_Technical and Business Writing_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/797', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/797' WHERE [paper_id] = 797;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/798', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/798' WHERE [paper_id] = 798;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_UNKNOWN_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/799', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/799' WHERE [paper_id] = 799;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/800', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/800' WHERE [paper_id] = 800;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/801', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/801' WHERE [paper_id] = 801;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/802', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/802' WHERE [paper_id] = 802;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/803', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/803' WHERE [paper_id] = 803;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/804', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/804' WHERE [paper_id] = 804;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/805', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/805' WHERE [paper_id] = 805;
UPDATE dbo.[papers] SET [file_name] = N'CSC321_Microprocessor and Assembly Language_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/806', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/806' WHERE [paper_id] = 806;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP21_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/807', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/807' WHERE [paper_id] = 807;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP21_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/808', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/808' WHERE [paper_id] = 808;
UPDATE dbo.[papers] SET [file_name] = N'CSC365_HCI and Computer Graphics_FA21_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/809', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/809' WHERE [paper_id] = 809;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/810', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/810' WHERE [paper_id] = 810;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/811', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/811' WHERE [paper_id] = 811;
UPDATE dbo.[papers] SET [file_name] = N'CSE330_E-Commerce_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/812', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/812' WHERE [paper_id] = 812;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_FA16_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/813', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/813' WHERE [paper_id] = 813;
UPDATE dbo.[papers] SET [file_name] = N'CSC496_Data Warehousing and Data Mining_SP22_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/814', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/814' WHERE [paper_id] = 814;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/815', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/815' WHERE [paper_id] = 815;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/816', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/816' WHERE [paper_id] = 816;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/817', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/817' WHERE [paper_id] = 817;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/818', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/818' WHERE [paper_id] = 818;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA20_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/819', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/819' WHERE [paper_id] = 819;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/820', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/820' WHERE [paper_id] = 820;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/821', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/821' WHERE [paper_id] = 821;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/822', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/822' WHERE [paper_id] = 822;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/823', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/823' WHERE [paper_id] = 823;
UPDATE dbo.[papers] SET [file_name] = N'MTH343_Partial Differential Equations_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/824', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/824' WHERE [paper_id] = 824;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP18_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/825', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/825' WHERE [paper_id] = 825;
UPDATE dbo.[papers] SET [file_name] = N'CSC110_Professional Practices for IT_FA20_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/826', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/826' WHERE [paper_id] = 826;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA24_Final Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/827', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/827' WHERE [paper_id] = 827;
UPDATE dbo.[papers] SET [file_name] = N'MTH251_Set Topology_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/828', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/828' WHERE [paper_id] = 828;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP21_2nd Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/829', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/829' WHERE [paper_id] = 829;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_SP21_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/830', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/830' WHERE [paper_id] = 830;
UPDATE dbo.[papers] SET [file_name] = N'SED304_Design Patterns_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/831', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/831' WHERE [paper_id] = 831;
UPDATE dbo.[papers] SET [file_name] = N'CSC110_Professional Practices for IT_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/832', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/832' WHERE [paper_id] = 832;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/833', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/833' WHERE [paper_id] = 833;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/834', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/834' WHERE [paper_id] = 834;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_SP17_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/835', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/835' WHERE [paper_id] = 835;
UPDATE dbo.[papers] SET [file_name] = N'MGT538_Business Taxation_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/836', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/836' WHERE [paper_id] = 836;
UPDATE dbo.[papers] SET [file_name] = N'MGT330_Financial Management_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/837', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/837' WHERE [paper_id] = 837;
UPDATE dbo.[papers] SET [file_name] = N'MGT534_Credit Management_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/838', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/838' WHERE [paper_id] = 838;
UPDATE dbo.[papers] SET [file_name] = N'MTH282_Tensor Analysis_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/839', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/839' WHERE [paper_id] = 839;
UPDATE dbo.[papers] SET [file_name] = N'CSC244_Object Oriented Concepts and Programming_FA14_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/840', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/840' WHERE [paper_id] = 840;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_SP24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/841', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/841' WHERE [paper_id] = 841;
UPDATE dbo.[papers] SET [file_name] = N'CSC110_Professional Practices for IT_SP20_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/842', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/842' WHERE [paper_id] = 842;
UPDATE dbo.[papers] SET [file_name] = N'CSC496_Data Warehousing and Data Mining_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/843', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/843' WHERE [paper_id] = 843;
UPDATE dbo.[papers] SET [file_name] = N'CSE302_Software Quality Engineering_FA21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/844', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/844' WHERE [paper_id] = 844;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_SP21_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/845', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/845' WHERE [paper_id] = 845;
UPDATE dbo.[papers] SET [file_name] = N'EEE231_Electronics I_SP14_2nd Sessional_Theory_Campus_Attock_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/846', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/846' WHERE [paper_id] = 846;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP15_Final Term_Theory_Campus_Attock_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/847', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/847' WHERE [paper_id] = 847;
UPDATE dbo.[papers] SET [file_name] = N'HUM102_Report Writing Skills_SP14_2nd Sessional_Theory_Campus_Attock_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/848', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/848' WHERE [paper_id] = 848;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_FA14_1st Sessional_Theory_Campus_Attock_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/849', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/849' WHERE [paper_id] = 849;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA14_2nd Sessional_Theory_Campus_Attock_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/850', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/850' WHERE [paper_id] = 850;
UPDATE dbo.[papers] SET [file_name] = N'MGT301_Research Tools and Techniques_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/851', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/851' WHERE [paper_id] = 851;
UPDATE dbo.[papers] SET [file_name] = N'MGT513_New Product Development_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/852', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/852' WHERE [paper_id] = 852;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_SP24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/853', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/853' WHERE [paper_id] = 853;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/854', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/854' WHERE [paper_id] = 854;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Sahiwal_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/855', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/855' WHERE [paper_id] = 855;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/856', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/856' WHERE [paper_id] = 856;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/857', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/857' WHERE [paper_id] = 857;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_UNKNOWN_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/858', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/858' WHERE [paper_id] = 858;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/859', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/859' WHERE [paper_id] = 859;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_UNKNOWN_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/860', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/860' WHERE [paper_id] = 860;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_SP21_1st Sessional_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/861', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/861' WHERE [paper_id] = 861;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_UNKNOWN_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/862', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/862' WHERE [paper_id] = 862;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_UNKNOWN_1st Sessional_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/863', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/863' WHERE [paper_id] = 863;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/864', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/864' WHERE [paper_id] = 864;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/865', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/865' WHERE [paper_id] = 865;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/866', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/866' WHERE [paper_id] = 866;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_UNKNOWN_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/867', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/867' WHERE [paper_id] = 867;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_UNKNOWN_Final Term_Theory_Campus_Sahiwal_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/868', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/868' WHERE [paper_id] = 868;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/869', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/869' WHERE [paper_id] = 869;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/870', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/870' WHERE [paper_id] = 870;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA22_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/871', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/871' WHERE [paper_id] = 871;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/872', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/872' WHERE [paper_id] = 872;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/873', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/873' WHERE [paper_id] = 873;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/874', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/874' WHERE [paper_id] = 874;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/875', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/875' WHERE [paper_id] = 875;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA19_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/876', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/876' WHERE [paper_id] = 876;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/877', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/877' WHERE [paper_id] = 877;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/878', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/878' WHERE [paper_id] = 878;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/879', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/879' WHERE [paper_id] = 879;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/880', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/880' WHERE [paper_id] = 880;
UPDATE dbo.[papers] SET [file_name] = N'EEE440_Computer Architecture_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/881', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/881' WHERE [paper_id] = 881;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/882', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/882' WHERE [paper_id] = 882;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/883', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/883' WHERE [paper_id] = 883;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/884', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/884' WHERE [paper_id] = 884;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/885', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/885' WHERE [paper_id] = 885;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/886', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/886' WHERE [paper_id] = 886;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/887', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/887' WHERE [paper_id] = 887;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/888', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/888' WHERE [paper_id] = 888;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_FA23_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/889', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/889' WHERE [paper_id] = 889;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/890', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/890' WHERE [paper_id] = 890;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/891', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/891' WHERE [paper_id] = 891;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/892', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/892' WHERE [paper_id] = 892;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/893', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/893' WHERE [paper_id] = 893;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/894', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/894' WHERE [paper_id] = 894;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/895', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/895' WHERE [paper_id] = 895;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/896', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/896' WHERE [paper_id] = 896;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/897', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/897' WHERE [paper_id] = 897;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP22_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/898', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/898' WHERE [paper_id] = 898;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/899', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/899' WHERE [paper_id] = 899;
UPDATE dbo.[papers] SET [file_name] = N'CSC110_Professional Practices for IT_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/900', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/900' WHERE [paper_id] = 900;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/901', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/901' WHERE [paper_id] = 901;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/902', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/902' WHERE [paper_id] = 902;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/903', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/903' WHERE [paper_id] = 903;
UPDATE dbo.[papers] SET [file_name] = N'MGT100_Introduction to Business_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/904', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/904' WHERE [paper_id] = 904;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/905', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/905' WHERE [paper_id] = 905;
UPDATE dbo.[papers] SET [file_name] = N'MGT100_Introduction to Business_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/906', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/906' WHERE [paper_id] = 906;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_FA22_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/907', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/907' WHERE [paper_id] = 907;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/908', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/908' WHERE [paper_id] = 908;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/909', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/909' WHERE [paper_id] = 909;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/910', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/910' WHERE [paper_id] = 910;
UPDATE dbo.[papers] SET [file_name] = N'HUM100_English Comprehension and Composition_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/911', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/911' WHERE [paper_id] = 911;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/913', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/913' WHERE [paper_id] = 913;
UPDATE dbo.[papers] SET [file_name] = N'MGT101_Introduction to Management_SP23_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/914', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/914' WHERE [paper_id] = 914;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/915', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/915' WHERE [paper_id] = 915;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/916', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/916' WHERE [paper_id] = 916;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/917', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/917' WHERE [paper_id] = 917;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/918', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/918' WHERE [paper_id] = 918;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/919', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/919' WHERE [paper_id] = 919;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_FA22_Final Term_Theory_Campus_Sahiwal_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/920', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/920' WHERE [paper_id] = 920;
UPDATE dbo.[papers] SET [file_name] = N'CSC392_Software Design Methodologies_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/921', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/921' WHERE [paper_id] = 921;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/922', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/922' WHERE [paper_id] = 922;
UPDATE dbo.[papers] SET [file_name] = N'CSC339_Data Communication and Computer Networks_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/923', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/923' WHERE [paper_id] = 923;
UPDATE dbo.[papers] SET [file_name] = N'EEE440_Computer Architecture_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/924', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/924' WHERE [paper_id] = 924;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/925', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/925' WHERE [paper_id] = 925;
UPDATE dbo.[papers] SET [file_name] = N'CSC321_Microprocessor and Assembly Language_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/926', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/926' WHERE [paper_id] = 926;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA22_Final Term_Theory_Campus_Sahiwal_Var_04.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/927', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/927' WHERE [paper_id] = 927;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/928', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/928' WHERE [paper_id] = 928;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/929', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/929' WHERE [paper_id] = 929;
UPDATE dbo.[papers] SET [file_name] = N'CSC475_Numerical Computing_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/930', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/930' WHERE [paper_id] = 930;
UPDATE dbo.[papers] SET [file_name] = N'MTH375_Numerical Computation_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/931', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/931' WHERE [paper_id] = 931;
UPDATE dbo.[papers] SET [file_name] = N'CSC495_Game Development_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/933', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/933' WHERE [paper_id] = 933;
UPDATE dbo.[papers] SET [file_name] = N'CSC321_Microprocessor and Assembly Language_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/934', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/934' WHERE [paper_id] = 934;
UPDATE dbo.[papers] SET [file_name] = N'CSE356_Formal Methods_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/935', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/935' WHERE [paper_id] = 935;
UPDATE dbo.[papers] SET [file_name] = N'CSE494_Software Project Management_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/936', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/936' WHERE [paper_id] = 936;
UPDATE dbo.[papers] SET [file_name] = N'CSC392_Software Design Methodologies_SP22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/937', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/937' WHERE [paper_id] = 937;
UPDATE dbo.[papers] SET [file_name] = N'CSE303_Software Design and Architecture_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/938', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/938' WHERE [paper_id] = 938;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/939', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/939' WHERE [paper_id] = 939;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/940', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/940' WHERE [paper_id] = 940;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/941', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/941' WHERE [paper_id] = 941;
UPDATE dbo.[papers] SET [file_name] = N'FSN123_Food Analysis_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/942', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/942' WHERE [paper_id] = 942;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA21_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/943', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/943' WHERE [paper_id] = 943;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/944', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/944' WHERE [paper_id] = 944;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_FA19_2nd Sessional_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/945', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/945' WHERE [paper_id] = 945;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_FA19_1st Sessional_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/946', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/946' WHERE [paper_id] = 946;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_FA19_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/947', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/947' WHERE [paper_id] = 947;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/948', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/948' WHERE [paper_id] = 948;
UPDATE dbo.[papers] SET [file_name] = N'FSN365_Nutritional Counselling_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/949', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/949' WHERE [paper_id] = 949;
UPDATE dbo.[papers] SET [file_name] = N'FSN122_Principles of Human Nutrition_FA22_Mid Term_Theory_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/950', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/950' WHERE [paper_id] = 950;
UPDATE dbo.[papers] SET [file_name] = N'FSN242_Processing of Fruits and Vegetables_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/951', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/951' WHERE [paper_id] = 951;
UPDATE dbo.[papers] SET [file_name] = N'FSN363_Sea Food Resources and Processing_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/952', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/952' WHERE [paper_id] = 952;
UPDATE dbo.[papers] SET [file_name] = N'FSN111_Introduction to Food Science and Nutrition_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/953', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/953' WHERE [paper_id] = 953;
UPDATE dbo.[papers] SET [file_name] = N'FSN112_Introduction to Food Chemistry_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/954', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/954' WHERE [paper_id] = 954;
UPDATE dbo.[papers] SET [file_name] = N'FSN364_Minerals and Vitamins_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/955', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/955' WHERE [paper_id] = 955;
UPDATE dbo.[papers] SET [file_name] = N'FSN472_Food Fermentation and Biotechnology_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/956', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/956' WHERE [paper_id] = 956;
UPDATE dbo.[papers] SET [file_name] = N'FSN241_Confectionery and Snack Foods_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/957', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/957' WHERE [paper_id] = 957;
UPDATE dbo.[papers] SET [file_name] = N'FSN233_Techniques in Food Processing & Preservation_FA22_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/958', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/958' WHERE [paper_id] = 958;
UPDATE dbo.[papers] SET [file_name] = N'FSN122_Principles of Human Nutrition_SP22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/959', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/959' WHERE [paper_id] = 959;
UPDATE dbo.[papers] SET [file_name] = N'FSN364_Minerals and Vitamins_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/960', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/960' WHERE [paper_id] = 960;
UPDATE dbo.[papers] SET [file_name] = N'FSN472_Food Fermentation and Biotechnology_UNKNOWN_Mid Term_Lab_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/961', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/961' WHERE [paper_id] = 961;
UPDATE dbo.[papers] SET [file_name] = N'FSN472_Food Fermentation and Biotechnology_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/962', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/962' WHERE [paper_id] = 962;
UPDATE dbo.[papers] SET [file_name] = N'FSN354_Nutritional Quality Management_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/963', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/963' WHERE [paper_id] = 963;
UPDATE dbo.[papers] SET [file_name] = N'FSN472_Food Fermentation and Biotechnology_FA22_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/964', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/964' WHERE [paper_id] = 964;
UPDATE dbo.[papers] SET [file_name] = N'FSN233_Techniques in Food Processing & Preservation_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/965', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/965' WHERE [paper_id] = 965;
UPDATE dbo.[papers] SET [file_name] = N'FSN121_Food Safety and Security_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/966', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/966' WHERE [paper_id] = 966;
UPDATE dbo.[papers] SET [file_name] = N'MTH100_Mathematics I_FA21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/967', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/967' WHERE [paper_id] = 967;
UPDATE dbo.[papers] SET [file_name] = N'MTH100_Mathematics I_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/968', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/968' WHERE [paper_id] = 968;
UPDATE dbo.[papers] SET [file_name] = N'FSN111_Introduction to Food Science and Nutrition_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/969', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/969' WHERE [paper_id] = 969;
UPDATE dbo.[papers] SET [file_name] = N'FSN361_Community Nutrition_FA22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/970', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/970' WHERE [paper_id] = 970;
UPDATE dbo.[papers] SET [file_name] = N'MTH100_Mathematics I_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/971', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/971' WHERE [paper_id] = 971;
UPDATE dbo.[papers] SET [file_name] = N'FSN355_Nutritional Requirements at Different Ages_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/972', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/972' WHERE [paper_id] = 972;
UPDATE dbo.[papers] SET [file_name] = N'BSC302_Fundamentals of Biotechnology_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/973', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/973' WHERE [paper_id] = 973;
UPDATE dbo.[papers] SET [file_name] = N'FSN232_Cereal Science_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/974', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/974' WHERE [paper_id] = 974;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/975', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/975' WHERE [paper_id] = 975;
UPDATE dbo.[papers] SET [file_name] = N'FSN366_Global Food Issues_FA22_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/976', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/976' WHERE [paper_id] = 976;
UPDATE dbo.[papers] SET [file_name] = N'FSN111_Introduction to Food Science and Nutrition_FA22_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/977', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/977' WHERE [paper_id] = 977;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/978', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/978' WHERE [paper_id] = 978;
UPDATE dbo.[papers] SET [file_name] = N'FSN122_Principles of Human Nutrition_SP22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/979', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/979' WHERE [paper_id] = 979;
UPDATE dbo.[papers] SET [file_name] = N'FSN233_Techniques in Food Processing & Preservation_FA22_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/980', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/980' WHERE [paper_id] = 980;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/981', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/981' WHERE [paper_id] = 981;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/982', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/982' WHERE [paper_id] = 982;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/983', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/983' WHERE [paper_id] = 983;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA23_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/984', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/984' WHERE [paper_id] = 984;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/985', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/985' WHERE [paper_id] = 985;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/987', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/987' WHERE [paper_id] = 987;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/988', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/988' WHERE [paper_id] = 988;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/989', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/989' WHERE [paper_id] = 989;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/990', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/990' WHERE [paper_id] = 990;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_UNKNOWN_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/991', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/991' WHERE [paper_id] = 991;
UPDATE dbo.[papers] SET [file_name] = N'CSC331_Digital Image Processing_UNKNOWN_Mid Term_Theory_Campus_Wah_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/992', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/992' WHERE [paper_id] = 992;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/993', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/993' WHERE [paper_id] = 993;
UPDATE dbo.[papers] SET [file_name] = N'CSE331_Software Engineering Economics_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/994', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/994' WHERE [paper_id] = 994;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/995', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/995' WHERE [paper_id] = 995;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/996', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/996' WHERE [paper_id] = 996;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/997', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/997' WHERE [paper_id] = 997;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP22_Mid Term_Theory_Campus_Wah_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/998', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/998' WHERE [paper_id] = 998;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/999', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/999' WHERE [paper_id] = 999;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1000', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1000' WHERE [paper_id] = 1000;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1001', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1001' WHERE [paper_id] = 1001;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1002', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1002' WHERE [paper_id] = 1002;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1003', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1003' WHERE [paper_id] = 1003;
UPDATE dbo.[papers] SET [file_name] = N'HUM120_Expository Writing_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1004', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1004' WHERE [paper_id] = 1004;
UPDATE dbo.[papers] SET [file_name] = N'MTH092_Pre-Calculus II_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1005', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1005' WHERE [paper_id] = 1005;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1006', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1006' WHERE [paper_id] = 1006;
UPDATE dbo.[papers] SET [file_name] = N'CSE304_Object Oriented Software Engineering_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1007', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1007' WHERE [paper_id] = 1007;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP21_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1008', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1008' WHERE [paper_id] = 1008;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1009', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1009' WHERE [paper_id] = 1009;
UPDATE dbo.[papers] SET [file_name] = N'CSC371_Database Systems I_FA21_Final Term_Lab_Campus_Wah_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1010', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1010' WHERE [paper_id] = 1010;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP22_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1011', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1011' WHERE [paper_id] = 1011;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1012', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1012' WHERE [paper_id] = 1012;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1013', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1013' WHERE [paper_id] = 1013;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1014', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1014' WHERE [paper_id] = 1014;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA21_Mid Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1015', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1015' WHERE [paper_id] = 1015;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1016', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1016' WHERE [paper_id] = 1016;
UPDATE dbo.[papers] SET [file_name] = N'CSC455_Computer Vision_SP22_Final Term_Theory_Campus_Wah_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1017', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1017' WHERE [paper_id] = 1017;
UPDATE dbo.[papers] SET [file_name] = N'MEE120_Thermodynamics I_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1018', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1018' WHERE [paper_id] = 1018;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1019', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1019' WHERE [paper_id] = 1019;
UPDATE dbo.[papers] SET [file_name] = N'HUM111_Pakistan Studies_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1020', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1020' WHERE [paper_id] = 1020;
UPDATE dbo.[papers] SET [file_name] = N'CEE203_Elementary Fluid Mechanics_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1021', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1021' WHERE [paper_id] = 1021;
UPDATE dbo.[papers] SET [file_name] = N'HUM103_Communication Skills_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1022', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1022' WHERE [paper_id] = 1022;
UPDATE dbo.[papers] SET [file_name] = N'PHY121_Applied Physics for Engineers_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1023', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1023' WHERE [paper_id] = 1023;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1024', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1024' WHERE [paper_id] = 1024;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_FA21_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1025', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1025' WHERE [paper_id] = 1025;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1026', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1026' WHERE [paper_id] = 1026;
UPDATE dbo.[papers] SET [file_name] = N'CSE291_Introduction to Software Engineering_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1027', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1027' WHERE [paper_id] = 1027;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_SP22_Final Term_Theory_Campus_Wah_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1028', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1028' WHERE [paper_id] = 1028;
UPDATE dbo.[papers] SET [file_name] = N'CSE291_Introduction to Software Engineering_SP22_Final Term_Theory_Campus_Wah_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1029', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1029' WHERE [paper_id] = 1029;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1030', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1030' WHERE [paper_id] = 1030;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1031', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1031' WHERE [paper_id] = 1031;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_SP25_Final Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1032', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1032' WHERE [paper_id] = 1032;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1033', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1033' WHERE [paper_id] = 1033;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1034', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1034' WHERE [paper_id] = 1034;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA25_Mid Term_Lab_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1035', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1035' WHERE [paper_id] = 1035;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Lab_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1036', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1036' WHERE [paper_id] = 1036;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1037', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1037' WHERE [paper_id] = 1037;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1038', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1038' WHERE [paper_id] = 1038;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1039', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1039' WHERE [paper_id] = 1039;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA23_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1040', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1040' WHERE [paper_id] = 1040;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1041', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1041' WHERE [paper_id] = 1041;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP25_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1042', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1042' WHERE [paper_id] = 1042;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA24_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1043', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1043' WHERE [paper_id] = 1043;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1044', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1044' WHERE [paper_id] = 1044;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1045', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1045' WHERE [paper_id] = 1045;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA25_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1046', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1046' WHERE [paper_id] = 1046;
UPDATE dbo.[papers] SET [file_name] = N'MTH092_Pre-Calculus II_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1047', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1047' WHERE [paper_id] = 1047;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Sahiwal_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1048', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1048' WHERE [paper_id] = 1048;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1049', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1049' WHERE [paper_id] = 1049;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1050', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1050' WHERE [paper_id] = 1050;
UPDATE dbo.[papers] SET [file_name] = N'MTH211_Discrete Mathematics_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1051', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1051' WHERE [paper_id] = 1051;
UPDATE dbo.[papers] SET [file_name] = N'CSC356_Human Computer Interaction_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1052', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1052' WHERE [paper_id] = 1052;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1053', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1053' WHERE [paper_id] = 1053;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1054', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1054' WHERE [paper_id] = 1054;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1055', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1055' WHERE [paper_id] = 1055;
UPDATE dbo.[papers] SET [file_name] = N'MTH242_Differential Equations_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1056', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1056' WHERE [paper_id] = 1056;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1057', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1057' WHERE [paper_id] = 1057;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1058', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1058' WHERE [paper_id] = 1058;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1059', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1059' WHERE [paper_id] = 1059;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1060', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1060' WHERE [paper_id] = 1060;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1061', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1061' WHERE [paper_id] = 1061;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1062', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1062' WHERE [paper_id] = 1062;
UPDATE dbo.[papers] SET [file_name] = N'MTH103_Exploring Quantitative Skills_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1063', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1063' WHERE [paper_id] = 1063;
UPDATE dbo.[papers] SET [file_name] = N'MTH103_Exploring Quantitative Skills_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1064', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1064' WHERE [paper_id] = 1064;
UPDATE dbo.[papers] SET [file_name] = N'HUM120_Expository Writing_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1065', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1065' WHERE [paper_id] = 1065;
UPDATE dbo.[papers] SET [file_name] = N'STA242_Mathematical Tools for Statistics_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1066', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1066' WHERE [paper_id] = 1066;
UPDATE dbo.[papers] SET [file_name] = N'STA322_Probability and Probability Distribution_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1067', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1067' WHERE [paper_id] = 1067;
UPDATE dbo.[papers] SET [file_name] = N'STA351_Computing Statistics I_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1068', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1068' WHERE [paper_id] = 1068;
UPDATE dbo.[papers] SET [file_name] = N'MTH264_Statistical Inference_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1069', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1069' WHERE [paper_id] = 1069;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Final Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1070', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1070' WHERE [paper_id] = 1070;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1071', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1071' WHERE [paper_id] = 1071;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1072', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1072' WHERE [paper_id] = 1072;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1073', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1073' WHERE [paper_id] = 1073;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1074', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1074' WHERE [paper_id] = 1074;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1075', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1075' WHERE [paper_id] = 1075;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1076', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1076' WHERE [paper_id] = 1076;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1077', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1077' WHERE [paper_id] = 1077;
UPDATE dbo.[papers] SET [file_name] = N'CSC336_Web Technologies_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1078', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1078' WHERE [paper_id] = 1078;
UPDATE dbo.[papers] SET [file_name] = N'HUM431_German_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1079', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1079' WHERE [paper_id] = 1079;
UPDATE dbo.[papers] SET [file_name] = N'CSC543_Formal Methods and Semantics_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1080', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1080' WHERE [paper_id] = 1080;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP25_Final Term_Theory_Campus_Islamabad_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1081', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1081' WHERE [paper_id] = 1081;
UPDATE dbo.[papers] SET [file_name] = N'MTH231_Linear Algebra_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1082', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1082' WHERE [paper_id] = 1082;
UPDATE dbo.[papers] SET [file_name] = N'MGT362_Production and Operations Management_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1083', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1083' WHERE [paper_id] = 1083;
UPDATE dbo.[papers] SET [file_name] = N'MGT173_Programming Language for Business Analytics_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1084', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1084' WHERE [paper_id] = 1084;
UPDATE dbo.[papers] SET [file_name] = N'MTH101_Calculus I_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1085', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1085' WHERE [paper_id] = 1085;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1086', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1086' WHERE [paper_id] = 1086;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1087', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1087' WHERE [paper_id] = 1087;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1088', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1088' WHERE [paper_id] = 1088;
UPDATE dbo.[papers] SET [file_name] = N'MTH104_Calculus and Analytic Geometry_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1089', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1089' WHERE [paper_id] = 1089;
UPDATE dbo.[papers] SET [file_name] = N'PHM101_Pharmaceutical Chemistry I_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1090', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1090' WHERE [paper_id] = 1090;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA24_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1091', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1091' WHERE [paper_id] = 1091;
UPDATE dbo.[papers] SET [file_name] = N'CSC102_Discrete Structures_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1092', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1092' WHERE [paper_id] = 1092;
UPDATE dbo.[papers] SET [file_name] = N'MGT240_Statistics for Business Analytics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1093', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1093' WHERE [paper_id] = 1093;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1094', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1094' WHERE [paper_id] = 1094;
UPDATE dbo.[papers] SET [file_name] = N'HUM121_Technical and Business Writing_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1095', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1095' WHERE [paper_id] = 1095;
UPDATE dbo.[papers] SET [file_name] = N'HUM100_English Comprehension and Composition_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1097', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1097' WHERE [paper_id] = 1097;
UPDATE dbo.[papers] SET [file_name] = N'MTH241_Ordinary Differential Equations_SP24_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1098', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1098' WHERE [paper_id] = 1098;
UPDATE dbo.[papers] SET [file_name] = N'EEE261_Electromagnetic Theory_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1099', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1099' WHERE [paper_id] = 1099;
UPDATE dbo.[papers] SET [file_name] = N'EEE382_Power Generation_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1100', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1100' WHERE [paper_id] = 1100;
UPDATE dbo.[papers] SET [file_name] = N'HUM113_Ideology and Constitution of Pakistan_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1101', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1101' WHERE [paper_id] = 1101;
UPDATE dbo.[papers] SET [file_name] = N'CSC262_Artificial Intelligence Fundamentals_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1102', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1102' WHERE [paper_id] = 1102;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1103', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1103' WHERE [paper_id] = 1103;
UPDATE dbo.[papers] SET [file_name] = N'CSC334_Parallel and Distributed Computing_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1104', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1104' WHERE [paper_id] = 1104;
UPDATE dbo.[papers] SET [file_name] = N'MGT173_Programming Language for Business Analytics_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1105', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1105' WHERE [paper_id] = 1105;
UPDATE dbo.[papers] SET [file_name] = N'MTH467_Operations Research_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1106', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1106' WHERE [paper_id] = 1106;
UPDATE dbo.[papers] SET [file_name] = N'MGT171_Computing Technologies for Business_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1107', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1107' WHERE [paper_id] = 1107;
UPDATE dbo.[papers] SET [file_name] = N'MTH264_Statistical Inference_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1108', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1108' WHERE [paper_id] = 1108;
UPDATE dbo.[papers] SET [file_name] = N'MGT231_Cost Accounting_FA24_Mid Term_Theory_Campus_Lahore_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1109', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1109' WHERE [paper_id] = 1109;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1110', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1110' WHERE [paper_id] = 1110;
UPDATE dbo.[papers] SET [file_name] = N'HUM122_Fundamentals of Psychology_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1111', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1111' WHERE [paper_id] = 1111;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1112', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1112' WHERE [paper_id] = 1112;
UPDATE dbo.[papers] SET [file_name] = N'MTH092_Pre-Calculus II_FA25_Mid Term_Theory_Campus_Lahore_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1113', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1113' WHERE [paper_id] = 1113;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1114', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1114' WHERE [paper_id] = 1114;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1115', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1115' WHERE [paper_id] = 1115;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP23_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1116', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1116' WHERE [paper_id] = 1116;
UPDATE dbo.[papers] SET [file_name] = N'CSC322_Operating Systems_SP23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1117', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1117' WHERE [paper_id] = 1117;
UPDATE dbo.[papers] SET [file_name] = N'CSC354_Machine Learning_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1118', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1118' WHERE [paper_id] = 1118;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA19_2nd Sessional_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1119', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1119' WHERE [paper_id] = 1119;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1120', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1120' WHERE [paper_id] = 1120;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1121', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1121' WHERE [paper_id] = 1121;
UPDATE dbo.[papers] SET [file_name] = N'CSC312_Theory of Automata_SP21_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1122', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1122' WHERE [paper_id] = 1122;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_FA20_2nd Sessional_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1123', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1123' WHERE [paper_id] = 1123;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1124', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1124' WHERE [paper_id] = 1124;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1125', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1125' WHERE [paper_id] = 1125;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_SP24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1126', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1126' WHERE [paper_id] = 1126;
UPDATE dbo.[papers] SET [file_name] = N'HUM220_Introduction to Psychology_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1127', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1127' WHERE [paper_id] = 1127;
UPDATE dbo.[papers] SET [file_name] = N'CSC462_Artificial Intelligence_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1128', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1128' WHERE [paper_id] = 1128;
UPDATE dbo.[papers] SET [file_name] = N'MTH091_Pre-Calculus I_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1129', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1129' WHERE [paper_id] = 1129;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA22_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1138', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1138' WHERE [paper_id] = 1138;
UPDATE dbo.[papers] SET [file_name] = N'EEE241_Digital Logic Design_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1139', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1139' WHERE [paper_id] = 1139;
UPDATE dbo.[papers] SET [file_name] = N'CSC316_Advance Database Systems_SP25_Mid Term_Theory_Campus_Islamabad_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1140', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1140' WHERE [paper_id] = 1140;
UPDATE dbo.[papers] SET [file_name] = N'CSC316_Advance Database Systems_UNKNOWN_Final Term_Theory_Campus_Islamabad_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1141', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1141' WHERE [paper_id] = 1141;
UPDATE dbo.[papers] SET [file_name] = N'CSC316_Advance Database Systems_UNKNOWN_Final Term_Theory_Campus_Islamabad_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1142', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1142' WHERE [paper_id] = 1142;
UPDATE dbo.[papers] SET [file_name] = N'CSC316_Advance Database Systems_UNKNOWN_Final Term_Theory_Campus_Islamabad_Var_03.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1143', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1143' WHERE [paper_id] = 1143;
UPDATE dbo.[papers] SET [file_name] = N'CSC432_Information Security_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1144', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1144' WHERE [paper_id] = 1144;
UPDATE dbo.[papers] SET [file_name] = N'CSC441_Compiler Construction_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1145', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1145' WHERE [paper_id] = 1145;
UPDATE dbo.[papers] SET [file_name] = N'MGT350_Human Resource Management_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1146', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1146' WHERE [paper_id] = 1146;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1147', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1147' WHERE [paper_id] = 1147;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_Mid Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1148', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1148' WHERE [paper_id] = 1148;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1149', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1149' WHERE [paper_id] = 1149;
UPDATE dbo.[papers] SET [file_name] = N'HUM112_Islamic Studies_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1150', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1150' WHERE [paper_id] = 1150;
UPDATE dbo.[papers] SET [file_name] = N'MGT461_Project Management_FA20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1151', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1151' WHERE [paper_id] = 1151;
UPDATE dbo.[papers] SET [file_name] = N'MGT461_Project Management_SP20_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1152', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1152' WHERE [paper_id] = 1152;
UPDATE dbo.[papers] SET [file_name] = N'PHY124_Applied Physics_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1153', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1153' WHERE [paper_id] = 1153;
UPDATE dbo.[papers] SET [file_name] = N'CSC275_Computer Networks_SP25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1154', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1154' WHERE [paper_id] = 1154;
UPDATE dbo.[papers] SET [file_name] = N'MGT131_Financial Accounting_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1155', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1155' WHERE [paper_id] = 1155;
UPDATE dbo.[papers] SET [file_name] = N'HUM122_Fundamentals of Psychology_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1156', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1156' WHERE [paper_id] = 1156;
UPDATE dbo.[papers] SET [file_name] = N'CSC270_Database Systems_FA25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1157', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1157' WHERE [paper_id] = 1157;
UPDATE dbo.[papers] SET [file_name] = N'MTH262_Statistics and Probability Theory_FA25_Mid Term_Theory_Campus_Sahiwal_Var_02.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1158', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1158' WHERE [paper_id] = 1158;
UPDATE dbo.[papers] SET [file_name] = N'HUM113_Ideology and Constitution of Pakistan_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1159', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1159' WHERE [paper_id] = 1159;
UPDATE dbo.[papers] SET [file_name] = N'BIO100_Fundamentals of Biology_SP24_Mid Term_Theory_Campus_Islamabad_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1160', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1160' WHERE [paper_id] = 1160;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_SP25_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1161', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1161' WHERE [paper_id] = 1161;
UPDATE dbo.[papers] SET [file_name] = N'CSC262_Artificial Intelligence Fundamentals_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1162', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1162' WHERE [paper_id] = 1162;
UPDATE dbo.[papers] SET [file_name] = N'CSC262_Artificial Intelligence Fundamentals_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1163', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1163' WHERE [paper_id] = 1163;
UPDATE dbo.[papers] SET [file_name] = N'MTH251_Set Topology_UNKNOWN_Final Term_Theory_Campus_Unknown_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1164', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1164' WHERE [paper_id] = 1164;
UPDATE dbo.[papers] SET [file_name] = N'HUM120_Expository Writing_FA25_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1165', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1165' WHERE [paper_id] = 1165;
UPDATE dbo.[papers] SET [file_name] = N'CSC210_Professional Practices_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1166', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1166' WHERE [paper_id] = 1166;
UPDATE dbo.[papers] SET [file_name] = N'MTH102_Calculus II_SP21_1st Sessional_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1167', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1167' WHERE [paper_id] = 1167;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_FA24_Final Term_Lab_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1168', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1168' WHERE [paper_id] = 1168;
UPDATE dbo.[papers] SET [file_name] = N'MGT240_Statistics for Business Analytics_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1169', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1169' WHERE [paper_id] = 1169;
UPDATE dbo.[papers] SET [file_name] = N'MGT272_Advanced Mathematics for Business Analytics_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1170', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1170' WHERE [paper_id] = 1170;
UPDATE dbo.[papers] SET [file_name] = N'CSC303_Mobile Application Development_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1171', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1171' WHERE [paper_id] = 1171;
UPDATE dbo.[papers] SET [file_name] = N'CSC325_Computer Organization and Assembly Language_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1172', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1172' WHERE [paper_id] = 1172;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_FA23_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1173', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1173' WHERE [paper_id] = 1173;
UPDATE dbo.[papers] SET [file_name] = N'MTH105_Multivariable Calculus_SP24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1174', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1174' WHERE [paper_id] = 1174;
UPDATE dbo.[papers] SET [file_name] = N'HUM120_Expository Writing_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1175', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1175' WHERE [paper_id] = 1175;
UPDATE dbo.[papers] SET [file_name] = N'HUM113_Ideology and Constitution of Pakistan_Mid Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1176', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1176' WHERE [paper_id] = 1176;
UPDATE dbo.[papers] SET [file_name] = N'MGT174_Business Data Analysis_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1177', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1177' WHERE [paper_id] = 1177;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_FA24_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1178', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1178' WHERE [paper_id] = 1178;
UPDATE dbo.[papers] SET [file_name] = N'MGT162_Quantitative Analysis for Management II_FA20_Final Term_Theory_Campus_Islamabad_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1179', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1179' WHERE [paper_id] = 1179;
UPDATE dbo.[papers] SET [file_name] = N'HUM113_Ideology and Constitution of Pakistan_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1180', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1180' WHERE [paper_id] = 1180;
UPDATE dbo.[papers] SET [file_name] = N'EEE240_Fundamentals of Digital Logic Design_SP17_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1181', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1181' WHERE [paper_id] = 1181;
UPDATE dbo.[papers] SET [file_name] = N'CSC241_Object Oriented Programming_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1182', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1182' WHERE [paper_id] = 1182;
UPDATE dbo.[papers] SET [file_name] = N'MTH324_Complex Analysis_SP22_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1183', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1183' WHERE [paper_id] = 1183;
UPDATE dbo.[papers] SET [file_name] = N'CSC291_Software Engineering Concepts_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1184', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1184' WHERE [paper_id] = 1184;
UPDATE dbo.[papers] SET [file_name] = N'HUM208_Civics and Community Engagement_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1185', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1185' WHERE [paper_id] = 1185;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1186', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1186' WHERE [paper_id] = 1186;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_SP25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1189', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1189' WHERE [paper_id] = 1189;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1190', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1190' WHERE [paper_id] = 1190;
UPDATE dbo.[papers] SET [file_name] = N'HUM104_Functional English_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1191', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1191' WHERE [paper_id] = 1191;
UPDATE dbo.[papers] SET [file_name] = N'CSC211_Data Structures and Algorithms_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1192', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1192' WHERE [paper_id] = 1192;
UPDATE dbo.[papers] SET [file_name] = N'HUM130_Fundamentals of Sociology_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1193', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1193' WHERE [paper_id] = 1193;
UPDATE dbo.[papers] SET [file_name] = N'HUM130_Fundamentals of Sociology_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1194', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1194' WHERE [paper_id] = 1194;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA24_Mid Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1195', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1195' WHERE [paper_id] = 1195;
UPDATE dbo.[papers] SET [file_name] = N'CSC301_Design and Analysis of Algorithm_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1196', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1196' WHERE [paper_id] = 1196;
UPDATE dbo.[papers] SET [file_name] = N'CSC262_Artificial Intelligence Fundamentals_FA25_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1197', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1197' WHERE [paper_id] = 1197;
UPDATE dbo.[papers] SET [file_name] = N'CSC103_Programming Fundamentals_FA24_Final Term_Theory_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1198', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1198' WHERE [paper_id] = 1198;
UPDATE dbo.[papers] SET [file_name] = N'CSC101_Applications of Information and Communication Technologies_SP25_Final Term_Lab_Campus_Sahiwal_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1199', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1199' WHERE [paper_id] = 1199;
UPDATE dbo.[papers] SET [file_name] = N'MTH321_Real Analysis I_SP25_Final Term_Theory_Campus_Lahore_Var_01.pdf', [view_url] = N'https://0xghost-cui.vercel.app/api/view/1200', [download_url] = N'https://0xghost-cui.vercel.app/api/download-paper/1200' WHERE [paper_id] = 1200;
GO

-- Populate self-referencing foreign keys
-- courses.prerequisite_course_id (16 rows)
UPDATE dbo.[courses] SET [prerequisite_course_id] = 1 WHERE [course_id] = 2;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 16 WHERE [course_id] = 19;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 16 WHERE [course_id] = 20;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 20 WHERE [course_id] = 25;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 19 WHERE [course_id] = 26;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 19 WHERE [course_id] = 31;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 23 WHERE [course_id] = 36;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 25 WHERE [course_id] = 41;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 23 WHERE [course_id] = 44;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 26 WHERE [course_id] = 51;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 20 WHERE [course_id] = 58;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 58 WHERE [course_id] = 60;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 71 WHERE [course_id] = 72;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 71 WHERE [course_id] = 76;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 188 WHERE [course_id] = 196;
UPDATE dbo.[courses] SET [prerequisite_course_id] = 188 WHERE [course_id] = 198;
GO

-- instructors.supervisor_id (432 rows)
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 9;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 10;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 11;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 12;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 13;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 14;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 15;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 16;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 18;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 19;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 20;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 22;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 23;
UPDATE dbo.[instructors] SET [supervisor_id] = 6 WHERE [instructor_id] = 25;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 26;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 27;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 28;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 29;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 30;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 31;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 33;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 34;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 35;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 36;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 37;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 38;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 40;
UPDATE dbo.[instructors] SET [supervisor_id] = 7 WHERE [instructor_id] = 41;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 43;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 44;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 45;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 46;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 47;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 48;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 49;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 50;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 51;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 52;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 53;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 54;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 55;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 56;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 57;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 58;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 59;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 60;
UPDATE dbo.[instructors] SET [supervisor_id] = 24 WHERE [instructor_id] = 61;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 62;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 63;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 64;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 65;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 66;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 67;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 68;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 69;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 70;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 71;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 72;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 73;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 74;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 75;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 76;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 77;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 78;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 79;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 80;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 81;
UPDATE dbo.[instructors] SET [supervisor_id] = 24 WHERE [instructor_id] = 82;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 83;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 84;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 85;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 86;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 87;
UPDATE dbo.[instructors] SET [supervisor_id] = 6 WHERE [instructor_id] = 88;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 89;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 90;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 91;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 92;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 93;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 94;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 95;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 96;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 97;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 98;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 99;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 100;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 101;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 102;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 103;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 104;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 105;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 106;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 107;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 108;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 109;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 110;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 111;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 112;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 113;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 114;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 115;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 116;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 117;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 118;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 119;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 120;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 121;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 122;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 123;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 124;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 125;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 126;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 127;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 128;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 129;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 130;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 131;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 132;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 133;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 134;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 135;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 136;
UPDATE dbo.[instructors] SET [supervisor_id] = 6 WHERE [instructor_id] = 137;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 138;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 140;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 141;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 142;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 143;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 144;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 145;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 146;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 147;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 148;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 149;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 150;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 151;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 152;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 153;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 154;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 155;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 156;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 157;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 158;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 159;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 160;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 161;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 162;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 163;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 164;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 165;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 166;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 167;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 168;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 169;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 170;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 171;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 172;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 173;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 174;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 175;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 176;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 177;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 178;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 179;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 180;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 181;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 182;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 183;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 185;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 186;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 187;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 188;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 189;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 190;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 191;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 192;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 193;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 194;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 195;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 196;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 197;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 198;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 199;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 200;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 201;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 202;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 203;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 204;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 205;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 206;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 207;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 208;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 209;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 210;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 211;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 212;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 213;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 214;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 215;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 216;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 217;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 218;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 219;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 220;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 221;
UPDATE dbo.[instructors] SET [supervisor_id] = 32 WHERE [instructor_id] = 222;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 223;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 224;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 225;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 226;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 227;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 228;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 229;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 230;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 231;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 232;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 233;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 234;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 235;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 236;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 237;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 238;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 239;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 240;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 241;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 242;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 243;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 244;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 245;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 246;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 247;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 248;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 249;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 250;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 251;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 252;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 253;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 254;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 255;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 256;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 257;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 259;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 260;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 261;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 262;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 263;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 264;
UPDATE dbo.[instructors] SET [supervisor_id] = 258 WHERE [instructor_id] = 265;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 266;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 267;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 268;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 269;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 270;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 271;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 273;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 274;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 275;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 276;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 277;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 278;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 279;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 280;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 281;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 282;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 283;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 284;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 285;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 286;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 287;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 288;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 289;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 290;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 291;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 292;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 293;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 294;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 295;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 296;
UPDATE dbo.[instructors] SET [supervisor_id] = 258 WHERE [instructor_id] = 297;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 298;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 299;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 300;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 301;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 302;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 303;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 304;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 305;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 306;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 307;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 308;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 309;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 310;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 311;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 312;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 313;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 314;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 315;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 316;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 317;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 318;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 319;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 320;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 321;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 322;
UPDATE dbo.[instructors] SET [supervisor_id] = 8 WHERE [instructor_id] = 323;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 324;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 325;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 326;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 327;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 328;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 329;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 330;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 331;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 332;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 333;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 334;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 335;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 336;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 337;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 338;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 339;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 340;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 341;
UPDATE dbo.[instructors] SET [supervisor_id] = 7 WHERE [instructor_id] = 342;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 343;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 344;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 345;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 346;
UPDATE dbo.[instructors] SET [supervisor_id] = 32 WHERE [instructor_id] = 347;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 348;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 349;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 350;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 351;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 352;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 353;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 354;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 355;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 356;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 357;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 358;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 359;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 360;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 361;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 362;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 363;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 364;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 365;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 366;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 367;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 368;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 369;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 370;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 371;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 372;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 373;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 374;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 375;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 376;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 377;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 378;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 379;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 380;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 381;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 382;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 383;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 384;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 385;
UPDATE dbo.[instructors] SET [supervisor_id] = 272 WHERE [instructor_id] = 386;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 387;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 388;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 389;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 390;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 391;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 392;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 393;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 394;
UPDATE dbo.[instructors] SET [supervisor_id] = 2 WHERE [instructor_id] = 395;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 396;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 397;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 398;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 399;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 400;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 401;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 402;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 403;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 404;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 405;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 406;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 407;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 408;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 409;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 410;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 411;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 412;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 413;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 414;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 415;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 416;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 417;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 418;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 419;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 420;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 421;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 422;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 423;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 424;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 425;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 426;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 427;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 428;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 429;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 430;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 431;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 432;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 434;
UPDATE dbo.[instructors] SET [supervisor_id] = 21 WHERE [instructor_id] = 435;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 436;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 437;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 438;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 440;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 441;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 442;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 443;
UPDATE dbo.[instructors] SET [supervisor_id] = 4 WHERE [instructor_id] = 444;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 445;
UPDATE dbo.[instructors] SET [supervisor_id] = 42 WHERE [instructor_id] = 446;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 447;
UPDATE dbo.[instructors] SET [supervisor_id] = 1 WHERE [instructor_id] = 448;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 449;
UPDATE dbo.[instructors] SET [supervisor_id] = 3 WHERE [instructor_id] = 450;
UPDATE dbo.[instructors] SET [supervisor_id] = 139 WHERE [instructor_id] = 451;
UPDATE dbo.[instructors] SET [supervisor_id] = 5 WHERE [instructor_id] = 452;
GO


-- >>>>>>>>>>>>>>>>>>>> 03_ddl_dml_operations.sql <<<<<<<<<<<<<<<<<<<<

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


-- >>>>>>>>>>>>>>>>>>>> 04_joins.sql <<<<<<<<<<<<<<<<<<<<

-- =============================================================================
-- 04_joins.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  All 5 join types (INNER, LEFT, RIGHT, SELF, FULL OUTER)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- name: inner_join
-- 1. INNER JOIN: List each instructor and the unique courses they have papers for.
SELECT DISTINCT
    i.full_name,
    c.course_title
FROM papers AS p
INNER JOIN instructors AS i
    ON p.instructor_id = i.instructor_id
INNER JOIN courses AS c
    ON p.course_id = c.course_id;
GO

-- name: left_join_courses
-- 2. LEFT JOIN: List every course and how many papers it has (0 if none).
SELECT
    c.course_code,
    COUNT(p.paper_id) AS total_papers
FROM courses AS c
LEFT JOIN papers AS p
    ON c.course_id = p.course_id
GROUP BY c.course_code;
GO

-- name: right_join_instructors
-- 3. RIGHT JOIN: List every instructor and how many papers they have (0 if none).
SELECT
    i.full_name,
    COUNT(p.paper_id) AS total_papers
FROM papers AS p
RIGHT JOIN instructors AS i
    ON p.instructor_id = i.instructor_id
GROUP BY i.full_name;
GO

-- name: self_join_courses
-- 4. SELF JOIN: Pair each course that has a prerequisite with its prerequisite course code.
SELECT
    course.course_code,
    prerequisite.course_code AS prerequisite_code
FROM courses AS course
INNER JOIN courses AS prerequisite
    ON course.prerequisite_course_id = prerequisite.course_id;
GO

-- name: full_outer_join_users_logs
-- 5. FULL OUTER JOIN: List all users and all download logs, including unmatched rows on either side.
SELECT
    u.username,
    dl.log_id
FROM users AS u
FULL OUTER JOIN download_logs AS dl
    ON u.user_id = dl.user_id;
GO


-- >>>>>>>>>>>>>>>>>>>> 05_indexes_views_dcl.sql <<<<<<<<<<<<<<<<<<<<

-- =============================================================================
-- 05_indexes_views_dcl.sql
-- Project: CUI ExamStash (COMSATS Past Papers Database)
-- DBMS:    Microsoft SQL Server (T-SQL)
-- Covers:  Indexes (5), Views (4), and Roles / Permissions (DCL)
-- =============================================================================

USE [CUI_ExamStash_DB];
GO

-- -----------------------------------------------------------------------------
-- Part A: Indexes
-- -----------------------------------------------------------------------------
-- Speed up filtering papers by course, batch, and campus while covering common columns.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_papers_course_batch_campus'
        AND object_id = OBJECT_ID(N'dbo.papers')
)
CREATE NONCLUSTERED INDEX IX_papers_course_batch_campus
ON dbo.papers (course_id, batch_id, campus_id)
INCLUDE (paper_title, variant, availability_status, uploaded_at);
GO

-- Speed up looking up papers by instructor and exam type.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_papers_instructor_exam'
        AND object_id = OBJECT_ID(N'dbo.papers')
)
CREATE NONCLUSTERED INDEX IX_papers_instructor_exam
ON dbo.papers (instructor_id, exam_type_id);
GO

-- Speed up finding bookmarks for a paper ordered or filtered by priority.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_bookmarks_paper_priority'
        AND object_id = OBJECT_ID(N'dbo.bookmarks')
)
CREATE NONCLUSTERED INDEX IX_bookmarks_paper_priority
ON dbo.bookmarks (paper_id, priority)
INCLUDE (user_id, created_at);
GO

-- Speed up fetching a user's most recent download logs first.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_download_logs_user_time'
        AND object_id = OBJECT_ID(N'dbo.download_logs')
)
CREATE NONCLUSTERED INDEX IX_download_logs_user_time
ON dbo.download_logs (user_id, logged_at DESC);
GO

-- Keep instructor emails unique whenever an email is provided (filtered index ignores NULLs).
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'UX_instructors_email_notnull'
        AND object_id = OBJECT_ID(N'dbo.instructors')
)
CREATE UNIQUE NONCLUSTERED INDEX UX_instructors_email_notnull
ON dbo.instructors (email)
WHERE email IS NOT NULL;
GO

-- -----------------------------------------------------------------------------
-- Part B: Views
-- -----------------------------------------------------------------------------
-- Combine each paper with its course, department, instructor, campus, batch, exam type, and file links.
-- Uses CREATE OR ALTER VIEW so this script can be re-run safely without dropping the view first.
CREATE OR ALTER VIEW dbo.vw_paper_catalog
AS
SELECT
    p.paper_id,
    c.course_code,
    c.course_title,
    c.acronym,
    d.dept_code,
    d.dept_name,
    i.full_name AS instructor_name,
    cm.campus_code,
    cm.campus_name,
    b.batch_code,
    b.academic_year,
    et.exam_type,
    et.exam_category,
    et.display_label AS exam_label,
    p.variant,
    p.paper_title,
    p.availability_status,
    p.uploaded_at,
    p.file_name,
    p.view_url,
    p.download_url
FROM dbo.papers AS p
INNER JOIN dbo.courses AS c
    ON c.course_id = p.course_id
INNER JOIN dbo.departments AS d
    ON d.dept_id = c.dept_id
INNER JOIN dbo.instructors AS i
    ON i.instructor_id = p.instructor_id
LEFT JOIN dbo.campuses AS cm
    ON cm.campus_id = p.campus_id
LEFT JOIN dbo.academic_batches AS b
    ON b.batch_id = p.batch_id
INNER JOIN dbo.exam_types AS et
    ON et.exam_type_id = p.exam_type_id;
GO

-- Summarize distinct courses, papers, and instructors for each campus and department.
CREATE OR ALTER VIEW dbo.vw_campus_department_summary
AS
SELECT
    cm.campus_code,
    cm.campus_name,
    d.dept_code,
    d.dept_name,
    COUNT(DISTINCT c.course_id) AS course_count,
    COUNT(DISTINCT p.paper_id) AS paper_count,
    COUNT(DISTINCT p.instructor_id) AS instructor_count
FROM dbo.campuses AS cm
LEFT JOIN dbo.papers AS p
    ON p.campus_id = cm.campus_id
LEFT JOIN dbo.courses AS c
    ON c.course_id = p.course_id
LEFT JOIN dbo.departments AS d
    ON d.dept_id = c.dept_id
GROUP BY
    cm.campus_code,
    cm.campus_name,
    d.dept_code,
    d.dept_name;
GO

-- Show each instructor's campus, department, supervisor, total papers, and distinct courses taught.
CREATE OR ALTER VIEW dbo.vw_instructor_workload
AS
SELECT
    i.instructor_id,
    i.full_name,
    i.designation,
    cm.campus_name,
    d.dept_code,
    sup.full_name AS supervisor_name,
    COUNT(p.paper_id) AS paper_count,
    COUNT(DISTINCT p.course_id) AS distinct_courses
FROM dbo.instructors AS i
LEFT JOIN dbo.campuses AS cm
    ON cm.campus_id = i.primary_campus_id
LEFT JOIN dbo.departments AS d
    ON d.dept_id = i.dept_id
LEFT JOIN dbo.instructors AS sup
    ON sup.instructor_id = i.supervisor_id
LEFT JOIN dbo.papers AS p
    ON p.instructor_id = i.instructor_id
GROUP BY
    i.instructor_id,
    i.full_name,
    i.designation,
    cm.campus_name,
    d.dept_code,
    sup.full_name;
GO

-- Summarize download logs by action type, file format, and status (counting guests and missing paper IDs).
CREATE OR ALTER VIEW dbo.vw_download_analytics
AS
SELECT
    dl.action_type,
    dl.export_format,
    dl.status,
    COUNT(*) AS event_count,
    COUNT(DISTINCT dl.user_id) AS registered_users,
    SUM(CASE WHEN dl.user_id IS NULL THEN 1 ELSE 0 END) AS guest_events,
    SUM(CASE WHEN dl.paper_id IS NULL THEN 1 ELSE 0 END) AS legacy_null_paper_events,
    MIN(dl.logged_at) AS first_event_at,
    MAX(dl.logged_at) AS last_event_at
FROM dbo.download_logs AS dl
GROUP BY
    dl.action_type,
    dl.export_format,
    dl.status;
GO

-- Preview all 4 views
-- name: vw_paper_catalog
-- Preview the first 20 papers from the full catalog view.
SELECT TOP (20) *
FROM dbo.vw_paper_catalog
ORDER BY paper_id ASC;
GO

-- name: vw_campus_department_summary
-- Preview the top 20 campus/department rows ordered by paper count.
SELECT TOP (20) *
FROM dbo.vw_campus_department_summary
ORDER BY
    paper_count DESC,
    campus_name ASC;
GO

-- name: vw_instructor_workload
-- Preview the top 20 instructors ordered by paper count.
SELECT TOP (20) *
FROM dbo.vw_instructor_workload
ORDER BY
    paper_count DESC,
    full_name ASC;
GO

-- name: vw_download_analytics
-- Preview the top 20 download summary groups ordered by event count.
SELECT TOP (20) *
FROM dbo.vw_download_analytics
ORDER BY event_count DESC;
GO

-- -----------------------------------------------------------------------------
-- Part C: Logins, users, roles, and permissions (DCL)
-- -----------------------------------------------------------------------------
-- Create the read-only server login if it does not exist yet (requires sysadmin or securityadmin).
IF SUSER_ID(N'vault_app_reader') IS NULL
BEGIN
    CREATE LOGIN [vault_app_reader] WITH PASSWORD = N'Vault!ReadOnly2026#';
END
GO

-- Create the analyst server login if it does not exist yet (requires sysadmin or securityadmin).
IF SUSER_ID(N'vault_app_analyst') IS NULL
BEGIN
    CREATE LOGIN [vault_app_analyst] WITH PASSWORD = N'Vault!Analyst2026#';
END
GO

-- Create the database role for read-only users.
IF DATABASE_PRINCIPAL_ID(N'vault_reader') IS NULL
    CREATE ROLE [vault_reader];
GO

-- Create the database role for analysts.
IF DATABASE_PRINCIPAL_ID(N'vault_analyst') IS NULL
    CREATE ROLE [vault_analyst];
GO

-- Map the read-only login to a database user.
IF DATABASE_PRINCIPAL_ID(N'vault_user_reader') IS NULL
    CREATE USER [vault_user_reader] FOR LOGIN [vault_app_reader];
GO

-- Map the analyst login to a database user.
IF DATABASE_PRINCIPAL_ID(N'vault_user_analyst') IS NULL
    CREATE USER [vault_user_analyst] FOR LOGIN [vault_app_analyst];
GO

-- Add each database user to its matching role.
ALTER ROLE [vault_reader] ADD MEMBER [vault_user_reader];
ALTER ROLE [vault_analyst] ADD MEMBER [vault_user_analyst];
GO

-- Grant read-only SELECT access to public views and tables.
GRANT SELECT ON dbo.vw_paper_catalog TO [vault_reader];
GRANT SELECT ON dbo.vw_campus_department_summary TO [vault_reader];
GRANT SELECT ON dbo.campuses TO [vault_reader];
GRANT SELECT ON dbo.courses TO [vault_reader];
GRANT SELECT ON dbo.papers TO [vault_reader];
GRANT SELECT ON dbo.bookmarks TO [vault_reader];

-- Grant analysts SELECT on all 4 views, INSERT on download_logs, and bookmark management.
GRANT SELECT ON dbo.vw_paper_catalog TO [vault_analyst];
GRANT SELECT ON dbo.vw_campus_department_summary TO [vault_analyst];
GRANT SELECT ON dbo.vw_instructor_workload TO [vault_analyst];
GRANT SELECT ON dbo.vw_download_analytics TO [vault_analyst];
GRANT INSERT ON dbo.download_logs TO [vault_analyst];
GRANT SELECT, INSERT, UPDATE ON dbo.bookmarks TO [vault_analyst];

-- Demonstrate REVOKE by granting and then removing UPDATE permission on dbo.papers.
GRANT UPDATE ON dbo.papers TO [vault_analyst];
REVOKE UPDATE ON dbo.papers FROM [vault_analyst];

-- Demonstrate DENY by explicitly blocking DELETE actions and SELECT on dbo.users.
DENY DELETE ON dbo.papers TO [vault_reader];
DENY DELETE ON dbo.bookmarks TO [vault_reader];
DENY DELETE ON dbo.download_logs TO [vault_reader];
DENY SELECT ON dbo.users TO [vault_reader];
GO

-- List every permission assigned to our custom vault roles and users.
SELECT
    pr.name AS principal_name,
    pr.type_desc AS principal_type,
    pm.state_desc AS permission_state,
    pm.permission_name,
    OBJECT_NAME(pm.major_id) AS object_name
FROM sys.database_permissions AS pm
INNER JOIN sys.database_principals AS pr
    ON pr.principal_id = pm.grantee_principal_id
WHERE pr.name IN (
    N'vault_reader',
    N'vault_analyst',
    N'vault_user_reader',
    N'vault_user_analyst'
)
ORDER BY
    pr.name,
    pm.state_desc,
    object_name;
GO


-- >>>>>>>>>>>>>>>>>>>> 06_verify_counts.sql <<<<<<<<<<<<<<<<<<<<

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
