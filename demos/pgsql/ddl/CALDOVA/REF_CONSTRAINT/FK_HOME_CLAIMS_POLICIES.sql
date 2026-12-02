ALTER TABLE caldova.home_claims
    ADD CONSTRAINT fk_home_claims_policies
    FOREIGN KEY (policy_number) REFERENCES caldova.home_policies(policy_number);
