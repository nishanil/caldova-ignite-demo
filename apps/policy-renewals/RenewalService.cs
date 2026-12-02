using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;

namespace Caldova.PolicyRenewals
{
    public sealed class ExpiringPolicy
    {
        public string PolicyNumber { get; set; }
        public string Product { get; set; }
        public DateTime ExpiryDate { get; set; }
        public decimal CurrentPremium { get; set; }
        public decimal OutstandingBalance { get; set; }
        public int OpenClaims { get; set; }
        public bool Cancelled { get; set; }
    }

    public sealed class RenewalRules
    {
        public int NoticeDays { get; set; } = 45;
        public int GraceDays { get; set; } = 30;
        public int MaximumOpenClaims { get; set; } = 2;
        public decimal MaximumOutstandingBalance { get; set; } = 25m;
        public decimal AnnualRateChange { get; set; } = 0.04m;
    }

    public sealed class RenewalDecision
    {
        public string PolicyNumber { get; set; }
        public string Product { get; set; }
        public DateTime ExpiryDate { get; set; }
        public bool Eligible { get; set; }
        public string Reason { get; set; }
        public decimal OfferedPremium { get; set; }
    }

    public sealed class RenewalService
    {
        private readonly RenewalRules rules;

        public RenewalService(RenewalRules rules)
        {
            if (rules == null) throw new ArgumentNullException(nameof(rules));
            if (rules.NoticeDays < 0 || rules.GraceDays < 0 || rules.MaximumOpenClaims < 0 ||
                rules.MaximumOutstandingBalance < 0m || rules.AnnualRateChange <= -1m)
                throw new ArgumentException("Renewal rule limits are invalid.", nameof(rules));
            this.rules = rules;
        }

        public RenewalDecision Evaluate(ExpiringPolicy policy, DateTime asOf)
        {
            if (policy == null) throw new ArgumentNullException(nameof(policy));
            if (string.IsNullOrWhiteSpace(policy.PolicyNumber) || policy.CurrentPremium < 0m ||
                policy.OpenClaims < 0 || policy.OutstandingBalance < 0m)
                throw new ArgumentException("Policy renewal input is invalid.", nameof(policy));
            string reason;
            if (policy.Cancelled) reason = "Cancelled";
            else if (policy.ExpiryDate.Date < asOf.Date.AddDays(-rules.GraceDays)) reason = "Grace period elapsed";
            else if (policy.ExpiryDate.Date > asOf.Date.AddDays(rules.NoticeDays)) reason = "Outside notice window";
            else if (policy.OutstandingBalance > rules.MaximumOutstandingBalance) reason = "Outstanding premium";
            else if (policy.OpenClaims > rules.MaximumOpenClaims) reason = "Underwriter review required";
            else reason = "Eligible";
            return new RenewalDecision
            {
                PolicyNumber = policy.PolicyNumber, Product = policy.Product, ExpiryDate = policy.ExpiryDate.Date,
                Eligible = reason == "Eligible", Reason = reason,
                OfferedPremium = Math.Round(policy.CurrentPremium * (1m + rules.AnnualRateChange), 2,
                    MidpointRounding.AwayFromZero)
            };
        }

        public IList<RenewalDecision> PrepareNoticeBatch(IEnumerable<ExpiringPolicy> policies, DateTime asOf)
        {
            if (policies == null) throw new ArgumentNullException(nameof(policies));
            return policies.Where(policy => policy.ExpiryDate.Date >= asOf.Date.AddDays(-rules.GraceDays) &&
                    policy.ExpiryDate.Date <= asOf.Date.AddDays(rules.NoticeDays))
                .Select(policy => Evaluate(policy, asOf))
                .OrderBy(decision => decision.ExpiryDate)
                .ThenBy(decision => decision.PolicyNumber, StringComparer.Ordinal).ToList();
        }

        public string ExportBatch(IEnumerable<RenewalDecision> decisions)
        {
            if (decisions == null) throw new ArgumentNullException(nameof(decisions));
            var csv = new StringBuilder("PolicyNumber,Product,ExpiryDate,Eligible,Reason,OfferedPremium\r\n");
            foreach (var decision in decisions)
            {
                csv.Append(Quote(decision.PolicyNumber)).Append(',').Append(Quote(decision.Product)).Append(',')
                    .Append(decision.ExpiryDate.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)).Append(',')
                    .Append(decision.Eligible ? "true" : "false").Append(',').Append(Quote(decision.Reason)).Append(',')
                    .Append(decision.OfferedPremium.ToString("F2", CultureInfo.InvariantCulture)).Append("\r\n");
            }
            return csv.ToString();
        }

        private static string Quote(string value)
        {
            return "\"" + (value ?? string.Empty).Replace("\"", "\"\"") + "\"";
        }
    }
}
