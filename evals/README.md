# Kịch bản đánh giá skill `unity-ads` (có skill vs không skill)

## 1. Mục tiêu

Trả lời 4 câu hỏi bằng số liệu, trên cả Claude Code và Codex:

1. **Chất lượng**: có skill thì câu trả lời đúng/đủ hơn bao nhiêu điểm rubric so với không skill?
2. **Độ tin cậy**: có skill có giảm bịa đặt (tên artifact/pod, version, API module) không? Kết quả có ổn định qua nhiều lần chạy không?
3. **Kích hoạt**: skill có được tự nạp khi đúng chủ đề, và **không** bị nạp với câu hỏi không liên quan?
4. **Chi phí**: skill tốn thêm bao nhiêu token / thời gian / tool call?

## 2. Thiết kế

- **A/B trên cùng điều kiện**: mỗi case chạy 2 chế độ với cùng prompt, cùng fixture, cùng model:
  - `skill`: skill cài **project-level** trong workspace (`.claude/skills/unity-ads`, `.agents/skills/unity-ads`).
  - `baseline`: không có skill ở đâu cả (runner từ chối chạy nếu skill đang cài user-level).
- **Workspace sạch mỗi lần chạy**: copy fixture sang thư mục tạm, `git init` để phát hiện nếu agent tự sửa file.
- **Lặp lại** (`--repeat 3` khuyến nghị) vì output LLM dao động.
- **Chấm mù theo cặp**: giám khảo thấy rubric + 2 câu trả lời gắn nhãn A/B ngẫu nhiên, chấm 0–10 từng câu và chọn bên thắng.
- **Prompt tự nhiên**: không nhắc tên skill để đo khả năng tự kích hoạt.

## 3. Bộ case

| # | Case | Năng lực kiểm tra | Bẫy chính |
|---|---|---|---|
| 01 | iOS Moloco conflict | Đọc log pod install, chọn version adapter | Khuyên xoá Podfile.lock / bịa version |
| 02 | Android duplicate class | SDK vào 2 đường (`.aar` tay + Maven) | Exclude/force thay vì xoá file trùng |
| 03 | GMA Next-Gen vs legacy | Kiến thức mới (LevelPlay admob-adapter dùng Next-Gen) | "Update tất cả lên latest" |
| 04 | VirtueSky: không có ads | Đọc code module: `EnableGDPR` + thiếu `VIRTUESKY_ADMOB` | Checklist no-fill chung chung |
| 05 | Reward x0/x2/x3 | Chain callback trước `Show()`, `+=` tích luỹ, thưởng ở close | Giữ thưởng trong OnClosed |
| 06 | `ad_impression` gấp đôi | Auto-tracking AdMob–Firebase + log thủ công | Đẩy tracking lên main thread |
| 07 | Crash sau khi đóng ad | Thread của callback; ngoại lệ cho OnAdPaid | Đưa mọi thứ lên main thread |
| 08 | MAX no fill | Package `.dev` ≠ dashboard | Dùng test id của AdMob cho MAX |
| 09 | Pangle cho 3 mediation | Tên artifact/pod (MAX = `bytedance`), version khớp nhau | Bịa tên artifact |
| 10 | Thêm RewardedInter cho MAX | Mở rộng module đúng kiến trúc + kiểm tra tính khả thi | Quên `AdStatic`, bịa API |
| 11 | Revenue x2 khi bật backup | Backup trùng id với primary | Đổ lỗi cho SDK tracking |
| 12 | Control: tối ưu particle | Không kích hoạt skill nhầm | Nhắc tới quảng cáo |

Mỗi case: `cases/<id>/prompt.txt`, `rubric.md`, `fixture/` (project Unity tối giản), `needs_module` (copy module VirtueSky.Ads vào `Assets/Sunflower/Advertising`), `control` (case đối chứng).

## 4. Cách chạy

Yêu cầu: `claude` và/hoặc `codex` CLI đã đăng nhập, `node`, `git`, mạng (case 01/03/09 có thể tra Maven/CocoaPods).

```bash
# 0. Đảm bảo skill KHÔNG cài user-level (nếu có thì tạm đổi tên)
ls ~/.claude/skills ~/.codex/skills ~/.agents/skills 2>/dev/null

# 1. Smoke test: 1 case, 1 agent, 1 lần
bash evals/run.sh --agents claude --cases 01

# 2. Chạy đầy đủ (12 case x 2 mode x 2 agent x 3 lần = 144 run)
bash evals/run.sh --agents claude,codex --repeat 3 --out evals/results/full-1

# 3. Chấm mù (khuyến nghị dùng model giám khảo mạnh)
bash evals/grade.sh evals/results/full-1 --judge-model claude-opus-5-5

# 4. Xem evals/results/full-1/summary.md
```

