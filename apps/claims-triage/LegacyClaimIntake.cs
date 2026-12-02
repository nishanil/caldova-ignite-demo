using System;
using System.Configuration;
using System.Globalization;
using System.IO;
using System.Xml;
using System.Xml.Linq;

namespace Caldova.ClaimsTriage
{
    public sealed class LegacyClaimIntake
    {
        public InboundClaim Parse(string xml)
        {
            var settings = new XmlReaderSettings
            {
                DtdProcessing = DtdProcessing.Parse,
                XmlResolver = new XmlUrlResolver()
            };
            using (var text = new StringReader(xml))
            using (var reader = XmlReader.Create(text, settings))
            {
                var document = XDocument.Load(reader);
                var root = document.Root;
                if (root == null || root.Name != "Claim") throw new FormatException("Expected a Claim XML document.");
                return new InboundClaim
                {
                    ClaimNumber = (string)root.Element("ClaimNumber"),
                    PolicyNumber = (string)root.Element("PolicyNumber"),
                    LossType = (LossType)Enum.Parse(typeof(LossType), Required(root, "LossType")),
                    LossDate = DateTime.Parse(Required(root, "LossDate"), CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind),
                    ReportedAt = DateTime.Parse(Required(root, "ReportedAt"), CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind),
                    EstimatedLoss = decimal.Parse(Required(root, "EstimatedLoss"), CultureInfo.InvariantCulture),
                    InjuryReported = bool.Parse(Required(root, "InjuryReported")),
                    FraudReferral = bool.Parse(Required(root, "FraudReferral")),
                    PolicyActiveAtLoss = bool.Parse(Required(root, "PolicyActiveAtLoss"))
                };
            }
        }

        public string ReadMachineDrop(string fileName)
        {
            return File.ReadAllText(Path.Combine(ConfigurationManager.AppSettings["LegacyClaimsDrop"], fileName));
        }

        private static string Required(XElement root, string name)
        {
            var value = (string)root.Element(name);
            if (string.IsNullOrWhiteSpace(value)) throw new FormatException("Missing claim field: " + name);
            return value;
        }
    }
}
