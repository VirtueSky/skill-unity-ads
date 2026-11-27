---
name: unity-ads
description: Build, integrate, and debug mobile ads in Unity using Google Mobile Ads (AdMob), AppLovin MAX, and Unity LevelPlay (ironSource), including the VirtueSky/sunflower Advertising module (VirtueSky.Ads, AdSettings, AdUnit, AdClient). Use for banner, interstitial, rewarded, rewarded interstitial, app open, and native overlay ads; no fill or ads not loading; reward or callback bugs; main-thread and threading issues; GDPR/UMP/ATT consent; ad_impression and ad revenue tracking (Firebase, Adjust, AppsFlyer); mediation adapters; EDM4U, Dependencies.xml, Gradle, and CocoaPods/Podfile conflicts; duplicate class or symbol errors; a missing .xcworkspace; and upgrading an ads SDK.
---

# Unity Ads: build & bug fix

Skill này dựa trên tài liệu nội bộ (AdvertisingNote, AdvertisingDeepDive) và module `VirtueSky.Ads` (sunflower_2/Module/Advertising).
Trả lời bằng ngôn ngữ người dùng đang dùng (thường là tiếng Việt), giữ nguyên thuật ngữ kỹ thuật tiếng Anh.

## Bước 1: Phân loại vấn đề trước khi đụng vào code

Xác định vấn đề thuộc tầng nào, vì cách xử lý khác hẳn nhau:

| Tầng | Dấu hiệu | Đọc |
|---|---|---|
| **Build-time** (dependency) | Gradle fail, `Duplicate class`, manifest merge fail, `pod install` fail, không sinh `.xcworkspace`, duplicate symbol, lỗi sau khi update SDK/adapter | [references/build-time-dependencies.md](references/build-time-dependencies.md) + [references/network-dependencies.md](references/network-dependencies.md) |
| **Thêm/update adapter, chạy nhiều mediation** | Chọn version adapter, các adapter cùng kéo một network SDK, AdMob + LevelPlay + MAX song song | [references/network-dependencies.md](references/network-dependencies.md) |
| **Runtime** (load/show) | No fill, load fail, show không lên, callback không gọi, reward không nhận, crash khi show, app open/banner sai hành vi | [references/runtime-debugging.md](references/runtime-debugging.md) |
| **Tracking / revenue** | `ad_impression` thiếu/trùng/sai, revenue = 0, thiếu ad network/ad unit trong event | [references/tracking-revenue.md](references/tracking-revenue.md) |
| **Phân phối / dashboard** | Có fill ở nước A không có ở nước B, eCPM thấp, network không bao giờ thắng | [references/mediation-concepts.md](references/mediation-concepts.md) |
| **Tích hợp mới / thêm tính năng** | Thêm mediation, format, placement, backup ad unit, remove ads | [references/sdk-sources.md](references/sdk-sources.md) + [references/virtuesky-ads-module.md](references/virtuesky-ads-module.md) |

Nếu project dùng namespace `VirtueSky.Ads` (có `Advertising`, `AdSettings`, `AdUnit`, `AdClient`) thì **luôn** đọc [references/virtuesky-ads-module.md](references/virtuesky-ads-module.md) trước khi sửa code — module có quy ước riêng (define symbols, capability interface, chain callback, backup group).

## Bước 2: Thu thập dữ kiện (đừng đoán)

1. Xác định mediation và version: tìm `Dependencies.xml`, `Packages/manifest.json`, `Assets/MaxSdk`, `Assets/GoogleMobileAds`, `Assets/LevelPlay` hoặc package `com.unity.services.levelplay`.
2. Nếu có shell, chạy script quét (chỉ đọc, không sửa gì):
   ```bash
   bash <skill-dir>/scripts/scan_unity_ads.sh <unity-project-root>
   ```
   Script liệt kê mediation SDK, các khai báo native dependency (Android/iOS), dependency bị khai báo nhiều version, file native nhúng thủ công có thể trùng với Maven/Pods, Podfile.lock, custom Gradle template, scripting define symbols.
3. Khi cần biết adapter/SDK yêu cầu version nào, **tra dữ liệu thật** thay vì đoán theo tên hay trí nhớ (version đổi hằng tuần):
   ```bash
   bash <skill-dir>/scripts/lookup_dep.sh pod   <PodName[@version]>
   bash <skill-dir>/scripts/lookup_dep.sh maven <group:artifact[:version]>
   ```
   Script đọc Maven Central / Google Maven / repo riêng của network và podspec trên CocoaPods CDN. Nếu không có mạng/shell: đọc changelog adapter, rồi https://mvnrepository.com (mục "Compile Dependencies") hoặc https://cocoapods.org/pods/<Name>.
4. Hỏi/kiểm tra những thứ không có trong repo: log thiết bị (`adb logcat`, Xcode console), output của Ad Inspector / Mediation Debugger / Test Suite, platform, country đang test, build test hay release.
5. Với lỗi build: lấy **đoạn lỗi gốc** (dòng đầu tiên báo conflict), không chỉ dòng `BUILD FAILED` cuối.

## Bước 3: Nguyên tắc khi sửa

