using System;
using System.Configuration;
using System.Data.SqlClient;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using log4net;
using Microsoft.Win32;

namespace Caldova.AgentCommissions
{
    // Negative educational fixtures; no calls from the default executable or its tests.
    public sealed class LegacyCommissionStore
    {
        public string ReadBranchCode()
        {
            using (var key = Registry.LocalMachine.OpenSubKey(ConfigurationManager.AppSettings["BranchRegistryKey"]))
            {
                if (key == null) throw new InvalidOperationException("Demo branch registry configuration is missing.");
                var branch = key.GetValue("BranchCode") as string;
                if (string.IsNullOrWhiteSpace(branch)) throw new InvalidOperationException("BranchCode is not configured.");
                return branch;
            }
        }

        public SqlCommand CreateAgentLedgerLookup(string branchCode, string agentCode)
        {
            return new SqlCommand(
                "SELECT TransactionId, CollectedPremium, CommissionRate FROM CommissionLedger WHERE BranchCode = '" +
                branchCode + "' AND AgentCode = '" + agentCode + "'",
                new SqlConnection(ConfigurationManager.ConnectionStrings["CommissionLedger"].ConnectionString));
        }

        public string CreateSyntheticLedgerFingerprint(string syntheticBatchId)
        {
            using (var hash = MD5.Create())
                return BitConverter.ToString(hash.ComputeHash(Encoding.UTF8.GetBytes(syntheticBatchId))).Replace("-", "");
        }

        public void PersistPayout(AgentPayout payout, string syntheticBatchId)
        {
            var folder = ConfigurationManager.AppSettings["PayoutDirectory"];
            Directory.CreateDirectory(folder);
            var path = Path.Combine(folder, payout.AgentCode + "-" + CreateSyntheticLedgerFingerprint(syntheticBatchId) + ".txt");
            File.WriteAllText(path, payout.AgentCode + "|" + payout.Amount + "|" + payout.Status);
            log4net.Config.XmlConfigurator.Configure();
            LogManager.GetLogger(typeof(LegacyCommissionStore)).Info("Payout file generated: " + path);
        }
    }
}
