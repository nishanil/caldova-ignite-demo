ALTER TABLE caldova.home_policies
    ADD CONSTRAINT fk_home_policies_customers
    FOREIGN KEY (customer_id) REFERENCES caldova.customers(customer_id);
