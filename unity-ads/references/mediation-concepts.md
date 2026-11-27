# Mediation: khái niệm và phân phối

## 1. Ba lớp cần phân biệt

- **Mediation SDK**: lớp API game gọi (Google Mobile Ads, AppLovin MAX, Unity LevelPlay). Game chỉ gọi init/load/show/destroy của mediation, không gọi trực tiếp network.
- **Adapter**: cầu nối mediation ↔ SDK gốc của network. Ví dụ AdMob mediation lấy ads AppLovin cần: plugin Google Mobile Ads + AppLovin adapter cho AdMob + AppLovin SDK gốc.
- **Ad network SDK**: SDK thật có inventory (AppLovin, Meta Audience Network, Unity Ads, Mintegral, InMobi, Moloco, ...) — giao tiếp server, tải creative, cache, render, trả callback cho adapter.

## 2. Dashboard config

Phần lớn logic phân phối nằm trên dashboard, không trong code: app id / SDK key, ad unit / placement, mediation group, country / platform / app version / segment, bidding source, waterfall instance + eCPM floor + priority, frequency cap / pacing.
→ Cùng một binary, đổi dashboard có thể đổi hành vi ads. Trước khi sửa code vì "không có ads", xác nhận dashboard.

## 3. Mô hình phân phối

**Waterfall**: thử lần lượt theo thứ tự/floor (A $20 → B $15 → C $10).
- + Dễ hiểu, dễ ép ưu tiên.
- − Bỏ lỡ network trả giá cao nằm thấp; tối ưu thủ công; waterfall dài tăng latency.

**Bidding**: nhiều source trả giá gần như cùng lúc, chọn bid tốt nhất.
- + Cạnh tranh theo từng impression, ít instance thủ công, latency thấp hơn.
- − Network phải hỗ trợ bidding; khó debug vì quyết định thay đổi theo request.

**Hybrid**: bidding chạy cùng waterfall line item.

## 4. Câu hỏi cho team Monet khi debug phân phối

- Ad unit này dùng bidding, waterfall hay hybrid?
- Network nào enable cho country/platform đang test?
- Có segment, frequency cap, pacing, app version rule nào không?
- eCPM floor có quá cao gây no fill không?

## 5. Ghi chú: Unity waterfall placements bị phase out

Unity thông báo waterfall placements đang phase out: từ 23/07/2026 không tạo được waterfall placement mới; placement chưa chuyển sang bidding hoặc đã archive sẽ không edit được nhưng vẫn serve ads (theo thông báo tại thời điểm viết tài liệu nội bộ, 20/07/2026). Nếu project còn phụ thuộc Unity waterfall placements → trao đổi Monet để chuyển sang in-app bidding. Kiểm tra thông báo mới nhất của Unity vì chính sách có thể đã thay đổi.
