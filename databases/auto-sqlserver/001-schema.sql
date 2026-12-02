SET XACT_ABORT ON;
GO

IF OBJECT_ID('dbo.ClaimAudit', 'U') IS NOT NULL DROP TABLE dbo.ClaimAudit;
IF OBJECT_ID('dbo.AutoClaimPhotos', 'U') IS NOT NULL DROP TABLE dbo.AutoClaimPhotos;
IF OBJECT_ID('dbo.AutoClaims', 'U') IS NOT NULL DROP TABLE dbo.AutoClaims;
IF OBJECT_ID('dbo.Vehicles', 'U') IS NOT NULL DROP TABLE dbo.Vehicles;
IF OBJECT_ID('dbo.AutoPolicies', 'U') IS NOT NULL DROP TABLE dbo.AutoPolicies;
IF OBJECT_ID('dbo.Customers', 'U') IS NOT NULL DROP TABLE dbo.Customers;
IF OBJECT_ID('dbo.AutoClaimNumberSequence', 'SO') IS NOT NULL DROP SEQUENCE dbo.AutoClaimNumberSequence;
GO

CREATE TABLE dbo.Customers
(
    CustomerId varchar(32) NOT NULL,
    FullName nvarchar(200) NOT NULL,
    CONSTRAINT PK_Customers PRIMARY KEY (CustomerId)
);
GO

CREATE TABLE dbo.AutoPolicies
(
    PolicyNumber varchar(32) NOT NULL,
    CustomerId varchar(32) NOT NULL,
    PolicyStatus varchar(20) NOT NULL,
    CoverageStartDate date NOT NULL,
    CoverageEndDate date NOT NULL,
    CONSTRAINT PK_AutoPolicies PRIMARY KEY (PolicyNumber),
    CONSTRAINT FK_AutoPolicies_Customers
        FOREIGN KEY (CustomerId) REFERENCES dbo.Customers(CustomerId),
    CONSTRAINT CK_AutoPolicies_Status
        CHECK (PolicyStatus IN ('Active', 'Inactive')),
    CONSTRAINT CK_AutoPolicies_CoverageDates
        CHECK (CoverageEndDate >= CoverageStartDate)
);
GO

CREATE TABLE dbo.Vehicles
(
    VehicleId int IDENTITY(1, 1) NOT NULL,
    PolicyNumber varchar(32) NOT NULL,
    VehicleYear smallint NOT NULL,
    Make nvarchar(80) NOT NULL,
    Model nvarchar(80) NOT NULL,
    Vin varchar(17) NOT NULL,
    CONSTRAINT PK_Vehicles PRIMARY KEY (VehicleId),
    CONSTRAINT UQ_Vehicles_Vin UNIQUE (Vin),
    CONSTRAINT FK_Vehicles_AutoPolicies
        FOREIGN KEY (PolicyNumber) REFERENCES dbo.AutoPolicies(PolicyNumber)
);
GO

CREATE SEQUENCE dbo.AutoClaimNumberSequence
    AS bigint
    START WITH 1
    INCREMENT BY 1;
GO

CREATE TABLE dbo.AutoClaims
(
    ClaimId bigint IDENTITY(1, 1) NOT NULL,
    ClaimNumber varchar(32) NOT NULL,
    SubmissionId varchar(64) NOT NULL,
    PolicyNumber varchar(32) NOT NULL,
    CustomerId varchar(32) NOT NULL,
    ClaimStatus varchar(20) NOT NULL,
    IncidentDate date NOT NULL,
    IncidentLocation nvarchar(300) NOT NULL,
    IncidentDescription nvarchar(2000) NOT NULL,
    DamageDescription nvarchar(2000) NOT NULL,
    SubmittedAtUtc datetime2(0) NOT NULL,
    CONSTRAINT PK_AutoClaims PRIMARY KEY (ClaimId),
    CONSTRAINT UQ_AutoClaims_ClaimNumber UNIQUE (ClaimNumber),
    CONSTRAINT UQ_AutoClaims_SubmissionId UNIQUE (SubmissionId),
    CONSTRAINT FK_AutoClaims_AutoPolicies
        FOREIGN KEY (PolicyNumber) REFERENCES dbo.AutoPolicies(PolicyNumber),
    CONSTRAINT FK_AutoClaims_Customers
        FOREIGN KEY (CustomerId) REFERENCES dbo.Customers(CustomerId),
    CONSTRAINT CK_AutoClaims_Status
        CHECK (ClaimStatus IN ('Submitted', 'In Review', 'Approved'))
);
GO

CREATE TABLE dbo.AutoClaimPhotos
(
    PhotoId bigint IDENTITY(1, 1) NOT NULL,
    ClaimId bigint NOT NULL,
    FileName nvarchar(260) NOT NULL,
    StoragePath nvarchar(1000) NOT NULL,
    ContentType varchar(100) NOT NULL,
    SizeBytes bigint NOT NULL,
    CONSTRAINT PK_AutoClaimPhotos PRIMARY KEY (PhotoId),
    CONSTRAINT FK_AutoClaimPhotos_AutoClaims
        FOREIGN KEY (ClaimId) REFERENCES dbo.AutoClaims(ClaimId),
    CONSTRAINT CK_AutoClaimPhotos_ContentType
        CHECK (ContentType IN ('image/jpeg', 'image/png')),
    CONSTRAINT CK_AutoClaimPhotos_Size
        CHECK (SizeBytes > 0 AND SizeBytes <= 10485760)
);
GO

CREATE TABLE dbo.ClaimAudit
(
    AuditId bigint IDENTITY(1, 1) NOT NULL,
    ClaimId bigint NOT NULL,
    EventType varchar(40) NOT NULL,
    Persona varchar(20) NOT NULL,
    Note nvarchar(1000) NULL,
    OccurredAtUtc datetime2(0) NOT NULL,
    CONSTRAINT PK_ClaimAudit PRIMARY KEY (AuditId),
    CONSTRAINT FK_ClaimAudit_AutoClaims
        FOREIGN KEY (ClaimId) REFERENCES dbo.AutoClaims(ClaimId),
    CONSTRAINT CK_ClaimAudit_EventType
        CHECK (EventType IN ('ClaimSubmitted', 'ClaimViewed', 'ReviewStarted', 'ClaimApproved')),
    CONSTRAINT CK_ClaimAudit_Persona
        CHECK (Persona IN ('Customer', 'Adjuster'))
);
GO
