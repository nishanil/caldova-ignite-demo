-- PostgreSQL 16.15. Run with psql -X --set=ON_ERROR_STOP=1 --file=install.sql.
-- Requires an absent or empty caldova schema. Never drops or replaces objects.
-- Seed data is installed separately using seed.sql.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL standard_conforming_strings = on;
SET LOCAL search_path = pg_catalog;
SET LOCAL check_function_bodies = on;
DO $install_guard$
BEGIN
    IF current_setting('server_version_num')::integer < 160015
       OR current_setting('server_version_num')::integer >= 170000 THEN
        RAISE EXCEPTION 'This DDL targets PostgreSQL 16.15 or a later PostgreSQL 16 patch release.';
    END IF;

    IF EXISTS
    (
        SELECT 1
        FROM pg_catalog.pg_namespace AS n
        JOIN pg_catalog.pg_depend AS d
            ON d.refclassid = 'pg_catalog.pg_namespace'::regclass
           AND d.refobjid = n.oid
        WHERE n.nspname = 'caldova'
    ) THEN
        RAISE EXCEPTION 'caldova must be empty; existing objects will not be replaced.';
    END IF;
END;
$install_guard$;
CREATE SCHEMA IF NOT EXISTS caldova;
\ir 'CALDOVA/SEQUENCE/HOME_CLAIM_NUMBER_SEQ.sql'
\ir 'CALDOVA/TABLE/CUSTOMERS.sql'
\ir 'CALDOVA/TABLE/HOME_POLICIES.sql'
\ir 'CALDOVA/TABLE/PROPERTIES.sql'
\ir 'CALDOVA/TABLE/HOME_CLAIMS.sql'
\ir 'CALDOVA/TABLE/HOME_CLAIM_PHOTOS.sql'
\ir 'CALDOVA/TABLE/CLAIM_AUDIT.sql'
\ir 'CALDOVA/REF_CONSTRAINT/FK_HOME_POLICIES_CUSTOMERS.sql'
\ir 'CALDOVA/REF_CONSTRAINT/FK_PROPERTIES_HOME_POLICIES.sql'
\ir 'CALDOVA/REF_CONSTRAINT/FK_HOME_CLAIMS_POLICIES.sql'
\ir 'CALDOVA/REF_CONSTRAINT/FK_HOME_CLAIMS_CUSTOMERS.sql'
\ir 'CALDOVA/REF_CONSTRAINT/FK_HOME_PHOTOS_CLAIMS.sql'
\ir 'CALDOVA/REF_CONSTRAINT/FK_CLAIM_AUDIT_CLAIMS.sql'
\ir 'CALDOVA/PROCEDURE/SUBMIT_CLAIM.sql'
\ir 'CALDOVA/PROCEDURE/RECORD_CLAIM_VIEWED.sql'
\ir 'CALDOVA/PROCEDURE/TRANSITION_CLAIM.sql'
\ir 'validate.sql'
COMMIT;
