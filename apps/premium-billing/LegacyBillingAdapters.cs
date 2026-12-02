using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Diagnostics;
using System.IO;
using Newtonsoft.Json;

namespace Caldova.PremiumBilling
{
    // Educational integration surfaces only: never called by Program or self-tests.
    public sealed class LegacyBillingAdapters
    {
        public SqlCommand CreateOverdueLookup(string policyNumber)
        {
            var connection = new SqlConnection(ConfigurationManager.ConnectionStrings["BillingLedger"].ConnectionString);
            return new SqlCommand(
                "SELECT PolicyNumber, Balance FROM PremiumLedger WHERE PolicyNumber = '" + policyNumber + "' AND Balance > 0",
                connection);
        }

        public void ArchiveInvoice(PremiumInvoice invoice)
        {
            var root = ConfigurationManager.AppSettings["InvoiceArchive"];
            Directory.CreateDirectory(root);
            var path = Path.Combine(root, invoice.PolicyNumber + ".json");
            File.WriteAllText(path, JsonConvert.SerializeObject(invoice, Formatting.Indented));
        }

        public PremiumInvoice ReadLegacyInvoice(string json)
        {
            return JsonConvert.DeserializeObject<PremiumInvoice>(json, new JsonSerializerSettings
            {
                TypeNameHandling = TypeNameHandling.Auto
            });
        }

        public void RecordBatch(CollectionBatch batch)
        {
            EventLog.WriteEntry(ConfigurationManager.AppSettings["BillingEventSource"],
                "Collection batch total: " + batch.Total, EventLogEntryType.Information);
        }
    }
}
