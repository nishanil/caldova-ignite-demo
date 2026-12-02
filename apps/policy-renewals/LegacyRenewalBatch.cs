using System;
using System.Configuration;
using System.IO;
using System.Net;
using System.Xml.Linq;
using Newtonsoft.Json;

namespace Caldova.PolicyRenewals
{
    // Educational machine-bound adapters; Program never invokes these.
    public sealed class LegacyRenewalBatch
    {
        public RenewalRules LoadRules()
        {
            return JsonConvert.DeserializeObject<RenewalRules>(
                File.ReadAllText(ConfigurationManager.AppSettings["RenewalRulesFile"]));
        }

        public void WriteNightlyExport(string csv)
        {
            var folder = ConfigurationManager.AppSettings["RenewalExportFolder"];
            Directory.CreateDirectory(folder);
            File.WriteAllText(Path.Combine(folder, "renewals-" + DateTime.Now.ToString("yyyyMMdd") + ".csv"), csv);
        }

        public string RequestLegacyRate(string product)
        {
            var request = (HttpWebRequest)WebRequest.Create(
                ConfigurationManager.AppSettings["RatingEndpoint"] + "?product=" + Uri.EscapeDataString(product));
            request.Method = "GET";
            request.Timeout = 120000;
            using (var response = request.GetResponse())
            using (var stream = response.GetResponseStream())
            using (var reader = new StreamReader(stream))
                return reader.ReadToEnd();
        }

        public string CreateWindowsTaskDefinition(DateTime localStart)
        {
            var zone = TimeZoneInfo.FindSystemTimeZoneById(ConfigurationManager.AppSettings["SchedulerTimeZone"]);
            if (zone.IsInvalidTime(localStart))
                throw new ArgumentException("The schedule starts during a daylight-saving gap.", nameof(localStart));
            XNamespace ns = "http://schemas.microsoft.com/windows/2004/02/mit/task";
            return new XDocument(new XElement(ns + "Task", new XAttribute("version", "1.2"),
                new XElement(ns + "Triggers", new XElement(ns + "CalendarTrigger",
                    new XElement(ns + "StartBoundary", localStart.ToString("yyyy-MM-ddTHH:mm:ss")),
                    new XElement(ns + "ScheduleByDay", new XElement(ns + "DaysInterval", 1)))),
                new XElement(ns + "Actions", new XElement(ns + "Exec",
                    new XElement(ns + "Command", ConfigurationManager.AppSettings["BatchExecutable"]))))).ToString();
        }
    }
}
