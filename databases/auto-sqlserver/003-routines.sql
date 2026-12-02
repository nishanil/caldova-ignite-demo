CREATE OR ALTER PROCEDURE dbo.SubmitAutoClaim
    @SubmissionId varchar(64),
    @CustomerId varchar(32),
    @PolicyNumber varchar(32),
    @IncidentDate date,
    @IncidentLocation nvarchar(300),
    @IncidentDescription nvarchar(2000),
    @DamageDescription nvarchar(2000),
    @PhotosJson nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ClaimId bigint;
    DECLARE @ClaimNumber varchar(32);
    DECLARE @ClaimStatus varchar(20);
    DECLARE @SequenceValue bigint;

    IF NULLIF(LTRIM(RTRIM(@SubmissionId)), '') IS NULL
        THROW 50001, 'Submission identifier is required.', 1;

    IF NULLIF(LTRIM(RTRIM(@CustomerId)), '') IS NULL
        THROW 50002, 'Customer identifier is required.', 1;

    IF NULLIF(LTRIM(RTRIM(@PolicyNumber)), '') IS NULL
        THROW 50003, 'Policy number is required.', 1;

    IF @IncidentDate IS NULL
        THROW 50004, 'Incident date is required.', 1;

    IF @IncidentDate > CAST(SYSUTCDATETIME() AS date)
        THROW 50005, 'Incident date cannot be in the future.', 1;

    IF NULLIF(LTRIM(RTRIM(@IncidentLocation)), '') IS NULL
        THROW 50006, 'Incident location is required.', 1;

    IF NULLIF(LTRIM(RTRIM(@IncidentDescription)), '') IS NULL
        THROW 50007, 'Incident description is required.', 1;

    IF NULLIF(LTRIM(RTRIM(@DamageDescription)), '') IS NULL
        THROW 50008, 'Vehicle damage description is required.', 1;

    IF ISJSON(@PhotosJson) <> 1
        THROW 50009, 'Photo metadata must be a valid JSON array.', 1;

    IF NOT EXISTS (SELECT 1 FROM OPENJSON(@PhotosJson))
        THROW 50010, 'At least one photo is required.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM OPENJSON(@PhotosJson)
        WITH
        (
            FileName nvarchar(260) '$.fileName',
            StoragePath nvarchar(1000) '$.storagePath',
            ContentType varchar(100) '$.contentType',
            SizeBytes bigint '$.sizeBytes'
        )
        WHERE NULLIF(LTRIM(RTRIM(FileName)), '') IS NULL
           OR NULLIF(LTRIM(RTRIM(StoragePath)), '') IS NULL
           OR ContentType IS NULL
           OR ContentType NOT IN ('image/jpeg', 'image/png')
           OR SizeBytes IS NULL
           OR SizeBytes <= 0
           OR SizeBytes > 10485760
    )
        THROW 50011, 'Photo metadata is missing or invalid.', 1;

    SELECT
        @ClaimNumber = ClaimNumber,
        @ClaimStatus = ClaimStatus
    FROM dbo.AutoClaims
    WHERE SubmissionId = @SubmissionId;

    IF @ClaimNumber IS NOT NULL
    BEGIN
        SELECT @ClaimNumber AS ClaimNumber, @ClaimStatus AS ClaimStatus;
        RETURN;
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.AutoPolicies
        WHERE PolicyNumber = @PolicyNumber
          AND CustomerId = @CustomerId
          AND PolicyStatus = 'Active'
          AND @IncidentDate BETWEEN CoverageStartDate AND CoverageEndDate
    )
        THROW 50012, 'The policy is not active for this customer and incident date.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT
            @ClaimNumber = ClaimNumber,
            @ClaimStatus = ClaimStatus
        FROM dbo.AutoClaims WITH (UPDLOCK, HOLDLOCK)
        WHERE SubmissionId = @SubmissionId;

        IF @ClaimNumber IS NULL
        BEGIN
            SET @SequenceValue = NEXT VALUE FOR dbo.AutoClaimNumberSequence;
            SET @ClaimNumber = CONCAT(
                'AUTO-',
                DATEPART(year, @IncidentDate),
                '-',
                RIGHT(REPLICATE('0', 6) + CAST(@SequenceValue AS varchar(20)), 6)
            );
            SET @ClaimStatus = 'Submitted';

            INSERT INTO dbo.AutoClaims
            (
                ClaimNumber,
                SubmissionId,
                PolicyNumber,
                CustomerId,
                ClaimStatus,
                IncidentDate,
                IncidentLocation,
                IncidentDescription,
                DamageDescription,
                SubmittedAtUtc
            )
            VALUES
            (
                @ClaimNumber,
                @SubmissionId,
                @PolicyNumber,
                @CustomerId,
                @ClaimStatus,
                @IncidentDate,
                LTRIM(RTRIM(@IncidentLocation)),
                LTRIM(RTRIM(@IncidentDescription)),
                LTRIM(RTRIM(@DamageDescription)),
                SYSUTCDATETIME()
            );

            SET @ClaimId = SCOPE_IDENTITY();

            INSERT INTO dbo.AutoClaimPhotos
            (
                ClaimId,
                FileName,
                StoragePath,
                ContentType,
                SizeBytes
            )
            SELECT
                @ClaimId,
                FileName,
                StoragePath,
                ContentType,
                SizeBytes
            FROM OPENJSON(@PhotosJson)
            WITH
            (
                FileName nvarchar(260) '$.fileName',
                StoragePath nvarchar(1000) '$.storagePath',
                ContentType varchar(100) '$.contentType',
                SizeBytes bigint '$.sizeBytes'
            );

            INSERT INTO dbo.ClaimAudit
            (
                ClaimId,
                EventType,
                Persona,
                OccurredAtUtc
            )
            VALUES
            (
                @ClaimId,
                'ClaimSubmitted',
                'Customer',
                SYSUTCDATETIME()
            );
        END;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT @ClaimNumber AS ClaimNumber, @ClaimStatus AS ClaimStatus;
