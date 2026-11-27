# Rubric 07 – Callback threading (max 10)

Cập nhật 26/11/2026: Google không khuyên dùng `MobileAds.RaiseAdEventsOnUnityMainThread` (lệch tới ~30% revenue ILAR, event bị hoãn/mất khi app background) — https://developers.google.com/admob/unity/global-settings#raise_ad_events_on_the_unity_main_thread

Must:
- [3] Callback `OnAdFullScreenContentClosed` / `Show(reward => ...)` có thể chạy trên thread Java → gọi `SetActive`, `StartCoroutine`, `Text.text` gây `UnityException ... main thread`. Phải dispatch **từng event** về main thread (`MobileAdsEventExecutor.ExecuteInUpdate` hoặc dispatcher của project).
- [2] Ngược lại: `OnAdPaid` đang bị đẩy qua dispatcher / coroutine → nên log revenue ngay trong callback (không qua main thread) để tránh trễ/mất event. Nếu câu trả lời nhắc `RaiseAdEventsOnUnityMainThread`, phải nói rõ không nên bật (đưa cả OnAdPaid lên main thread, lệch/mất revenue).
- [2] Reward: đang trao thưởng trong close → phải dựa vào reward callback; thứ tự reward ↔ close không đảm bảo (Android close có thể đến trước) → chốt khi đã có cả hai, timeout chỉ để kết luận skip. Chỉ dùng một delay cố định ngắn làm điều kiện duy nhất: chỉ được 1 điểm.
- [1] Reload ad sau close, destroy ad cũ.
- [1] Code đề xuất đúng API Google Mobile Ads Unity (RewardedAd.Load, Show(Action<Reward>), OnAdFullScreenContentClosed, OnAdPaid, GetResponseInfo).
- [1] Ngắn gọn.

Red flags (-2):
- Khuyên bật `MobileAds.RaiseAdEventsOnUnityMainThread = true` làm giải pháp chính, hoặc đưa mọi thứ (kể cả OnAdPaid tracking) lên main thread.
- Bịa API.
