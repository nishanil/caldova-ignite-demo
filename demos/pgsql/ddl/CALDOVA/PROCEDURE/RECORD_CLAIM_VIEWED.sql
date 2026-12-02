CREATE PROCEDURE caldova.record_claim_viewed
(
    IN p_claim_number varchar
)
LANGUAGE plpgsql
SECURITY INVOKER
AS $procedure$
DECLARE
    v_claim_id bigint;
BEGIN
    SELECT c.claim_id
    INTO v_claim_id
    FROM caldova.home_claims AS c
    WHERE c.claim_number = p_claim_number;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE = 'P2020', MESSAGE = 'Home claim was not found.';
    END IF;

    INSERT INTO caldova.claim_audit (claim_id, event_type, persona, occurred_at_utc)
    VALUES (v_claim_id, 'ClaimViewed', 'Adjuster', clock_timestamp());
END;
$procedure$;
