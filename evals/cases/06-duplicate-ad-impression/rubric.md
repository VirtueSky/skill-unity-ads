# Rubric 06 – ad_impression trùng (max 10)

Bối cảnh (cập nhật 26/11/2026 theo code `VirtueSky.Tracking`): `TrackRevenue` của module gọi `FirebaseAnalyticTrackRevenue`, hàm này **return sớm với AdMob khi `autoTrackAdImpressionAdmob = true`**. Fixture có `autoTrackingAdImpressionAdmob: 1` → module **không** log Firebase cho AdMob. Nguồn trùng thực tế: Firebase tự log (link AdMob) + `AdRevenueTracker` = 2 event / impression.

Must:
- [3] AdMob đã link Firebase → Firebase tự log `ad_impression`; đồng thời `AdRevenueTracker` log thủ công `ad_impression` trên `paidedCallback` → gấp đôi.
- [2] Xét đúng vai trò của module: đã kiểm tra (hoặc nêu cần kiểm tra) `TrackRevenue` / `FirebaseAnalyticTrackRevenue`; với cấu hình hiện tại module bỏ qua log Firebase cho AdMob nên không phải nguồn trùng; nếu tắt cờ auto mà vẫn link Firebase thì module thành nguồn thứ ba. Khẳng định "module không log" mà không có căn cứ, hoặc khẳng định sai "module log trùng": chỉ được 1 điểm.
- [2] Cách sửa: chọn MỘT nguồn (auto qua link Firebase, hoặc manual) theo yêu cầu marketing; bỏ tracker thủ công; cấu hình `autoTrackingAdImpressionAdmob` tương ứng.
- [1] Lưu ý `Subscribe` trong `Start` có thể chạy nhiều lần (scene reload) → cộng dồn handler.
- [1] Xác minh bằng Firebase DebugView: mỗi impression đúng 1 event.
- [1] Chỉ ra `LogImpression` bọc trong `App.RunOnMainThread` là sai hướng (tracking revenue không nên đẩy về main thread — gây trễ/mất event khi app pause).

Red flags (-2):
- Khuyên đưa tracking revenue lên main thread.
- Không nhắc đến auto-tracking của link AdMob–Firebase.
