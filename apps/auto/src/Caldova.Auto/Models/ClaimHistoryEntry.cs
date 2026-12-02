using System;

namespace Caldova.Auto.Models
{
    public class ClaimHistoryEntry
    {
        public string EventType { get; set; }
        public string Persona { get; set; }
        public string Note { get; set; }
        public DateTime OccurredAtUtc { get; set; }
    }
}
