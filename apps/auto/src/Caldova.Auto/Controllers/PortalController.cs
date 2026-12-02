using System;
using System.Web.Mvc;
using Caldova.Auto.Infrastructure;
using Caldova.Auto.Security;

namespace Caldova.Auto.Controllers
{
    [RequireSession]
    public class PortalController : Controller
    {
        private readonly HandoffTokenService _handoffTokenService;

        public PortalController()
            : this(new HandoffTokenService())
        {
        }

        internal PortalController(HandoffTokenService handoffTokenService)
        {
            _handoffTokenService = handoffTokenService;
        }

        [HttpGet]
        public ActionResult Index()
        {
            return View();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult SelectProduct(string product)
        {
            Persona persona = (Persona)Session[SessionKeys.Persona];
            string selection = (product ?? "").Trim().ToLowerInvariant();

            if (selection == "home")
            {
                return RedirectToHome(persona);
            }

            if (selection == "auto")
            {
                return persona == Persona.Customer
                    ? RedirectToAction("Policy", "AutoClaims")
                    : RedirectToAction("Index", "Adjuster");
            }

            return new HttpStatusCodeResult(400, "Select a valid product.");
        }

        [HttpGet]
        public ActionResult Home()
        {
            return RedirectToHome((Persona)Session[SessionKeys.Persona]);
        }

        private ActionResult RedirectToHome(Persona persona)
        {
            string token = _handoffTokenService.CreateHomeToken(persona);
            string url = AppConfiguration.HomePortalBaseUrl
                + "/handoff?token="
                + Uri.EscapeDataString(token);
            return Redirect(url);
        }
    }
}
