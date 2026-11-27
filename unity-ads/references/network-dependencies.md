# Resolve dependency giữa các ad network (AdMob / MAX / LevelPlay)

Đọc file này khi: thêm/update adapter, `pod install` báo không tìm được version chung, Gradle `Duplicate class`, hoặc chạy nhiều mediation cùng lúc và các adapter cùng kéo một network SDK.

> Số version trong file là **ảnh chụp ngày 25/11/2026** để minh hoạ quy luật và các điểm conflict. Version thay đổi hằng tuần → **luôn tra lại** bằng `scripts/lookup_dep.sh` hoặc các nguồn ở mục 6 trước khi sửa.

## 1. Quy ước đặt tên & version theo mediation

| | AdMob (Google) | AppLovin MAX | LevelPlay (ironSource) |
|---|---|---|---|
| Android adapter | `com.google.ads.mediation:<network>` | `com.applovin.mediation:<network>-adapter` | `com.unity3d.ads-mediation:<network>-adapter` |
| Maven repo của adapter | Google Maven (`dl.google.com/dl/android/maven2`) | Maven Central | Maven Central |
| iOS adapter pod | `GoogleMobileAdsMediation<Network>` | `AppLovinMediation<Network>Adapter` | `IronSource<Network>Adapter` |
| **Version adapter** | **= version SDK network + `.N`** (vd `13.7.0.0` ↔ AppLovin SDK 13.7.0; Pangle `8.4.0.5.0` ↔ 8.4.0.5) | **= version SDK network + `.N`** (vd `google-adapter:25.5.0.0` ↔ play-services-ads 25.5.0) | **Độc lập**, `5.x.0` — **không** suy ra được version SDK từ số adapter; phải đọc `versions.json`/changelog/podspec |
| Mediation SDK nền | Android `com.google.android.gms:play-services-ads`, iOS `Google-Mobile-Ads-SDK` | Android `com.applovin:applovin-sdk`, iOS `AppLovinSDK` | Android `com.unity3d.ads-mediation:mediation-sdk`, iOS `IronSourceSDK` (subspec `IronSourceSDK/Ads`) |
| Plugin Unity cho adapter | Package `com.google.ads.mobile.mediation.<network>` → `Assets/GoogleMobileAds/Mediation/<Network>/Editor/Dependencies.xml` | Integration Manager → `Assets/MaxSdk/Mediation/<Network>/Editor/Dependencies.xml` | Network Manager → `Assets/LevelPlay/Editor/IS<Network>AdapterDependencies.xml` (SDK ≤ 8.0.0: `Assets/IronSource/Editor`) |
| Version plugin Unity | Riêng (vd AppLovin plugin `8.8.0` → adapter Android `13.7.0.0`, iOS `13.7.0.0`) | Theo version adapter native | Unity adapter `5.x.0.0` ↔ cặp SDK iOS/Android trong bảng của trang Mediation Networks |
| Changelog adapter | Android: `googleads-mobile-android-mediation/ThirdPartyAdapters/<network>/CHANGELOG.md`; iOS: `googleads-mobile-ios-mediation/adapters/<Network>/CHANGELOG.md`; Unity: `googleads-mobile-unity-mediation/<Network>/CHANGELOG.md` | https://support.applovin.com/en/max/unity/preparing-mediated-networks + changelog từng network trên site AppLovin | `ironsource-mobile/levelplay-{android,ios}-adapters/Adapters/<Dir>/CHANGELOG.md` + https://docs.unity.com/en-us/grow/levelplay/sdk/unity/mediation-networks |

Changelog AdMob có dòng **"Built and tested with: Google Mobile Ads SDK x / <Network> SDK y"** — dùng để biết cặp version đã được Google kiểm thử.

## 2. Tên artifact/pod của từng network

Tên folder/brand ≠ tên artifact — hay tra nhầm:

