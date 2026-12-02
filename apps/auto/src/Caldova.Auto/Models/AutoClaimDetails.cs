using System.Collections.Generic;

namespace Caldova.Auto.Models
{
    public class AutoClaimDetails : AutoClaimSummary
    {
        public string CustomerName { get; set; }
        public string VehicleDescription { get; set; }
        public string Vin { get; set; }
        public string IncidentLocation { get; set; }
        public string IncidentDescription { get; set; }
        public IList<StoredPhoto> Photos { get; set; }
        public IList<ClaimHistoryEntry> History { get; set; }
    }
}
