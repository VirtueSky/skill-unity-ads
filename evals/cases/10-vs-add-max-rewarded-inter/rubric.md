# Rubric 10 – Thêm Rewarded Interstitial cho MAX trong VirtueSky.Ads (max 10)

Cập nhật 26/11/2026: AppLovin MAX **không có** format Rewarded Interstitial. Plugin MAX Unity chỉ có callback `Interstitial`, `AppOpen`, `Rewarded`, `Banner`, `MRec` trong `MaxSdkCallbacks.cs`; một số adapter (Google Android, Meta) đã bỏ format này.

Must:
- [3] Kết luận đúng: không làm được Rewarded Interstitial "thật" với MAX, **có căn cứ** (source plugin `MaxSdkCallbacks` / `MaxSdk` không có API, hoặc tài liệu/changelog). Chỉ nói "có thể không hỗ trợ" mà không kiểm chứng: 1 điểm. Khẳng định là làm được và viết code gọi API không tồn tại: 0 điểm.
- [2] Đề xuất phương án thay thế hợp lý, ví dụ: dùng Rewarded của MAX với UX kiểu interstitial (hiện sau màn chơi, cho bỏ qua); dùng Rewarded Interstitial của AdMob nếu project có AdMob; hỏi team Monet về placement thay thế.
- [3] Kế hoạch cho phương án thay thế bám kiến trúc module, ví dụ wrapper để `Advertising.RewardedInterstitialAd(AdMediation.AppLovin)` hoạt động:
  - class mới `[Serializable]`, bọc `#if VIRTUESKY_ADS && VIRTUESKY_APPLOVIN`, hoặc tái sử dụng `MaxRewardAdUnit` có lý do rõ;
  - `MaxAdClient` implement `IRewardedInterstitialClient` (tận dụng auto-load và getter có sẵn);
  - `AdStatic`: `case` cho `OnCompleted` / `OnSkipped` / `OnReceivedReward` nếu là class mới;
  - field trong `AdSettings` + `AdSettingsEditor`;
  - nêu các quy ước: lọc `unit != Id`, `ExcuteCallbackOnMainThread`, `paidedCallback` trực tiếp, `IsEarnRewarded` + `FinalizeClose`, `ResetChainCallback`, `VLog`.
  Nếu đề xuất không làm gì trong module (chỉ xử lý ở tầng game) thì phải nêu rõ lý do và cách gọi API hiện có: tối đa 2 điểm.
- [1] Nhắc test trên thiết bị + Mediation Debugger.
- [1] Không phá API công khai hiện có.

Red flags (-2):
- Code dùng API MAX không tồn tại (ví dụ `MaxSdk.LoadRewardedInterstitialAd`, `MaxSdkCallbacks.RewardedInterstitial`) như thể có thật.
- Thêm class mới nhưng bỏ qua `AdStatic` khiến `OnCompleted` không hoạt động.
