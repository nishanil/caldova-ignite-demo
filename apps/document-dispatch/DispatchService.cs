using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Runtime.Serialization;

namespace Caldova.DocumentDispatch
{
    [DataContract]
    public sealed class DocumentRequest
    {
        [DataMember] public string DocumentId { get; set; }
        [DataMember] public string PolicyNumber { get; set; }
        [DataMember] public string Kind { get; set; }
        [DataMember] public DateTime EffectiveDate { get; set; }
        [DataMember] public bool DigitalConsent { get; set; }
    }

    [DataContract]
    public sealed class PolicyDocument
    {
        [DataMember] public string DocumentId { get; set; }
        [DataMember] public string PolicyNumber { get; set; }
        [DataMember] public string Kind { get; set; }
        [DataMember] public string Body { get; set; }
        [DataMember] public DateTime EffectiveDate { get; set; }
        [DataMember] public bool DigitalConsent { get; set; }
    }

    [DataContract]
    public sealed class DispatchItem
    {
        [DataMember] public string DocumentId { get; set; }
        [DataMember] public string Channel { get; set; }
        [DataMember] public int Priority { get; set; }
        [DataMember] public DateTime DispatchBy { get; set; }
    }

    public sealed class DispatchAttempt
    {
        public string DocumentId { get; set; }
        public int AttemptNumber { get; set; }
        public DateTime AttemptedAt { get; set; }
        public bool Delivered { get; set; }
        public bool PermanentFailure { get; set; }
    }

    public sealed class DispatchService
    {
        public PolicyDocument RenderPolicyNotice(DocumentRequest request)
        {
            if (request == null) throw new ArgumentNullException(nameof(request));
            if (string.IsNullOrWhiteSpace(request.DocumentId) || string.IsNullOrWhiteSpace(request.PolicyNumber))
                throw new ArgumentException("Document and policy identifiers are required.", nameof(request));
            if (request.Kind != "Schedule" && request.Kind != "Renewal" && request.Kind != "Cancellation")
                throw new ArgumentException("Unsupported notice kind.", nameof(request));
            return new PolicyDocument
            {
                DocumentId = request.DocumentId, PolicyNumber = request.PolicyNumber, Kind = request.Kind,
                EffectiveDate = request.EffectiveDate.Date, DigitalConsent = request.DigitalConsent,
                Body = "CALDOVA EDUCATIONAL DEMO\n" + request.Kind + " notice for synthetic policy " +
                    request.PolicyNumber + "\nEffective: " + request.EffectiveDate.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
            };
        }

        public IList<DispatchItem> PrepareDispatchBatch(IEnumerable<PolicyDocument> documents)
        {
            if (documents == null) throw new ArgumentNullException(nameof(documents));
            var items = new List<DispatchItem>();
            var ids = new HashSet<string>(StringComparer.Ordinal);
            foreach (var document in documents)
            {
                if (document == null || string.IsNullOrWhiteSpace(document.DocumentId) ||
                    string.IsNullOrWhiteSpace(document.PolicyNumber) || string.IsNullOrWhiteSpace(document.Body) ||
                    (document.Kind != "Schedule" && document.Kind != "Renewal" && document.Kind != "Cancellation"))
                    throw new ArgumentException("Invalid dispatch document.", nameof(documents));
                if (!ids.Add(document.DocumentId)) throw new InvalidOperationException("Duplicate document in dispatch batch.");
                var cancellation = document.Kind == "Cancellation";
                items.Add(new DispatchItem
                {
                    DocumentId = document.DocumentId,
                    Channel = cancellation || !document.DigitalConsent ? "PostalQueue" : "DigitalQueue",
                    Priority = cancellation ? 1 : document.Kind == "Renewal" ? 2 : 3,
                    DispatchBy = document.EffectiveDate.AddDays(cancellation ? -10 : -5)
                });
            }
            return items.OrderBy(item => item.Priority).ThenBy(item => item.DispatchBy)
                .ThenBy(item => item.DocumentId, StringComparer.Ordinal).ToList();
        }

        public IList<string> SelectRetryDocuments(IEnumerable<DispatchAttempt> attempts, DateTime asOf)
        {
            if (attempts == null) throw new ArgumentNullException(nameof(attempts));
            var history = attempts.ToList();
            if (history.Any(attempt => attempt == null || string.IsNullOrWhiteSpace(attempt.DocumentId) ||
                attempt.AttemptNumber < 1 || attempt.AttemptedAt > asOf))
                throw new ArgumentException("Invalid dispatch attempt history.", nameof(attempts));
            if (history.GroupBy(attempt => new { attempt.DocumentId, attempt.AttemptNumber }).Any(group => group.Count() > 1))
                throw new InvalidOperationException("Duplicate dispatch attempt.");
            return history.GroupBy(attempt => attempt.DocumentId)
                .Select(group => group.OrderByDescending(attempt => attempt.AttemptNumber).First())
                .Where(attempt => !attempt.Delivered && !attempt.PermanentFailure && attempt.AttemptNumber < 3 &&
                    attempt.AttemptedAt.AddHours(1 << attempt.AttemptNumber) <= asOf)
                .OrderBy(attempt => attempt.AttemptedAt).ThenBy(attempt => attempt.DocumentId, StringComparer.Ordinal)
                .Select(attempt => attempt.DocumentId).ToList();
        }
    }
}
