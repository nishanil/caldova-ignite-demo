using System.Collections.Generic;
using System.Web;
using Caldova.Auto.Data;
using Caldova.Auto.Models;

namespace Caldova.Auto.Services
{
    public class AutoClaimService
    {
        private readonly AutoRepository _repository;
        private readonly PhotoStorageService _photoStorage;

        public AutoClaimService()
            : this(new AutoRepository(), new PhotoStorageService())
        {
        }

        internal AutoClaimService(AutoRepository repository, PhotoStorageService photoStorage)
        {
            _repository = repository;
            _photoStorage = photoStorage;
        }

        public AutoPolicy FindPolicy(string customerId, string policyNumber)
        {
            return _repository.FindPolicy(customerId, policyNumber);
        }

        public AutoClaimDraft PrepareDraft(
            AutoClaimDraft draft,
            IEnumerable<HttpPostedFileBase> photos
        )
        {
            draft.Photos = _photoStorage.Store(draft.SubmissionId, photos);
            return draft;
        }

        public ClaimSubmissionResult Submit(AutoClaimDraft draft, string customerId)
        {
            try
            {
                return _repository.SubmitClaim(draft, customerId);
            }
            catch (ClaimSubmissionException exception)
            {
                ClaimSubmissionResult existing = _repository.FindBySubmissionId(draft.SubmissionId);
                if (existing != null)
                {
                    return existing;
                }
                if (exception.BusinessRejection)
                {
                    _photoStorage.DeleteSubmission(draft.SubmissionId);
                }
                throw;
            }
        }

        public IList<AutoClaimSummary> ListClaims()
        {
            return _repository.ListClaims();
        }

        public IList<AutoClaimSummary> ListClaimsForCustomer(string customerId)
        {
            return _repository.ListClaimsForCustomer(customerId);
        }

        public AutoClaimDetails FindClaim(string claimNumber)
        {
            return _repository.FindClaim(claimNumber);
        }

        public StoredPhoto FindPhoto(string claimNumber, long photoId)
        {
            return _repository.FindPhoto(claimNumber, photoId);
        }

        public string ResolvePhoto(StoredPhoto photo)
        {
            return _photoStorage.ResolveForRead(photo);
        }

        public void RecordClaimViewed(string claimNumber)
        {
            _repository.RecordClaimViewed(claimNumber);
        }

        public void TransitionClaim(string claimNumber, string targetStatus, string note)
        {
            _repository.TransitionClaim(claimNumber, targetStatus, note);
        }
    }
}
