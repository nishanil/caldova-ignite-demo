using System;

namespace Caldova.Auto.Models
{
    public class AutoPolicy
    {
        public string PolicyNumber { get; set; }
        public string CustomerId { get; set; }
        public string CustomerName { get; set; }
        public string PolicyStatus { get; set; }
        public DateTime CoverageStartDate { get; set; }
        public DateTime CoverageEndDate { get; set; }
        public int VehicleYear { get; set; }
        public string Make { get; set; }
        public string Model { get; set; }
        public string Vin { get; set; }
    }
}
