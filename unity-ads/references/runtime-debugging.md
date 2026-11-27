# Runtime: load, show, callback, consent

## 1. Luồng runtime

```text
Game code
  → Mediation SDK load(adUnitId/placement)
  → Mediation lấy config từ dashboard/cache
  → Chọn bidding / waterfall / hybrid
  → Gọi adapter → ad network SDK → server
  → fill / no fill / error
  → SDK cache creative nếu có fill
  → Callback load success/fail về game
  → Game gọi show → displayed → paid/impression → (reward) → closed
```

- `load success` = có ad sẵn sàng, **không** đảm bảo có impression.
- `show` mới là lúc render.
- `paid/revenue/impression` đến gần thời điểm impression được ghi nhận.
- Rewarded có callback riêng cho reward; **không chỉ dựa vào close**.

## 2. Checklist no fill / không load được ads

Đi lần lượt, dừng khi tìm ra nguyên nhân:

1. App id / SDK key / app key, ad unit id, bundle id / package name có khớp dashboard? Đọc `applicationIdentifier` trong `ProjectSettings.asset` (build dev hay đổi package, ví dụ `.dev`). MAX: package/bundle id không khớp dashboard = không có ads.
2. Ad unit id đúng platform? (Android id dùng cho Android build, iOS id cho iOS.)
3. Test mode / test device đã bật đúng?
   - **Chỉ AdMob có ad unit test công khai.** MAX và LevelPlay **không có** test ad unit: phải test bằng ad unit thật, đúng package, kèm test device / test mode (MAX: Mediation Debugger → test mode / bật test device trên dashboard; LevelPlay: Test Suite, `useTestAppKey` chỉ dành cho app demo). Không bao giờ dùng test id của AdMob cho MAX/LevelPlay.
   - AdMob: ad unit test có đang ghi đè id thật không?
4. Consent: GDPR/UMP, ATT có chặn init/load không? Message GDPR đã bật trên dashboard AdMob chưa?
5. Mediation SDK đã initialize thành công chưa? (Load trước khi init xong → fail hoặc bị bỏ qua.)
6. Adapter có cài và init thành công? Debugger/Test Suite có báo missing SDK, missing adapter, version mismatch?
7. Country đang test có được enable trong mediation group? Có segment / app version rule?
8. Placement/ad unit có bị frequency cap, pacing?
9. Waterfall floor có quá cao?
10. Network dashboard đã approve app chưa? App mới có thể cần thời gian.
11. Log thiết bị báo **no fill thật** hay lỗi network / dependency / consent? Đọc error code + message, tra docs của mediation. MAX `204 No Fill`: request tới được server nhưng không network nào trả ad — thường do cấu hình (package, country, floor, test device), **không** phải lỗi init/SDK key (lỗi key sẽ fail ở bước init).

Sau khi sửa, xác minh rõ ràng: build lại → log có `Loaded` cho từng ad unit → mở Mediation Debugger / Ad Inspector / Test Suite xem ad unit và adapter → show được ad.

Công cụ: AdMob Ad Inspector, MAX Mediation Debugger, LevelPlay Test Suite; `adb logcat` (lọc theo `Ads`, `AppLovin`, `LevelPlay`, `IronSource`, tag Unity), Xcode console.

## 3. Callback và threading

