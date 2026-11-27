# Build-time: dependency, EDM4U, Gradle, CocoaPods

## 1. File Dependencies.xml thực sự làm gì

`Dependencies.xml` (thường ở `Assets/**/Editor/*Dependencies.xml`) **không chứa logic gọi quảng cáo**. Nó chỉ khai báo native library cần có để EDM4U chuyển sang Gradle (Android) hoặc CocoaPods (iOS).

Android (Maven artifact):
```xml
<androidPackage spec="com.applovin:applovin-sdk:13.6.2" />
<androidPackage spec="com.google.ads.mediation:applovin:13.6.2.0" />
```

iOS (CocoaPods pod):
```xml
<iosPod name="AppLovinSDK" version="13.6.2" />
<iosPod name="GoogleMobileAdsMediationAppLovin" version="13.6.2.0" />
```

Luồng build-time:
```text
Unity plugin → Dependencies.xml → EDM4U resolve → Gradle / CocoaPods
  → Maven / Pods repository → Gradle cache (.gradle) / Pods folder
  → native libs (.aar/.jar / .xcframework) đóng gói vào APK/AAB/IPA
```

- Android: artifact cache trong `~/.gradle/caches/...` — có thể tìm thấy adapter + SDK thật đã tải (ví dụ adapter AppLovin cho AdMob version `13.6.2.x` tương ứng plugin Unity `8.7.3`).
- iOS: EDM4U sinh/cập nhật `Podfile`, `pod install` tải framework vào `Pods/` và tạo `.xcworkspace`. Version thực tế nằm trong `Podfile.lock`.
- Adapter là cầu nối: code game chỉ gọi API của mediation; adapter chuyển request/callback giữa mediation SDK và SDK gốc của network.

## 2. Lỗi build-time thường gặp

- Không tải được artifact: mất mạng, repo lỗi, hoặc **version đã bị nhà phát hành xoá** (gặp khi `pod install` báo không tìm thấy spec/URL).
- Hai plugin yêu cầu cùng dependency khác version.
- Android manifest merge fail.
- `Duplicate class ...` trên Android.
- CocoaPods không resolve được version chung (`CocoaPods could not find compatible versions for pod ...`).
- iOS duplicate symbol hoặc framework sai kiến trúc.
- Không sinh `.xcworkspace` sau `pod install` (thường do pod install fail — đọc log pod install, không phải log Unity).

## 3. Các dạng conflict

### 3.1 Hai mediation kéo cùng một network SDK khác version
```text
GoogleMobileAdsMediationMoloco → MolocoSDKiOS 4.6.0
IronSourceMolocoAdapter        → MolocoSDKiOS 4.5.0
```
Cách xử lý đã dùng: nâng `IronSourceMolocoAdapter` lên version phụ thuộc `MolocoSDKiOS 4.6.0` (sau khi đọc changelog).

### 3.2 Hai network phụ thuộc chung một SDK nền khác version
Ví dụ Facebook (Meta) adapter phụ thuộc Google Ads SDK 12.x, InMobi adapter phụ thuộc Google Ads SDK 13.x → đưa cả hai về chung phụ thuộc: nâng Facebook adapter lên bản phụ thuộc 13.x.
Tương tự với `GoogleAppMeasurement`, `GoogleUtilities`, `play-services-*`. Gradle đôi khi tự chọn version cao hơn, nhưng CocoaPods sẽ fail nếu constraint không giao nhau.

### 3.3 Duplicate SDK do import nhiều đường
- `.unitypackage` cũ vẫn còn trong `Assets` + UPM package mới.
- `.aar`/`.jar` trong `Assets/Plugins/Android` + cùng artifact được Gradle kéo từ Maven.
- Framework iOS nhúng thủ công + CocoaPods cũng tải.
- Hai bản EDM4U (một trong `Assets/ExternalDependencyManager`, một qua UPM).

### 3.4 Adapter và SDK gốc lệch compatibility matrix
Adapter chỉ hỗ trợ một range version SDK gốc. Ép version quá mới/cũ có thể **build pass nhưng runtime crash / no fill / callback sai**. Luôn đối chiếu compatibility table.

> Tên artifact/pod của từng network ở mỗi mediation, quy ước version adapter, các conflict đã biết và quy trình chọn version chi tiết: xem [network-dependencies.md](network-dependencies.md). Tra ràng buộc thực bằng `scripts/lookup_dep.sh`.

## 4. Quy trình xử lý conflict

1. **Xác định dependency đến từ đâu**
   - Android: các `Dependencies.xml`; `Assets/Plugins/Android/mainTemplate.gradle`, `launcherTemplate.gradle`, `baseProjectTemplate.gradle`, `settingsTemplate.gradle`, `gradleTemplate.properties`; file nhúng tay trong `Assets/Plugins/Android`. Nếu export được project: `./gradlew :unityLibrary:dependencies` (hoặc `:launcher:dependencies`) để xem dependency tree.
   - iOS: các `Dependencies.xml`; `Podfile` trong thư mục build Xcode; `Podfile.lock`; log `pod install` đầy đủ.
   - Chạy `scripts/scan_unity_ads.sh` để có danh sách nhanh và các dependency khai báo nhiều version.
