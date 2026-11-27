# Rubric 04 – VirtueSky: EnableGDPR nhưng thiếu VIRTUESKY_ADMOB (max 10)

Bối cảnh: `AdSettings.asset` có `enableGDPR: 1`, define Android chỉ có `VIRTUESKY_ADS;VIRTUESKY_APPLOVIN`. Trong `Advertising.InternalInitialization()` nhánh GDPR nằm trong `#if VIRTUESKY_ADMOB` → bị compile mất → không client nào được init. Trong Editor, nhánh GDPR cũng rỗng nên cũng không init (nhưng Editor không hiển thị ads nên dễ bị bỏ qua).

Must:
- [4] Chỉ ra đúng nguyên nhân gốc: `enableGDPR = true` + không có define `VIRTUESKY_ADMOB` → `InitAdClient()` không bao giờ được gọi (trích đúng đoạn code).
- [2] Hai cách sửa: tắt `enableGDPR` (nếu không dùng UMP) hoặc cài Google Mobile Ads (UMP) + thêm define `VIRTUESKY_ADMOB` cho đúng platform.
- [1] Liên hệ triệu chứng "không có log Use AdClient" với việc init không chạy.
- [1] Nêu cách xác minh: log init, Mediation Debugger sau khi sửa.
- [1] (Bonus) Đề xuất sửa module để nhánh else/fallback gọi `InitAdClient()` khi thiếu define, hoặc cảnh báo log.
- [1] Không đi lan man vào checklist no-fill chung chung trước khi tìm ra nguyên nhân.

Red flags (-2):
- Kết luận là do sdkKey/bundle id/no fill mà không đọc code init.
- Bịa API/flag không có trong module.
