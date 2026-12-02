-- Extract artifact: created by the primary key in CALDOVA\TABLE\CUSTOMERS.sql.
-- Do not install separately.
CREATE UNIQUE INDEX pk_customers ON caldova.customers USING btree (customer_id);
