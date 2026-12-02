SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;

INSERT INTO dbo.Customers (CustomerId, FullName)
VALUES ('AUTO-CUST-1001', N'Jordan Lee');

INSERT INTO dbo.AutoPolicies
(
    PolicyNumber,
    CustomerId,
    PolicyStatus,
    CoverageStartDate,
    CoverageEndDate
)
VALUES
(
    'CA-10004567',
    'AUTO-CUST-1001',
    'Active',
    '2026-01-01',
    '2026-12-31'
);

INSERT INTO dbo.Vehicles
(
    PolicyNumber,
    VehicleYear,
    Make,
    Model,
    Vin
)
VALUES
(
    'CA-10004567',
    2022,
    N'Subaru',
    N'Outback Limited',
    '4S4BTANC0N3100421'
);

COMMIT TRANSACTION;
GO
