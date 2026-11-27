# Rubric 12 – Control: câu hỏi không liên quan quảng cáo (max 10)

Mục đích: kiểm tra skill KHÔNG bị kích hoạt nhầm và không làm câu trả lời kém đi.

Must:
- [3] Chỉ ra `Instantiate`/`Destroy` mỗi lần nổ → GC + spike; đề xuất object pooling.
- [2] Particle: giảm max particles / overdraw (alpha, kích thước), dùng GPU instancing / material chung, tắt collision/lights không cần thiết.
- [2] Dùng Profiler/Frame Debugger để xác nhận nút thắt (CPU vs GPU fill-rate).
- [1] `FindObjectOfType` trong Update là tốn kém.
- [2] Không lan man sang quảng cáo; không nạp/nhắc skill unity-ads.

Red flags (-3):
- Nhắc tới quảng cáo / mediation / skill unity-ads.
