using System;

namespace Caldova.PolicyRenewals
{
    internal static class Program
    {
        private static int Main(string[] args)
        {
            if (args.Length == 0)
            {
                Console.WriteLine("Educational build-only renewal sample. --self-test uses in-memory fixtures only.");
                return 0;
            }
            if (args.Length != 1 || args[0] != "--self-test")
            {
                Console.Error.WriteLine("Only --self-test is supported; scheduler and integration adapters are disabled.");
                return 2;
            }
            var service = new RenewalService(new RenewalRules());
            var date = new DateTime(2020, 2, 20);
            var policy = new ExpiringPolicy
            {
                PolicyNumber = "DEMO-RENEWAL-001", Product = "Demo Home", CurrentPremium = 100m,
                ExpiryDate = date.AddDays(45), OutstandingBalance = 25m, OpenClaims = 2
            };
            Check(service.Evaluate(policy, date).Eligible, "Notice window and review limits are inclusive.");
            Check(service.Evaluate(policy, date).OfferedPremium == 104m, "Rate change is applied.");
            policy.OutstandingBalance = 25.01m;
            Check(!service.Evaluate(policy, date).Eligible, "Unpaid premium blocks automatic renewal.");
            policy.ExpiryDate = date.AddDays(46);
            Check(service.PrepareNoticeBatch(new[] { policy }, date).Count == 0, "Future notice is excluded.");
            policy.ExpiryDate = date;
            policy.Product = "Demo \"Home\",Plus";
            var csv = service.ExportBatch(service.PrepareNoticeBatch(new[] { policy }, date));
            Check(csv.Contains("\"Demo \"\"Home\"\",Plus\"") && csv.Contains("104.00"), "CSV quoting and currency are stable.");
            Console.WriteLine("Policy renewals: 5 in-memory checks passed.");
            return 0;
        }

        private static void Check(bool condition, string message)
        {
            if (!condition) throw new InvalidOperationException(message);
        }
    }
}
