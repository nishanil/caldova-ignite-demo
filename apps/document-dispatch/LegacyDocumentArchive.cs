using System.Configuration;
using System.IO;
using Ionic.Zip;

namespace Caldova.DocumentDispatch
{
    // Unsafe archive boundary retained only as an educational negative fixture.
    public sealed class LegacyDocumentArchive
    {
        public void StageDocument(PolicyDocument document)
        {
            var folder = ConfigurationManager.AppSettings["DispatchOutbox"];
            Directory.CreateDirectory(folder);
            File.WriteAllText(Path.Combine(folder, document.DocumentId + ".txt"), document.Body);
        }

        public void ArchiveBatch(string batchName)
        {
            var archive = ConfigurationManager.AppSettings["DocumentArchive"];
            Directory.CreateDirectory(archive);
            using (var zip = new ZipFile())
            {
                zip.AddDirectory(ConfigurationManager.AppSettings["DispatchOutbox"], "documents");
                zip.Save(Path.Combine(archive, batchName + ".zip"));
            }
        }

        public void RestoreBatch(string archiveName)
        {
            var root = ConfigurationManager.AppSettings["DocumentArchive"];
            using (var zip = ZipFile.Read(Path.Combine(root, archiveName)))
                zip.ExtractAll(ConfigurationManager.AppSettings["DispatchOutbox"], ExtractExistingFileAction.OverwriteSilently);
        }
    }
}
