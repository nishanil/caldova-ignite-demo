-- Extract artifact: created by the primary key in CALDOVA\TABLE\HOME_CLAIMS.sql.
-- Do not install separately.
CREATE UNIQUE INDEX pk_home_claims ON caldova.home_claims USING btree (claim_id);