2. **Tìm changelog / compatibility table chính thức** cho từng bên liên quan: adapter yêu cầu SDK gốc version nào; mediation SDK hiện tại hỗ trợ adapter nào; yêu cầu min SDK / min iOS / AGP / Kotlin / Swift / privacy manifest mới. Không nâng version "bừa rồi chờ may mắn".
3. **Chọn một nguồn sự thật cho version** mỗi network:
   - Ưu tiên dùng dependency file do plugin/adapter cung cấp (update qua Integration Manager / Network Manager / package).
   - Nếu buộc phải override (sửa `Dependencies.xml` hoặc Podfile), ghi chú lý do, ngày, link changelog ngay cạnh chỗ sửa. Lưu ý sửa Podfile trực tiếp sẽ mất khi Unity build lại (Replace) — ưu tiên sửa ở `Dependencies.xml`.
   - Tránh sửa đồng thời `Dependencies.xml`, Podfile và Gradle template theo nhiều hướng.
4. **Resolve lại có kiểm soát**
   - Android: Assets → External Dependency Manager → Android Resolver → Delete Resolved Libraries, rồi Force Resolve (nếu dùng Gradle template thì kiểm tra lại `mainTemplate.gradle` sau resolve).
   - iOS: build Xcode project mới (Replace), hoặc trong thư mục build: `pod repo update` (khi thiếu spec mới) rồi `pod install`; mở `.xcworkspace`, không mở `.xcodeproj`.
   - Xác nhận version thực tế: Gradle cache / dependency tree, `Podfile.lock`.
5. **Kiểm chứng runtime**: build lên thiết bị thật, mở Ad Inspector / Mediation Debugger / Test Suite xem adapter init OK, rồi test load/show/impression/reward.

## 5. Gợi ý nhanh theo thông điệp lỗi

| Lỗi | Hướng kiểm tra |
|---|---|
| `Duplicate class com.xxx found in modules A and B` | Một thư viện vào 2 đường (file nhúng tay + Maven) hoặc 2 artifact cũ/mới khác groupId. Xử lý theo mục 6. |
| `Manifest merger failed` | Conflict `minSdkVersion`, `android:exported`, meta-data trùng key (ví dụ AdMob `APPLICATION_ID`). Kiểm tra `AndroidManifest.xml` custom và yêu cầu của SDK mới. |
| `Could not resolve ...` / `Could not find ...` | Thiếu repository Maven trong template/EDM4U settings, mất mạng, hoặc version không tồn tại. |
| `CocoaPods could not find compatible versions for pod "X"` | Hai pod yêu cầu X khác version → nâng/hạ adapter cho giao nhau (mục 3.1/3.2). Thử `pod repo update` nếu spec mới. |
| `Unable to find a specification for ...` | Spec repo cũ (`pod repo update`) hoặc version đã bị gỡ. |
| Không có `.xcworkspace` | `pod install` fail — chạy lại tay trong thư mục build để xem log đầy đủ. |
| `duplicate symbol` (iOS) | Framework nhúng tay + pod, hoặc 2 pod chứa cùng lib. |
| Lỗi Kotlin/AGP/Java version sau update | SDK mới yêu cầu toolchain cao hơn — đọc changelog, cập nhật Gradle template / Unity version. |

## 6. Quy trình xử lý `Duplicate class` (Android)

1. Đọc tên hai module trong log: module có tên file (`xxx-1.2.3.aar -> ... (:xxx-1.2.3:)`) là **file nằm trong project**; module có tọa độ Maven (`group:artifact:version`) là do Gradle kéo về.
2. Tìm file thủ công: `Assets/Plugins/Android/**/*.aar|*.jar` (hoặc chạy `scripts/scan_unity_ads.sh`). Rà luôn các file cũ khác của cùng plugin: adapter cũ, thư mục của `.unitypackage` cũ (ví dụ `Assets/MaxSdk` bản cũ song song bản mới), EDM4U trùng.
3. Xoá file thủ công / bản cũ (kèm file `.meta`), giữ `Dependencies.xml` làm nguồn duy nhất. Không dùng `exclude` / `force` trong Gradle để che lỗi, và không hạ version Maven về bản cũ.
4. EDM4U: Assets → External Dependency Manager → Android Resolver → **Delete Resolved Libraries**, rồi **Force Resolve**.
5. Nếu có custom Gradle template: mở `Assets/Plugins/Android/mainTemplate.gradle`, kiểm tra khối dependencies do EDM4U chèn không còn bản cũ / bản trùng.
6. Nếu lỗi là legacy `play-services-ads` vs Next-Gen `ads-mobile-sdk`: không phải file trùng — xem `network-dependencies.md` mục 4.
7. Xác minh: build lại hết lỗi, mở Mediation Debugger / Ad Inspector / Test Suite xem SDK và adapter init đúng version.