- **Callback & thread**: mọi thứ chạm vào UnityEngine (UI, UnityEvent, coroutine, `Time`, `StartCoroutine`) phải chạy trên main thread. Callback từ native (UMP, AdMob, LevelPlay) có thể ở thread Java/native → dispatch **từng event** về main thread (`MobileAdsEventExecutor.ExecuteInUpdate`, hoặc dispatcher của project như `App.RunOnMainThread`). **Không** bật `MobileAds.RaiseAdEventsOnUnityMainThread` (Google không khuyên dùng: làm lệch/mất revenue).
- **Ngoại lệ quan trọng**: tracking revenue/`ad_impression` trong `OnAdPaid` (AdMob), `OnAdRevenuePaidEvent` (MAX), `OnImpressionDataReady` (LevelPlay) **không** nên đẩy về main thread vì sẽ gây trễ và ảnh hưởng chỉ số tracking.
- **Reward**: chỉ trao thưởng dựa trên event reward (`OnUserEarnedReward` / `OnAdReceivedRewardEvent` / `OnAdRewarded`), không dựa vào close. Thứ tự reward ↔ close không đảm bảo: chốt khi đã có cả hai, timeout chỉ để kết luận "skip" (chi tiết `runtime-debugging.md` mục 4).
- **Không bịa khả năng của SDK**: trước khi đề xuất dùng/thêm một format hay API, xác minh nó tồn tại trong source plugin hoặc tài liệu (ví dụ MAX không có Rewarded Interstitial).
- **Version**: không nâng/hạ version theo cảm tính. Đọc changelog + compatibility table của adapter trước. Mỗi network chỉ có **một nguồn sự thật** cho version; nếu override thì ghi chú lý do, ngày, link changelog.
- **Không trùng nguồn**: một SDK không được vào project bằng 2 đường (unitypackage cũ + UPM, `.aar` trong `Plugins/Android` + Maven, framework nhúng tay + CocoaPods).
- **Dashboard là một nửa hệ thống**: no fill thường do config (bundle id, ad unit, country, floor, consent) chứ không phải code. Kiểm tra checklist no-fill trước khi sửa code.
- Thay đổi tối thiểu, giữ đúng phong cách module hiện có. Không tự ý đổi public API mà game đang gọi.

## Bước 4: Xác minh

- Build lại đúng platform bị lỗi; với dependency thì resolve lại có kiểm soát (EDM4U Force Resolve / `pod install`) và xác nhận version thực tế (Gradle cache, `Podfile.lock`).
- Mở công cụ debug của mediation: AdMob **Ad Inspector**, MAX **Mediation Debugger**, LevelPlay **Test Suite** — xem adapter có initialize, có thiếu SDK/adapter, có mismatch version.
- Test trên **thiết bị thật**: load → show → displayed → paid/impression → reward → close, và kiểm tra `ad_impression` bằng Firebase DebugView.
- Báo lại rõ: đã sửa gì, đã kiểm chứng gì, cái gì cần người dùng tự kiểm trên thiết bị/dashboard.

## Khung câu trả lời

Với bug/conflict, trả lời theo 4 phần, ngắn gọn:

1. **Nguyên nhân** — dẫn chứng cụ thể (dòng log, file:dòng, version). Nếu có nhiều khả năng, xếp theo xác suất và nói cái nào đã loại trừ.
2. **Cách sửa** — file nào, sửa gì, thao tác nào (Network Manager / Integration Manager / sửa `Dependencies.xml` / code). Nếu có nhiều phương án, nêu điều kiện và rủi ro của từng cái.
3. **Ràng buộc phụ đã kiểm tra** — với version: mediation SDK nền, `Google-Mobile-Ads-SDK`, min iOS / minSdk / compileSdk của version chọn; với code: Editor vs thiết bị, thread.
4. **Xác minh** — các bước cụ thể và công cụ theo mediation: Ad Inspector (AdMob), Mediation Debugger (MAX), Test Suite (LevelPlay), Firebase DebugView (tracking), `Podfile.lock` / dependency tree (build).

Chỉ viết lại đúng phần được hỏi (ví dụ một hàm, không cả class) và không lan sang vấn đề ngoài phạm vi; nếu phát hiện vấn đề khác, ghi 1 dòng ở cuối.

## Tài liệu tham chiếu

- [references/sdk-sources.md](references/sdk-sources.md): repo, release, issues, docs, cách cài từng SDK, công cụ debug, checklist trước khi build test và trước khi update SDK.
- [references/build-time-dependencies.md](references/build-time-dependencies.md): luồng `Dependencies.xml → EDM4U → Gradle/CocoaPods`, các dạng conflict, quy trình xử lý, lỗi thường gặp.
- [references/network-dependencies.md](references/network-dependencies.md): quy ước tên/version adapter của AdMob, MAX, LevelPlay; bảng artifact/pod từng network; ràng buộc version và điểm conflict đã biết (Moloco iOS, `Google-Mobile-Ads-SDK` pin cứng, GMA Next-Gen vs legacy); quy trình resolve; nguồn tra cứu.
- [references/runtime-debugging.md](references/runtime-debugging.md): luồng load/show runtime, checklist no fill, consent, callback, reward, app open, banner.
- [references/tracking-revenue.md](references/tracking-revenue.md): `ad_impression`, revenue callback từng SDK, auto-tracking AdMob–Firebase.
- [references/mediation-concepts.md](references/mediation-concepts.md): mediation SDK / adapter / network SDK, waterfall / bidding / hybrid, câu hỏi cho team Monet.
- [references/virtuesky-ads-module.md](references/virtuesky-ads-module.md): kiến trúc, API, cấu hình, luồng init, cách mở rộng và các bẫy đã biết của module `VirtueSky.Ads`.
