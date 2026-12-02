using System;
using System.Collections.Generic;
using System.Linq;

namespace Caldova.PremiumBilling
{
    public sealed class PremiumAccount
    {
        public string PolicyNumber { get; set; }
        public decimal AnnualPremium { get; set; }
        public decimal CreditBalance { get; set; }
        public int Installments { get; set; }
        public DateTime DueDate { get; set; }
        public bool CollectionHold { get; set; }
    }

    public sealed class PremiumInvoice
    {
        public string PolicyNumber { get; set; }
        public DateTime DueDate { get; set; }
        public decimal PremiumDue { get; set; }
        public decimal OverdueCharge { get; set; }
        public decimal TotalDue { get { return PremiumDue + OverdueCharge; } }
    }

    public sealed class CollectionBatch
    {
        public IList<PremiumInvoice> Items { get; set; }
        public decimal Total { get { return Items.Sum(item => item.TotalDue); } }
    }

    public sealed class BillingService
    {
        public PremiumInvoice CreateInvoice(PremiumAccount account, int installmentNumber, DateTime asOf)
        {
            if (account == null) throw new ArgumentNullException(nameof(account));
            if (string.IsNullOrWhiteSpace(account.PolicyNumber)) throw new ArgumentException("Policy number is required.");
            if (account.AnnualPremium < 0 || account.CreditBalance < 0)
                throw new ArgumentException("Premium and credit must not be negative.");
            if (account.Installments < 1 || installmentNumber < 1 || installmentNumber > account.Installments)
                throw new ArgumentOutOfRangeException(nameof(installmentNumber));

            var regular = decimal.Truncate(account.AnnualPremium / account.Installments * 100m) / 100m;
            var premium = installmentNumber == account.Installments
                ? account.AnnualPremium - regular * (account.Installments - 1)
                : regular;
            var remaining = Math.Max(0m, premium - account.CreditBalance);
            return new PremiumInvoice
            {
                PolicyNumber = account.PolicyNumber,
                DueDate = account.DueDate.Date,
                PremiumDue = remaining,
                OverdueCharge = CalculateOverdueCharge(remaining, account.DueDate, asOf)
            };
        }

        public decimal CalculateOverdueCharge(decimal balance, DateTime dueDate, DateTime asOf)
        {
            if (balance < 0) throw new ArgumentOutOfRangeException(nameof(balance));
            var overdueDays = (asOf.Date - dueDate.Date).Days;
            if (overdueDays <= 10 || balance == 0m) return 0m;
            var chargeableDays = overdueDays - 10;
            var charge = balance * 0.015m * chargeableDays / 30m;
            return Math.Round(Math.Min(charge, 25m), 2, MidpointRounding.AwayFromZero);
        }

        public CollectionBatch PrepareCollections(IEnumerable<PremiumAccount> accounts, DateTime asOf)
        {
            if (accounts == null) throw new ArgumentNullException(nameof(accounts));
            var items = accounts.Where(account => !account.CollectionHold && account.DueDate.Date <= asOf.Date)
                .Select(account => CreateInvoice(account, 1, asOf))
                .Where(invoice => invoice.TotalDue > 0m)
                .OrderBy(invoice => invoice.DueDate)
                .ThenBy(invoice => invoice.PolicyNumber, StringComparer.Ordinal)
                .ToList();
            if (items.GroupBy(item => item.PolicyNumber).Any(group => group.Count() > 1))
                throw new InvalidOperationException("A collection batch cannot contain duplicate policies.");
            return new CollectionBatch { Items = items };
        }
    }
}
