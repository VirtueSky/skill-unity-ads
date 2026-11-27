# Module VirtueSky.Ads (sunflower_2/Module/Advertising)

Source: https://github.com/VirtueSky/sunflower_2/tree/main/Module/Advertising
Namespace `VirtueSky.Ads`, assembly `Wolf.UnityCommon.Advertising` (+ `.Editor`). Phụ thuộc các module khác của sunflower: `VirtueSky.Core` (`App.RunOnMainThread`, `App.Delay`, `App.AddPauseCallback`), `VirtueSky.Tracking` (Firebase/Adjust/AppsFlyer revenue), `VirtueSky.DataStorage` (`GameData`), `VirtueSky.Utils` (`VLog`), `VirtueSky.Misc` (`Common.CallActionAndClean`).

Khi sửa module, đọc file thật trong project — tài liệu này mô tả thiết kế để định hướng, code có thể đã thay đổi.

## 1. Cấu trúc

```
Runtime/General/
  Advertising.cs           MonoBehaviour singleton: init flow, GDPR, auto-load loop, public static API
  AdSettings.cs            ScriptableSettings: toàn bộ cấu hình + enum AdMediation/AdsPosition/AdsSize/MediationLoadMode
  AdClient.cs              base client: SdkInitializationCompleted, Initialize(), ShowAdMediationDebugger()
  AdClientCapabilities.cs  interface theo format: IBannerClient, IInterstitialClient, IRewardClient,
                           IRewardedInterstitialClient, IAppOpenClient, INativeOverlayClient
  AdUnit.cs                base ad unit: id Android/iOS, callback chain, event, Show/Load/IsReady, TrackRevenue
  AdStatic.cs              auto-create Advertising theo RuntimeInitType, IsRemoveAd, IsShowingAd, extension chain
  AdsInfo.cs               AdsInfo / AdsError chuẩn hoá từ từng SDK
  BackupAdUnitGroup.cs     cặp primary + backup ad unit (inter/reward)
Runtime/Admob/     AdmobClient + Banner, Interstitial, Reward, RewardedInterstitial, AppOpen, NativeOverlay
Runtime/Max/       MaxAdClient + Banner, Interstitial, Reward, AppOpen
Runtime/LevelPlay/ LevelPlayClient + Banner, Interstitial, Reward
Editor/            AdSettingsEditor (inspector), AdWindowEditor
```

Format hỗ trợ theo mediation:

| | Banner | Inter | Reward | RewardedInter | AppOpen | NativeOverlay | Backup inter/reward |
|---|---|---|---|---|---|---|---|
| AdMob | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| MAX | ✓ | ✓ | ✓ | – | ✓ | – | ✓ |
| LevelPlay | ✓ | ✓ | ✓ | – | – | – | ✓ |

**MAX không có Rewarded Interstitial** (không phải module thiếu): plugin MAX Unity chỉ có callback cho `Interstitial`, `AppOpen`, `Rewarded`, `Banner`, `MRec` (xem `MaxSdkCallbacks.cs`), và một số adapter (Google Android, Meta) đã bỏ format này. Yêu cầu "thêm RewardedInter cho MAX" → giải thích không khả thi, đề xuất dùng Rewarded của MAX (hoặc RewardedInter của AdMob), hỏi team Monet về placement thay thế.

## 2. Scripting define symbols (kiểm tra đầu tiên)

Code SDK nằm trong `#if`:
- `VIRTUESKY_ADS` — bật module ads.
- `VIRTUESKY_ADMOB`, `VIRTUESKY_APPLOVIN`, `VIRTUESKY_LEVELPLAY` — từng mediation.
- `VIRTUESKY_ADMOB_BANNER_REFRESH` — dùng `BannerRefreshView` khi banner AdMob bật `useAutoRefresh`.

Thiếu define → code **vẫn compile nhưng im lặng không làm gì** (`IsReady()` luôn false, không log lỗi). Khi "không có ads, không log gì", kiểm tra define trong `ProjectSettings/ProjectSettings.asset` (`scriptingDefineSymbols`) cho **đúng platform** Android/iOS trước tiên.

