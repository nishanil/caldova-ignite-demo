DECLARE
    v_customer_count number;
    v_policy_count number;
    v_property_count number;
BEGIN
    SELECT COUNT(*)
    INTO v_customer_count
    FROM customers
    WHERE customer_id = 'HOME-CUST-7842';

    IF v_customer_count <> 1 THEN
        raise_application_error(-20100, 'Expected seeded Home customer was not found.');
    END IF;

    SELECT COUNT(*)
    INTO v_policy_count
    FROM home_policies
    WHERE policy_number = 'CH-20007842'
      AND customer_id = 'HOME-CUST-7842'
      AND policy_status = 'Active'
      AND coverage_start_date = DATE '2026-01-01'
      AND coverage_end_date = DATE '2026-12-31';

    IF v_policy_count <> 1 THEN
        raise_application_error(-20101, 'Expected seeded Home policy was not found.');
    END IF;

    SELECT COUNT(*)
    INTO v_property_count
    FROM properties
    WHERE policy_number = 'CH-20007842'
      AND address_line1 = '1842 Aspen Ridge Drive'
      AND city = 'Denver'
      AND state_code = 'CO'
      AND postal_code = '80206';

    IF v_property_count <> 1 THEN
        raise_application_error(-20102, 'Expected seeded property was not found.');
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Home database seed validation passed. Customers=' ||
        v_customer_count ||
        ', Policies=' ||
        v_policy_count ||
        ', Properties=' ||
        v_property_count
    );
END;
/
