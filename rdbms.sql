CREATE DATABASE BugTrackerDb;
GO

USE BugTrackerDb;
GO

CREATE TABLE Users (
    UserId INT PRIMARY KEY,
    Username NVARCHAR(100) NOT NULL UNIQUE,
    Email NVARCHAR(255) NOT NULL UNIQUE,
    Role NVARCHAR(50) CHECK (Role IN ('Developer', 'Tester', 'Manager')),
    CreatedAt DATETIME2 DEFAULT SYSDATETIME(),
    IsDeleted BIT DEFAULT 0
);

CREATE TABLE Projects (
    ProjectId INT PRIMARY KEY,
    ProjectName NVARCHAR(150) NOT NULL UNIQUE,
    Description NVARCHAR(500),
    CreatedBy INT NOT NULL,
    CreatedAt DATETIME2 DEFAULT SYSDATETIME(),
    IsDeleted BIT DEFAULT 0,
    FOREIGN KEY (CreatedBy) REFERENCES Users(UserId)
);

CREATE TABLE Bugs (
    BugId INT PRIMARY KEY,
    ProjectId INT NOT NULL,
    Title NVARCHAR(200) NOT NULL,
    Description NVARCHAR(MAX),
    Severity NVARCHAR(20) CHECK (Severity IN ('Low', 'Medium', 'High', 'Critical')),
    Status NVARCHAR(20) CHECK (Status IN ('Open', 'In Progress', 'Resolved', 'Closed')),
    ReportedBy INT NOT NULL,
    AssignedTo INT NULL,
    CreatedAt DATETIME2 DEFAULT SYSDATETIME(),
    UpdatedAt DATETIME2 NULL,
    IsDeleted BIT DEFAULT 0,
    FOREIGN KEY (ProjectId) REFERENCES Projects(ProjectId),
    FOREIGN KEY (ReportedBy) REFERENCES Users(UserId),
    FOREIGN KEY (AssignedTo) REFERENCES Users(UserId)
);

CREATE TABLE Comments (
    CommentId INT PRIMARY KEY,
    BugId INT NOT NULL,
    UserId INT NOT NULL,
    Content NVARCHAR(1000) NOT NULL,
    CreatedAt DATETIME2 DEFAULT SYSDATETIME(),
    IsDeleted BIT DEFAULT 0,
    FOREIGN KEY (BugId) REFERENCES Bugs(BugId),
    FOREIGN KEY (UserId) REFERENCES Users(UserId)
);

CREATE TABLE BugHistory (
    HistoryId INT PRIMARY KEY,
    BugId INT NOT NULL,
    ChangedBy INT NOT NULL,
    OldStatus NVARCHAR(20),
    NewStatus NVARCHAR(20),
    ChangeDate DATETIME2 DEFAULT SYSDATETIME(),
    FOREIGN KEY (BugId) REFERENCES Bugs(BugId),
    FOREIGN KEY (ChangedBy) REFERENCES Users(UserId)
);

CREATE TABLE Attachments (
    AttachmentId INT PRIMARY KEY,
    BugId INT NOT NULL,
    FilePath NVARCHAR(255) NOT NULL,
    UploadedBy INT NOT NULL, 
    UploadedAt DATETIME2 DEFAULT SYSDATETIME(),
    FOREIGN KEY (BugId) REFERENCES Bugs(BugId),
    FOREIGN KEY (UploadedBy) REFERENCES Users(UserId)
);

------------------

