using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Web;
using Caldova.Auto.Infrastructure;
using Caldova.Auto.Models;

namespace Caldova.Auto.Services
{
    public class PhotoStorageService
    {
        private const int MaxPhotos = 5;
        private const long MaxPhotoBytes = 10L * 1024L * 1024L;
        private const long MaxTotalBytes = 30L * 1024L * 1024L;
        private readonly string _root;

        public PhotoStorageService()
            : this(AppConfiguration.PhotoRoot)
        {
        }

        internal PhotoStorageService(string root)
        {
            _root = Path.GetFullPath(root);
        }

        public List<StoredPhoto> Store(string submissionId, IEnumerable<HttpPostedFileBase> uploads)
        {
            List<HttpPostedFileBase> files = uploads
                .Where(file => file != null && file.ContentLength > 0)
                .ToList();

            if (files.Count == 0)
            {
                throw new InvalidOperationException("At least one photo is required.");
            }
            if (files.Count > MaxPhotos)
            {
                throw new InvalidOperationException("A maximum of five photos is allowed.");
            }
            if (files.Sum(file => (long)file.ContentLength) > MaxTotalBytes)
            {
                throw new InvalidOperationException("The combined photo size cannot exceed 30 MB.");
            }

            string directory = EnsureContained(Path.Combine(_root, "submissions", submissionId));
            Directory.CreateDirectory(directory);
            var stored = new List<StoredPhoto>();
            try
            {
                foreach (HttpPostedFileBase file in files)
                {
                    stored.Add(StoreOne(directory, submissionId, file));
                }
                return stored;
            }
            catch
            {
                DeleteSubmission(submissionId);
                throw;
            }
        }

        public string ResolveForRead(StoredPhoto photo)
        {
            string path = EnsureContained(Path.Combine(_root, photo.StoragePath.Replace('/', Path.DirectorySeparatorChar)));
            if (!File.Exists(path))
            {
                throw new FileNotFoundException("The requested photo is not available.");
            }
            return path;
        }

        public void DeleteSubmission(string submissionId)
        {
            string directory = EnsureContained(Path.Combine(_root, "submissions", submissionId));
            if (Directory.Exists(directory))
            {
                Directory.Delete(directory, true);
            }
        }

        private StoredPhoto StoreOne(string directory, string submissionId, HttpPostedFileBase file)
        {
            if (file.ContentLength <= 0 || file.ContentLength > MaxPhotoBytes)
            {
                throw new InvalidOperationException("Each photo must be between 1 byte and 10 MB.");
            }

            PhotoType type = DetectPhotoType(file);
            string diskName = Guid.NewGuid().ToString("N") + type.Extension;
            string target = EnsureContained(Path.Combine(directory, diskName));
            file.SaveAs(target);
            long storedSize = new FileInfo(target).Length;
            if (storedSize <= 0 || storedSize > MaxPhotoBytes)
            {
                throw new InvalidOperationException("Each stored photo must be between 1 byte and 10 MB.");
            }

            return new StoredPhoto
            {
                FileName = SanitizeDisplayName(file.FileName, type.Extension),
                StoragePath = "submissions/" + submissionId + "/" + diskName,
                ContentType = type.ContentType,
                SizeBytes = storedSize
            };
        }

        private static PhotoType DetectPhotoType(HttpPostedFileBase file)
        {
            byte[] header = new byte[8];
            int read;
            Stream input = file.InputStream;
            read = input.Read(header, 0, header.Length);
            if (input.CanSeek)
            {
                input.Position = 0;
            }

            if (read >= 3 && header[0] == 0xff && header[1] == 0xd8 && header[2] == 0xff)
            {
                return new PhotoType("image/jpeg", ".jpg");
            }

            byte[] png = { 0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a };
            if (read >= png.Length && !png.Where((value, index) => header[index] != value).Any())
            {
                return new PhotoType("image/png", ".png");
            }

            throw new InvalidOperationException("Only valid JPEG and PNG photos are allowed.");
        }

        private static string SanitizeDisplayName(string originalName, string extension)
        {
            string fileName = Path.GetFileName(originalName);
            if (string.IsNullOrWhiteSpace(fileName))
            {
                return "claim-photo" + extension;
            }

            string sanitized = new string(
                fileName.Select(character =>
                    char.IsLetterOrDigit(character)
                    || character == '.'
                    || character == '_'
                    || character == '-'
                    || character == ' '
                        ? character
                        : '_'
                ).ToArray()
            );
            return sanitized.Length > 120 ? sanitized.Substring(0, 120) : sanitized;
        }

        private string EnsureContained(string path)
        {
            string fullPath = Path.GetFullPath(path);
            string rootWithSeparator = _root.TrimEnd(Path.DirectorySeparatorChar)
                + Path.DirectorySeparatorChar;
            if (!fullPath.StartsWith(rootWithSeparator, StringComparison.OrdinalIgnoreCase))
            {
                throw new InvalidOperationException("The photo path is outside the configured storage root.");
            }
            return fullPath;
        }

        private sealed class PhotoType
        {
            public PhotoType(string contentType, string extension)
            {
                ContentType = contentType;
                Extension = extension;
            }

            public string ContentType { get; private set; }
            public string Extension { get; private set; }
        }
    }
}
