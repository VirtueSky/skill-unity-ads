using UnityEngine;
using UnityEngine.UI;
using VirtueSky.Ads;

public class ShopRewardButton : MonoBehaviour
{
    [SerializeField] private Button button;
    [SerializeField] private Text coinText;
    private int coins;

    private void Awake()
    {
        button.onClick.AddListener(OnClickWatchAd);
    }

    public void OnClickWatchAd()
    {
        var ad = Advertising.RewardAd();

        // reward when the ad is closed
        ad.OnClosedAdEvent += info => AddCoins(100);

        ad.OnCompleted(() => Debug.Log("reward completed"));
        ad.Show("shop_coin");
    }

    private void AddCoins(int amount)
    {
        coins += amount;
        coinText.text = coins.ToString();
    }
}