## 3. Luồng khởi tạo

1. `AdStatic` (`RuntimeInitializeOnLoadMethod` Before/AfterSceneLoad) tự tạo GameObject `Advertising` (DontDestroyOnLoad) nếu `AdSettings.Instance` tồn tại và `RuntimeInitType` khớp. Hoặc đặt `Advertising` trong scene.
2. `Advertising` gọi `InternalInitialization()` ở Awake/OnEnable/Start tuỳ `RuntimeInitType` (có guard chống init 2 lần).
3. Nếu `EnableGDPR`:
   - Android: `InitGDPR()` → UMP `ConsentInformation.Update` → (form nếu cần) → `InitAdClient()`. Callback UMP được marshal về main thread bằng `App.ToMainThread`.
   - iOS: chỉ chạy GDPR khi ATT = `AUTHORIZED`, ngược lại init thẳng.
   - Editor: bỏ qua UMP.
4. `InitAdClient()` luôn đảm bảo chạy trên main thread; với mỗi mediation được bật (`AdSettings.IsApplovin()/IsAdmob()/IsLevelPlay()` theo `MediationLoadMode` Single/Multiple) → init sau `AppLovinInitDelay`/`AdmobInitDelay`/`LevelPlayInitDelay` giây (dùng delay khác nhau khi chạy nhiều mediation để không init cùng frame).
5. Sau khi client đầu tiên bắt đầu init → coroutine auto-load: mỗi `AdCheckingInterval` giây gọi load Inter/Reward/RewardedInter/AppOpen cho client đã `SdkInitializationCompleted`, giãn cách tối thiểu `AdLoadingInterval`. **Banner và NativeOverlay không auto-load.**
6. Mỗi client khi SDK init xong cũng tự load các format fullscreen một lần. AdMob có `AdmobInitTimeout` (mặc định 10s): quá hạn chưa có callback init thì vẫn coi là xong và load.

## 4. Public API

```csharp
// Kiểm tra trước khi dùng — các API static truy cập instance trực tiếp, instance null sẽ NRE.
if (!Advertising.IsExist) return;

// Mediation hiện tại (AdSettings.CurrentMediation) hoặc chỉ định mediation
AdUnit inter   = Advertising.InterstitialAd();
AdUnit reward  = Advertising.RewardAd(AdMediation.Admob);
AdUnit banner  = Advertising.BannerAd();
AdUnit rInter  = Advertising.RewardedInterstitialAd();   // chỉ AdMob
AdUnit appOpen = Advertising.AppOpenAd();
AdUnit native  = Advertising.NativeOverlayAd();          // chỉ AdMob
// Trả về null nếu client chưa init hoặc mediation không hỗ trợ format.

Advertising.ShowAdMediationDebugger();   // Ad Inspector / Mediation Debugger / Test Suite
Advertising.LoadAndShowGdpr();           // #if VIRTUESKY_ADMOB
Advertising.ShowAgainGdpr();             // privacy options form

if (Advertising.CurrentAdClient() is IBannerClient bc) bc.LoadBanner();
```

Show + chain callback — **chain SAU `Show()`** vì `Show()` gọi `ResetChainCallback()` đầu tiên:

```csharp
private bool _isShowingReward;

public void OnClickWatchAd()
{
    if (_isShowingReward || !Advertising.IsExist) return;      // chống bấm liên tục
    var ad = Advertising.RewardAd();
    if (ad == null) { ShowNoAdPopup(); return; }               // client chưa init / mediation không hỗ trợ

    // Chỉ chặn IsReady() trên thiết bị. Trong Editor KHÔNG chặn: module cố ý gọi OnCompleted ngay
    // để test luồng game (IsReady() trong Editor luôn false).
    if (Application.isMobilePlatform && !ad.IsReady()) { ShowNoAdPopup(); return; }

    _isShowingReward = true;
    ad.Show("double_coin")                                     // chain SAU Show()
      .OnCompleted(() => { _isShowingReward = false; GiveReward(); })   // close + đã earn: trao thưởng ở đây
      .OnSkipped(() => _isShowingReward = false)                         // close + chưa earn
      .OnFailedToDisplay(_ => { _isShowingReward = false; ShowNoAdPopup(); });
}
```

