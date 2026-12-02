@reset.sql

DECLARE
    v_claim_number varchar2(32);
    v_duplicate_claim_number varchar2(32);
    v_claim_status varchar2(20);
    v_duplicate_claim_status varchar2(20);
    v_claim_count number;
    v_photo_count number;
    v_submitted_audit_count number;
    v_viewed_audit_count number;
    v_transition_audit_count number;
    v_photos_json clob := '[
      {
        "fileName": "home-roof.jpg",
        "storagePath": "HOME-2026-000001/home-roof.jpg",
        "contentType": "image/jpeg",
        "sizeBytes": 140000
      },
      {
        "fileName": "home-skylight.jpg",
        "storagePath": "HOME-2026-000001/home-skylight.jpg",
        "contentType": "image/jpeg",
        "sizeBytes": 120000
      },
      {
        "fileName": "home-hallway.jpg",
        "storagePath": "HOME-2026-000001/home-hallway.jpg",
        "contentType": "image/jpeg",
        "sizeBytes": 110000
      }
    ]';
BEGIN
    caldova_home_claims.submit_claim
    (
        p_submission_id => 'home-golden-submission',
        p_customer_id => 'HOME-CUST-7842',
        p_policy_number => 'CH-20007842',
        p_incident_date => DATE '2026-09-24',
        p_incident_location => 'Denver, Colorado',
        p_incident_description => 'A severe hailstorm damaged the insured home.',
        p_damaged_areas => 'Roof,Upstairs hallway',
        p_damage_description =>
            'Hail damaged roof shingles and cracked a skylight, allowing water to stain the upstairs hallway ceiling.',
        p_photos_json => v_photos_json,
        o_claim_number => v_claim_number,
        o_claim_status => v_claim_status
    );

    caldova_home_claims.submit_claim
    (
        p_submission_id => 'home-golden-submission',
        p_customer_id => 'HOME-CUST-7842',
        p_policy_number => 'CH-20007842',
        p_incident_date => DATE '2026-09-24',
        p_incident_location => 'Denver, Colorado',
        p_incident_description => 'A severe hailstorm damaged the insured home.',
        p_damaged_areas => 'Roof,Upstairs hallway',
        p_damage_description =>
            'Hail damaged roof shingles and cracked a skylight, allowing water to stain the upstairs hallway ceiling.',
        p_photos_json => v_photos_json,
        o_claim_number => v_duplicate_claim_number,
        o_claim_status => v_duplicate_claim_status
    );

    IF v_claim_number <> 'HOME-2026-000001'
       OR v_duplicate_claim_number <> v_claim_number
       OR v_claim_status <> 'Submitted'
       OR v_duplicate_claim_status <> v_claim_status THEN
        raise_application_error(-20200, 'Home claim result or idempotency validation failed.');
    END IF;

    SELECT COUNT(*)
    INTO v_claim_count
    FROM home_claims
    WHERE claim_number = 'HOME-2026-000001'
      AND submission_id = 'home-golden-submission';

    IF v_claim_count <> 1 THEN
        raise_application_error(-20201, 'Expected one Home claim.');
    END IF;

    SELECT COUNT(*)
    INTO v_photo_count
    FROM home_claim_photos p
    INNER JOIN home_claims c ON c.claim_id = p.claim_id
    WHERE c.claim_number = 'HOME-2026-000001';

    IF v_photo_count <> 3 THEN
        raise_application_error(-20202, 'Expected three Home claim photos.');
    END IF;

    SELECT COUNT(*)
    INTO v_submitted_audit_count
    FROM claim_audit a
    INNER JOIN home_claims c ON c.claim_id = a.claim_id
    WHERE c.claim_number = 'HOME-2026-000001'
      AND a.event_type = 'ClaimSubmitted'
      AND a.persona = 'Customer';

    IF v_submitted_audit_count <> 1 THEN
        raise_application_error(-20203, 'Expected one Home claim-submitted audit event.');
    END IF;

    caldova_home_claims.record_claim_viewed('HOME-2026-000001');

    SELECT COUNT(*)
    INTO v_viewed_audit_count
    FROM claim_audit a
    INNER JOIN home_claims c ON c.claim_id = a.claim_id
    WHERE c.claim_number = 'HOME-2026-000001'
      AND a.event_type = 'ClaimViewed'
      AND a.persona = 'Adjuster';

    IF v_viewed_audit_count <> 1 THEN
        raise_application_error(-20204, 'Expected one Home claim-viewed audit event.');
    END IF;

    caldova_home_claims.transition_claim
    (
        'HOME-2026-000001',
        'In Review',
        'Reviewed property photos and confirmed hail damage.'
    );

    caldova_home_claims.transition_claim
    (
        'HOME-2026-000001',
        'Approved',
        'Approved after completing the property damage review.'
    );

    SELECT COUNT(*)
    INTO v_claim_count
    FROM home_claims
    WHERE claim_number = 'HOME-2026-000001'
      AND claim_status = 'Approved';

    IF v_claim_count <> 1 THEN
        raise_application_error(-20205, 'Expected the Home claim to be approved.');
    END IF;

    SELECT COUNT(*)
    INTO v_transition_audit_count
    FROM claim_audit a
    INNER JOIN home_claims c ON c.claim_id = a.claim_id
    WHERE c.claim_number = 'HOME-2026-000001'
      AND a.event_type IN ('ReviewStarted', 'ClaimApproved')
      AND a.persona = 'Adjuster'
      AND trim(a.note) IS NOT NULL;

    IF v_transition_audit_count <> 2 THEN
        raise_application_error(-20206, 'Expected two noted Home review transitions.');
    END IF;

    BEGIN
        caldova_home_claims.transition_claim
        (
            'HOME-2026-000001',
            'Approved',
            'Invalid repeat approval.'
        );
        raise_application_error(-20207, 'Expected the repeated Home approval to be rejected.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20023 THEN
                RAISE;
            END IF;
    END;

    DBMS_OUTPUT.PUT_LINE('Home claim and review workflow contract test passed.');
END;
/
