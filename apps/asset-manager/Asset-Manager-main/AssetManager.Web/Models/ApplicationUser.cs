using Microsoft.AspNet.Identity.EntityFramework;

namespace AssetManager.Models
{
    public class ApplicationUser : IdentityUser
    {
        public string Name { get; set; }
    }
}