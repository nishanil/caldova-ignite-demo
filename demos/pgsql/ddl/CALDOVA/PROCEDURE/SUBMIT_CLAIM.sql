CREATE PROCEDURE caldova.submit_claim
(
    IN p_submission_id varchar,
    IN p_customer_id varchar,
    IN p_policy_number varchar,
    IN p_incident_date timestamp without time zone,
    IN p_incident_location varchar,
    IN p_incident_description varchar,
    IN p_damaged_areas varchar,
    IN p_damage_description varchar,
    IN p_photos_json text,
    OUT o_claim_number varchar,
    OUT o_claim_status varchar
)
LANGUAGE plpgsql
SECURITY INVOKER
AS $procedure$
DECLARE
    v_claim_id bigint;
    v_policy_count bigint;
    v_photo_count bigint;
    v_invalid_photo_count bigint;
    v_sequence_value bigint;
    v_photos json;
    v_constraint_name text;
BEGIN
    IF nullif(btrim(p_submission_id), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2001', MESSAGE = 'Submission identifier is required.';
    END IF;

    IF nullif(btrim(p_customer_id), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2002', MESSAGE = 'Customer identifier is required.';
    END IF;

    IF nullif(btrim(p_policy_number), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2003', MESSAGE = 'Policy number is required.';
    END IF;

    IF p_incident_date IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2004', MESSAGE = 'Incident date is required.';
    END IF;

    IF p_incident_date::date > (clock_timestamp() AT TIME ZONE 'UTC')::date THEN
        RAISE EXCEPTION USING ERRCODE = 'P2005', MESSAGE = 'Incident date cannot be in the future.';
    END IF;

    IF nullif(btrim(p_incident_location), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2006', MESSAGE = 'Incident location is required.';
    END IF;

    IF nullif(btrim(p_incident_description), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2007', MESSAGE = 'Incident description is required.';
    END IF;

    IF nullif(btrim(p_damaged_areas), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2008', MESSAGE = 'At least one damaged area is required.';
    END IF;

    IF nullif(btrim(p_damage_description), '') IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = 'P2009', MESSAGE = 'Property damage description is required.';
    END IF;

    IF p_photos_json IS NULL OR NOT (p_photos_json IS JSON ARRAY) THEN
        RAISE EXCEPTION USING ERRCODE = 'P2010', MESSAGE = 'Photo metadata must be a valid JSON array.';
    END IF;

    v_photos := p_photos_json::json;

    BEGIN
        SELECT
            count(*),
            count(*) FILTER
            (
                WHERE nullif(btrim(photo."fileName"), '') IS NULL
                   OR length(photo."fileName") > 260
                   OR nullif(btrim(photo."storagePath"), '') IS NULL
                   OR length(photo."storagePath") > 1000
                   OR photo."contentType" IS NULL
                   OR photo."contentType" NOT IN ('image/jpeg', 'image/png')
                   OR photo."sizeBytes" IS NULL
                   OR photo."sizeBytes" <= 0
                   OR photo."sizeBytes" > 10485760
                   OR json_typeof(item.value -> 'fileName') IN ('array', 'object')
                   OR json_typeof(item.value -> 'storagePath') IN ('array', 'object')
                   OR json_typeof(item.value -> 'contentType') IN ('array', 'object')
            )
        INTO v_photo_count, v_invalid_photo_count
        FROM json_array_elements(v_photos) AS item(value)
        CROSS JOIN LATERAL json_to_record(item.value) AS photo
        (
            "fileName" text,
            "storagePath" text,
            "contentType" text,
            "sizeBytes" numeric
        );
    EXCEPTION
        WHEN invalid_parameter_value OR invalid_text_representation
            OR numeric_value_out_of_range OR untranslatable_character THEN
            RAISE EXCEPTION USING ERRCODE = 'P2012', MESSAGE = 'Photo metadata is missing or invalid.';
    END;

    IF v_photo_count = 0 THEN
        RAISE EXCEPTION USING ERRCODE = 'P2011', MESSAGE = 'At least one photo is required.';
    END IF;

    IF v_invalid_photo_count > 0 THEN
        RAISE EXCEPTION USING ERRCODE = 'P2012', MESSAGE = 'Photo metadata is missing or invalid.';
    END IF;

    SELECT c.claim_number, c.claim_status
    INTO o_claim_number, o_claim_status
    FROM caldova.home_claims AS c
    WHERE c.submission_id = p_submission_id;

    IF FOUND THEN
        RETURN;
    END IF;

    SELECT count(*)
    INTO v_policy_count
    FROM caldova.home_policies AS p
    WHERE p.policy_number = p_policy_number
      AND p.customer_id = p_customer_id
      AND p.policy_status = 'Active'
      AND date_trunc('day', p_incident_date) BETWEEN p.coverage_start_date AND p.coverage_end_date;

    IF v_policy_count <> 1 THEN
        RAISE EXCEPTION USING
            ERRCODE = 'P2013',
            MESSAGE = 'The policy is not active for this customer and incident date.';
    END IF;

    v_sequence_value := nextval('caldova.home_claim_number_seq'::regclass);
    o_claim_number := 'HOME-' || to_char(p_incident_date, 'YYYY') || '-' ||
        lpad(v_sequence_value::text, 6, '0');
    o_claim_status := 'Submitted';

    INSERT INTO caldova.home_claims
    (
        claim_number, submission_id, policy_number, customer_id, claim_status,
        incident_date, incident_location, incident_description, damaged_areas,
        damage_description, submitted_at_utc
    )
    VALUES
    (
        o_claim_number, p_submission_id, p_policy_number, p_customer_id, o_claim_status,
        date_trunc('day', p_incident_date), btrim(p_incident_location),
        btrim(p_incident_description), btrim(p_damaged_areas),
        btrim(p_damage_description), clock_timestamp()
    )
    RETURNING claim_id INTO v_claim_id;

    INSERT INTO caldova.home_claim_photos
    (
        claim_id, file_name, storage_path, content_type, size_bytes
    )
    SELECT
        v_claim_id, photo."fileName", photo."storagePath", photo."contentType", photo."sizeBytes"
    FROM json_to_recordset(v_photos) AS photo
    (
        "fileName" text,
        "storagePath" text,
        "contentType" text,
        "sizeBytes" numeric
    );

    INSERT INTO caldova.claim_audit (claim_id, event_type, persona, occurred_at_utc)
    VALUES (v_claim_id, 'ClaimSubmitted', 'Customer', clock_timestamp());
EXCEPTION
    WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS v_constraint_name = CONSTRAINT_NAME;

        IF v_constraint_name <> 'uq_home_claims_submission' THEN
            RAISE;
        END IF;

        -- The exception subtransaction has already undone this attempt.
        SELECT c.claim_number, c.claim_status
        INTO STRICT o_claim_number, o_claim_status
        FROM caldova.home_claims AS c
        WHERE c.submission_id = p_submission_id;
END;
$procedure$;
