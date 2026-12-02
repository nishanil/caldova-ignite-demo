ALTER TABLE caldova.home_claim_photos
    ADD CONSTRAINT fk_home_photos_claims
    FOREIGN KEY (claim_id) REFERENCES caldova.home_claims(claim_id);
