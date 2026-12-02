-- Extract artifact: created by the unique constraint in CALDOVA\TABLE\HOME_CLAIMS.sql.
-- Do not install separately.
CREATE UNIQUE INDEX uq_home_claims_number ON caldova.home_claims USING btree (claim_number);