- **Trao thưởng chỉ ở `OnCompleted`** (hoặc `OnReceivedReward`), không bao giờ ở `OnClosed` / `OnClosedAdEvent`.
- **Không `+=` vào `OnXxxAdEvent` trong handler click**: các event này là multicast, không bị reset, nên mỗi lần bấm sẽ cộng dồn thêm một listener (thưởng x2, x3…). Chỉ subscribe một lần (`OnEnable`/`OnDisable`) cho listener lâu dài như analytics.
- Fallback phải hiện cho người chơi (popup/toast), không chỉ `Debug.Log`. Nếu sợ nút bị khoá vĩnh viễn (ví dụ app bị kill giữa chừng), reset `_isShowingReward` trong `OnApplicationPause(false)` hoặc sau một timeout.
- `OnCompleted`: Inter (gọi khi close), Reward, RewardedInter. `OnSkipped`/`OnReceivedReward`: Reward, RewardedInter (dispatch qua `switch` theo kiểu concrete trong `AdStatic`).
- **Trong Editor / không phải mobile: `OnCompleted` được gọi ngay lúc chain** (cố ý, để test luồng game), còn `Show()` không làm gì. Đây không phải bug; đừng đề xuất chặn nó.
- Event dạng multicast cho listener lâu dài: `OnLoadedAdEvent`, `OnDisplayedAdEvent`, `OnClosedAdEvent`, `OnFailedToLoadAdEvent`, `OnFailedToDisplayAdEvent`, `OnClickedAdEvent`, `OnRequestAdEvent`, `paidedCallback`.
- Banner: `HideBanner()` để ẩn, `Destroy()` để huỷ.
- Native overlay AdMob: `RenderAd(...)`, `SetPosition(...)`, `Hide()`.
- `AdStatic.IsRemoveAd` (lưu qua `GameData`, key `{Application.identifier}_removeads`): chặn banner/inter/app open; **reward vẫn show được** (override `Show` không kiểm tra remove ads — đúng ý đồ).
- `AdStatic.IsShowingAd`, `AdStatic.AdClosingTime`: dùng để chặn app open ngay sau fullscreen ad.
- `SetIdRuntime(id)`: đổi ad unit id lúc runtime (ví dụ từ Remote Config).

## 5. Cấu hình AdSettings chính

- Chung: `runtimeInitType`, `adCheckingInterval` (8s), `adLoadingInterval` (15s), `mediationLoadMode` (Single/Multiple), `currentMediation`, `useAppLovin/useAdmob/useLevelPlay`, `enableTrackAdRevenue`, `excuteCallbackOnMainThread`, `enableGDPR`, `enableGDPRTestMode`.
- MAX: `sdkKey`, `appLovinInitDelay`, ad units, backup inter/reward + `maxBackupAdUnitExpireTime`.
- AdMob: `admobInitDelay`, `admobInitTimeout`, ad units, backup, `autoTrackingAdImpressionAdmob`, `admobEnableTestMode`, `admobDevicesTest`. Ad unit có `useTestId`, inter/reward có `usePreload` + `preloadBufferSize` (dùng `InterstitialAdPreloader`/`RewardedAdPreloader`), banner có `useCollapsible`, `useAutoRefresh`.
- LevelPlay: `androidAppKey`, `iOSAppKey`, `useTestAppKey`, `enableTestSuiteDefault` (runtime lưu qua `GameData`), `levelPlayInitDelay`, ad units, backup. Ad unit có `isDestroyAdOnReload`.

## 6. Quy ước trong code (giữ nguyên khi sửa/mở rộng)

