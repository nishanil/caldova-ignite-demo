using System;

namespace Caldova.Auto.Data
{
    public class ClaimSubmissionException : Exception
    {
        public ClaimSubmissionException(string message, bool businessRejection, Exception innerException)
            : base(message, innerException)
        {
            BusinessRejection = businessRejection;
        }

        public bool BusinessRejection { get; private set; }
    }
}
