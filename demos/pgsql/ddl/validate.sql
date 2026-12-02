-- Read-only PostgreSQL 16 catalog validation; no sequence values are consumed.
\set ON_ERROR_STOP on
DO $validate$
DECLARE
    v_difference text;
BEGIN
    IF current_setting('server_version_num')::integer < 160015
       OR current_setting('server_version_num')::integer >= 170000 THEN
        RAISE EXCEPTION 'Expected PostgreSQL 16.15 or a later PostgreSQL 16 patch release.';
    END IF;

    WITH expected(table_name, column_name, data_type, not_null, identity_kind) AS
    (
        VALUES
        ('customers', 'customer_id', 'character varying(32)', true, ''),
        ('customers', 'full_name', 'character varying(200)', true, ''),
        ('home_policies', 'policy_number', 'character varying(32)', true, ''),
        ('home_policies', 'customer_id', 'character varying(32)', true, ''),
        ('home_policies', 'policy_status', 'character varying(20)', true, ''),
        ('home_policies', 'coverage_start_date', 'timestamp(0) without time zone', true, ''),
        ('home_policies', 'coverage_end_date', 'timestamp(0) without time zone', true, ''),
        ('properties', 'property_id', 'bigint', true, 'd'),
        ('properties', 'policy_number', 'character varying(32)', true, ''),
        ('properties', 'property_type', 'character varying(80)', true, ''),
        ('properties', 'address_line1', 'character varying(200)', true, ''),
        ('properties', 'city', 'character varying(100)', true, ''),
        ('properties', 'state_code', 'character varying(2)', true, ''),
        ('properties', 'postal_code', 'character varying(10)', true, ''),
        ('home_claims', 'claim_id', 'bigint', true, 'd'),
        ('home_claims', 'claim_number', 'character varying(32)', true, ''),
        ('home_claims', 'submission_id', 'character varying(64)', true, ''),
        ('home_claims', 'policy_number', 'character varying(32)', true, ''),
        ('home_claims', 'customer_id', 'character varying(32)', true, ''),
        ('home_claims', 'claim_status', 'character varying(20)', true, ''),
        ('home_claims', 'incident_date', 'timestamp(0) without time zone', true, ''),
        ('home_claims', 'incident_location', 'character varying(300)', true, ''),
        ('home_claims', 'incident_description', 'character varying(2000)', true, ''),
        ('home_claims', 'damaged_areas', 'character varying(500)', true, ''),
        ('home_claims', 'damage_description', 'character varying(2000)', true, ''),
        ('home_claims', 'submitted_at_utc', 'timestamp with time zone', true, ''),
        ('home_claim_photos', 'photo_id', 'bigint', true, 'd'),
        ('home_claim_photos', 'claim_id', 'bigint', true, ''),
        ('home_claim_photos', 'file_name', 'character varying(260)', true, ''),
        ('home_claim_photos', 'storage_path', 'character varying(1000)', true, ''),
        ('home_claim_photos', 'content_type', 'character varying(100)', true, ''),
        ('home_claim_photos', 'size_bytes', 'bigint', true, ''),
        ('claim_audit', 'audit_id', 'bigint', true, 'd'),
        ('claim_audit', 'claim_id', 'bigint', true, ''),
        ('claim_audit', 'event_type', 'character varying(40)', true, ''),
        ('claim_audit', 'persona', 'character varying(20)', true, ''),
        ('claim_audit', 'note', 'character varying(1000)', false, ''),
        ('claim_audit', 'occurred_at_utc', 'timestamp with time zone', true, '')
    ),
    actual AS
    (
        SELECT c.relname::text AS table_name, a.attname::text AS column_name,
            pg_catalog.format_type(a.atttypid, a.atttypmod) AS data_type,
            a.attnotnull AS not_null, a.attidentity::text AS identity_kind
        FROM pg_catalog.pg_class AS c
        JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
        JOIN pg_catalog.pg_attribute AS a ON a.attrelid = c.oid
        WHERE n.nspname = 'caldova' AND c.relkind = 'r'
          AND a.attnum > 0 AND NOT a.attisdropped
    )
    SELECT coalesce(e.table_name, a.table_name) || '.' || coalesce(e.column_name, a.column_name)
    INTO v_difference
    FROM expected AS e
    FULL JOIN actual AS a USING (table_name, column_name)
    WHERE (e.data_type, e.not_null, e.identity_kind)
        IS DISTINCT FROM (a.data_type, a.not_null, a.identity_kind)
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'Column contract mismatch: %', v_difference;
    END IF;

    WITH expected(table_name, constraint_name, kind) AS
    (
        VALUES
        ('customers', 'pk_customers', 'p'),
        ('home_policies', 'pk_home_policies', 'p'),
        ('home_policies', 'fk_home_policies_customers', 'f'),
        ('home_policies', 'ck_home_policies_status', 'c'),
        ('home_policies', 'ck_home_policies_dates', 'c'),
        ('properties', 'pk_properties', 'p'),
        ('properties', 'fk_properties_home_policies', 'f'),
        ('home_claims', 'pk_home_claims', 'p'),
        ('home_claims', 'uq_home_claims_number', 'u'),
        ('home_claims', 'uq_home_claims_submission', 'u'),
        ('home_claims', 'fk_home_claims_policies', 'f'),
        ('home_claims', 'fk_home_claims_customers', 'f'),
        ('home_claims', 'ck_home_claims_status', 'c'),
        ('home_claim_photos', 'pk_home_claim_photos', 'p'),
        ('home_claim_photos', 'fk_home_photos_claims', 'f'),
        ('home_claim_photos', 'ck_home_photos_content_type', 'c'),
        ('home_claim_photos', 'ck_home_photos_size', 'c'),
        ('claim_audit', 'pk_claim_audit', 'p'),
        ('claim_audit', 'fk_claim_audit_claims', 'f'),
        ('claim_audit', 'ck_claim_audit_event_type', 'c'),
        ('claim_audit', 'ck_claim_audit_persona', 'c')
    ),
    actual AS
    (
        SELECT c.relname::text AS table_name, k.conname::text AS constraint_name,
            k.contype::text AS kind, k.convalidated
        FROM pg_catalog.pg_constraint AS k
        JOIN pg_catalog.pg_class AS c ON c.oid = k.conrelid
        JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
        WHERE n.nspname = 'caldova'
    )
    SELECT coalesce(e.constraint_name, a.constraint_name)
    INTO v_difference
    FROM expected AS e
    FULL JOIN actual AS a USING (table_name, constraint_name)
    WHERE e.kind IS DISTINCT FROM a.kind OR a.convalidated IS DISTINCT FROM true
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'Constraint contract mismatch: %', v_difference;
    END IF;

    IF (SELECT count(*) FROM pg_catalog.pg_class
        WHERE relnamespace = 'caldova'::regnamespace AND relkind = 'r') <> 6
       OR (SELECT count(*) FROM pg_catalog.pg_class
           WHERE relnamespace = 'caldova'::regnamespace AND relkind = 'i') <> 8
       OR (SELECT count(*) FROM pg_catalog.pg_class
           WHERE relnamespace = 'caldova'::regnamespace AND relkind = 'S') <> 5 THEN
        RAISE EXCEPTION 'Expected six tables, eight backing indexes, and five sequences.';
    END IF;

    IF EXISTS
    (
        SELECT 1 FROM pg_catalog.pg_index AS i
        JOIN pg_catalog.pg_class AS c ON c.oid = i.indexrelid
        WHERE c.relnamespace = 'caldova'::regnamespace
          AND (NOT i.indisvalid OR NOT i.indisready)
    ) THEN
        RAISE EXCEPTION 'An index is not valid or ready.';
    END IF;

    IF (SELECT count(*) FROM pg_catalog.pg_sequence AS s
        JOIN pg_catalog.pg_class AS c ON c.oid = s.seqrelid
        WHERE c.relnamespace = 'caldova'::regnamespace
          AND s.seqtypid = 'bigint'::regtype
          AND s.seqstart = 1 AND s.seqincrement = 1 AND s.seqmin = 1
          AND s.seqmax = 9223372036854775807 AND s.seqcache = 1 AND NOT s.seqcycle) <> 5 THEN
        RAISE EXCEPTION 'Sequence definition mismatch.';
    END IF;

    IF pg_get_serial_sequence('caldova.properties', 'property_id')
            IS DISTINCT FROM 'caldova.properties_property_id_seq'
       OR pg_get_serial_sequence('caldova.home_claims', 'claim_id')
            IS DISTINCT FROM 'caldova.home_claims_claim_id_seq'
       OR pg_get_serial_sequence('caldova.home_claim_photos', 'photo_id')
            IS DISTINCT FROM 'caldova.home_claim_photos_photo_id_seq'
       OR pg_get_serial_sequence('caldova.claim_audit', 'audit_id')
            IS DISTINCT FROM 'caldova.claim_audit_audit_id_seq' THEN
        RAISE EXCEPTION 'Identity sequence ownership mismatch.';
    END IF;

    WITH expected(routine_name, arguments, modes, output_types) AS
    (
        VALUES
        ('submit_claim',
         'character varying, character varying, character varying, timestamp without time zone, character varying, character varying, character varying, character varying, text',
         ARRAY['i','i','i','i','i','i','i','i','i','o','o']::"char"[],
         ARRAY['character varying'::regtype::oid, 'character varying'::regtype::oid]),
        ('record_claim_viewed', 'character varying', NULL::"char"[], NULL::oid[]),
        ('transition_claim', 'character varying, character varying, character varying',
         NULL::"char"[], NULL::oid[])
    )
    SELECT e.routine_name
    INTO v_difference
    FROM expected AS e
    LEFT JOIN pg_catalog.pg_proc AS p
        ON p.pronamespace = 'caldova'::regnamespace AND p.proname = e.routine_name
       AND pg_catalog.oidvectortypes(p.proargtypes) = e.arguments
    LEFT JOIN pg_catalog.pg_language AS l ON l.oid = p.prolang
    WHERE p.oid IS NULL OR p.prokind <> 'p' OR p.prosecdef OR l.lanname <> 'plpgsql'
       OR p.proargmodes IS DISTINCT FROM e.modes
       OR p.proallargtypes[10:11] IS DISTINCT FROM e.output_types
    LIMIT 1;

    IF FOUND OR (SELECT count(*) FROM pg_catalog.pg_proc
                 WHERE pronamespace = 'caldova'::regnamespace) <> 3 THEN
        RAISE EXCEPTION 'Procedure contract mismatch: %', coalesce(v_difference, 'routine count');
    END IF;
END;
$validate$;
