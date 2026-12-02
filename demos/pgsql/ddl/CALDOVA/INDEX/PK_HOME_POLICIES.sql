-- Extract artifact: created by the primary key in CALDOVA\TABLE\HOME_POLICIES.sql.
-- Do not install separately.
CREATE UNIQUE INDEX pk_home_policies ON caldova.home_policies USING btree (policy_number);