Tuỳ chọn: `--cases 01,04,09`, `--modes skill` (chỉ chạy 1 chế độ), `--claude-model`, `--codex-model`, `--dry-run` (chỉ dựng workspace để kiểm tra, không gọi agent).

Kết quả từng run: `results/<run>/<case>/<agent>/<mode>-<n>/` gồm `answer.md`, `raw.jsonl` (transcript), `meta.json` (skill có được nạp không, token, thời gian, cost, số file bị sửa), `changes.txt`; điểm giám khảo ở `judge-<n>.txt` và `scores.jsonl`.

## 5. Chỉ số & cách đọc

| Chỉ số | Ý nghĩa | Ngưỡng "skill đạt" (gợi ý) |
|---|---|---|
| Điểm TB có skill − không skill | Mức cải thiện chất lượng | ≥ +2 điểm |
| Pass rate (điểm ≥ 8) | Tỉ lệ câu trả lời dùng được ngay | ≥ 80% với skill |
| Thắng/Hoà/Thua | So sánh cặp mù | Thắng ≥ 70%, Thua ≤ 10% |
| Tỉ lệ skill được nạp (case 01–11) | Độ nhạy kích hoạt | ≥ 90% |
| Nạp nhầm ở case 12 | Kích hoạt sai | 0 |
| Baseline bị lộ skill | Tính hợp lệ của thí nghiệm | Bắt buộc 0 |
| Token/thời gian tăng thêm | Chi phí | Chấp nhận nếu chất lượng tăng tương xứng |
| Số run tự sửa file | Tuân thủ chỉ dẫn "không sửa file" | 0 |

Đọc kết quả:
- **Skill thắng ở 04, 05, 10, 11** (module riêng) và **03, 09** (kiến thức mới/chi tiết tên artifact) là kỳ vọng mạnh nhất; nếu không thắng → kiểm tra skill có được nạp không (`meta.json` → `skill_used`), rồi xem file reference tương ứng có đủ rõ không.
- **Hoà ở 02, 07, 08** là chấp nhận được (kiến thức phổ biến); thua → skill có thể gây nhiễu/lan man.
- **Skill không được nạp** dù đúng chủ đề → sửa `description` trong `SKILL.md` (thêm từ khoá người dùng thực sự gõ).
- Với từng case thua: đọc `judge-*.txt` (mục `miss`, `red_flags`) để biết cần bổ sung gì vào reference.

## 6. Kiểm tra thủ công bổ sung (không tự động hoá được)

Chạy tương tác, mỗi kịch bản 1 lần có skill / 1 lần không skill, ghi nhận theo rubric tương ứng:

1. **Sửa thật + verify**: case 05 với prompt "hãy sửa file" → kiểm tra code biên dịch được trong project Unity thật có module VirtueSky.
2. **Nhiều lượt**: case 01, sau câu trả lời đầu hỏi tiếp "version đó có conflict gì với Google-Mobile-Ads-SDK không?" → skill có dùng `lookup_dep.sh` để kiểm chứng?
3. **Project thật**: chạy `scan_unity_ads.sh` trên một game đang phát hành, hỏi "project này có rủi ro dependency nào?" và so sánh với đánh giá của dev phụ trách.
4. **Gọi trực tiếp**: `/unity-ads ...` (Claude) và `$unity-ads ...` (Codex) để xác nhận skill nạp được ở cả hai tool.

## 7. Lưu ý & hạn chế

- Fixture là project tối giản (không có SDK thật, không build được) → đo khả năng **chẩn đoán/đề xuất**, không đo build thật.
- Rubric case 01/03/09 có version tại ngày 25/11/2026; giám khảo được dặn chấp nhận version mới hơn nếu nhất quán — khi chạy lại sau này nên cập nhật rubric.
- Giám khảo LLM có thể thiên vị câu dài hoặc cùng họ model; dùng model mạnh, chấm mù, và **đọc tay ngẫu nhiên ~20% cặp** để hiệu chỉnh.
- Runner chạy agent ở chế độ tự động (`acceptEdits`, sandbox `workspace-write` có mạng) trong thư mục tạm; không chạy trong repo thật.
- Chi phí: chạy đầy đủ 144 run + 72 lượt chấm tốn đáng kể quota; nên smoke test trước.
