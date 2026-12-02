using System.ComponentModel.DataAnnotations;

namespace Caldova.Auto.Models
{
    public class PolicySearchViewModel
    {
        [Required(ErrorMessage = "Policy number is required.")]
        [StringLength(32)]
        [Display(Name = "Policy number")]
        public string PolicyNumber { get; set; }

        public AutoPolicy Policy { get; set; }
        public bool NotFound { get; set; }
    }
}
