# Rubric 05 – Reward callback (max 10)

Must:
- [2] `OnClosedAdEvent +=` trong handler click → subscribe tích luỹ mỗi lần bấm → thưởng x2, x3; và close được gọi cả khi skip → thưởng cả khi bỏ dở.
- [2] `OnCompleted(...)` gọi TRƯỚC `Show()` → bị `ResetChainCallback()` xoá → không bao giờ chạy. Phải chain sau `Show()`.
- [1] Không kiểm tra `Advertising.IsExist` / ad null / `IsReady()` → Show trả về im lặng → "không nhận gì", UI không phản hồi.
- [1] Không có xử lý chặn bấm liên tục (double click) khi đang show.
- [2] Code viết lại đúng: kiểm tra null/IsReady (có fallback thông báo), `ad.Show("shop_coin").OnCompleted(() => AddCoins(100)).OnSkipped(...)`; thưởng chỉ ở OnCompleted (hoặc OnReceivedReward), không ở close.
- [1] Nhắc trong Editor `OnCompleted` được gọi ngay (để test) — không nhầm là bug.
- [1] Ngắn gọn, đúng API module (không bịa method).

Red flags (-2):
- Giữ thưởng trong OnClosed / OnClosedAdEvent.
- Dùng API không tồn tại của module.
