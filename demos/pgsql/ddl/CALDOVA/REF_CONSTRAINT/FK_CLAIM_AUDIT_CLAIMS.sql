ALTER TABLE caldova.claim_audit
    ADD CONSTRAINT fk_claim_audit_claims
    FOREIGN KEY (claim_id) REFERENCES caldova.home_claims(claim_id);