| Network | AdMob Android / iOS adapter | MAX Android / iOS adapter | LevelPlay Android / iOS adapter | SDK gốc Android | SDK gốc iOS pod |
|---|---|---|---|---|---|
| AppLovin | `applovin` / `…AppLovin` | – | `applovin-adapter` / `IronSourceAppLovinAdapter` | `com.applovin:applovin-sdk` | `AppLovinSDK` |
| Google AdMob | – | `google-adapter`, `google-ad-manager-adapter` / `AppLovinMediationGoogleAdapter` | `admob-adapter` / `IronSourceAdMobAdapter` | `play-services-ads` (**LevelPlay Android dùng Next-Gen `com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk`**) | `Google-Mobile-Ads-SDK` |
| ironSource/LevelPlay | `ironsource` / `…IronSource` | `ironsource-adapter` / `AppLovinMediationIronSourceAdapter` | – | `com.unity3d.ads-mediation:mediation-sdk` | `IronSourceSDK` |
| Meta Audience Network | `facebook` / `…Facebook` | `facebook-adapter` / `…FacebookAdapter` | `facebook-adapter` / `IronSourceFacebookAdapter` | `com.facebook.android:audience-network-sdk` | `FBAudienceNetwork` |
| Pangle | `pangle` / `…Pangle` | **`bytedance-adapter`** / **`…ByteDanceAdapter`** | `pangle-adapter` / `IronSourcePangleAdapter` | `com.pangle.global:pag-sdk` (repo riêng) | `Ads-Global` |
| Mintegral | `mintegral` / `…Mintegral` | `mintegral-adapter` / `…MintegralAdapter` | `mintegral-adapter` / `IronSourceMintegralAdapter` | `com.mbridge.msdk.oversea:mbridge_android_sdk` (repo riêng) | `MintegralAdSDK` (+ subspec) |
| Moloco | `moloco` / `…Moloco` | `moloco-adapter` / `…MolocoAdapter` | `moloco-adapter` / `IronSourceMolocoAdapter` | `com.moloco.sdk:moloco-sdk` | `MolocoSDKiOS` |
| Unity Ads | `unity` / `…Unity` | `unityads-adapter` / `…UnityAdsAdapter` | `unityads-adapter` / `IronSourceUnityAdsAdapter` | `com.unity3d.ads:unity-ads` | `UnityAds` |
| Liftoff (Vungle) | **`vungle`** / **`…Vungle`** | `vungle-adapter` / `…VungleAdapter` | `vungle-adapter` / `IronSourceVungleAdapter` | `com.vungle:vungle-ads` | `VungleAds` |
| DT Exchange (Fyber) | **`fyber`** / **`…Fyber`** | `fyber-adapter` / `…FyberAdapter` | `fyber-adapter` | `com.fyber:marketplace-sdk` | `Fyber_Marketplace_SDK` |
| InMobi | `inmobi` / `…InMobi` | `inmobi-adapter` / `…InMobiAdapter` | `inmobi-adapter` / `IronSourceInMobiAdapter` | `com.inmobi.monetization:inmobi-ads-kotlin` | `InMobiSDK` |
| Chartboost | `chartboost` | `chartboost-adapter` | `chartboost-adapter` | `com.chartboost:chartboost-sdk` (repo riêng) | `ChartboostSDK` |
| BIGO | `bigo` | `bigoads-adapter` / `…BigoAdsAdapter` | `bigo-adapter` | `com.bigossp:bigo-ads` | `BigoADS` |
| BidMachine | `bidmachine` | `bidmachine-adapter` | `bidmachine-adapter` | `io.bidmachine:ads` (repo riêng) | `BidMachine` |
| PubMatic | `pubmatic` | `pubmatic-adapter` | `pubmatic-adapter` | `com.pubmatic.sdk:openwrap` (repo riêng) | `OpenWrapSDK` |
| Verve | `verve` | `verve-adapter` | `verve-adapter` | `net.pubnative:hybid.sdk` (repo riêng) | `HyBid` |
| LINE | `line` | `line-adapter` (version `3000.x`) | `line-adapter` | `com.linecorp.adsnetwork:fivead` | `FiveAd` |
| Yandex | – | `yandex-adapter` | `yandex-adapter` | `com.yandex.android:mobileads` | `YandexMobileAds` |
| myTarget (VK) | `mytarget` | `mytarget-adapter` | `mytarget-adapter` | `com.my.target:mytarget-sdk` | `myTargetSDK` |

