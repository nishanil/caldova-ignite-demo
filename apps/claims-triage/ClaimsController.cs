using System;
using System.Web.Http;

namespace Caldova.ClaimsTriage
{
    // Legacy Web API 2 surface retained for static assessment; no server is started.
    [RoutePrefix("api/claims")]
    public sealed class ClaimsController : ApiController
    {
        private readonly TriageService service = new TriageService();

        [HttpPost, Route("triage")]
        public IHttpActionResult Triage([FromBody] InboundClaim claim)
        {
            if (claim == null) return BadRequest("Claim is required.");
            if (!ModelState.IsValid) return BadRequest(ModelState);
            return Ok(service.Route(claim, DateTime.UtcNow));
        }

        [HttpPost, Route("batch")]
        public IHttpActionResult Batch([FromBody] InboundClaim[] claims)
        {
            if (claims == null) return BadRequest("Claim batch is required.");
            if (!ModelState.IsValid) return BadRequest(ModelState);
            var decisions = service.PrioritizeBatch(claims, DateTime.UtcNow);
            return Ok(new { Decisions = decisions, Workload = service.SummarizeWorkload(decisions) });
        }

        [HttpPost, Route("legacy-xml")]
        public IHttpActionResult LegacyXml([FromBody] LegacyXmlEnvelope envelope)
        {
            if (envelope == null || string.IsNullOrWhiteSpace(envelope.Xml))
                return BadRequest("Legacy claim XML is required.");
            var claim = new LegacyClaimIntake().Parse(envelope.Xml);
            return Ok(service.Route(claim, DateTime.UtcNow));
        }
    }

    public sealed class LegacyXmlEnvelope
    {
        public string Xml { get; set; }
    }

    public static class WebApiConfig
    {
        public static void Register(HttpConfiguration config)
        {
            config.MapHttpAttributeRoutes();
            config.IncludeErrorDetailPolicy = IncludeErrorDetailPolicy.Always;
        }
    }
}
