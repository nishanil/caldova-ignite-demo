CREATE PROCEDURE caldova.transition_claim
(
    IN p_claim_number varchar,
    IN p_target_status varchar,
    IN p_note varchar
)
LANGUAGE plpgsql
SECURITY INVOKER
AS $procedure$
DECLARE
    v_claim_id bigint;
    v_current_status varchar(20);
    v_event_type varchar(40);
BEGIN
    IF nullif(btrim(p_note), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2021', MESSAGE = 'A review note is required.';
    END IF;

    IF length(btrim(p_note)) > 1000 THEN
        RAISE EXCEPTION USING ERRCODE = 'P2022', MESSAGE = 'The review note cannot exceed 1000 characters.';
    END IF;

    SELECT c.claim_id, c.claim_status
    INTO v_claim_id, v_current_status
    FROM caldova.home_claims AS c
    WHERE c.claim_number = p_claim_number
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE = 'P2020', MESSAGE = 'Home claim was not found.';
    END IF;

    IF v_current_status = 'Submitted' AND p_target_status = 'In Review' THEN
        v_event_type := 'ReviewStarted';
    ELSIF v_current_status = 'In Review' AND p_target_status = 'Approved' THEN
        v_event_type := 'ClaimApproved';
    ELSE
        RAISE EXCEPTION USING
            ERRCODE = 'P2023',
            MESSAGE = 'The requested claim status transition is not allowed.';
    END IF;

    UPDATE caldova.home_claims
    SET claim_status = p_target_status
    WHERE claim_id = v_claim_id;

    INSERT INTO caldova.claim_audit
    (
        claim_id, event_type, persona, note, occurred_at_utc
    )
    VALUES
    (
        v_claim_id, v_event_type, 'Adjuster', btrim(p_note), clock_timestamp()
    );
END;
$procedure$;
