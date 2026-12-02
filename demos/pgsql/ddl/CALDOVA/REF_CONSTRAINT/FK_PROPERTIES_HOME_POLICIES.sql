ALTER TABLE caldova.properties
    ADD CONSTRAINT fk_properties_home_policies
    FOREIGN KEY (policy_number) REFERENCES caldova.home_policies(policy_number);
