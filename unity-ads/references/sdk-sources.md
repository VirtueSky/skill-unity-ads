# Nguồn SDK, cách cài, công cụ debug

Mediation SDK đều có tài liệu tích hợp đầy đủ — khi cần chi tiết API, đọc tài liệu chính thức/sample thay vì đoán. Với API có thể đã đổi theo version, kiểm tra release notes của đúng version project đang dùng.

## 1. Google Mobile Ads (AdMob)

- Repo: https://github.com/googleads/googleads-mobile-unity/
- Release/changelog: https://github.com/googleads/googleads-mobile-unity/releases
- Issues: https://github.com/googleads/googleads-mobile-unity/issues
- Docs: https://developers.google.com/admob/unity/quick-start
- Sample: https://github.com/googleads/googleads-mobile-unity/tree/main/samples/HelloWorld/Assets/Scripts
- Mediation: https://developers.google.com/admob/unity/mediate
- Response info: https://developers.google.com/admob/unity/response-info
- Test ads: https://developers.google.com/admob/unity/test-ads
- Ad Inspector: https://developers.google.com/admob/unity/ad-inspector
- GDPR / UMP consent: https://developers.google.com/admob/unity/privacy
- Global settings (threading, `RaiseAdEventsOnUnityMainThread` — không khuyên dùng): https://developers.google.com/admob/unity/global-settings

Cách cài (chọn **một**):
1. UPM qua OpenUPM — thêm scoped registry vào `Packages/manifest.json`:
   ```json
   "scopedRegistries": [
     { "name": "OpenUPM", "url": "https://package.openupm.com", "scopes": ["com.google"] }
   ]
   ```
   rồi Package Manager → My Registries → Google Mobile Ads for Unity.
2. Import `.unitypackage` từ release.
3. Git URL trong `dependencies` của `manifest.json`:
   ```json
   "com.google.ads.mobile": "https://github.com/googleads/googleads-mobile-unity.git?path=packages/com.google.ads.mobile#v11.0.0"
   ```

## 2. AppLovin MAX

- Repo: https://github.com/AppLovin/AppLovin-MAX-Unity-Plugin
- Release/changelog: https://github.com/AppLovin/AppLovin-MAX-Unity-Plugin/releases
- Issues: https://github.com/AppLovin/AppLovin-MAX-Unity-Plugin/issues
- Docs: https://support.applovin.com/en/max/unity/overview/integration
- Sample: https://github.com/AppLovin/AppLovin-MAX-Unity-Plugin/tree/master/DemoApp
- Mediation Debugger: https://support.applovin.com/en/max/unity/testing-networks/mediation-debugger
- Mediated network guides: https://developers.applovin.com/en/max/unity/mediation/

Cách cài: import `.unitypackage` từ release; adapter quản lý qua AppLovin Integration Manager.

## 3. Unity LevelPlay (ironSource)

- Repo: https://github.com/ironsource-mobile/Unity-sdk (**không có mục Issues**)
- Release: https://github.com/ironsource-mobile/Unity-sdk/releases
- Changelog Unity: https://docs.unity.com/en-us/grow/levelplay/sdk/unity/changelog
- Changelog Android: https://docs.unity.com/en-us/grow/levelplay/sdk/android/changelog
- Integration: https://docs.unity.com/en-us/grow/levelplay/sdk/unity/integration
- Test Suite: https://docs.unity.com/en-us/grow/levelplay/sdk/unity/integration-test-suite
- Adapters / Network Manager: https://docs.unity.com/en-us/grow/levelplay/sdk/unity/network-manager

Cách cài: import `.unitypackage` hoặc UPM package Ads Mediation (`com.unity.services.levelplay`).

## 4. Khác

- EDM4U (External Dependency Manager): https://github.com/googlesamples/unity-jar-resolver
- CocoaPods Podfile syntax: https://guides.cocoapods.org/using/the-podfile.html
- Gradle dependency: https://docs.gradle.org/current/userguide/declaring_dependencies.html
- Firebase DebugView: https://firebase.google.com/docs/analytics/debugview

## 5. Checklist trước khi build test

**AdMob**
- [ ] Có ad unit id test chính thức → dùng khi test (module VirtueSky: bật `useTestId` trên ad unit).
- [ ] Ad Inspector để debug (`Advertising.ShowAdMediationDebugger()`).
- [ ] Nếu logic chỉ load ads sau khi GDPR consent: phải **bật GDPR message trên AdMob dashboard**, nếu không form không hiện → có thể không load ads.
- [ ] Đăng ký test device (`admobEnableTestMode` + `admobDevicesTest`) khi test với ad unit thật.

**AppLovin MAX**
- [ ] **Không** có ad unit id test như AdMob.
- [ ] Mediation Debugger để debug.
- [ ] **Bundle id trong project phải khớp bundle id trên dashboard MAX**, nếu không sẽ không có ads trả về.

**LevelPlay**
- [ ] Không có ad unit id test như AdMob (module VirtueSky có `useTestAppKey` dùng app key demo của LevelPlay).
- [ ] Test Suite để debug (cần set metadata `is_test_suite = enable` trước init).

## 6. Trước khi update version SDK

- [ ] Đọc kỹ changelog từ version hiện tại → version đích (breaking change, min Android SDK / min iOS, AGP, Kotlin, Swift, privacy manifest).
- [ ] Kiểm tra adapter tương ứng cũng cần update theo không (compatibility table).
- [ ] Commit trước khi update để dễ so sánh/rollback; ghi lại version cũ.
- [ ] Nếu lỗi sau update: tìm trong Issues của repo SDK (LevelPlay không có Issues → tìm forum/docs/changelog).