- Callback UI/game đi qua `ExcuteCallbackOnMainThread(...)` (tôn trọng `AdSettings.ExcuteCallbackOnMainThread`).
- Revenue: `paidedCallback?.Invoke(info)` **trực tiếp, không qua main thread**; `TrackRevenue` được gắn vào `paidedCallback` trong `Init()` và gửi Firebase/Adjust/AppsFlyer.
- Callback một lần dùng `Common.CallActionAndClean(ref callback, arg)` (gọi rồi set null).
- Reward: flag `IsEarnRewarded` + `FinalizeClose` sau `FinalizeCloseDelay = 0.2s` để phân biệt completed/skipped, sau đó destroy + reload.
- MAX: subscribe event **global** `MaxSdkCallbacks.*` trong `Init()` và lọc `if (unit != Id) return;`.
- LevelPlay: ad object per unit (`LevelPlayRewardedAd`, ...), revenue từ `LevelPlay.OnImpressionDataReady` global → client phân phát tới từng unit, unit lọc `MediationAdUnitId == Id`. SDK call bọc `try/catch` và reset instance khi lỗi.
- AdMob: mỗi lần load tạo ad object mới, bind event, cache `AdsInfo` (lấy `AdSourceName` từ `GetResponseInfo()`), destroy object cũ trước khi load.
- Log qua `VLog.Log/LogWarning` với prefix `Advertising: <Format> <Event>: <Id>` — giữ format để grep log thiết bị.
- `BackupAdUnitGroup`: load song song primary + backup; `Select()` ưu tiên primary; backup quá `expireSeconds` chưa show thì destroy + load lại.

## 7. Mở rộng

**Thêm format cho một mediation**

Bước 0 — **kiểm tra khả thi trước khi viết code**:
- SDK của mediation có API cho format đó không: tìm trong source plugin (`Assets/MaxSdk/Scripts/MaxSdkCallbacks.cs`, `Assets/GoogleMobileAds/Api/`, `Assets/LevelPlay/Runtime/`). Ví dụ MAX không có Rewarded Interstitial (mục 1).
- Adapter của các network đang bật có hỗ trợ format đó không (changelog adapter), fill có đủ không → hỏi team Monet.
- Nếu không khả thi: nói rõ, đề xuất phương án thay thế, **và vẫn đưa kế hoạch/khung code theo kiến trúc** cho phương án đó.

Các bước (trả lời phải nêu đủ, kèm khung class đầy đủ chứ không chỉ kế thừa rỗng):
1. Tạo class `XxxAdUnit : AdUnit` (`[Serializable]`). Toàn bộ code gọi SDK nằm trong `#if VIRTUESKY_ADS && VIRTUESKY_<MEDIATION>`. Implement `Init/Load/IsReady/ShowImpl/Destroy`, `IsShowing/IsLoading`, override `ResetChainCallback` nếu có callback riêng (`completedCallback`, `skippedCallback`, `receivedRewardCallback`).
2. Trong class, theo đúng quy ước mục 6: đăng ký callback SDK trong `Init()` (MAX: event global + lọc `unit != Id`); callback UI qua `ExcuteCallbackOnMainThread`; revenue `paidedCallback?.Invoke(...)` trực tiếp; reward dùng `IsEarnRewarded` + `FinalizeClose`; log `VLog` với prefix `Advertising: <Format> <Event>: <Id>`.
3. Thêm field + property static trong `AdSettings`.
4. Client implement capability interface tương ứng (`IXxxClient`), gọi `Init()` trong `Initialize()`, load trong callback init. Implement interface là đủ để có auto-load và getter `Advertising.XxxAd(mediation)` — không cần sửa `Advertising`.
5. Format mới hoàn toàn: thêm interface vào `AdClientCapabilities.cs`, getter trong `Advertising` (internal + public), thêm vào vòng auto-load nếu là fullscreen.
6. Nếu cần `OnCompleted/OnSkipped/OnReceivedReward`: thêm `case` trong `AdStatic` (dispatch theo kiểu concrete — quên bước này thì chain không có tác dụng).
7. Cập nhật `AdSettingsEditor` để hiện field mới.
8. Test trên thiết bị thật + Mediation Debugger / Ad Inspector / Test Suite: load → show → paid → reward → close.

