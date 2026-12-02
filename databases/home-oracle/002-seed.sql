INSERT INTO customers (customer_id, full_name)
VALUES ('HOME-CUST-7842', 'Jordan Lee');

INSERT INTO home_policies
(
    policy_number,
    customer_id,
    policy_status,
    coverage_start_date,
    coverage_end_date
)
VALUES
(
    'CH-20007842',
    'HOME-CUST-7842',
    'Active',
    DATE '2026-01-01',
    DATE '2026-12-31'
);

INSERT INTO properties
(
    policy_number,
    property_type,
    address_line1,
    city,
    state_code,
    postal_code
)
VALUES
(
    'CH-20007842',
    'Single-family home',
    '1842 Aspen Ridge Drive',
    'Denver',
    'CO',
    '80206'
);

COMMIT;