- Callback native có thể đến trên thread không phải main (Java thread với UMP/AdMob trên Android, v.v.). Mọi thao tác UnityEngine (UI, UnityEvent, `StartCoroutine`, `Time.*`, `GameObject`) phải dispatch về main thread. Triệu chứng khi không dispatch: `UnityException: ... can only be called from the main thread`, UI không cập nhật, crash ngẫu nhiên.
- **Không** dispatch tracking revenue (`OnAdPaid`, `OnAdRevenuePaidEvent`, `OnImpressionDataReady`) về main thread — gây trễ, có thể mất event khi app bị pause sau khi đóng ad. Log revenue ngay trong callback (Firebase/Adjust/AppsFlyer SDK gọi được từ thread bất kỳ).
- **AdMob: không dùng `MobileAds.RaiseAdEventsOnUnityMainThread = true`.** Cờ này đưa **tất cả** event (kể cả `OnAdPaid`) lên main thread; Google ghi nhận lệch tới ~30% revenue ILAR, event bị hoãn khi game pause/background và **bị mất nếu user tắt app** trong lúc đó (https://developers.google.com/admob/unity/global-settings#raise_ad_events_on_the_unity_main_thread). Cách khuyên dùng: để cờ `false`, đồng bộ **từng event** về main thread:
  ```csharp
  ad.OnAdFullScreenContentClosed += () => MobileAdsEventExecutor.ExecuteInUpdate(() => { /* UI, reload */ });
  // hoặc dispatcher của project, ví dụ VirtueSky: App.RunOnMainThread(() => { ... });
  ad.OnAdPaid += value => LogRevenue(value);   // ILAR: xử lý ngay, KHÔNG qua main thread
  ```
  Nếu project cũ đang bật cờ này → đề xuất tắt và chuyển sang dispatch từng event.
- Trên Android, callback có thể bị hoãn tới khi user quay lại app — không dựa vào việc callback đến ngay sau khi ad đóng.
- AdMob trên iOS: `MobileAds.SetiOSAppPauseOnBackground(true)` để iOS pause Unity khi show fullscreen giống Android.
- Sau khi đóng fullscreen ad, Unity có thể vẫn đang resume → callback đến trước/sau `OnApplicationPause(false)`. Tránh logic phụ thuộc thứ tự này.

## 4. Rewarded: completed vs skipped

- Event reward: AdMob `OnUserEarnedReward` (callback truyền vào `Show`), MAX `OnAdReceivedRewardEvent`, LevelPlay `OnAdRewarded`.
- Thứ tự reward ↔ close **không đảm bảo**: trên Android close có thể đến **trước** reward, và callback có thể bị hoãn.
- Pattern khuyên dùng khi tự viết code: hai cờ `earned` và `closed`; mỗi khi một trong hai callback đến thì gọi `TryFinalize()`:
  ```csharp
  bool earned, closed, finalized;
  void OnReward()  { earned = true;  TryFinalize(); }
  void OnClosed()  { closed = true;  TryFinalize(); ScheduleSkipFallback(); }
  void TryFinalize() { if (finalized || !closed || !earned) return; finalized = true; GiveReward(); }
  // Chỉ coi là "skip" khi đã close mà sau một khoảng chờ (vd 1–2 s, realtime) vẫn chưa có reward:
  void ScheduleSkipFallback() { /* sau timeout: if (!finalized) { finalized = true; OnSkipped(); } */ }
  ```
  Reward đến muộn hơn timeout vẫn được trao nếu chưa finalize skip — hoặc xử lý "reward đến sau skip" bằng cách vẫn trao thưởng. Không dùng một delay cố định ngắn làm điều kiện duy nhất.
- Module VirtueSky dùng `FinalizeClose` sau delay cố định 0,2 s — đánh đổi đã biết; nếu có báo cáo "xem hết mà không nhận thưởng" trên Android, nghi đầu tiên là reward đến sau 0,2 s.
- Reset flag và callback chain mỗi lần show để không trao thưởng cho lần trước.
- Lỗi hay gặp: trao thưởng trong close; trao thưởng 2 lần (cả reward lẫn close); callback chain bị giữ lại từ lần show cũ; show khi `IsReady()` false nên không có callback nào → UI kẹt loading.

## 5. Interstitial / App Open

- Sau close: reload. Nếu fail: retry có giãn cách (exponential/backoff), không reload liên tục mỗi frame.
- App open: chỉ hợp lệ trong 4 giờ sau load (AdMob). Không show app open ngay sau khi vừa đóng một fullscreen ad khác (khi quay lại app từ interstitial/rewarded sẽ có foreground event) → dùng khoảng cách thời gian từ lần đóng ad gần nhất + cờ "đang show ad".
- Lần foreground đầu tiên (lúc khởi động) thường bị bỏ qua để không chồng với cold start / loading screen.
- Ẩn banner khi app open hiển thị, hiện lại khi app open đóng.

## 6. Banner

- Banner thường cần load/create trước khi show; tránh tạo `BannerView` mới mỗi lần show mà không destroy cái cũ (leak, 2 banner chồng nhau).
- Adaptive banner phụ thuộc chiều rộng màn hình/orientation — đổi orientation cần load lại.
- Collapsible (AdMob): thêm extra `collapsible = top|bottom` vào `AdRequest`; chỉ đúng với vị trí top/bottom.
- Remove ads: phải chặn cả load lẫn show, và destroy banner đang hiển thị khi mua.
- Banner load fail: retry có backoff.

## 7. Consent (GDPR / UMP / ATT)

Luồng chuẩn theo Google (https://developers.google.com/admob/unity/privacy):

1. **Mỗi lần mở app** gọi `ConsentInformation.Update(new ConsentRequestParameters(), OnConsentInfoUpdated)` — không dựa vào trạng thái/consent string đã lưu.
2. Trong callback: gọi `ConsentForm.LoadAndShowConsentFormIfRequired(formError => ...)` (không cần form thì callback chạy ngay).
3. Kiểm tra `ConsentInformation.CanRequestAds()` ở **hai chỗ**: ngay sau `Update()` (consent từ phiên trước) và sau khi form xong. Dùng một cờ (`isMobileAdsInitialized`) để không init/load hai lần.
4. Có lỗi (`Update` lỗi hoặc `formError != null`) **vẫn kiểm tra `CanRequestAds()`** — SDK dùng trạng thái phiên trước. Chỉ init/load ads khi `CanRequestAds()` true; không init mù khi lỗi.
5. Nút "Privacy settings": hiện khi `ConsentInformation.PrivacyOptionsRequirementStatus == PrivacyOptionsRequirementStatus.Required`, bấm → `ConsentForm.ShowPrivacyOptionsForm(...)`.
6. Callback UMP có thể chạy ngoài main thread → dispatch về main thread trước khi đụng Unity API / init SDK.

Test:
- Phải **tạo message GDPR ở tab Privacy & messaging** trên AdMob, nếu không form không bao giờ hiện (và code chặn load theo consent sẽ không load ads).
- Gọi `Update()` một lần, lấy **hashed device id UMP in ra log**, đặt vào `ConsentDebugSettings.TestDeviceHashedIds`; `DebugGeography = DebugGeography.EEA` để giả lập EEA (debug settings chỉ có tác dụng trên test device). Gỡ code debug trước khi release.
- `ConsentInformation.Reset()` để giả lập cài mới — chỉ dùng khi test.

iOS: thứ tự ATT ↔ UMP ảnh hưởng hành vi; không bỏ qua UMP chỉ vì user từ chối ATT nếu app có user EEA/UK.

## 8. Câu hỏi cần trả lời khi nhận bug runtime

- Platform nào, device nào, country nào, build test hay release, ad unit nào?
- Bug luôn xảy ra hay ngẫu nhiên? Sau khi update SDK / đổi dashboard?
- Log có error code gì? Debugger báo gì về adapter?
- Có nhiều mediation chạy song song không (có thể tranh callback, AppOpen, banner)?
