ALTER TABLE caldova.home_claims
    ADD CONSTRAINT fk_home_claims_customers
    FOREIGN KEY (customer_id) REFERENCES caldova.customers(customer_id);
