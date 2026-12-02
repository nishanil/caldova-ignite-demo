-- DISPOSABLE DATABASE ONLY. Row changes roll back; sequence increments do not.
-- Requires install.sql and seed.sql. Never run this script in the persistent target.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = pg_catalog;
SET LOCAL timezone = 'Pacific/Honolulu';
DO $workflow_tests$
DECLARE
    v_claim_number varchar;
    v_claim_status varchar;
    v_duplicate_number varchar;
    v_duplicate_status varchar;
    v_claim_id bigint;
    v_case record;
    v_input jsonb;
    v_code text;
    v_passed integer := 0;
    v_photos text := '[
      {"fileName":"home-roof.jpg","storagePath":"golden/home-roof.jpg","contentType":"image/jpeg","sizeBytes":140000},
      {"fileName":"home-skylight.jpg","storagePath":"golden/home-skylight.jpg","contentType":"image/jpeg","sizeBytes":120000},
      {"fileName":"home-hallway.jpg","storagePath":"golden/home-hallway.jpg","contentType":"image/jpeg","sizeBytes":110000}
    ]';
BEGIN
    CALL caldova.submit_claim(
        'MIG_TEST_golden', 'HOME-CUST-7842', 'CH-20007842', TIMESTAMP '2026-09-24 23:59:59',
        ' Denver, Colorado ', ' Hail damage. ', ' Roof,Upstairs hallway ', ' Damaged shingles. ',
        v_photos, v_claim_number, v_claim_status
    );

    IF v_claim_number <> 'HOME-2026-000001' OR v_claim_status <> 'Submitted' THEN
        RAISE EXCEPTION 'Golden submission result mismatch: %, %', v_claim_number, v_claim_status;
    END IF;

    SELECT claim_id INTO STRICT v_claim_id
    FROM caldova.home_claims
    WHERE claim_number = v_claim_number AND submission_id = 'MIG_TEST_golden'
      AND incident_date = TIMESTAMP '2026-09-24 00:00:00'
      AND incident_location = 'Denver, Colorado'
      AND incident_description = 'Hail damage.'
      AND damaged_areas = 'Roof,Upstairs hallway'
      AND damage_description = 'Damaged shingles.'
      AND submitted_at_utc BETWEEN statement_timestamp() - INTERVAL '1 minute'
                               AND clock_timestamp() + INTERVAL '1 minute';

    IF (SELECT count(*) FROM caldova.home_claim_photos WHERE claim_id = v_claim_id) <> 3
       OR (SELECT count(*) FROM caldova.claim_audit
           WHERE claim_id = v_claim_id AND event_type = 'ClaimSubmitted' AND persona = 'Customer') <> 1 THEN
        RAISE EXCEPTION 'Golden photos or submission audit mismatch.';
    END IF;
    v_passed := v_passed + 1;

    CALL caldova.submit_claim(
        'MIG_TEST_golden', 'HOME-CUST-7842', 'CH-20007842', TIMESTAMP '2026-09-24',
        'Denver', 'Hail', 'Roof', 'Damage', v_photos, v_duplicate_number, v_duplicate_status
    );
    IF v_duplicate_number <> v_claim_number OR v_duplicate_status <> 'Submitted'
       OR (SELECT count(*) FROM caldova.home_claims) <> 1
       OR (SELECT count(*) FROM caldova.home_claim_photos) <> 3
       OR (SELECT count(*) FROM caldova.claim_audit) <> 1 THEN
        RAISE EXCEPTION 'Idempotent replay created duplicate data.';
    END IF;
    v_passed := v_passed + 1;

    CALL caldova.record_claim_viewed(v_claim_number);
    CALL caldova.transition_claim(v_claim_number, 'In Review', ' Reviewed property photos. ');
    CALL caldova.transition_claim(v_claim_number, 'Approved', ' Approved after review. ');

    IF (SELECT claim_status FROM caldova.home_claims WHERE claim_id = v_claim_id) <> 'Approved'
       OR (SELECT count(*) FROM caldova.claim_audit WHERE claim_id = v_claim_id) <> 4
       OR (SELECT count(*) FROM caldova.claim_audit
           WHERE claim_id = v_claim_id AND event_type = 'ClaimViewed' AND persona = 'Adjuster') <> 1
       OR (SELECT count(*) FROM caldova.claim_audit
           WHERE claim_id = v_claim_id AND event_type = 'ReviewStarted'
             AND persona = 'Adjuster' AND note = 'Reviewed property photos.') <> 1
       OR (SELECT count(*) FROM caldova.claim_audit
           WHERE claim_id = v_claim_id AND event_type = 'ClaimApproved'
             AND persona = 'Adjuster' AND note = 'Approved after review.') <> 1 THEN
        RAISE EXCEPTION 'Review workflow or audit history mismatch.';
    END IF;
    v_passed := v_passed + 1;

    CALL caldova.submit_claim(
        'MIG_TEST_golden', 'HOME-CUST-7842', 'CH-20007842', TIMESTAMP '2026-09-24',
        'Denver', 'Hail', 'Roof', 'Damage', v_photos, v_duplicate_number, v_duplicate_status
    );
    IF v_duplicate_number <> v_claim_number OR v_duplicate_status <> 'Approved'
       OR (SELECT count(*) FROM caldova.claim_audit) <> 4 THEN
        RAISE EXCEPTION 'Replay did not return the latest claim status.';
    END IF;
    v_passed := v_passed + 1;

    INSERT INTO caldova.home_policies
        (policy_number, customer_id, policy_status, coverage_start_date, coverage_end_date)
    VALUES ('MIG_TEST_inactive', 'HOME-CUST-7842', 'Inactive', DATE '2026-01-01', DATE '2026-12-31');

    FOR v_case IN
        SELECT * FROM (VALUES
            ('submission-null', '{"submission":null}'::jsonb, 'P2001'),
            ('submission-empty', '{"submission":""}'::jsonb, 'P2001'),
            ('submission-blank', '{"submission":"   "}'::jsonb, 'P2001'),
            ('customer-empty', '{"customer":""}'::jsonb, 'P2002'),
            ('policy-blank', '{"policy":" "}'::jsonb, 'P2003'),
            ('date-null', '{"incident":null}'::jsonb, 'P2004'),
            ('future-date', jsonb_build_object('incident',
                ((clock_timestamp() AT TIME ZONE 'UTC')::date + 1)::text), 'P2005'),
            ('location-empty', '{"location":""}'::jsonb, 'P2006'),
            ('description-empty', '{"description":""}'::jsonb, 'P2007'),
            ('areas-empty', '{"areas":""}'::jsonb, 'P2008'),
            ('damage-empty', '{"damage":""}'::jsonb, 'P2009'),
            ('photos-null', '{"photos":null}'::jsonb, 'P2010'),
            ('photos-malformed', '{"photos":"["}'::jsonb, 'P2010'),
            ('photos-object', '{"photos":"{}"}'::jsonb, 'P2010'),
            ('photos-scalar', '{"photos":"true"}'::jsonb, 'P2010'),
            ('photos-empty', '{"photos":"[]"}'::jsonb, 'P2011'),
            ('photo-missing-fields', '{"photos":"[{}]"}'::jsonb, 'P2012'),
            ('photo-null-element', '{"photos":"[null]"}'::jsonb, 'P2012'),
            ('photo-scalar-element', '{"photos":"[1]"}'::jsonb, 'P2012'),
            ('photo-empty-name', jsonb_build_object('photos',
                '[{"fileName":"","storagePath":"x","contentType":"image/jpeg","sizeBytes":1}]'), 'P2012'),
            ('photo-empty-path', jsonb_build_object('photos',
                '[{"fileName":"x","storagePath":" ","contentType":"image/jpeg","sizeBytes":1}]'), 'P2012'),
            ('photo-wrong-type', jsonb_build_object('photos',
                '[{"fileName":"x","storagePath":"x","contentType":"image/gif","sizeBytes":1}]'), 'P2012'),
            ('photo-zero-size', jsonb_build_object('photos',
                '[{"fileName":"x","storagePath":"x","contentType":"image/jpeg","sizeBytes":0}]'), 'P2012'),
            ('photo-oversize', jsonb_build_object('photos',
                '[{"fileName":"x","storagePath":"x","contentType":"image/jpeg","sizeBytes":10485761}]'), 'P2012'),
            ('photo-invalid-size', jsonb_build_object('photos',
                '[{"fileName":"x","storagePath":"x","contentType":"image/jpeg","sizeBytes":"bad"}]'), 'P2012'),
            ('photo-object-name', jsonb_build_object('photos',
                '[{"fileName":{},"storagePath":"x","contentType":"image/jpeg","sizeBytes":1}]'), 'P2012'),
            ('photo-long-name', jsonb_build_object('photos', jsonb_build_array(jsonb_build_object(
                'fileName', repeat('x', 261), 'storagePath', 'x',
                'contentType', 'image/jpeg', 'sizeBytes', 1))::text), 'P2012'),
            ('photo-long-path', jsonb_build_object('photos', jsonb_build_array(jsonb_build_object(
                'fileName', 'x', 'storagePath', repeat('x', 1001),
                'contentType', 'image/jpeg', 'sizeBytes', 1))::text), 'P2012'),
            ('policy-missing', '{"policy":"MIG_TEST_missing"}'::jsonb, 'P2013'),
            ('customer-mismatch', '{"customer":"MIG_TEST_other"}'::jsonb, 'P2013'),
            ('policy-inactive', '{"policy":"MIG_TEST_inactive"}'::jsonb, 'P2013'),
            ('outside-coverage', '{"incident":"2025-12-31"}'::jsonb, 'P2013'),
            ('invalid-input-before-replay',
                '{"submission":"MIG_TEST_golden","location":""}'::jsonb, 'P2006')
        ) AS cases(label, overrides, expected_code)
    LOOP
        v_input := jsonb_build_object(
            'submission', 'MIG_TEST_invalid_' || v_case.label,
            'customer', 'HOME-CUST-7842', 'policy', 'CH-20007842',
            'incident', '2026-09-24', 'location', 'Denver', 'description', 'Hail',
            'areas', 'Roof', 'damage', 'Damage', 'photos', v_photos
        ) || v_case.overrides;
        v_code := NULL;
        BEGIN
            CALL caldova.submit_claim(
                (v_input ->> 'submission')::varchar, (v_input ->> 'customer')::varchar,
                (v_input ->> 'policy')::varchar, (v_input ->> 'incident')::timestamp,
                (v_input ->> 'location')::varchar, (v_input ->> 'description')::varchar,
                (v_input ->> 'areas')::varchar, (v_input ->> 'damage')::varchar,
                v_input ->> 'photos', v_duplicate_number, v_duplicate_status
            );
        EXCEPTION
            WHEN SQLSTATE 'P2001' OR SQLSTATE 'P2002' OR SQLSTATE 'P2003'
                OR SQLSTATE 'P2004' OR SQLSTATE 'P2005' OR SQLSTATE 'P2006'
                OR SQLSTATE 'P2007' OR SQLSTATE 'P2008' OR SQLSTATE 'P2009'
                OR SQLSTATE 'P2010' OR SQLSTATE 'P2011' OR SQLSTATE 'P2012'
                OR SQLSTATE 'P2013' THEN
                GET STACKED DIAGNOSTICS v_code = RETURNED_SQLSTATE;
        END;

        IF v_code IS DISTINCT FROM v_case.expected_code THEN
            RAISE EXCEPTION 'Case %: expected %, got %', v_case.label, v_case.expected_code, v_code;
        END IF;
        IF EXISTS (SELECT 1 FROM caldova.home_claims
                   WHERE submission_id = 'MIG_TEST_invalid_' || v_case.label) THEN
            RAISE EXCEPTION 'Case % left a claim behind.', v_case.label;
        END IF;
        v_passed := v_passed + 1;
    END LOOP;

    FOR v_case IN
        SELECT * FROM (VALUES
            ('missing-view', 'view', 'MIG_TEST_missing', 'In Review', 'Note', 'P2020'),
            ('missing-transition', 'transition', 'MIG_TEST_missing', 'In Review', 'Note', 'P2020'),
            ('note-empty', 'transition', v_claim_number::text, 'In Review', '', 'P2021'),
            ('note-blank', 'transition', v_claim_number::text, 'In Review', ' ', 'P2021'),
            ('note-long', 'transition', v_claim_number::text, 'In Review', repeat('x', 1001), 'P2022'),
            ('repeat-approval', 'transition', v_claim_number::text, 'Approved', 'Note', 'P2023'),
            ('reverse-transition', 'transition', v_claim_number::text, 'In Review', 'Note', 'P2023')
        ) AS cases(label, action, claim_number, target_status, note, expected_code)
    LOOP
        v_code := NULL;
        BEGIN
            IF v_case.action = 'view' THEN
                CALL caldova.record_claim_viewed(v_case.claim_number::varchar);
            ELSE
                CALL caldova.transition_claim(
                    v_case.claim_number::varchar, v_case.target_status::varchar, v_case.note::varchar
                );
            END IF;
        EXCEPTION
            WHEN SQLSTATE 'P2020' OR SQLSTATE 'P2021'
                OR SQLSTATE 'P2022' OR SQLSTATE 'P2023' THEN
                GET STACKED DIAGNOSTICS v_code = RETURNED_SQLSTATE;
        END;
        IF v_code IS DISTINCT FROM v_case.expected_code THEN
            RAISE EXCEPTION 'Case %: expected %, got %', v_case.label, v_case.expected_code, v_code;
        END IF;
        v_passed := v_passed + 1;
    END LOOP;

    CALL caldova.submit_claim(
        'MIG_TEST_boundaries', 'HOME-CUST-7842', 'CH-20007842', TIMESTAMP '2026-01-01',
        'Denver', 'Hail', 'Roof', 'Damage',
        '[{"fileName":"x.png","storagePath":"x","contentType":"image/png","sizeBytes":10485760},
          {"fileName":"y.jpg","storagePath":"y","contentType":"image/jpeg","sizeBytes":"1"}]',
        v_duplicate_number, v_duplicate_status
    );
    CALL caldova.transition_claim(v_duplicate_number, 'In Review', repeat('x', 1000)::varchar);
    IF (SELECT count(*) FROM caldova.home_claim_photos AS p
        JOIN caldova.home_claims AS c ON c.claim_id = p.claim_id
        WHERE c.submission_id = 'MIG_TEST_boundaries'
          AND p.size_bytes IN (1, 10485760)) <> 2 THEN
        RAISE EXCEPTION 'Photo size or policy start boundary mismatch.';
    END IF;
    v_passed := v_passed + 1;

    v_code := NULL;
    BEGIN
        CALL caldova.transition_claim(v_duplicate_number, 'Submitted', 'Invalid reverse transition.');
    EXCEPTION
        WHEN SQLSTATE 'P2023' THEN v_code := SQLSTATE;
    END;
    IF v_code IS DISTINCT FROM 'P2023' THEN
        RAISE EXCEPTION 'Reverse transition was not rejected.';
    END IF;
    v_passed := v_passed + 1;

    v_code := NULL;
    BEGIN
        CALL caldova.submit_claim(
            'MIG_TEST_atomic_photo', 'HOME-CUST-7842', 'CH-20007842', TIMESTAMP '2026-09-24',
            'Denver', 'Hail', 'Roof', 'Damage',
            '[{"fileName":"x","storagePath":"x","contentType":"image/jpeg","sizeBytes":0.1}]',
            v_duplicate_number, v_duplicate_status
        );
    EXCEPTION
        WHEN check_violation THEN v_code := SQLSTATE;
    END;
    IF v_code IS DISTINCT FROM '23514'
       OR EXISTS (SELECT 1 FROM caldova.home_claims WHERE submission_id = 'MIG_TEST_atomic_photo') THEN
        RAISE EXCEPTION 'Failed photo insert did not atomically undo its claim.';
    END IF;
    v_passed := v_passed + 1;

    PERFORM setval('caldova.home_claim_number_seq'::regclass, 1, false);
    v_code := NULL;
    BEGIN
        CALL caldova.submit_claim(
            'MIG_TEST_number_collision', 'HOME-CUST-7842', 'CH-20007842', TIMESTAMP '2026-09-24',
            'Denver', 'Hail', 'Roof', 'Damage', v_photos, v_duplicate_number, v_duplicate_status
        );
    EXCEPTION
        WHEN unique_violation THEN v_code := SQLSTATE;
    END;
    IF v_code IS DISTINCT FROM '23505'
       OR EXISTS (SELECT 1 FROM caldova.home_claims WHERE submission_id = 'MIG_TEST_number_collision') THEN
        RAISE EXCEPTION 'An unrelated uniqueness conflict was hidden.';
    END IF;
    PERFORM setval('caldova.home_claim_number_seq'::regclass, 100, true);
    v_passed := v_passed + 1;

    RAISE NOTICE 'WORKFLOW_CASES_PASSED=%', v_passed;
END;
$workflow_tests$;
ROLLBACK;

DO $rollback_check$
BEGIN
    IF (SELECT count(*) FROM caldova.home_claims) <> 0
       OR (SELECT count(*) FROM caldova.home_claim_photos) <> 0
       OR (SELECT count(*) FROM caldova.claim_audit) <> 0
       OR (SELECT count(*) FROM caldova.home_policies) <> 1
       OR (SELECT count(*) FROM caldova.customers) <> 1
       OR (SELECT count(*) FROM caldova.properties) <> 1 THEN
        RAISE EXCEPTION 'Caller rollback failed to remove test rows or preserve seed data.';
    END IF;
END;
$rollback_check$;