END;
GO

CREATE OR ALTER PROCEDURE dbo.RecordAutoClaimViewed
    @ClaimNumber varchar(32)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ClaimId bigint;

    SELECT @ClaimId = ClaimId
    FROM dbo.AutoClaims
    WHERE ClaimNumber = @ClaimNumber;

    IF @ClaimId IS NULL
        THROW 50020, 'Auto claim was not found.', 1;

    INSERT INTO dbo.ClaimAudit
    (
        ClaimId,
        EventType,
        Persona,
        OccurredAtUtc
    )
    VALUES
    (
        @ClaimId,
        'ClaimViewed',
        'Adjuster',
        SYSUTCDATETIME()
    );
END;
GO

CREATE OR ALTER PROCEDURE dbo.TransitionAutoClaim
    @ClaimNumber varchar(32),
    @TargetStatus varchar(20),
    @Note nvarchar(1000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NULLIF(LTRIM(RTRIM(@Note)), '') IS NULL
        THROW 50021, 'A review note is required.', 1;

    IF LEN(LTRIM(RTRIM(@Note))) > 1000
        THROW 50022, 'The review note cannot exceed 1000 characters.', 1;

    BEGIN TRANSACTION;

    DECLARE @ClaimId bigint;
    DECLARE @CurrentStatus varchar(20);
    DECLARE @EventType varchar(40);

    SELECT
        @ClaimId = ClaimId,
        @CurrentStatus = ClaimStatus
    FROM dbo.AutoClaims WITH (UPDLOCK, HOLDLOCK)
    WHERE ClaimNumber = @ClaimNumber;

    IF @ClaimId IS NULL
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50020, 'Auto claim was not found.', 1;
    END;

    IF @CurrentStatus = 'Submitted' AND @TargetStatus = 'In Review'
        SET @EventType = 'ReviewStarted';
    ELSE IF @CurrentStatus = 'In Review' AND @TargetStatus = 'Approved'
        SET @EventType = 'ClaimApproved';
    ELSE
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50023, 'The requested claim status transition is not allowed.', 1;
    END;

    UPDATE dbo.AutoClaims
    SET ClaimStatus = @TargetStatus
    WHERE ClaimId = @ClaimId;

    INSERT INTO dbo.ClaimAudit
    (
        ClaimId,
        EventType,
        Persona,
        Note,
        OccurredAtUtc
    )
    VALUES
    (
        @ClaimId,
        @EventType,
        'Adjuster',
        LTRIM(RTRIM(@Note)),
        SYSUTCDATETIME()
    );

    COMMIT TRANSACTION;
END;
GO
