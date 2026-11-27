using System.Collections;
using Firebase.Analytics;
using GoogleMobileAds.Api;
using UnityEngine;
using UnityEngine.UI;

public class RewardedController : MonoBehaviour
{
    [SerializeField] private GameObject rewardPanel;
    [SerializeField] private Text rewardText;
    private RewardedAd rewardedAd;
    private int pendingReward;

    private const string AdUnitId = "ca-app-pub-3940256099942544/5224354917";

    private void Start()
    {
        MobileAds.Initialize(_ => LoadAd());
    }

    private void LoadAd()
    {
        RewardedAd.Load(AdUnitId, new AdRequest(), (ad, error) =>
        {
            if (error != null) return;
            rewardedAd = ad;
            rewardedAd.OnAdFullScreenContentClosed += OnClosed;
            rewardedAd.OnAdPaid += value => MainThreadDispatcher.Enqueue(() => StartCoroutine(LogRevenue(value)));
        });
    }

    public void ShowAd()
    {
        if (rewardedAd == null || !rewardedAd.CanShowAd()) return;
        rewardedAd.Show(reward => { pendingReward = (int)reward.Amount; });
    }

    private void OnClosed()
    {
        rewardPanel.SetActive(true);
        rewardText.text = "+" + pendingReward;
        StartCoroutine(HidePanelLater());
        LoadAd();
    }

    private IEnumerator HidePanelLater()
    {
        yield return new WaitForSeconds(2f);
        rewardPanel.SetActive(false);
    }

    private IEnumerator LogRevenue(AdValue value)
    {
        yield return null;
        FirebaseAnalytics.LogEvent("ad_impression",
            new Parameter("value", value.Value / 1_000_000d),
            new Parameter("currency", value.CurrencyCode));
    }
}
