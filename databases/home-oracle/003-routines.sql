CREATE OR REPLACE PACKAGE caldova_home_claims AS
    PROCEDURE submit_claim
    (
        p_submission_id       IN varchar2,
        p_customer_id         IN varchar2,
        p_policy_number       IN varchar2,
        p_incident_date       IN date,
        p_incident_location   IN varchar2,
        p_incident_description IN varchar2,
        p_damaged_areas       IN varchar2,
        p_damage_description  IN varchar2,
        p_photos_json         IN clob,
        o_claim_number        OUT varchar2,
        o_claim_status        OUT varchar2
    );

    PROCEDURE record_claim_viewed
    (
        p_claim_number IN varchar2
    );

    PROCEDURE transition_claim
    (
        p_claim_number IN varchar2,
        p_target_status IN varchar2,
        p_note IN varchar2
    );
END caldova_home_claims;
/

CREATE OR REPLACE PACKAGE BODY caldova_home_claims AS
    PROCEDURE submit_claim
    (
        p_submission_id       IN varchar2,
        p_customer_id         IN varchar2,
        p_policy_number       IN varchar2,
        p_incident_date       IN date,
        p_incident_location   IN varchar2,
        p_incident_description IN varchar2,
        p_damaged_areas       IN varchar2,
        p_damage_description  IN varchar2,
        p_photos_json         IN clob,
        o_claim_number        OUT varchar2,
        o_claim_status        OUT varchar2
    )
    IS
        v_claim_id number;
        v_policy_count number;
        v_photo_count number;
        v_invalid_photo_count number;
        v_is_json number;
        v_sequence_value number;
    BEGIN
        IF trim(p_submission_id) IS NULL THEN
            raise_application_error(-20001, 'Submission identifier is required.');
        END IF;

        IF trim(p_customer_id) IS NULL THEN
            raise_application_error(-20002, 'Customer identifier is required.');
        END IF;

        IF trim(p_policy_number) IS NULL THEN
            raise_application_error(-20003, 'Policy number is required.');
        END IF;

        IF p_incident_date IS NULL THEN
            raise_application_error(-20004, 'Incident date is required.');
        END IF;

        IF trunc(p_incident_date) > trunc(SYS_EXTRACT_UTC(SYSTIMESTAMP)) THEN
            raise_application_error(-20005, 'Incident date cannot be in the future.');
        END IF;

        IF trim(p_incident_location) IS NULL THEN
            raise_application_error(-20006, 'Incident location is required.');
        END IF;

        IF trim(p_incident_description) IS NULL THEN
            raise_application_error(-20007, 'Incident description is required.');
        END IF;

        IF trim(p_damaged_areas) IS NULL THEN
            raise_application_error(-20008, 'At least one damaged area is required.');
        END IF;

        IF trim(p_damage_description) IS NULL THEN
            raise_application_error(-20009, 'Property damage description is required.');
        END IF;

        SELECT CASE WHEN p_photos_json IS JSON THEN 1 ELSE 0 END
        INTO v_is_json
        FROM dual;

        IF v_is_json <> 1 THEN
            raise_application_error(-20010, 'Photo metadata must be a valid JSON array.');
        END IF;

        SELECT COUNT(*)
        INTO v_photo_count
        FROM JSON_TABLE
        (
            p_photos_json,
            '$[*]'
            COLUMNS
            (
                file_name varchar2(260) PATH '$.fileName'
            )
        );

        IF v_photo_count = 0 THEN
            raise_application_error(-20011, 'At least one photo is required.');
        END IF;

        SELECT COUNT(*)
        INTO v_invalid_photo_count
        FROM JSON_TABLE
        (
            p_photos_json,
            '$[*]'
            COLUMNS
            (
                file_name varchar2(260) PATH '$.fileName',
                storage_path varchar2(1000) PATH '$.storagePath',
                content_type varchar2(100) PATH '$.contentType',
                size_bytes number PATH '$.sizeBytes'
            )
        )
        WHERE trim(file_name) IS NULL
           OR trim(storage_path) IS NULL
           OR content_type IS NULL
           OR content_type NOT IN ('image/jpeg', 'image/png')
           OR size_bytes IS NULL
           OR size_bytes <= 0
           OR size_bytes > 10485760;

        IF v_invalid_photo_count > 0 THEN
            raise_application_error(-20012, 'Photo metadata is missing or invalid.');
        END IF;

        BEGIN
            SELECT claim_number, claim_status
            INTO o_claim_number, o_claim_status
            FROM home_claims
            WHERE submission_id = p_submission_id;

            RETURN;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN NULL;
        END;

        SELECT COUNT(*)
        INTO v_policy_count
        FROM home_policies
        WHERE policy_number = p_policy_number
          AND customer_id = p_customer_id
          AND policy_status = 'Active'
          AND trunc(p_incident_date) BETWEEN coverage_start_date AND coverage_end_date;

        IF v_policy_count <> 1 THEN
            raise_application_error(
                -20013,
                'The policy is not active for this customer and incident date.'
            );
        END IF;

        v_sequence_value := home_claim_number_seq.NEXTVAL;
        o_claim_number :=
            'HOME-' ||
            to_char(p_incident_date, 'YYYY') ||
            '-' ||
            lpad(to_char(v_sequence_value), 6, '0');
        o_claim_status := 'Submitted';

        INSERT INTO home_claims
        (
            claim_number,
            submission_id,
            policy_number,
            customer_id,
            claim_status,
            incident_date,
            incident_location,
            incident_description,
            damaged_areas,
            damage_description,
            submitted_at_utc
        )
        VALUES
        (
            o_claim_number,
            p_submission_id,
            p_policy_number,
            p_customer_id,
            o_claim_status,
            trunc(p_incident_date),
            trim(p_incident_location),
            trim(p_incident_description),
            trim(p_damaged_areas),
            trim(p_damage_description),
            SYSTIMESTAMP AT TIME ZONE 'UTC'
        )
        RETURNING claim_id INTO v_claim_id;

        INSERT INTO home_claim_photos
        (
            claim_id,
            file_name,
            storage_path,
            content_type,
            size_bytes
        )
        SELECT
            v_claim_id,
            file_name,
            storage_path,
            content_type,
            size_bytes
        FROM JSON_TABLE
        (
            p_photos_json,
            '$[*]'
            COLUMNS
            (
                file_name varchar2(260) PATH '$.fileName',
                storage_path varchar2(1000) PATH '$.storagePath',
                content_type varchar2(100) PATH '$.contentType',
                size_bytes number PATH '$.sizeBytes'
            )
        );

        INSERT INTO claim_audit
        (
            claim_id,
            event_type,
            persona,
            occurred_at_utc
        )
        VALUES
        (
            v_claim_id,
            'ClaimSubmitted',
            'Customer',
            SYSTIMESTAMP AT TIME ZONE 'UTC'
        );

        COMMIT;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK;

            SELECT claim_number, claim_status
            INTO o_claim_number, o_claim_status
            FROM home_claims
            WHERE submission_id = p_submission_id;
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END submit_claim;

    PROCEDURE record_claim_viewed
    (
        p_claim_number IN varchar2
    )
    IS
        v_claim_id number;
    BEGIN
        BEGIN
            SELECT claim_id
            INTO v_claim_id
            FROM home_claims
            WHERE claim_number = p_claim_number;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                raise_application_error(-20020, 'Home claim was not found.');
        END;

        INSERT INTO claim_audit
        (
            claim_id,
            event_type,
            persona,
            occurred_at_utc
        )
        VALUES
        (
            v_claim_id,
            'ClaimViewed',
            'Adjuster',
            SYSTIMESTAMP AT TIME ZONE 'UTC'
        );

        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END record_claim_viewed;

    PROCEDURE transition_claim
    (
        p_claim_number IN varchar2,
        p_target_status IN varchar2,
        p_note IN varchar2
    )
    IS
        v_claim_id number;
        v_current_status varchar2(20);
        v_event_type varchar2(40);
    BEGIN
        IF trim(p_note) IS NULL THEN
            raise_application_error(-20021, 'A review note is required.');
        END IF;

        IF length(trim(p_note)) > 1000 THEN
            raise_application_error(-20022, 'The review note cannot exceed 1000 characters.');
        END IF;

        BEGIN
            SELECT claim_id, claim_status
            INTO v_claim_id, v_current_status
            FROM home_claims
            WHERE claim_number = p_claim_number
            FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                raise_application_error(-20020, 'Home claim was not found.');
        END;

        IF v_current_status = 'Submitted' AND p_target_status = 'In Review' THEN
            v_event_type := 'ReviewStarted';
        ELSIF v_current_status = 'In Review' AND p_target_status = 'Approved' THEN
            v_event_type := 'ClaimApproved';
        ELSE
            raise_application_error(-20023, 'The requested claim status transition is not allowed.');
        END IF;

        UPDATE home_claims
        SET claim_status = p_target_status
        WHERE claim_id = v_claim_id;

        INSERT INTO claim_audit
        (
            claim_id,
            event_type,
            persona,
            note,
            occurred_at_utc
        )
        VALUES
        (
            v_claim_id,
            v_event_type,
            'Adjuster',
            trim(p_note),
            SYSTIMESTAMP AT TIME ZONE 'UTC'
        );

        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END transition_claim;
END caldova_home_claims;
/