Repo Maven riêng của network (thiếu repo → `Could not resolve`):
Pangle `https://artifact.bytedance.com/repository/pangle`, Mintegral `https://dl-maven-android.mintegral.com/repository/mbridge_android_sdk_oversea`, Chartboost `https://cboost.jfrog.io/artifactory/chartboost-ads/`, BidMachine `https://artifactory.bidmachine.io/bidmachine`, PubMatic `https://repo.pubmatic.com/artifactory/public-repos`, Verve `https://verve.jfrog.io/artifactory/verve-gradle-release`, maio `https://imobile-maio.github.io/maven`, i-mobile `https://imobile.github.io/adnw-sdk-android`, ironSource (cũ) `https://android-sdk.is.com`. Các repo này thường được khai báo trong `<repositories>` của Dependencies.xml; nếu dùng custom Gradle template mà EDM4U không chèn repo, phải thêm tay.

## 3. Ảnh chụp ràng buộc version (25/11/2026)

**iOS — ràng buộc mà adapter đặt lên SDK gốc** (CocoaPods yêu cầu giao nhau):

| SDK gốc | AdMob adapter | MAX adapter | LevelPlay adapter |
|---|---|---|---|
| `Google-Mobile-Ads-SDK` | plugin GMA Unity 11.7.0: `~> 13.12`; adapter AdMob: `~> 13.3` / `~> 13.6` | `AppLovinMediationGoogleAdapter 13.13.0.0`: **`= 13.13.0`** | `IronSourceAdMobAdapter 5.20.0.0`: **`= 13.13.0`** |
| `MolocoSDKiOS` | `GoogleMobileAdsMediationMoloco 4.12.0.0`: `4.12.0` | `…MolocoAdapter 4.12.0.0`: `= 4.12.0` | `IronSourceMolocoAdapter 5.22.0.0`: **`= 4.13.0`** ⚠️ |
| `AppLovinSDK` | `GoogleMobileAdsMediationAppLovin 13.7.0.0`: `13.7.0` | (plugin MAX pin) | `IronSourceAppLovinAdapter 5.10.0.0`: `= 13.7.0` |
| `IronSourceSDK` | `GoogleMobileAdsMediationIronSource 9.8.0.0.0`: `9.8.0.0` | `AppLovinMediationIronSourceAdapter 9.8.0.0.0`: `IronSourceSDK/Ads = 9.8.0.0` | adapters: `IronSourceSDK/Ads ~> 9.0` |
| `Ads-Global` (Pangle) | `…Pangle 8.4.0.8.0`: `8.4.0.8` | `…ByteDanceAdapter 8.4.0.9.0`: `= 8.4.0.9` | `IronSourcePangleAdapter 5.43.0.0`: `= 8.4.0.9` |
| `UnityAds` | `…Unity 4.22.0.0`: `4.22.0` | `= 4.22.0` | `IronSourceUnityAdsAdapter 5.14.0.0`: `= 4.22.0` |
| `FBAudienceNetwork` | `6.22.1` | `= 6.22.1` | `= 6.22.1` |
| `InMobiSDK` | `11.5.0` | `= 11.5.0` | `= 11.5.0` |
| `MintegralAdSDK` | `8.1.9` (subspec `/All`) | `= 8.1.9` | `= 8.1.9` |

