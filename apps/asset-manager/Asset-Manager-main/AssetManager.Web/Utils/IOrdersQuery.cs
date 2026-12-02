using System;
using System.Threading.Tasks;
using AssetManager.Models;
using AssetManager.ViewModels;

namespace AssetManager.Utils
{
    public interface IOrdersQuery
    {
        Task<Order> FindOrderAsync(int id);
        Task<OrdersModel> IndexHelperAsync(string username, DateTime? start, DateTime? end, string invalidOrderSearch, bool isAdminSearch);
    }
}
