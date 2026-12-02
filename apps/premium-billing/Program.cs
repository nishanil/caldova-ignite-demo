using System;

namespace Caldova.PremiumBilling
{
    internal static class Program
    {
        private static int Main(string[] args)
        {
            if (args.Length == 0)
            {
                Console.WriteLine("Educational build-only premium billing sample. --self-test uses in-memory fixtures only.");
                return 0;
            }
            if (args.Length != 1 || args[0] != "--self-test")
            {
                Console.Error.WriteLine("Only --self-test is supported; legacy adapters cannot be invoked from this entry point.");
                return 2;
            }
            var service = new BillingService();
            var date = new DateTime(2020, 2, 20);
            var account = new PremiumAccount
            {
                PolicyNumber = "DEMO-POLICY-001", AnnualPremium = 100m, Installments = 3,
                DueDate = date, CreditBalance = 0m
            };
            Check(service.CreateInvoice(account, 3, date).PremiumDue == 33.34m, "Final installment reconciles rounding.");
            Check(service.CalculateOverdueCharge(1000m, date.AddDays(-40), date) == 15m, "Grace period precedes prorated charge.");
            Check(service.CalculateOverdueCharge(10000m, date.AddDays(-100), date) == 25m, "Overdue charge is capped.");
            var held = new PremiumAccount
            {
                PolicyNumber = "DEMO-HOLD", AnnualPremium = 120m, Installments = 12,
                DueDate = date, CollectionHold = true
            };
            Check(service.PrepareCollections(new[] { account, held }, date).Items.Count == 1, "Held collections are excluded.");
            account.AnnualPremium = 0.06m;
            account.Installments = 12;
            Check(service.CreateInvoice(account, 12, date).PremiumDue == 0.06m &&
                service.CreateInvoice(account, 1, date).PremiumDue == 0m, "Small premiums cannot create negative installments.");
            Console.WriteLine("Premium billing: 5 in-memory checks passed.");
            return 0;
        }

        private static void Check(bool condition, string message)
        {
            if (!condition) throw new InvalidOperationException(message);
        }
    }
}
