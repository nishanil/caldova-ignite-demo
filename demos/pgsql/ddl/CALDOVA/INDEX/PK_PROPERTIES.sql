-- Extract artifact: created by the primary key in CALDOVA\TABLE\PROPERTIES.sql.
-- Do not install separately.
CREATE UNIQUE INDEX pk_properties ON caldova.properties USING btree (property_id);
