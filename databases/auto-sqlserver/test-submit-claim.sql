:r reset.sql

DECLARE @PhotosJson nvarchar(max) = N'[
  {
    "fileName": "auto-hood.jpg",
    "storagePath": "AUTO-2026-000001/auto-hood.jpg",
    "contentType": "image/jpeg",
    "sizeBytes": 125000
  },
  {
    "fileName": "auto-roof.jpg",
    "storagePath": "AUTO-2026-000001/auto-roof.jpg",
    "contentType": "image/jpeg",
    "sizeBytes": 130000
  },
  {
    "fileName": "auto-windshield.jpg",
    "storagePath": "AUTO-2026-000001/auto-windshield.jpg",
    "contentType": "image/jpeg",
    "sizeBytes": 115000
  }
]';

EXEC dbo.SubmitAutoClaim
    @SubmissionId = 'auto-golden-submission',
    @CustomerId = 'AUTO-CUST-1001',
    @PolicyNumber = 'CA-10004567',
    @IncidentDate = '2026-09-24',
    @IncidentLocation = N'Denver, Colorado',
    @IncidentDescription = N'A severe hailstorm damaged the parked vehicle.',
    @DamageDescription = N'Hail dents across the hood and roof, with a cracked front windshield.',
    @PhotosJson = @PhotosJson;

EXEC dbo.SubmitAutoClaim
    @SubmissionId = 'auto-golden-submission',
    @CustomerId = 'AUTO-CUST-1001',
    @PolicyNumber = 'CA-10004567',
    @IncidentDate = '2026-09-24',
    @IncidentLocation = N'Denver, Colorado',
    @IncidentDescription = N'A severe hailstorm damaged the parked vehicle.',
    @DamageDescription = N'Hail dents across the hood and roof, with a cracked front windshield.',
    @PhotosJson = @PhotosJson;

IF
(
    SELECT COUNT(*)
    FROM dbo.AutoClaims
    WHERE ClaimNumber = 'AUTO-2026-000001'
      AND SubmissionId = 'auto-golden-submission'
      AND ClaimStatus = 'Submitted'
) <> 1
    THROW 50200, 'Auto claim submission or idempotency validation failed.', 1;

IF
(
    SELECT COUNT(*)
    FROM dbo.AutoClaimPhotos p
    INNER JOIN dbo.AutoClaims c ON c.ClaimId = p.ClaimId
    WHERE c.ClaimNumber = 'AUTO-2026-000001'
) <> 3
    THROW 50201, 'Expected three Auto claim photos.', 1;

IF
(
    SELECT COUNT(*)
    FROM dbo.ClaimAudit a
    INNER JOIN dbo.AutoClaims c ON c.ClaimId = a.ClaimId
    WHERE c.ClaimNumber = 'AUTO-2026-000001'
      AND a.EventType = 'ClaimSubmitted'
      AND a.Persona = 'Customer'
) <> 1
    THROW 50202, 'Expected one Auto claim-submitted audit event.', 1;

EXEC dbo.RecordAutoClaimViewed @ClaimNumber = 'AUTO-2026-000001';

IF
(
    SELECT COUNT(*)
    FROM dbo.ClaimAudit a
    INNER JOIN dbo.AutoClaims c ON c.ClaimId = a.ClaimId
    WHERE c.ClaimNumber = 'AUTO-2026-000001'
      AND a.EventType = 'ClaimViewed'
      AND a.Persona = 'Adjuster'
) <> 1
    THROW 50203, 'Expected one Auto claim-viewed audit event.', 1;

EXEC dbo.TransitionAutoClaim
    @ClaimNumber = 'AUTO-2026-000001',
    @TargetStatus = 'In Review',
    @Note = N'Reviewed vehicle photos and confirmed hail damage.';

EXEC dbo.TransitionAutoClaim
    @ClaimNumber = 'AUTO-2026-000001',
    @TargetStatus = 'Approved',
    @Note = N'Approved after completing the damage review.';

IF
(
    SELECT COUNT(*)
    FROM dbo.AutoClaims
    WHERE ClaimNumber = 'AUTO-2026-000001'
      AND ClaimStatus = 'Approved'
) <> 1
    THROW 50204, 'Expected the Auto claim to be approved.', 1;

IF
(
    SELECT COUNT(*)
    FROM dbo.ClaimAudit a
    INNER JOIN dbo.AutoClaims c ON c.ClaimId = a.ClaimId
    WHERE c.ClaimNumber = 'AUTO-2026-000001'
      AND a.EventType IN ('ReviewStarted', 'ClaimApproved')
      AND a.Persona = 'Adjuster'
      AND NULLIF(LTRIM(RTRIM(a.Note)), '') IS NOT NULL
) <> 2
    THROW 50205, 'Expected two noted Auto review transitions.', 1;

BEGIN TRY
    EXEC dbo.TransitionAutoClaim
        @ClaimNumber = 'AUTO-2026-000001',
        @TargetStatus = 'Approved',
        @Note = N'Invalid repeat approval.';
    THROW 50206, 'Expected the repeated Auto approval to be rejected.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 50023 THROW;
END CATCH;

SELECT 'Auto claim and review workflow contract test passed.' AS TestResult;
