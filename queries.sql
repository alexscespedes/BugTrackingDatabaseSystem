-- 1. Retrieve all open bugs for a specific project

-- SELECT
--     b.BugId, b.Title, b.Severity, b.Status, u.UserName AS AssignedTo
-- FROM Bugs b
-- JOIN Users u ON b.AssignedTo = u.UserId
-- WHERE b.ProjectId = 1 AND b.Status = 'Open';

-- 2. Get all projects where a specific user is assigned

-- SELECT DISTINCT p.ProjectName, p.Description
-- FROM Bugs b
-- JOIN Projects p ON b.ProjectId = p.ProjectId
-- WHERE b.AssignedTo = 2;

-- 3. Get bug change history for a specific bug

SELECT
    h.HistoryId, h.OldStatus, h.NewStatus, h.ChangeDate, u.UserName AS ChangeBy
FROM BugHistory h
JOIN Users u ON h.ChangedBy = u.UserId
WHERE h.BugId = 1
ORDER BY h.ChangedBy

-- 4. Top 3 users with most bug reports
SELECT TOP 3
    u.UserName,
    COUNT(b.BugId) AS ReportCount
FROM Bugs b
JOIN Users u ON b.ReportedBy = u.UserId
GROUP BY u.UserName
ORDER BY ReportCount DESC;

--- Implement Soft Delete Query Patterns ---

-- UPDATE Bugs SET IsDeleted = 1 WHERE BugId = 3;

-- SELECT * FROM Bugs WHERE IsDeleted = 0;