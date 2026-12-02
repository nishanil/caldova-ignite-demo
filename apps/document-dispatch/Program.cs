using System;

namespace Caldova.DocumentDispatch
{
    internal static class Program
    {
        private static int Main(string[] args)
        {
            if (args.Length == 0)
            {
                Console.WriteLine("Educational build-only WCF document component; no SOAP host is started. --self-test is in-memory.");
                return 0;
            }
            if (args.Length != 1 || args[0] != "--self-test")
            {
                Console.Error.WriteLine("Only --self-test is supported; SOAP and archive adapters are disabled.");
                return 2;
            }
            var service = new DispatchService();
            var now = new DateTime(2020, 2, 20, 12, 0, 0, DateTimeKind.Utc);
            var renewal = service.RenderPolicyNotice(new DocumentRequest
            {
                DocumentId = "DEMO-DOC-001", PolicyNumber = "DEMO-POLICY-001", Kind = "Renewal",
                EffectiveDate = now.AddDays(20), DigitalConsent = true
            });
            var cancellation = service.RenderPolicyNotice(new DocumentRequest
            {
                DocumentId = "DEMO-DOC-002", PolicyNumber = "DEMO-POLICY-002", Kind = "Cancellation",
                EffectiveDate = now.AddDays(20), DigitalConsent = true
            });
            Check(renewal.Body.Contains("2020-03-11"), "Notice contains effective date.");
            var batch = service.PrepareDispatchBatch(new[] { renewal, cancellation });
            Check(batch[0].DocumentId == cancellation.DocumentId && batch[0].Channel == "PostalQueue", "Cancellation gets priority and postal delivery.");
            Check(batch[1].Channel == "DigitalQueue", "Digital consent enables electronic renewal.");
            Check(batch[0].DispatchBy == cancellation.EffectiveDate.AddDays(-10), "Cancellation lead time is applied.");
            var retries = service.SelectRetryDocuments(new[]
            {
                new DispatchAttempt { DocumentId = renewal.DocumentId, AttemptNumber = 1, AttemptedAt = now.AddHours(-2) },
                new DispatchAttempt { DocumentId = cancellation.DocumentId, AttemptNumber = 3, AttemptedAt = now.AddDays(-1) }
            }, now);
            Check(retries.Count == 1 && retries[0] == renewal.DocumentId, "Backoff permits due retries but caps attempts.");
            var soap = new PolicyDispatchSoapService();
            soap.PreparePolicyNotice(new DocumentRequest
            {
                DocumentId = "DEMO-SOAP-DOC", PolicyNumber = "DEMO-SOAP-POLICY", Kind = "Schedule",
                EffectiveDate = now, DigitalConsent = false
            });
            Check(soap.PrepareBatch(new[] { "DEMO-SOAP-DOC" })[0].Channel == "PostalQueue",
                "SOAP batch resolves notices held in the service instance without starting a host.");
            Console.WriteLine("Document dispatch: 6 in-memory checks passed.");
            return 0;
        }

        private static void Check(bool condition, string message)
        {
            if (!condition) throw new InvalidOperationException(message);
        }
    }
}
