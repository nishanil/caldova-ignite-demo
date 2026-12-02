using System;
using System.Linq;
using System.Web.Mvc;
using Caldova.Auto.Data;
using Caldova.Auto.Models;
using Caldova.Auto.Security;
using Caldova.Auto.Services;

namespace Caldova.Auto.Controllers
{
    [RequirePersona(Persona.Adjuster)]
    public class AdjusterController : Controller
    {
        private readonly AutoClaimService _claimService;

        public AdjusterController()
            : this(new AutoClaimService())
        {
        }

        internal AdjusterController(AutoClaimService claimService)
        {
            _claimService = claimService;
        }

        [HttpGet]
        public ActionResult Index(string status = "Submitted")
        {
            string[] statuses = { "Submitted", "In Review", "Approved" };
            if (!statuses.Contains(status, StringComparer.OrdinalIgnoreCase))
            {
                return new HttpStatusCodeResult(400, "Select a valid claim status.");
            }

            var claims = _claimService.ListClaims();
            ViewBag.SelectedStatus = statuses.First(value =>
                string.Equals(value, status, StringComparison.OrdinalIgnoreCase)
            );
            ViewBag.SubmittedCount = claims.Count(claim => claim.ClaimStatus == "Submitted");
            ViewBag.InReviewCount = claims.Count(claim => claim.ClaimStatus == "In Review");
            ViewBag.ApprovedCount = claims.Count(claim => claim.ClaimStatus == "Approved");
            return View(claims.Where(claim =>
                string.Equals(claim.ClaimStatus, status, StringComparison.OrdinalIgnoreCase)
            ).ToList());
        }

        [HttpGet]
        public ActionResult Claim(string id)
        {
            AutoClaimDetails claim = _claimService.FindClaim(id);
            if (claim == null)
            {
                return HttpNotFound();
            }
            _claimService.RecordClaimViewed(id);
            return View(claim);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Transition(string id, string targetStatus, string note)
        {
            try
            {
                _claimService.TransitionClaim(id, targetStatus, note);
                TempData["WorkflowSuccess"] = "Claim status updated to " + targetStatus + ".";
            }
            catch (ClaimWorkflowException exception)
            {
                TempData["WorkflowError"] = exception.Message;
            }
            return RedirectToAction("Claim", new { id });
        }

        [HttpGet]
        public ActionResult Photo(string claimNumber, long photoId)
        {
            StoredPhoto photo = _claimService.FindPhoto(claimNumber, photoId);
            if (photo == null)
            {
                return HttpNotFound();
            }

            string path = _claimService.ResolvePhoto(photo);
            Response.Cache.SetCacheability(System.Web.HttpCacheability.NoCache);
            Response.Cache.SetNoStore();
            Response.Headers["X-Content-Type-Options"] = "nosniff";
            string safeName = photo.FileName.Replace("\"", "");
            Response.Headers["Content-Disposition"] =
                "inline; filename=\"" + safeName + "\"";
            return File(path, photo.ContentType);
        }
    }
}