CREATE TABLE Roles (
    RoleId INT PRIMARY KEY,
    RoleName NVARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE ProjectUserRoles (
    ProjectId INT NOT NULL,
    UserId INT NOT NULL,
    RoleId INT NOT NULL,
    AssignedAt DATETIME2 DEFAULT SYSDATETIME(),
    AssignedBy INT NULL,

    CONSTRAINT PK_ProjectUserRoles PRIMARY KEY (ProjectId, UserId, RoleId),
    CONSTRAINT FK_ProjectUserRoles_Project FOREIGN KEY (ProjectId) REFERENCES Projects(ProjectId),
    CONSTRAINT FK_ProjectUserRoles_User FOREIGN KEY (UserId) REFERENCES Users(UserId),
    CONSTRAINT FK_ProjectUserRoles_Role FOREIGN KEY (RoleId) REFERENCES Roles(RoleId),
    CONSTRAINT FK_ProjectUserRoles_AssignedBy FOREIGN KEY (AssignedBy) REFERENCES Users(UserId)
)


INSERT INTO Users (UserId, Username, Email, Role) VALUES 
(1, 'alex', 'alex@example.com', 'Manager'),
(2, 'maria', 'maria@example.com', 'Developer'),
(3, 'john', 'john@example.com', 'Tester'),
(4, 'lisa', 'lisa@example.com', 'Developer'),
(5, 'kevin', 'kevin@example.com', 'Tester');

INSERT INTO Projects (ProjectId, ProjectName, Description, CreatedBy) VALUES
(1, 'BugTracker API', 'Backend system for bug tracking', 1),
(2, 'MobileApp', 'Bug tracking mobile client', 1);

INSERT INTO Bugs (BugId, ProjectId, Title, Description, Severity, Status, ReportedBy, AssignedTo) VALUES
(1, 1, 'Login issue', 'User cannot log in with correct credentials', 'High', 'Open', 3, 2),
(2, 1, 'Email notification fails', 'Emails are not being sent after bug creation', 'Medium', 'In Progress', 5, 4),
(3, 2, 'Crash on launch', 'Mobile app crashes at startup', 'Critical', 'Open', 3, 2),
(4, 2, 'UI glicth', 'Button misalignment on dashboard', 'Low', 'Resolved', 5, 4);

INSERT INTO Comments (CommentId, BugId, UserId, Content) VALUES
(1, 1, 2, 'Investigating the issue.'),
(2, 1, 3, 'Happens intermittently.'),
(3, 3, 4, 'Crash seems related to missing config.');

INSERT INTO BugHistory (HistoryId, BugId, ChangedBy, OldStatus, NewStatus) VALUES
(1, 1, 2, 'Open', 'In Progress'),
(2, 4, 4, 'In Progress', 'Resolved');

INSERT INTO Attachments (AttachmentId, BugId, FilePath, UploadedBy) VALUES
(1, 3, '/uploads/crash_log.txt', 4),
(2, 1, '/uploads/login_error.png', 3);

-- EXEC sp_rename 'BugHistory.CreatedAt', 'ChangeDate', 'COLUMN'

------------------

INSERT INTO Roles (RoleId, RoleName) VALUES 
(1, 'Manager'),
(2, 'Developer'),
(3, 'Tester');
GO

--- INSERT SAMPLE DATA
INSERT INTO ProjectUserRoles (ProjectId, UserId, RoleId, AssignedBy) VALUES
(1, 1, 1, NULL),
(1, 2, 2, 1),
(1, 3, 3, 1),
(2, 1, 1, NULL),
(2, 4, 2, 1),
(2, 5, 3, 1);

--- Write Queries

SELECT
    p.ProjectName,
    u.UserName,
    r.RoleName,
    pur.AssignedAt
FROM ProjectUserRoles pur 
JOIN Projects p ON pur.ProjectId = p.ProjectId
JOIN Users u ON pur.UserId = u.UserId
JOIN Roles r ON pur.RoleId = r.RoleId
ORDER BY p.ProjectName, r.RoleName;

--- List projects

SELECT p.ProjectName
FROM Projects p
WHERE NOT EXISTS (
    SELECT 1
    FROM ProjectUserRoles pur
    JOIN Roles r ON pur.RoleId = r.RoleId
    WHERE r.RoleName = 'Tester' AND pur.ProjectId = p.ProjectId
);

--- List users
SELECT
    u.UserName,
    COUNT(DISTINCT pur.ProjectId) AS ProjectCount
FROM ProjectUserRoles pur
JOIN Users u ON pur.UserId = u.UserId
GROUP BY u.UserName
HAVING COUNT(DISTINCT pur.ProjectId) > 1;
GO

--- Stored Procedure
CREATE OR ALTER PROCEDURE AssignUserRoleToProject
    @ProjectId INT,
    @UserId INT,
    @RoleId INT,
    @AssignedBy INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Check if already assigned
    IF EXISTS (
        SELECT 1 FROM ProjectUserRoles
        WHERE ProjectId = @ProjectId
            AND UserId = @UserId
            AND UserId = @UserId
    )
    BEGIN 
        PRINT 'This user already has this role in the project.';
        RETURN;
    END

    INSERT INTO ProjectUserRoles (ProjectId, UserId, RoleId, AssignedBy)
    VALUES (@ProjectId, @UserId, @RoleId, @AssignedBy);

    PRINT 'User successfully assigned to role.';
END;
GO

-- Successful assignment
EXEC AssignUserRoleToProject @ProjectId = 1, @UserId = 4, @RoleId = 2, @AssignedBy = 1;

-- Duplicate assignment (should print a message)
EXEC AssignUserRoleToProject @ProjectId = 1, @UserId = 2, @RoleId = 2, @AssignedBy = 1;

-- Advanced Query: Role Distribution Report
SELECT
    p.ProjectName,
    r.RoleName,
    COUNT(pur.UserId) AS UserCount
FROM ProjectUserRoles pur
JOIN Projects p ON pur.ProjectId = p.ProjectId
JOIN Roles r ON pur.RoleId = r.RoleId
GROUP BY p.ProjectName, r.RoleName
ORDER BY p.ProjectName, r.RoleName;

-- Integrity Check
DELETE FROM ProjectUserRoles WHERE UserId = 2;
DELETE FROM Users WHERE UserId = 2;