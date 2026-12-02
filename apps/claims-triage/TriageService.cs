using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;

namespace Caldova.ClaimsTriage
{
    public enum LossType { Motor, Property, Liability }

    public sealed class InboundClaim
    {
        [Required]
        public string ClaimNumber { get; set; }
        [Required]
        public string PolicyNumber { get; set; }
        public LossType LossType { get; set; }
        public DateTime LossDate { get; set; }
        public DateTime ReportedAt { get; set; }
        [Range(typeof(decimal), "0", "1000000000")]
        public decimal EstimatedLoss { get; set; }
        public bool InjuryReported { get; set; }
        public bool FraudReferral { get; set; }
        public bool PolicyActiveAtLoss { get; set; }
    }

    public sealed class TriageDecision
    {
        public string ClaimNumber { get; set; }
        public string Queue { get; set; }
        public int RiskScore { get; set; }
        public string Priority { get; set; }
        public DateTime ReviewDueAt { get; set; }
        public bool Overdue { get; set; }
    }

    public sealed class QueueWorkload
    {
        public string Queue { get; set; }
        public int Total { get; set; }
        public int Overdue { get; set; }
        public int Urgent { get; set; }
    }

    public sealed class TriageService
    {
        public TriageDecision Route(InboundClaim claim, DateTime asOf)
        {
            if (claim == null) throw new ArgumentNullException(nameof(claim));
            if (string.IsNullOrWhiteSpace(claim.ClaimNumber) || string.IsNullOrWhiteSpace(claim.PolicyNumber) ||
                claim.EstimatedLoss < 0m || claim.EstimatedLoss > 1000000000m ||
                !Enum.IsDefined(typeof(LossType), claim.LossType) ||
                claim.LossDate > claim.ReportedAt || claim.ReportedAt > asOf)
                throw new ArgumentException("Invalid claim triage input.", nameof(claim));
            var score = claim.EstimatedLoss >= 100000m ? 40 : claim.EstimatedLoss >= 25000m ? 20 : 5;
            if (claim.InjuryReported) score += 35;
            if (claim.FraudReferral) score += 45;
            if (!claim.PolicyActiveAtLoss) score += 20;
            if ((claim.ReportedAt.Date - claim.LossDate.Date).Days > 30) score += 10;
            score = Math.Min(100, score);
            var queue = claim.FraudReferral ? "SpecialInvestigation" :
                !claim.PolicyActiveAtLoss ? "CoverageReview" :
                claim.InjuryReported ? "InjurySpecialists" : claim.LossType + "Claims";
            var hours = score >= 60 ? 4 : score >= 30 ? 24 : 72;
            var due = claim.ReportedAt.AddHours(hours);
            return new TriageDecision
            {
                ClaimNumber = claim.ClaimNumber, Queue = queue, RiskScore = score,
                Priority = hours == 4 ? "Urgent" : hours == 24 ? "High" : "Standard",
                ReviewDueAt = due, Overdue = due < asOf
            };
        }

        public IList<TriageDecision> PrioritizeBatch(IEnumerable<InboundClaim> claims, DateTime asOf)
        {
            if (claims == null) throw new ArgumentNullException(nameof(claims));
            var decisions = claims.Select(claim => Route(claim, asOf)).ToList();
            if (decisions.GroupBy(decision => decision.ClaimNumber).Any(group => group.Count() > 1))
                throw new InvalidOperationException("Duplicate claim in inbound batch.");
            return decisions.OrderByDescending(decision => decision.Overdue)
                .ThenByDescending(decision => decision.RiskScore)
                .ThenBy(decision => decision.ReviewDueAt)
                .ThenBy(decision => decision.ClaimNumber, StringComparer.Ordinal).ToList();
        }

        public IList<QueueWorkload> SummarizeWorkload(IEnumerable<TriageDecision> decisions)
        {
            if (decisions == null) throw new ArgumentNullException(nameof(decisions));
            return decisions.GroupBy(decision => decision.Queue).OrderBy(group => group.Key, StringComparer.Ordinal)
                .Select(group => new QueueWorkload
                {
                    Queue = group.Key, Total = group.Count(), Overdue = group.Count(decision => decision.Overdue),
                    Urgent = group.Count(decision => decision.Priority == "Urgent")
                }).ToList();
        }
    }
}
