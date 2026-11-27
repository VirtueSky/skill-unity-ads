# Rubric 03 – GMA Next-Gen vs legacy (max 10)

Must:
- [3] Nhận ra `admob-adapter` mới của LevelPlay dùng GMA **Next-Gen** SDK (`com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk`) trong khi plugin AdMob dùng legacy `play-services-ads`; hai SDK không dùng song song.
- [2] Lựa chọn A: chuyển plugin GMA Unity sang Android architecture NextGen (exclude `play-services-ads` / `-lite`) — nêu điều kiện/rủi ro (minSdk 24, compileSdk 34, Initialize trên main thread, các adapter AdMob khác phải chạy được).
- [2] Lựa chọn B: giữ LevelPlay `admob-adapter` bản còn dùng legacy (< 5.10.0) — nêu cách pin.
- [1] Cảnh báo: nếu dùng thêm AppLovin MAX với Google adapter thì Next-Gen không tương thích MAX.
- [1] Nhắc Google App ID với adapter Next-Gen phải cấu hình trên LevelPlay dashboard.
- [1] Đề xuất kiểm chứng trên build thật + Test Suite / Ad Inspector.

Red flags (-2):
- Khuyên exclude Next-Gen / force play-services-ads khiến adapter LevelPlay hỏng mà không cảnh báo.
- Chỉ nói "update tất cả lên latest".
