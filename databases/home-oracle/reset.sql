DELETE FROM claim_audit;
DELETE FROM home_claim_photos;
DELETE FROM home_claims;

ALTER SEQUENCE home_claim_number_seq RESTART START WITH 1;

COMMIT;
