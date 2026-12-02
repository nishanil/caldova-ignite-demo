-- Extract artifact: created by the primary key in CALDOVA\TABLE\CLAIM_AUDIT.sql.
-- Do not install separately.
CREATE UNIQUE INDEX pk_claim_audit ON caldova.claim_audit USING btree (audit_id);
