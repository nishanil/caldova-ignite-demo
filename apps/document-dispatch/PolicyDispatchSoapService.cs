using System;
using System.Collections.Generic;
using System.Linq;
using System.ServiceModel;

namespace Caldova.DocumentDispatch
{
    [ServiceContract]
    public interface IPolicyDispatchSoap
    {
        [OperationContract]
        PolicyDocument PreparePolicyNotice(DocumentRequest request);

        [OperationContract]
        DispatchItem[] PrepareBatch(string[] documentIds);
    }

    // Deliberately single-instance, machine-local state; no ServiceHost is started by this sample.
    [ServiceBehavior(InstanceContextMode = InstanceContextMode.Single, ConcurrencyMode = ConcurrencyMode.Single)]
    public sealed class PolicyDispatchSoapService : IPolicyDispatchSoap
    {
        private readonly Dictionary<string, PolicyDocument> prepared = new Dictionary<string, PolicyDocument>();
        private readonly DispatchService service = new DispatchService();

        public PolicyDocument PreparePolicyNotice(DocumentRequest request)
        {
            var document = service.RenderPolicyNotice(request);
            prepared[document.DocumentId] = document;
            return document;
        }

        public DispatchItem[] PrepareBatch(string[] documentIds)
        {
            if (documentIds == null) throw new ArgumentNullException(nameof(documentIds));
            var documents = documentIds.Select(id =>
            {
                if (string.IsNullOrWhiteSpace(id)) throw new ArgumentException("Document identifier is required.", nameof(documentIds));
                PolicyDocument document;
                if (!prepared.TryGetValue(id, out document))
                    throw new InvalidOperationException("Document has not been prepared in this service instance: " + id);
                return document;
            }).ToList();
            return service.PrepareDispatchBatch(documents).ToArray();
        }
    }
}