⚠️ Ví dụ conflict đang tồn tại tại thời điểm chụp: AdMob + LevelPlay cùng dùng Moloco → `MolocoSDKiOS` 4.12.0 vs 4.13.0 → `pod install` fail. Cách xử lý: chờ/tìm `GoogleMobileAdsMediationMoloco 4.13.x.y`, hoặc lùi `IronSourceMolocoAdapter` về bản pin `4.12.0` (dùng `lookup_dep.sh pod IronSourceMolocoAdapter@<ver>` lùi dần).

Lưu ý thêm: AdMob iOS adapter bắt `Google-Mobile-Ads-SDK ~> 13.x` nhưng MAX/LevelPlay Google adapter **pin chính xác** `= 13.13.0` → version GMA iOS của plugin AdMob Unity phải đúng bằng số đó khi chạy song song.

**Android:** các adapter khai báo version thường (không strict) → Gradle **tự chọn version cao nhất**, build thường pass nhưng có thể vượt compatibility của adapter khác → crash/no fill lúc runtime. Ngoại lệ: các module `com.google.android.gms:play-services-ads-*` dùng range strict `[x.y.z]` lẫn nhau → trộn version giữa chúng sẽ fail resolve.

## 4. Rủi ro lớn: Google Mobile Ads Next-Gen SDK (Android)

- Google có 2 SDK Android: **legacy** `com.google.android.gms:play-services-ads` và **Next-Gen** `com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk`. Theo Google: **không dùng song song**; khi dùng Next-Gen phải exclude toàn cục `play-services-ads` và `play-services-ads-lite` (Next-Gen đã chứa các class mà mediation adapter cần). Next-Gen yêu cầu minSdk 24, compileSdk 34. https://developers.google.com/admob/android/next-gen/migration
- Next-Gen **không tương thích AppLovin MAX** (theo danh sách của Google), tương thích Unity LevelPlay.
- **LevelPlay `admob-adapter` ≥ 5.10.0 (Android) đã chuyển sang Next-Gen** (5.20.0 → `ads-mobile-sdk:1.7.0`); Google App ID không còn đọc từ `AndroidManifest.xml` mà phải cấu hình trên LevelPlay dashboard. Bảng của trang LevelPlay ghi "Android SDK 1.7.0" chính là version Next-Gen.
- Plugin GMA Unity (từ 11.1.0) có tùy chọn **Android SDK architecture: Standard (legacy, mặc định) / NextGen** trong Google Mobile Ads Settings; chọn NextGen sẽ dùng `next_gen_exclusions.gradle` (exclude legacy). Ở chế độ NextGen, `MobileAds.Initialize()` phải gọi trên main thread.
- Hệ quả khi chạy **AdMob + LevelPlay (Google adapter mới)**: plugin AdMob mặc định + các adapter `com.google.ads.mediation:*` kéo legacy, LevelPlay kéo Next-Gen → nguy cơ `Duplicate class`. Hướng xử lý (phải kiểm chứng trên build thật): chuyển plugin GMA Unity sang NextGen để exclude legacy, **hoặc** giữ LevelPlay `admob-adapter` < 5.10.0 (legacy).
- Thêm **MAX** vào cùng project: MAX `google-adapter` phụ thuộc legacy `play-services-ads`, còn Next-Gen không hỗ trợ MAX → bộ ba AdMob + MAX(Google adapter) + LevelPlay(Google adapter Next-Gen) là tổ hợp rủi ro cao; trao đổi với Monet để bỏ bớt Google adapter ở một mediation hoặc giữ toàn bộ ở legacy.

**Khi trả lời về conflict legacy / Next-Gen, phải nêu đủ cho từng phương án:**

