using System;

namespace Caldova.Auto.Models
{
    public class AutoClaimSummary
    {
        public string ClaimNumber { get; set; }
        public string PolicyNumber { get; set; }
        public string ClaimStatus { get; set; }
        public DateTime IncidentDate { get; set; }
        public string DamageDescription { get; set; }
        public DateTime SubmittedAtUtc { get; set; }
    }
}
