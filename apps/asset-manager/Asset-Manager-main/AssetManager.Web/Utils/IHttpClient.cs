using System.Threading.Tasks;

namespace AssetManager.Utils
{
    public interface IHttpClient
    {
        Task<string> GetStringAsync(string uri);
    }
}