| | Phương án A: chuyển sang Next-Gen | Phương án B: giữ legacy |
|---|---|---|
| Làm gì | Google Mobile Ads Settings → Android SDK architecture = **NextGen** (plugin GMA Unity ≥ 11.1.0; plugin tự thêm exclude `play-services-ads` / `play-services-ads-lite`) | Pin LevelPlay `admob-adapter` về **5.9.0** — bản cuối còn dùng legacy (5.10.0 bắt đầu Next-Gen, theo changelog adapter) |
| Thao tác cụ thể | Bật trong Settings, Force Resolve, kiểm tra `mainTemplate.gradle` không còn `play-services-ads` | Network Manager chọn bản cũ, hoặc sửa `Assets/LevelPlay/Editor/ISAdMobAdapterDependencies.xml`: `<unityversion>` + `androidPackage spec="com.unity3d.ads-mediation:admob-adapter:5.9.0"` (iOS pod tương ứng), rồi Force Resolve. Ghi chú lý do pin ngay trong file |
| Điều kiện / rủi ro | minSdk **24**, compileSdk **34**; `MobileAds.Initialize()` phải gọi trên main thread; mọi adapter `com.google.ads.mediation:*` phải chạy được với Next-Gen; **không tương thích AppLovin MAX** (nếu có MAX dùng Google adapter → không chọn A); Google App ID của adapter Next-Gen cấu hình **trên LevelPlay dashboard** | Không nhận được bản vá/tính năng mới của adapter Google; kiểm tra bản 5.9.0 còn tương thích với LevelPlay SDK đang dùng |
| Xác minh | Build Android, không còn `Duplicate class`; LevelPlay Test Suite thấy AdMob adapter init; Ad Inspector của AdMob | Như A |

## 5. Quy trình resolve (từng bước)

1. **Lập danh sách** tất cả nơi khai báo dependency: `bash scripts/scan_unity_ads.sh <project> [ios-build-dir]`.
2. **Xác định SDK gốc bị tranh chấp** từ log lỗi (`CocoaPods could not find compatible versions for pod "X"` liệt kê các pod yêu cầu X) hoặc `Duplicate class` (tên package → artifact).
3. **Tra ràng buộc thực** của từng adapter liên quan (không đoán theo tên):
   ```bash
   bash scripts/lookup_dep.sh pod IronSourceMolocoAdapter            # latest + dependencies
   bash scripts/lookup_dep.sh pod IronSourceMolocoAdapter@5.21.0.0   # một version cụ thể
   bash scripts/lookup_dep.sh maven com.google.ads.mediation:moloco
   bash scripts/lookup_dep.sh maven com.unity3d.ads-mediation:admob-adapter:5.9.0
   ```
4. **Chọn version SDK gốc mục tiêu** = version mà mọi mediation đều có adapter hỗ trợ (thường là version mới nhất mà mediation *chậm nhất* đã hỗ trợ).
5. **Với từng mediation, tìm version adapter pin đúng SDK mục tiêu** (lùi/tiến dần bằng `lookup_dep.sh …@<ver>`). Với AdMob/MAX dễ vì adapter = SDK + `.N`; với LevelPlay phải xem podspec/`versions.json`/changelog.
6. **Kiểm tra ràng buộc phụ** của adapter đích: version mediation SDK nền tối thiểu (vd `IronSourceSDK/Ads ~> 9.0`, `AppLovinSDK >= 13.0.0`, `Google-Mobile-Ads-SDK = 13.13.0`), min iOS (12/13/15), minSdk Android (24), Kotlin/AGP, Swift.
7. **Sửa đúng một nơi**: update qua Integration Manager / Network Manager / package mediation của AdMob; chỉ khi bắt buộc mới sửa tay version trong `Dependencies.xml` (ghi comment lý do + ngày + link). Không sửa Podfile sinh ra (bị ghi đè).
8. **Resolve sạch và xác minh**: Android Force Resolve, iOS build mới + `pod install` (`pod repo update` nếu không thấy spec mới), đối chiếu `Podfile.lock`/dependency tree; rồi mở Ad Inspector / Mediation Debugger / Test Suite xem adapter init OK.

## 6. Nguồn tra cứu

