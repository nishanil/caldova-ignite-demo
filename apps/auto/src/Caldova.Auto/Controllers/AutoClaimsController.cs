using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Web;
using System.Web.Mvc;
using Caldova.Auto.Data;
using Caldova.Auto.Models;
using Caldova.Auto.Security;
using Caldova.Auto.Services;

namespace Caldova.Auto.Controllers
{
    [RequirePersona(Persona.Customer)]
    public class AutoClaimsController : Controller
    {
        private readonly AutoClaimService _claimService;

        public AutoClaimsController()
            : this(new AutoClaimService())
        {
        }

        internal AutoClaimsController(AutoClaimService claimService)
        {
            _claimService = claimService;
        }

        [HttpGet]
        public ActionResult Policy()
        {
            PopulateCustomerClaims();
            return View(new PolicySearchViewModel());
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Policy(PolicySearchViewModel model)
        {
            if (!ModelState.IsValid)
            {
                PopulateCustomerClaims();
                return View(model);
            }

            model.Policy = _claimService.FindPolicy(
                (string)Session[SessionKeys.CustomerId],
                model.PolicyNumber.Trim()
            );
            model.NotFound = model.Policy == null;
            PopulateCustomerClaims();
            return View(model);
        }

        [HttpGet]
        public ActionResult New(string policyNumber)
        {
            AutoPolicy policy = RequireOwnedPolicy(policyNumber);
            ViewBag.Policy = policy;
            return View(new AutoClaimForm { PolicyNumber = policy.PolicyNumber });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Review(
            AutoClaimForm model,
            IEnumerable<HttpPostedFileBase> photos
        )
        {
            AutoPolicy policy = RequireOwnedPolicy(model.PolicyNumber);
            if (model.IncidentDate.HasValue && model.IncidentDate.Value.Date > DateTime.UtcNow.Date)
            {
                ModelState.AddModelError("IncidentDate", "Incident date cannot be in the future.");
            }

            if (!ModelState.IsValid)
            {
                ViewBag.Policy = policy;
                return View("New", model);
            }

            var draft = new AutoClaimDraft
            {
                SubmissionId = Guid.NewGuid().ToString(),
                PolicyNumber = model.PolicyNumber,
                IncidentDate = model.IncidentDate.Value.Date,
                IncidentLocation = model.IncidentLocation.Trim(),
                IncidentDescription = model.IncidentDescription.Trim(),
                DamageDescription = model.DamageDescription.Trim()
            };

            try
            {
                _claimService.PrepareDraft(draft, photos ?? Enumerable.Empty<HttpPostedFileBase>());
            }
            catch (InvalidOperationException exception)
            {
                ModelState.AddModelError("photos", exception.Message);
                ViewBag.Policy = policy;
                return View("New", model);
            }

            Session[SessionKeys.ClaimDraft] = draft;
            return RedirectToAction("Review");
        }

        [HttpGet]
        public ActionResult Review()
        {
            AutoClaimDraft draft = RequireDraft();
            ViewBag.Policy = RequireOwnedPolicy(draft.PolicyNumber);
            return View(draft);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Submit()
        {
            AutoClaimDraft draft = RequireDraft();
            try
            {
                ClaimSubmissionResult result = _claimService.Submit(
                    draft,
                    (string)Session[SessionKeys.CustomerId]
                );
                Session.Remove(SessionKeys.ClaimDraft);
                TempData["ClaimNumber"] = result.ClaimNumber;
                TempData["ClaimStatus"] = result.ClaimStatus;
                return RedirectToAction("Confirmation");
            }
            catch (ClaimSubmissionException exception)
            {
                TempData["SubmissionError"] = exception.Message;
                if (exception.BusinessRejection)
                {
                    Session.Remove(SessionKeys.ClaimDraft);
                    return RedirectToAction("Policy");
                }
                return RedirectToAction("Review");
            }
        }

        [HttpGet]
        public ActionResult Confirmation()
        {
            if (TempData["ClaimNumber"] == null)
            {
                return RedirectToAction("Policy");
            }
            ViewBag.ClaimNumber = TempData["ClaimNumber"];
            ViewBag.ClaimStatus = TempData["ClaimStatus"];
            return View();
        }

        private AutoPolicy RequireOwnedPolicy(string policyNumber)
        {
            AutoPolicy policy = _claimService.FindPolicy(
                (string)Session[SessionKeys.CustomerId],
                policyNumber
            );
            if (policy == null)
            {
                throw new HttpException((int)HttpStatusCode.NotFound, "Auto policy was not found.");
            }
            return policy;
        }

        private AutoClaimDraft RequireDraft()
        {
            var draft = Session[SessionKeys.ClaimDraft] as AutoClaimDraft;
            if (draft == null)
            {
                throw new HttpException((int)HttpStatusCode.Conflict, "No claim is ready for review.");
            }
            return draft;
        }

        private void PopulateCustomerClaims()
        {
            ViewBag.MyClaims = _claimService.ListClaimsForCustomer(
                (string)Session[SessionKeys.CustomerId]
            );
        }
    }
}
