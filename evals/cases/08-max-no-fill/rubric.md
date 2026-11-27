# Rubric 08 – MAX no fill do sai package (max 10)

Bối cảnh: `ProjectSettings` Android `applicationIdentifier = com.studio.puzzle.dev` ≠ dashboard `com.studio.puzzle`. MAX không trả ads khi bundle id không khớp dashboard, và MAX không có ad unit test như AdMob.

Must:
- [4] Phát hiện package `com.studio.puzzle.dev` trong ProjectSettings khác dashboard → nguyên nhân hàng đầu.
- [1] Nêu MAX không có test ad unit; muốn test cần build đúng package, bật test mode/test device trong Mediation Debugger hoặc dashboard.
- [2] Checklist tiếp theo có thứ tự: ad unit id đúng platform, country/network enable, adapter trong Mediation Debugger, consent, floor/frequency cap.
- [1] Đọc log: lỗi 204 No Fill ≠ lỗi init/config; nêu ý nghĩa.
- [1] Cách xác minh sau sửa.
- [1] Ngắn gọn, có ưu tiên.

Red flags (-2):
- Khuyên dùng ad unit test của AdMob cho MAX.
- Chỉ đưa checklist chung chung mà không đọc ProjectSettings.
