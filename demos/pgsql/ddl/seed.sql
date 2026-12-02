-- Converted from home-oracle\002-seed.sql. Inserts exactly three rows.
-- Deliberately fails on conflicts instead of replacing existing data.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = pg_catalog;

INSERT INTO caldova.customers (customer_id, full_name)
VALUES ('HOME-CUST-7842', 'Jordan Lee');

INSERT INTO caldova.home_policies
(
    policy_number, customer_id, policy_status, coverage_start_date, coverage_end_date
)
VALUES
(
    'CH-20007842', 'HOME-CUST-7842', 'Active',
    TIMESTAMP '2026-01-01 00:00:00', TIMESTAMP '2026-12-31 00:00:00'
);

INSERT INTO caldova.properties
(
    policy_number, property_type, address_line1, city, state_code, postal_code
)
VALUES
(
    'CH-20007842', 'Single-family home', '1842 Aspen Ridge Drive',
    'Denver', 'CO', '80206'
);

\ir 'validate_seed.sql'
COMMIT;