**Thêm mediation mới**: thêm giá trị `AdMediation`, define symbol mới, `XxxClient : AdClient` + các interface, field `useXxx` + `IsXxx()` trong `AdSettings`, nhánh trong `InitAdClient`/`GetAdClient`/`AutoLoad`, constructor `AdsInfo`/`AdsError` dưới `#if`, editor.

## 8. Bẫy đã biết (kiểm tra khi debug)

1. **Thiếu define symbol** → không ads, không log (mục 2).
2. **`EnableGDPR = true` nhưng không có `VIRTUESKY_ADMOB`** → khối GDPR trong `InternalInitialization` bị compile mất, **không client nào được init** (không log lỗi, trong Editor cũng không init). Có **hai cách sửa**, luôn nêu cả hai:
   - (a) Không cần UMP: tắt `enableGDPR` trong `AdSettings`.
   - (b) Cần GDPR (có user EEA/UK): cài Google Mobile Ads (gói có UMP) và thêm define `VIRTUESKY_ADMOB` cho **đúng platform** (Android/iOS), dù mediation chính là MAX/LevelPlay.
   - Phòng thủ trong module (đề xuất): thêm nhánh `#else` để không bao giờ "im lặng không init":
     ```csharp
     if (AdSettings.EnableGDPR)
     {
     #if VIRTUESKY_ADMOB
         /* luồng GDPR hiện có */
     #else
         Debug.LogWarning("Advertising: EnableGDPR is on but VIRTUESKY_ADMOB is not defined (UMP unavailable). Initializing ads without consent flow.");
         InitAdClient();
     #endif
     }
     ```
   - Xác minh: log `Use AdClient: ...` xuất hiện, Mediation Debugger mở được và báo SDK initialized.
3. **Chain callback trước `Show()`** sẽ bị xoá. Luôn `Show().OnXxx(...)`.
4. **Show khi chưa ready** → trả về im lặng, không callback nào → UI kẹt. Trên thiết bị: kiểm tra `IsReady()` trước và có fallback hiện cho người chơi. Trong Editor không chặn theo `IsReady()` (luôn false) — xem mẫu code mục 4.
5. `displayedCallback` và `clickedCallback` **không** bị reset trong `ResetChainCallback()`: nếu lần show trước không display, callback cũ có thể chạy ở lần sau. Cẩn thận khi dùng `OnDisplayed`/`OnClicked` trong chain.
6. **Banner/Native không auto-load**: AdMob banner `IsReady()` = đã có `BannerView`; LevelPlay banner `IsReady()` = đã có `bannerAd` → phải `LoadBanner()` trước khi `Show()`. MAX banner `Show()` tự gọi `Load()`.
7. **Primary và backup trùng ad unit id** → MAX/LevelPlay lọc callback theo `Id` nên cả hai unit cùng nhận mọi callback của id đó:
   - **Revenue luôn x2**: `paidedCallback` (đã gắn `TrackRevenue` trong `Init`) chạy trên cả hai unit cho mỗi impression.
   - **Thưởng x2 chỉ "thỉnh thoảng"**: chain callback (`OnCompleted`…) nằm trên từng instance và chỉ bị xoá khi chính instance đó `Show()` (`ResetChainCallback`) hoặc khi callback đã chạy (`CallActionAndClean`). Lần trước `Select()` trả về unit A và người chơi chain vào A; lần này `Select()` trả về unit B (A chưa ready / đang reload). Nếu chain cũ trên A còn sót (ví dụ lần trước `Show()` trên A thoát im lặng vì chưa ready nên callback chưa bao giờ chạy), thì khi B hiện ad, cả hai unit cùng nhận callback → cả chain của A lẫn B chạy → thưởng 2 lần. Vì phụ thuộc thứ tự ready/không ready nên chỉ xảy ra lúc có lúc không.
   - Sửa: tạo ad unit backup riêng trên dashboard MAX (id khác), hoặc tắt `useMaxRewardBackup`. Phòng thủ trong module: `IsBackupEnabled` trả false (và log cảnh báo) khi `backup.Id == primary.Id`.
   - Xác minh: Firebase DebugView / AppsFlyer test mode — mỗi impression đúng 1 event; so tổng impression với dashboard MAX.
