package com.caldova.home.claim;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest(properties = {
    "caldova.photos.root=/tmp/caldova-home-test-photos"
})
@EnabledIfEnvironmentVariable(named = "HOME_INTEGRATION_TESTS", matches = "true")
class HomeClaimRepositoryIntegrationTest {

    @Autowired
    private HomeClaimRepository repository;

    @Test
    void findsPolicyAndSubmitsClaimThroughTheOraclePackage() {
        assertThat(repository.findPolicy("HOME-CUST-7842", "CH-20007842")).isPresent();

        ClaimDraft draft = new ClaimDraft();
        draft.setSubmissionId("integration-" + UUID.randomUUID());
        draft.setPolicyNumber("CH-20007842");
        draft.setIncidentDate(LocalDate.of(2026, 9, 24));
        draft.setIncidentLocation("Denver, Colorado");
        draft.setIncidentDescription("A severe hailstorm damaged the insured home.");
        draft.setDamagedAreas(List.of("Roof", "Upstairs hallway"));
        draft.setDamageDescription("Roof, skylight, and hallway ceiling damage.");
        draft.setPhotos(List.of(
            new StoredPhoto(
                0,
                "home-roof.jpg",
                "submissions/integration/home-roof.jpg",
                "image/jpeg",
                100
            )
        ));

        SubmissionResult first = repository.submitClaim(draft, "HOME-CUST-7842");
        SubmissionResult retry = repository.submitClaim(draft, "HOME-CUST-7842");

        assertThat(first.getClaimNumber()).startsWith("HOME-2026-");
        assertThat(retry.getClaimNumber()).isEqualTo(first.getClaimNumber());
        assertThat(repository.findBySubmissionId(draft.getSubmissionId())).isPresent();
    }
}
