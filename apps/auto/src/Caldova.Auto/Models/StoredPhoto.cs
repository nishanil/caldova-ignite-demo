using System;

namespace Caldova.Auto.Models
{
    [Serializable]
    public class StoredPhoto
    {
        public long PhotoId { get; set; }
        public string FileName { get; set; }
        public string StoragePath { get; set; }
        public string ContentType { get; set; }
        public long SizeBytes { get; set; }
    }
}
