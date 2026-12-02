using System.Collections.Generic;
using System.Threading.Tasks;

namespace AssetManager.Recommendations
{
    public interface IRecommendationEngine
    {
        Task<IEnumerable<string>> GetRecommendationsAsync(string productId);
    }
}