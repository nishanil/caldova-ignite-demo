using System;
using System.Configuration;
using System.IO;

namespace Caldova.Auto.Infrastructure
{
    public static class AppConfiguration
    {
        public static string DemoPassword
        {
            get { return GetRequired("CALDOVA_DEMO_PASSWORD", null); }
        }

        public static string AutoDbConnectionString
        {
            get
            {
                return GetRequired(
                    "AUTO_DB_CONNECTION_STRING",
                    ConfigurationManager.ConnectionStrings["AutoDb"]?.ConnectionString
                );
            }
        }

        public static string PhotoRoot
        {
            get
            {
                return GetRequired(
                    "AUTO_PHOTO_ROOT",
                    Path.Combine(
                        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                        "CaldovaInsurance",
                        "AutoPhotos"
                    )
                );
            }
        }

        public static string HomePortalBaseUrl
        {
            get
            {
                return GetRequired(
                    "HOME_PORTAL_BASE_URL",
                    ConfigurationManager.AppSettings["HomePortalBaseUrl"]
                ).TrimEnd('/');
            }
        }

        public static string HandoffSecret
        {
            get { return GetRequired("CALDOVA_HANDOFF_SECRET", null); }
        }

        private static string GetRequired(string environmentName, string fallback)
        {
            string value = Environment.GetEnvironmentVariable(environmentName);
            if (string.IsNullOrWhiteSpace(value))
            {
                value = fallback;
            }
            if (string.IsNullOrWhiteSpace(value))
            {
                throw new ConfigurationErrorsException(
                    "Required configuration '" + environmentName + "' is missing."
                );
            }
            return value;
        }
    }
}