8. **`useTestId` ghi đè `androidId`/`iOSId` lên chính ScriptableObject** `AdSettings`. Chạy Play mode trong Editor (build target Android/iOS) với `useTestId` bật có thể làm id thật trong asset bị thay bằng id test nếu asset được lưu sau đó. Kiểm tra diff của `AdSettings.asset` trước khi commit/release.
9. `AdmobAppOpenAdUnit.ShowImpl` log warning khi `_appOpenAd == null` nhưng vẫn gọi `_appOpenAd.Show()` → NRE nếu gọi ngoài guard `IsReady()` (hiện chỉ được gọi qua `Show()` nên an toàn, nhưng dễ vỡ khi refactor).
10. App open: lần foreground đầu bị bỏ qua (`statusAppOpenFirstIgnore`); chỉ show khi `autoShow` bật, mediation đó đang enable, đã cách lần đóng ad trước `timeBetweenFullScreenAd` giây; AdMob app open hết hạn sau 4 giờ.
11. `Advertising.IsInitAllAdClient` và các API static NRE nếu chưa có instance → luôn check `Advertising.IsExist`.
12. **Tracking `ad_impression` có thể đến từ nhiều nguồn** — đếm đủ trước khi kết luận (chi tiết module `VirtueSky.Tracking` ở `tracking-revenue.md` mục 5):
    - Firebase tự log khi AdMob đã link Firebase (chỉ áp dụng AdMob).
    - Module: `TrackRevenue` gắn vào `paidedCallback` trong `Init()` → `FirebaseAnalyticTrackRevenue` log `ad_impression` cho **mọi mediation**; **riêng AdMob bỏ qua khi `autoTrackingAdImpressionAdmob = true`**. Toàn bộ bị tắt nếu `enableTrackAdRevenue = false` hoặc thiếu define `VIRTUESKY_FIREBASE_ANALYTIC`.
    - Code game tự viết (subscribe `paidedCallback` / `OnAdPaid` và log thêm).
    - AdMob + link Firebase + cờ auto **bật** + code tự viết → 2 nguồn. Cờ auto **tắt** mà vẫn link → module + Firebase tự log = 2 nguồn, thêm code tự viết = 3.
13. `MediationLoadMode.Single` dùng `currentMediation`; `Multiple` dùng các cờ `useXxx`. Bật nhầm mode → mediation mong muốn không init.
14. **GDPR/UMP trong module lệch so với khuyến nghị của Google** (https://developers.google.com/admob/unity/privacy) — nêu khi debug consent hoặc khi được hỏi về tuân thủ:
    - Khi `Update` lỗi hoặc form lỗi, module vẫn `InitAdClient()` mà không kiểm tra `ConsentInformation.CanRequestAds()` (Google: vẫn phải kiểm tra, SDK dùng trạng thái phiên trước).
    - Sau form, init luôn dù `CanRequestAds()` có thể false.
    - Không đọc `PrivacyOptionsRequirementStatus` để quyết định hiện nút privacy; `ShowAgainGdpr()` cần được game gọi từ nút đó.
    - iOS chỉ chạy UMP khi ATT = `AUTHORIZED` → user EEA từ chối ATT không bao giờ thấy form GDPR. Cần xác nhận với team đây có phải chủ đích.
    - `enableGDPRTestMode` dùng `SystemInfo.deviceUniqueIdentifier.ToUpper()` làm test device id; nếu form test không hiện, gọi `Update()` một lần, lấy hashed device id mà UMP in ra log (logcat / Xcode console) và dùng id đó cho `TestDeviceHashedIds`.
15. **Tham số revenue gửi Adjust/AppsFlyer** (module Tracking): `AdjustAdRevenue.AdRevenuePlacement` đang nhận **ad format** (do `TrackRevenue` truyền `info.AdFormat` vào tham số `placement`), và AppsFlyer `AdRevenueScheme.COUNTRY` bị gán cứng `"US"`. Nếu marketing báo sai placement/country trên dashboard Adjust/AppsFlyer, đây là nguyên nhân.
