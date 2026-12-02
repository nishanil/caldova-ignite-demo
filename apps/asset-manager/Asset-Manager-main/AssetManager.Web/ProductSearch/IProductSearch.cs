using System.Collections.Generic;
using System.Threading.Tasks;
using AssetManager.Models;

namespace AssetManager.ProductSearch
{
    public interface IProductSearch
    {
        Task<IEnumerable<Product>> Search(string query);
    }
}
