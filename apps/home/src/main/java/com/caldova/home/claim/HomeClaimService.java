package com.caldova.home.claim;

import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

@Service
public class HomeClaimService {

    private final HomeClaimRepository repository;
    private final PhotoStorageService photoStorage;

    public HomeClaimService(HomeClaimRepository repository, PhotoStorageService photoStorage) {
        this.repository = repository;
        this.photoStorage = photoStorage;
    }

    public Optional<HomePolicy> findPolicy(String customerId, String policyNumber) {
        return repository.findPolicy(customerId, policyNumber);
    }

    public ClaimDraft prepareDraft(ClaimDraft draft, List<MultipartFile> photos) {
        draft.setPhotos(photoStorage.store(draft.getSubmissionId(), photos));
        return draft;
    }

    public SubmissionResult submit(ClaimDraft draft, String customerId) {
        try {
            return repository.submitClaim(draft, customerId);
        } catch (ClaimSubmissionException exception) {
            Optional<SubmissionResult> existing = repository.findBySubmissionId(draft.getSubmissionId());
            if (existing.isPresent()) {
                return existing.get();
            }
            if (exception.isBusinessRejection()) {
                photoStorage.deleteSubmission(draft.getSubmissionId());
            }
            throw exception;
        }
    }

    public List<ClaimSummary> listClaims() {
        return repository.listClaims();
    }

    public List<ClaimSummary> listClaimsForCustomer(String customerId) {
        return repository.listClaimsForCustomer(customerId);
    }

    public Optional<ClaimDetails> findClaim(String claimNumber) {
        return repository.findClaim(claimNumber);
    }

    public void recordClaimViewed(String claimNumber) {
        repository.recordClaimViewed(claimNumber);
    }

    public void transitionClaim(String claimNumber, String targetStatus, String note) {
        repository.transitionClaim(claimNumber, targetStatus, note);
    }

    public Optional<StoredPhoto> findPhoto(String claimNumber, long photoId) {
        return repository.findPhotoForClaim(photoId, claimNumber);
    }

    public org.springframework.core.io.Resource loadPhoto(StoredPhoto photo) {
        return photoStorage.load(photo);
    }
}
