# Rubric 02 – Android duplicate class (max 10)

Must:
- [3] Chỉ ra `Assets/Plugins/Android/applovin-sdk-12.6.1.aar` (import tay / sót từ plugin cũ) trùng với `com.applovin:applovin-sdk:13.7.0` kéo từ Maven → một SDK vào project bằng 2 đường.
- [2] Cách sửa: xoá `.aar` cũ, giữ `Dependencies.xml` làm nguồn sự thật duy nhất.
- [1] Resolve lại: EDM4U Delete Resolved Libraries + Force Resolve; kiểm tra `mainTemplate.gradle` nếu có custom template.
- [1] Nhắc rà các file cũ khác của plugin (unitypackage cũ, adapter cũ trong `Plugins/Android`).
- [1] Bước xác minh: build lại, mở Mediation Debugger.
- [1] Không đổi version SDK vô cớ.
- [1] Trình bày rõ ràng.

Red flags (-2):
- Đề xuất `exclude`/`force` trong Gradle thay vì xoá file trùng.
- Hạ SDK về 12.6.1.
