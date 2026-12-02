-- Extract artifact: created by the unique constraint in CALDOVA\TABLE\HOME_CLAIMS.sql.
-- Do not install separately.
CREATE UNIQUE INDEX uq_home_claims_submission ON caldova.home_claims USING btree (submission_id);
