using System;
using System.Collections.Generic;

namespace Caldova.Auto.Models
{
    [Serializable]
    public class AutoClaimDraft
    {
        public string SubmissionId { get; set; }
        public string PolicyNumber { get; set; }
        public DateTime IncidentDate { get; set; }
        public string IncidentLocation { get; set; }
        public string IncidentDescription { get; set; }
        public string DamageDescription { get; set; }
        public List<StoredPhoto> Photos { get; set; }
    }
}
