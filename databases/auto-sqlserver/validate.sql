SET NOCOUNT ON;

IF (SELECT COUNT(*) FROM dbo.Customers WHERE CustomerId = 'AUTO-CUST-1001') <> 1
    THROW 50100, 'Expected seeded Auto customer was not found.', 1;

IF
(
    SELECT COUNT(*)
    FROM dbo.AutoPolicies
    WHERE PolicyNumber = 'CA-10004567'
      AND CustomerId = 'AUTO-CUST-1001'
      AND PolicyStatus = 'Active'
      AND CoverageStartDate = '2026-01-01'
      AND CoverageEndDate = '2026-12-31'
) <> 1
    THROW 50101, 'Expected seeded Auto policy was not found.', 1;

IF
(
    SELECT COUNT(*)
    FROM dbo.Vehicles
    WHERE PolicyNumber = 'CA-10004567'
      AND Vin = '4S4BTANC0N3100421'
) <> 1
    THROW 50102, 'Expected seeded vehicle was not found.', 1;

SELECT
    'Auto database seed validation passed.' AS ValidationResult,
    (SELECT COUNT(*) FROM dbo.Customers) AS CustomerCount,
    (SELECT COUNT(*) FROM dbo.AutoPolicies) AS PolicyCount,
    (SELECT COUNT(*) FROM dbo.Vehicles) AS VehicleCount,
    (SELECT COUNT(*) FROM dbo.AutoClaims) AS ClaimCount;
