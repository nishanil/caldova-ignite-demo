using System;

namespace Caldova.ClaimsTriage
{
    internal static class Program
    {
        private static int Main(string[] args)
        {
            if (args.Length == 0)
            {
                Console.WriteLine("Educational Web API 2 component; no HTTP listener or IIS host is started. --self-test is in-memory.");
                return 0;
            }
            if (args.Length != 1 || args[0] != "--self-test")
            {
                Console.Error.WriteLine("Only --self-test is supported; HTTP and XML intake are not executable options.");
                return 2;
            }
            var service = new TriageService();
            var now = new DateTime(2020, 2, 20, 12, 0, 0, DateTimeKind.Utc);
            var urgent = new InboundClaim
            {
                ClaimNumber = "DEMO-CLAIM-001", PolicyNumber = "DEMO-POLICY-001", LossType = LossType.Motor,
                LossDate = now.AddDays(-1), ReportedAt = now.AddHours(-5), EstimatedLoss = 100000m,
                InjuryReported = true, FraudReferral = true, PolicyActiveAtLoss = true
            };
            var normal = new InboundClaim
            {
                ClaimNumber = "DEMO-CLAIM-002", PolicyNumber = "DEMO-POLICY-002", LossType = LossType.Property,
                LossDate = now.AddHours(-2), ReportedAt = now.AddHours(-1), EstimatedLoss = 1000m, PolicyActiveAtLoss = true
            };
            var decision = service.Route(urgent, now);
            Check(decision.Queue == "SpecialInvestigation" && decision.RiskScore == 100, "Referral takes precedence and score is capped.");
            Check(decision.Overdue && decision.Priority == "Urgent", "Urgent review is overdue after four hours.");
            var batch = service.PrioritizeBatch(new[] { normal, urgent }, now);
            Check(batch[0].ClaimNumber == urgent.ClaimNumber, "Batch prioritizes overdue urgent claims.");
            Check(service.SummarizeWorkload(batch)[1].Overdue == 1, "Queue workload includes overdue counts.");
            normal.PolicyActiveAtLoss = false;
            Check(service.Route(normal, now).Queue == "CoverageReview", "Inactive coverage requires manual review.");
            Console.WriteLine("Claims triage: 5 in-memory checks passed.");
            return 0;
        }

        private static void Check(bool condition, string message)
        {
            if (!condition) throw new InvalidOperationException(message);
        }
    }
}
