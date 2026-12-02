using System.Collections.Generic;
using System.Web.Mvc;
using AssetManager.Models;

namespace AssetManager.ViewModels
{
    public class EditProductViewModel
    {
        public Product Product { get; set; }
        public IEnumerable<SelectListItem> Categories { get; set; }
    }
}