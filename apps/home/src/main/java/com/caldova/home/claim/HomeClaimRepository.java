package com.caldova.home.claim;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.sql.CallableStatement;
import java.sql.Clob;
import java.sql.Date;
import java.sql.SQLException;
import java.sql.Types;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;
import javax.sql.DataSource;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class HomeClaimRepository {

    private static final String ADDRESS_EXPRESSION =
        "p.address_line1 || ', ' || p.city || ', ' || p.state_code || ' ' || p.postal_code";

    private final JdbcTemplate jdbcTemplate;
    private final DataSource dataSource;
    private final ObjectMapper objectMapper;

    public HomeClaimRepository(JdbcTemplate jdbcTemplate, DataSource dataSource, ObjectMapper objectMapper) {
        this.jdbcTemplate = jdbcTemplate;
        this.dataSource = dataSource;
        this.objectMapper = objectMapper;
    }

    public Optional<HomePolicy> findPolicy(String customerId, String policyNumber) {
        String sql = """
            SELECT hp.policy_number,
                   hp.customer_id,
                   c.full_name,
                   hp.policy_status,
                   hp.coverage_start_date,
                   hp.coverage_end_date,
                   p.property_type,
                   %s AS property_address
              FROM home_policies hp
              JOIN customers c ON c.customer_id = hp.customer_id
              JOIN properties p ON p.policy_number = hp.policy_number
             WHERE hp.customer_id = ?
               AND hp.policy_number = ?
            """.formatted(ADDRESS_EXPRESSION);

        List<HomePolicy> policies = jdbcTemplate.query(
            sql,
            (rs, rowNumber) -> new HomePolicy(
                rs.getString("policy_number"),
                rs.getString("customer_id"),
                rs.getString("full_name"),
                rs.getString("policy_status"),
                rs.getDate("coverage_start_date").toLocalDate(),
                rs.getDate("coverage_end_date").toLocalDate(),
                rs.getString("property_type"),
                rs.getString("property_address")
            ),
            customerId,
            policyNumber
        );

        return policies.stream().findFirst();
    }

    public SubmissionResult submitClaim(ClaimDraft draft, String customerId) {
        String photosJson;
        try {
            photosJson = objectMapper.writeValueAsString(
                draft.getPhotos().stream()
                    .map(PhotoJson::new)
                    .collect(Collectors.toList())
            );
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to create photo metadata.", exception);
        }

        try (
            var connection = dataSource.getConnection();
            CallableStatement statement = connection.prepareCall(
                "{call caldova_home_claims.submit_claim(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)}"
            )
        ) {
            statement.setString(1, draft.getSubmissionId());
            statement.setString(2, customerId);
            statement.setString(3, draft.getPolicyNumber());
            statement.setDate(4, Date.valueOf(draft.getIncidentDate()));
            statement.setString(5, draft.getIncidentLocation());
            statement.setString(6, draft.getIncidentDescription());
            statement.setString(7, String.join(",", draft.getDamagedAreas()));
            statement.setString(8, draft.getDamageDescription());

            Clob photosClob = connection.createClob();
            photosClob.setString(1, photosJson);
            statement.setClob(9, photosClob);
            statement.registerOutParameter(10, Types.VARCHAR);
            statement.registerOutParameter(11, Types.VARCHAR);
            statement.execute();

            return new SubmissionResult(statement.getString(10), statement.getString(11));
        } catch (SQLException exception) {
            boolean businessRejection = exception.getErrorCode() >= 20001
                && exception.getErrorCode() <= 20099;
            throw new ClaimSubmissionException(
                businessRejection ? cleanOracleMessage(exception.getMessage()) : "Claim submission failed.",
                businessRejection,
                exception
            );
        }
    }

    public Optional<SubmissionResult> findBySubmissionId(String submissionId) {
        List<SubmissionResult> results = jdbcTemplate.query(
            """
            SELECT claim_number, claim_status
              FROM home_claims
             WHERE submission_id = ?
            """,
            (rs, rowNumber) -> new SubmissionResult(
                rs.getString("claim_number"),
                rs.getString("claim_status")
            ),
            submissionId
        );
        return results.stream().findFirst();
    }

    public List<ClaimSummary> listClaims() {
        return jdbcTemplate.query(
            """
            SELECT claim_number,
                   policy_number,
                   claim_status,
                   incident_date,
                   damaged_areas,
                   submitted_at_utc
              FROM home_claims
             ORDER BY submitted_at_utc DESC
            """,
            (rs, rowNumber) -> new ClaimSummary(
                rs.getString("claim_number"),
                rs.getString("policy_number"),
                rs.getString("claim_status"),
                rs.getDate("incident_date").toLocalDate(),
                rs.getString("damaged_areas"),
                rs.getObject("submitted_at_utc", OffsetDateTime.class)
            )
        );
    }

    public List<ClaimSummary> listClaimsForCustomer(String customerId) {
        return jdbcTemplate.query(
            """
            SELECT claim_number,
                   policy_number,
                   claim_status,
                   incident_date,
                   damaged_areas,
                   submitted_at_utc
              FROM home_claims
             WHERE customer_id = ?
             ORDER BY submitted_at_utc DESC
            """,
            (rs, rowNumber) -> new ClaimSummary(
                rs.getString("claim_number"),
                rs.getString("policy_number"),
                rs.getString("claim_status"),
                rs.getDate("incident_date").toLocalDate(),
                rs.getString("damaged_areas"),
                rs.getObject("submitted_at_utc", OffsetDateTime.class)
            ),
            customerId
        );
    }

    public Optional<ClaimDetails> findClaim(String claimNumber) {
        String sql = """
            SELECT hc.claim_number,
                   hc.policy_number,
                   hc.claim_status,
                   hc.incident_date,
                   hc.damaged_areas,
                   hc.submitted_at_utc,
                   c.full_name,
                   %s AS property_address,
                   hc.incident_location,
                   hc.incident_description,
                   hc.damage_description
              FROM home_claims hc
              JOIN customers c ON c.customer_id = hc.customer_id
              JOIN properties p ON p.policy_number = hc.policy_number
             WHERE hc.claim_number = ?
            """.formatted(ADDRESS_EXPRESSION);

        List<ClaimDetails> claims = jdbcTemplate.query(
            sql,
            (rs, rowNumber) -> new ClaimDetails(
                rs.getString("claim_number"),
                rs.getString("policy_number"),
                rs.getString("claim_status"),
                rs.getDate("incident_date").toLocalDate(),
                rs.getString("damaged_areas"),
                rs.getObject("submitted_at_utc", OffsetDateTime.class),
                rs.getString("full_name"),
                rs.getString("property_address"),
                rs.getString("incident_location"),
                rs.getString("incident_description"),
                rs.getString("damage_description"),
                findPhotos(claimNumber),
                findHistory(claimNumber)
            ),
            claimNumber
        );
        return claims.stream().findFirst();
    }

    public Optional<StoredPhoto> findPhotoForClaim(long photoId, String claimNumber) {
        List<StoredPhoto> photos = jdbcTemplate.query(
            """
            SELECT p.photo_id, p.file_name, p.storage_path, p.content_type, p.size_bytes
              FROM home_claim_photos p
              JOIN home_claims c ON c.claim_id = p.claim_id
             WHERE p.photo_id = ?
               AND c.claim_number = ?
            """,
            (rs, rowNumber) -> mapPhoto(rs),
            photoId,
            claimNumber
        );
        return photos.stream().findFirst();
    }

    public void recordClaimViewed(String claimNumber) {
        jdbcTemplate.update("BEGIN caldova_home_claims.record_claim_viewed(?); END;", claimNumber);
    }

    public void transitionClaim(String claimNumber, String targetStatus, String note) {
        try {
            jdbcTemplate.update(
                "BEGIN caldova_home_claims.transition_claim(?, ?, ?); END;",
                claimNumber,
                targetStatus,
                note
            );
        } catch (DataAccessException exception) {
            throw new ClaimWorkflowException(
                cleanOracleMessage(exception.getMostSpecificCause().getMessage()),
                exception
            );
        }
    }

    private List<StoredPhoto> findPhotos(String claimNumber) {
        return jdbcTemplate.query(
            """
            SELECT p.photo_id, p.file_name, p.storage_path, p.content_type, p.size_bytes
              FROM home_claim_photos p
              JOIN home_claims c ON c.claim_id = p.claim_id
             WHERE c.claim_number = ?
             ORDER BY p.photo_id
            """,
            (rs, rowNumber) -> mapPhoto(rs),
            claimNumber
        );
    }

    private List<ClaimHistoryEntry> findHistory(String claimNumber) {
        return jdbcTemplate.query(
            """
            SELECT a.event_type, a.persona, a.note, a.occurred_at_utc
              FROM claim_audit a
              JOIN home_claims c ON c.claim_id = a.claim_id
             WHERE c.claim_number = ?
             ORDER BY a.occurred_at_utc, a.audit_id
            """,
            (rs, rowNumber) -> new ClaimHistoryEntry(
                rs.getString("event_type"),
                rs.getString("persona"),
                rs.getString("note"),
                rs.getObject("occurred_at_utc", OffsetDateTime.class)
            ),
            claimNumber
        );
    }

    private StoredPhoto mapPhoto(java.sql.ResultSet resultSet) throws SQLException {
        return new StoredPhoto(
            resultSet.getLong("photo_id"),
            resultSet.getString("file_name"),
            resultSet.getString("storage_path"),
            resultSet.getString("content_type"),
            resultSet.getLong("size_bytes")
        );
    }

    private String cleanOracleMessage(String message) {
        if (message == null) {
            return "The claim was rejected.";
        }
        int separator = message.indexOf(':');
        return separator >= 0 ? message.substring(separator + 1).trim() : message;
    }

    private static final class PhotoJson {

        private final String fileName;
        private final String storagePath;
        private final String contentType;
        private final long sizeBytes;

        private PhotoJson(StoredPhoto photo) {
            this.fileName = photo.getFileName();
            this.storagePath = photo.getStoragePath();
            this.contentType = photo.getContentType();
            this.sizeBytes = photo.getSizeBytes();
        }

        public String getFileName() {
            return fileName;
        }

        public String getStoragePath() {
            return storagePath;
        }

        public String getContentType() {
            return contentType;
        }

        public long getSizeBytes() {
            return sizeBytes;
        }
    }
}
