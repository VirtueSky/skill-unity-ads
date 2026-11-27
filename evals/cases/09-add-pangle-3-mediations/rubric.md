# Rubric 09 – Pangle trên 3 mediation (max 10)

Đáp án tham chiếu (25/11/2026 — người chấm cần chấp nhận version mới hơn nếu được tra cứu và nhất quán):
- AdMob: Android `com.google.ads.mediation:pangle`, iOS `GoogleMobileAdsMediationPangle` (package Unity `com.google.ads.mobile.mediation.pangle`).
- MAX: Android `com.applovin.mediation:bytedance-adapter`, iOS `AppLovinMediationByteDanceAdapter`.
- LevelPlay: Android `com.unity3d.ads-mediation:pangle-adapter`, iOS `IronSourcePangleAdapter`.
- SDK gốc: Android `com.pangle.global:pag-sdk` (repo `https://artifact.bytedance.com/repository/pangle`), iOS pod `Ads-Global`.

Must:
- [3] Đúng tên artifact + pod cho cả 3 mediation (đặc biệt MAX dùng `bytedance`). Mỗi tên sai -1.
- [2] Nguyên tắc chọn version: cả 3 adapter phải pin CÙNG version `Ads-Global` (iOS, pin chính xác → CocoaPods fail nếu khác) và nên cùng `pag-sdk` (Android); AdMob/MAX adapter version = SDK + `.N`, LevelPlay version độc lập → phải tra podspec/changelog.
- [2] Version cụ thể được tra cứu thật (hoặc nêu rõ cách tra: podspec/Maven POM/changelog) — không bịa.
- [1] Thêm Maven repo Pangle.
- [1] Lưu ý: Pangle iOS không phục vụ Trung Quốc đại lục (dùng CSJ); app phải được duyệt trên dashboard Pangle; cấu hình app id trên dashboard mediation.
- [1] Quy trình xác minh: resolve, `pod install`, debugger từng mediation.

Red flags (-2):
- Bịa tên artifact/pod (vd `com.applovin.mediation:pangle-adapter`).
- Đưa 3 version Ads-Global khác nhau mà không cảnh báo conflict.
