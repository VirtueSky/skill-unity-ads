using Firebase.Analytics;
using UnityEngine;
using VirtueSky.Ads;
using VirtueSky.Core;

public class AdRevenueTracker : MonoBehaviour
{
    private void Start()
    {
        // track every paid event from interstitial and rewarded
        Advertising.InterstitialAd().paidedCallback += LogImpression;
        Advertising.RewardAd().paidedCallback += LogImpression;
    }

    private void LogImpression(AdsInfo info)
    {
        App.RunOnMainThread(() =>
        {
            FirebaseAnalytics.LogEvent("ad_impression",
                new Parameter("ad_platform", "AdMob"),
                new Parameter("ad_source", info.AdNetwork),
                new Parameter("ad_unit_name", info.AdUnitId),
                new Parameter("ad_format", info.AdFormat),
                new Parameter("value", info.Revenue),
                new Parameter("currency", "USD"));
        });
    }
}
