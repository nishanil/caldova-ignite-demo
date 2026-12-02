using System.Collections.Generic;
using AssetManager.Models;

namespace AssetManager.Utils
{
	public interface IShippingTaxCalculator
	{
		OrderCostSummary CalculateCost(IEnumerable<ILineItem> items, string orderZip);
	}
}