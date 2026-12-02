using System;
using System.Net;
using System.Web.Mvc;

namespace Caldova.Auto.Security
{
    [AttributeUsage(AttributeTargets.Class | AttributeTargets.Method, AllowMultiple = true)]
    public sealed class RequirePersonaAttribute : ActionFilterAttribute
    {
        private readonly Persona _requiredPersona;

        public RequirePersonaAttribute(Persona requiredPersona)
        {
            _requiredPersona = requiredPersona;
        }

        public override void OnActionExecuting(ActionExecutingContext filterContext)
        {
            object value = filterContext.HttpContext.Session[SessionKeys.Persona];
            if (!(value is Persona))
            {
                filterContext.Result = new RedirectToRouteResult(
                    new System.Web.Routing.RouteValueDictionary(
                        new { controller = "Account", action = "Login" }
                    )
                );
                return;
            }

            if ((Persona)value != _requiredPersona)
            {
                filterContext.Result = new HttpStatusCodeResult(
                    HttpStatusCode.Forbidden,
                    "This page is not available for the current demo persona."
                );
            }
        }
    }
}
