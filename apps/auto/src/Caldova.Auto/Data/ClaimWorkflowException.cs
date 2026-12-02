using System;

namespace Caldova.Auto.Data
{
    public class ClaimWorkflowException : Exception
    {
        public ClaimWorkflowException(string message, Exception innerException)
            : base(message, innerException)
        {
        }
    }
}
