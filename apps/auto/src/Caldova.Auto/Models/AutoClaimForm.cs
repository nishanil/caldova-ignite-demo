using System;
using System.ComponentModel.DataAnnotations;

namespace Caldova.Auto.Models
{
    public class AutoClaimForm
    {
        [Required]
        public string PolicyNumber { get; set; }

        [Required(ErrorMessage = "Incident date is required.")]
        [DataType(DataType.Date)]
        [Display(Name = "Incident date")]
        public DateTime? IncidentDate { get; set; }

        [Required(ErrorMessage = "Incident location is required.")]
        [StringLength(300)]
        [Display(Name = "Incident location")]
        public string IncidentLocation { get; set; }

        [Required(ErrorMessage = "Incident description is required.")]
        [StringLength(2000)]
        [Display(Name = "What happened?")]
        public string IncidentDescription { get; set; }

        [Required(ErrorMessage = "Vehicle damage description is required.")]
        [StringLength(2000)]
        [Display(Name = "Vehicle damage")]
        public string DamageDescription { get; set; }
    }
}