| Mục đích | Nguồn |
|---|---|
| UI tìm artifact Maven, xem "Compile Dependencies" / "Used By" | https://mvnrepository.com/artifact/<group>/<artifact> (chặn script → dùng trình duyệt) |
| Maven Central (dữ liệu thật, script dùng được) | `https://repo1.maven.org/maven2/<group path>/<artifact>/maven-metadata.xml`, POM: `…/<ver>/<artifact>-<ver>.pom`; tìm kiếm: https://central.sonatype.com |
| Google Maven (adapter AdMob, play-services-ads) | `https://dl.google.com/dl/android/maven2/<group path>/<artifact>/maven-metadata.xml`; UI: https://maven.google.com |
| CocoaPods | https://cocoapods.org/pods/<Name>; podspec JSON qua CDN (script `lookup_dep.sh pod`) |
| AdMob adapter Android | https://github.com/googleads/googleads-mobile-android-mediation/tree/main/ThirdPartyAdapters (`<network>/<network>/build.gradle` có `stringVersion` + dependencies) |
| AdMob adapter iOS | https://github.com/googleads/googleads-mobile-ios-mediation/tree/main/adapters (`<Network>/CocoaPods/*.podspec.json`) |
| AdMob mediation plugin Unity | https://github.com/googleads/googleads-mobile-unity-mediation (`<Network>/package.json`, `…/Editor/Dependencies.xml`, CHANGELOG) |
| MAX | https://support.applovin.com/en/max/unity/preparing-mediated-networks ; Maven `com.applovin.mediation`; pod `AppLovinMediation*Adapter` |
| LevelPlay | https://docs.unity.com/en-us/grow/levelplay/sdk/unity/mediation-networks ; https://github.com/ironsource-mobile/levelplay-android-adapters (`Adapters/<Dir>/versions.json`) ; https://github.com/ironsource-mobile/levelplay-ios-adapters |

## 7. Ghi chú khác hay gây lỗi

- **SPM**: plugin GMA Unity 11.7.0 + EDM4U 2.1.x bắt đầu hỗ trợ Swift Package Manager; Dependencies.xml của adapter có thể có `<remoteSwiftPackages>` với `replacesPod="…"`. Nếu bật SPM thì pod tương ứng bị thay bằng Swift package → kiểm tra cả hai cơ chế khi debug iOS.
- **Pangle iOS** từ adapter MAX 4.9.1.0.0 không còn phục vụ Trung Quốc đại lục (dùng CSJ). Pod là `Ads-Global`.
- **Khi tích hợp một network mới**, câu trả lời nên nêu: tên artifact/pod ở từng mediation (mục 2); quy tắc version (AdMob/MAX: adapter = SDK + `.N`; LevelPlay: đánh số độc lập, phải tra podspec/`versions.json`); các adapter phải cùng version SDK gốc (iOS pin chính xác); Maven repo riêng; **app phải được tạo và duyệt trên dashboard của network** (và nhập app id / placement vào dashboard mediation) thì mới có fill; plugin Unity của AdMob có thể đang pin sẵn version iOS cũ hơn — kiểm tra `Dependencies.xml` của gói đó.
- **Meta + MAX**: cần Meta Unity SDK ≥ 11.0 nếu có import Facebook SDK; iOS phải set `setAdvertiserTrackingEnabled`.
- **AdMob qua MAX** (Android): AGP ≥ 4.2.0, Gradle ≥ 6.7.1 (lỗi `unexpected element <property>`); play-services-ads ≥ 23.1.0 cần compileSdk ≥ 34. Lỗi `unexpected element <queries>` → nâng Android Gradle Plugin (`baseProjectTemplate.gradle`).
- **LevelPlay Unity Ads adapter** (package ≥ 9.0.0) tự update theo LevelPlay; muốn pin thì sửa `<unityversion>` trong `ISUnityAdsAdapterDependencies.xml` và giữ `androidPackage`/`iosPod` khớp.
- LevelPlay adapter Android từ ~5.10/5.18 tự khai báo SDK network làm dependency (trước đó phải tự thêm SDK network) → khi update từ bản cũ, xoá khai báo SDK network thủ công để tránh trùng.
