-- Read-only verification of every value in the converted three-row seed.
\set ON_ERROR_STOP on
DO $validate_seed$
BEGIN
    IF (SELECT count(*) FROM caldova.customers
        WHERE customer_id = 'HOME-CUST-7842' AND full_name = 'Jordan Lee') <> 1 THEN
        RAISE EXCEPTION 'The expected seeded Home customer was not found.';
    END IF;

    IF (SELECT count(*) FROM caldova.home_policies
        WHERE policy_number = 'CH-20007842'
          AND customer_id = 'HOME-CUST-7842'
          AND policy_status = 'Active'
          AND coverage_start_date = TIMESTAMP '2026-01-01 00:00:00'
          AND coverage_end_date = TIMESTAMP '2026-12-31 00:00:00') <> 1 THEN
        RAISE EXCEPTION 'The expected seeded Home policy was not found.';
    END IF;

    IF (SELECT count(*) FROM caldova.properties
        WHERE policy_number = 'CH-20007842'
          AND property_type = 'Single-family home'
          AND address_line1 = '1842 Aspen Ridge Drive'
          AND city = 'Denver' AND state_code = 'CO' AND postal_code = '80206') <> 1 THEN
        RAISE EXCEPTION 'The expected seeded Home property was not found.';
    END IF;
END;
$validate_seed$;
