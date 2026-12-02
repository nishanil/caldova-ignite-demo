using System;
using System.Collections.Generic;

namespace Caldova.AgentCommissions
{
    internal static class Program
    {
        private static int Main(string[] args)
        {
            if (args.Length == 0)
            {
                Console.WriteLine("Educational build-only commission sample. --self-test uses in-memory fixtures only.");
                return 0;
            }
            if (args.Length != 1 || args[0] != "--self-test")
            {
                Console.Error.WriteLine("Only --self-test is supported; storage and registry adapters are disabled.");
                return 2;
            }
            var service = new CommissionService();
            var date = new DateTime(2020, 2, 20);
            var entries = new[]
            {
                new CommissionEntry { TransactionId = "DEMO-BOOKING", AgentCode = "DEMO-AGENT", PolicyNumber = "DEMO-POLICY",
                    BookedDate = date, CollectedPremium = 1000m, CommissionRate = 0.12m },
                new CommissionEntry { TransactionId = "DEMO-REVERSAL", AgentCode = "DEMO-AGENT", PolicyNumber = "DEMO-POLICY",
                    BookedDate = date, CollectedPremium = 100m, CommissionRate = 0.12m, Reversal = true }
            };
            var ledger = service.Reconcile(entries, new Dictionary<string, decimal> { { "DEMO-AGENT", 108m }, { "DEMO-ORPHAN", 10m } }, date);
            Check(ledger[0].Balanced && ledger[0].CalculatedCommission == 108m, "Reversals reconcile to ledger.");
            Check(ledger[1].Difference == -10m && !ledger[1].Balanced, "Recorded-only agents are reconciled.");
            Check(service.PreparePayout("DEMO-AGENT", 108m, 2m, 10m, 50m, false).Amount == 100m, "Advances offset payout.");
            Check(service.PreparePayout("DEMO-AGENT", 108m, 0m, 0m, 50m, true).CarryForward == 108m, "Hold retains balance.");
            Check(service.PreparePayout("DEMO-AGENT", -12m, 0m, 0m, 50m, false).CarryForward == -12m, "Debit balance carries forward.");
            Console.WriteLine("Agent commissions: 5 in-memory checks passed.");
            return 0;
        }

        private static void Check(bool condition, string message)
        {
            if (!condition) throw new InvalidOperationException(message);
        }
    }
}
