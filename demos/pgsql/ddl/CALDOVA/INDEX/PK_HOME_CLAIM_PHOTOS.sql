-- Extract artifact: created by the primary key in CALDOVA\TABLE\HOME_CLAIM_PHOTOS.sql.
-- Do not install separately.
CREATE UNIQUE INDEX pk_home_claim_photos ON caldova.home_claim_photos USING btree (photo_id);
