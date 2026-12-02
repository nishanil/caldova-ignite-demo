using System;
using System.Collections.Generic;
using System.Linq;

namespace Caldova.AgentCommissions
{
    public sealed class CommissionEntry
    {
        public string TransactionId { get; set; }
        public string AgentCode { get; set; }
        public string PolicyNumber { get; set; }
        public DateTime BookedDate { get; set; }
        public decimal CollectedPremium { get; set; }
        public decimal CommissionRate { get; set; }
        public bool Reversal { get; set; }
    }

    public sealed class LedgerReconciliation
    {
        public string AgentCode { get; set; }
        public decimal CalculatedCommission { get; set; }
        public decimal RecordedCommission { get; set; }
        public decimal Difference { get { return CalculatedCommission - RecordedCommission; } }
        public bool Balanced { get { return Math.Abs(Difference) <= 0.01m; } }
    }

    public sealed class AgentPayout
    {
        public string AgentCode { get; set; }
        public decimal NetAvailable { get; set; }
        public decimal Amount { get; set; }
        public decimal CarryForward { get { return NetAvailable - Amount; } }
        public string Status { get; set; }
    }

    public sealed class CommissionService
    {
        public decimal CalculateEarnedCommission(CommissionEntry entry)
        {
            if (entry == null) throw new ArgumentNullException(nameof(entry));
            if (string.IsNullOrWhiteSpace(entry.TransactionId) || string.IsNullOrWhiteSpace(entry.AgentCode) ||
                string.IsNullOrWhiteSpace(entry.PolicyNumber) || entry.CollectedPremium < 0m ||
                entry.CommissionRate < 0m || entry.CommissionRate > 1m)
                throw new ArgumentException("Invalid commission entry.", nameof(entry));
            var amount = Math.Round(entry.CollectedPremium * entry.CommissionRate, 2, MidpointRounding.AwayFromZero);
            return entry.Reversal ? -amount : amount;
        }

        public IList<LedgerReconciliation> Reconcile(IEnumerable<CommissionEntry> entries,
            IDictionary<string, decimal> recordedBalances, DateTime throughDate)
        {
            if (entries == null) throw new ArgumentNullException(nameof(entries));
            if (recordedBalances == null) throw new ArgumentNullException(nameof(recordedBalances));
            var eligible = entries.Where(entry => entry.BookedDate.Date <= throughDate.Date).ToList();
            if (eligible.GroupBy(entry => entry.TransactionId).Any(group => group.Count() > 1))
                throw new InvalidOperationException("Duplicate ledger transaction.");
            var calculated = eligible.GroupBy(entry => entry.AgentCode)
                .ToDictionary(group => group.Key, group => group.Sum(CalculateEarnedCommission));
            return calculated.Keys.Union(recordedBalances.Keys).OrderBy(code => code, StringComparer.Ordinal)
                .Select(code => new LedgerReconciliation
                {
                    AgentCode = code,
                    CalculatedCommission = calculated.ContainsKey(code) ? calculated[code] : 0m,
                    RecordedCommission = recordedBalances.ContainsKey(code) ? recordedBalances[code] : 0m
                }).ToList();
        }

        public AgentPayout PreparePayout(string agentCode, decimal earned, decimal carryForward,
            decimal advances, decimal minimumPayout, bool complianceHold)
        {
            if (string.IsNullOrWhiteSpace(agentCode)) throw new ArgumentException("Agent code is required.", nameof(agentCode));
            if (advances < 0m || minimumPayout < 0m) throw new ArgumentOutOfRangeException(nameof(advances));
            var net = Math.Round(earned + carryForward - advances, 2, MidpointRounding.AwayFromZero);
            var status = complianceHold ? "Compliance hold" : net <= 0m ? "Debit carry-forward" :
                net < minimumPayout ? "Below payout minimum" : "Ready";
            return new AgentPayout
            {
                AgentCode = agentCode, NetAvailable = net, Amount = status == "Ready" ? net : 0m, Status = status
            };
        }
    }
}
