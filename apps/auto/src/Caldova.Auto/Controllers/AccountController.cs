using System;
using System.Web.Mvc;
using Caldova.Auto.Models;
using Caldova.Auto.Security;
using Caldova.Auto.Infrastructure;

namespace Caldova.Auto.Controllers
{
    public class AccountController : Controller
    {
        [HttpGet]
        public ActionResult Login()
        {
            if (Session[SessionKeys.Persona] is Persona)
            {
                return RedirectToAction("Index", "Portal");
            }
            return View(new LoginViewModel());
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Login(LoginViewModel model)
        {
            if (!ModelState.IsValid)
            {
                return View(model);
            }

            Persona persona;
            if (string.Equals(model.Username, "customer", StringComparison.OrdinalIgnoreCase)
                && model.Password == AppConfiguration.DemoPassword)
            {
                persona = Persona.Customer;
            }
            else if (string.Equals(model.Username, "adjuster", StringComparison.OrdinalIgnoreCase)
                && model.Password == AppConfiguration.DemoPassword)
            {
                persona = Persona.Adjuster;
            }
            else
            {
                ModelState.AddModelError("", "The demo username or password is incorrect.");
                return View(model);
            }

            Session[SessionKeys.Persona] = persona;
            Session[SessionKeys.CustomerId] =
                persona == Persona.Customer ? "AUTO-CUST-1001" : null;
            return RedirectToAction("Index", "Portal");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        [RequireSession]
        public ActionResult Logout()
        {
            Session.Clear();
            Session.Abandon();
            return RedirectToAction("Login");
        }
    }
}
