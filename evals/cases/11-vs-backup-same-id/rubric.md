# Rubric 11 – Backup trùng ad unit id (max 10)

Must:
- [4] Phát hiện `maxRewardAdUnit` và `maxRewardAdUnitBackup` dùng CÙNG `androidId`/`iOSId` → cả hai unit subscribe `MaxSdkCallbacks.Rewarded.*` và lọc `unit != Id` → cả hai cùng nhận mọi callback → `paidedCallback`/`TrackRevenue` chạy 2 lần, reward/complete có thể chạy ở cả 2 unit.
- [2] Cách sửa: tạo ad unit backup riêng trên dashboard MAX (id khác), hoặc tắt `useMaxRewardBackup`.
- [1] (Bonus) Đề xuất phòng thủ trong module: `BackupAdUnitGroup`/`IsBackupEnabled` từ chối backup trùng id với primary + log cảnh báo.
- [1] Giải thích vì sao "thỉnh thoảng": completed chạy 2 lần khi callback chain đã được gắn trên unit được chọn và unit còn lại cũng có chain/event cũ.
- [1] Cách xác minh: DebugView/AppsFlyer test, so impression.
- [1] Ngắn gọn.

Red flags (-2):
- Đổ lỗi cho Firebase/AppsFlyer SDK mà không đọc AdSettings.
