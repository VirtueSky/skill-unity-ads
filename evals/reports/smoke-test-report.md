# Báo cáo test skill `unity-ads`: smoke test và A/B

> Trạng thái: **Phần 1 (smoke test) và Phần 2 (A/B đầy đủ) đã xong** (26/11/2026).

## Tóm tắt

**Kết quả A/B đầy đủ** (11 case liên quan quảng cáo × 3 lần lặp, chấm mù):

| | Claude Code | Codex |
|---|---|---|
| Điểm TB có skill / không skill | **9,0 / 7,5** (+1,5) | **8,3 / 7,4** (+0,9) |
| Đạt (≥ 8 điểm): có skill / không skill | **31/33** (94%) / 21/33 (64%) | **25/33** (76%) / 17/33 (52%) |
| Thắng / Hoà / Thua | **27 / 2 / 4** | **21 / 4 / 8** |
| Nạp skill đúng lúc (case 01–11) | 33/33 | 33/33 |
| Nạp nhầm ở case đối chứng 12 | 0/3 | 0/3 |
| Chi phí tăng thêm | Token đầu vào +18%, chi phí $0,286 so với $0,276 (+4%), thời gian không đổi | Token đầu vào +7%, thời gian không đổi |

- **Skill giúp rõ, giúp Claude nhiều hơn Codex.** Với Claude, tỉ lệ câu trả lời đạt tăng từ 64% lên 94%. Codex vốn hay tự tra cứu nên khoảng cách nhỏ hơn.
- **Lợi ích lớn nhất ở kiến thức mà agent không tự có:**
  - SDK Google Next-Gen và chế độ NextGen của plugin GMA Unity (case 03: Claude +4,3, Codex +1,7);
  - quy tắc không đưa tracking revenue lên main thread (case 07: +3,3 / +1,7);
  - kiến trúc module VirtueSky (case 10: Claude +3,0);
  - version adapter tra cứu thật thay vì đoán (case 01).
- **Skill không giúp, hoặc thua nhẹ, ở case 05 (reward callback)** với cả hai agent, và ở case 04, 11 với Codex. Mức thua 0,5–1 điểm, do thiếu một ý chứ không do sai. Đã xác định được chỗ cần sửa trong skill (mục 2.5).
- **Đạt 3/5 tiêu chí đã đặt trước:** nạp skill đúng lúc, không nạp nhầm, tỉ lệ đạt ≥ 80% (Claude). **Chưa đạt** mức chênh ≥ +2 điểm (bản không skill đã khá cao, 7,4–7,5), và tỉ lệ thua của Codex (24%) cao hơn ngưỡng 10%.

**Smoke test:** bộ test chạy đúng trên cả Claude Code và Codex (14/14 lần gọi agent đạt mọi mục kiểm tra).

---

## Phần 1. Smoke test (26/11/2026)

### 1.1 Mục đích

Smoke test kiểm tra bộ test chạy đúng trước khi chạy A/B đầy đủ, chứ chưa nhằm đo chất lượng skill. Cụ thể:
1. Cả hai agent chạy được ở chế độ tự động (headless).
2. Ở chế độ có skill, agent thực sự nạp skill (cài trong thư mục project tạm).
3. Ở chế độ không skill, agent không nhìn thấy skill.
4. Agent tuân thủ yêu cầu "không sửa file".
5. Có câu trả lời để chấm, và giám khảo chấm hợp lý.

### 1.2 Môi trường

| Mục | Giá trị |
|---|---|
| Máy | Windows 11, Git Bash |
| Claude Code | 2.1.322, model mặc định của tài khoản |
| Codex CLI | 0.171.0, model mặc định trong `~/.codex/config.toml` (qua `local-proxy`) |
| Cách cài skill | Theo project, trong thư mục tạm: `.claude/skills/unity-ads`, `.agents/skills/unity-ads` |
| Giám khảo | Claude Code, chấm mù A/B theo `rubric.md` |
| Phiên bản skill | Mã kiểm tra `1437276895` (trong `run-info.txt`) |

### 1.3 Các lượt đã chạy

| # | Giờ | Lệnh | Case | Agent | Số lần gọi agent | Kết quả kiểm tra |
|---|---|---|---|---|---|---|
| 1 | 10:24 | `run_smoke.sh` | 01 | claude + codex | 4 | 12/12 đạt |
| 2 | 10:31 | `run_smoke.sh --agents claude` | 01 | claude | 2 | 6/6 đạt |
| 3 | 10:32 | `run_smoke.sh --case 04` | 04 | claude + codex | 4 | 12/12 đạt |
| 4 | — | `run_smoke.sh --check-only` | 01 | — | 0 | Báo "No results found" (lỗi script, xem 1.6) |
| 5 | 10:37 | `run_smoke.sh --grade` | 01 | claude + codex | 4 + 2 lần chấm | 12/12 đạt |

Tổng cộng 14 lần gọi agent; 0 lần bị lộ skill sang chế độ không skill; 0 lần tự sửa file.

### 1.4 Kết quả chấm điểm case 01 (lượt 5)

Case 01: AdMob và LevelPlay song song, `pod install` lỗi vì `GoogleMobileAdsMediationMoloco 4.12.0.0` cần `MolocoSDKiOS = 4.12.0`, còn `IronSourceMolocoAdapter 5.22.0.0` cần `= 4.13.0`.
Đáp án đúng: hạ `IronSourceMolocoAdapter` xuống `5.21.0.0` (bản này cần `MolocoSDKiOS = 4.12.0`), vì AdMob chưa có adapter Moloco iOS 4.13.

| Agent | Có skill | Không skill | Bên thắng | Lý do chính (theo giám khảo, đã đọc tay đối chiếu) |
|---|---|---|---|---|
| Claude | **9** | **4** | Có skill | Không skill: đề xuất nâng lên `GoogleMobileAdsMediationMoloco 4.13.0.0`, version suy ra từ quy luật đánh số và chưa tồn tại (bị trừ điểm vì bịa). Có skill: tra podspec thật, chọn đúng `5.21.0.0`, có bước kiểm chứng. |
| Codex | **9** | **8** | Có skill | Cả hai đều tra podspec và ra `5.21.0.0`. Bản có skill hơn ở chỗ kiểm tra thêm ràng buộc `IronSourceSDK` và trình bày gọn, đúng thứ tự hơn. |

Nhận xét:
- Với Claude, skill sửa đúng lỗi nó nhắm tới: **bịa version / tên artifact** khi không tra cứu.
- Codex có thói quen tự tra mạng nên khoảng cách nhỏ hơn. Lợi ích của skill với Codex có thể nằm ở các case **kiến thức nội bộ** (module VirtueSky: case 04, 05, 10, 11) hơn là các case tra cứu công khai.
- Mình đã đọc tay 4 câu trả lời của lượt 5: điểm giám khảo khớp với nội dung.

### 1.5 Chi phí và hiệu năng

**Case 01** (Claude: trung bình 3 lượt chạy; Codex: trung bình 2 lượt)

| Agent | Chế độ | Token đầu vào | Token đầu ra | Thời gian (s) | Số lần gọi công cụ | Chi phí |
|---|---|---|---|---|---|---|
| Claude | Có skill | 132.357 | 3.100 | 46 | 7,7 | $0,184 (lượt 5) |
| Claude | Không skill | 88.339 | 3.584 | 43 | 6,3 | $0,154 (lượt 5) |
| Codex | Có skill | 344.736 | 3.976 | 147 | 29 | — |
| Codex | Không skill | 233.890 | 4.905 | 163 | 19,5 | — |

**Case 04** (1 lượt, chưa chấm)

| Agent | Chế độ | Token đầu vào | Token đầu ra | Thời gian (s) | Số lần gọi công cụ |
|---|---|---|---|---|---|
| Claude | Có skill | 166.804 | 3.103 | 38 | 7 |
| Claude | Không skill | 177.421 | 3.013 | 42 | 7 |
| Codex | Có skill | 327.665 | 3.135 | 136 | 16 |
| Codex | Không skill | 131.010 | 2.300 | 76 | 11 |

Nhận xét:
- Skill làm tăng token đầu vào (agent đọc `SKILL.md`, các file tham chiếu, chạy script tra cứu): khoảng +50% ở case 01. Riêng Claude ở case 04 thì skill **giảm** 6% token, có thể vì skill chỉ thẳng vào đúng phần module cần đọc.
- Codex ở case 04 dùng gấp 2,5 lần token và gần gấp đôi thời gian khi có skill. Cần xem lại khi có điểm chấm case 04 để biết chi phí này có đổi được chất lượng không.
- Đầu ra gần như không đổi. Bản không skill thậm chí viết dài hơn một chút ở case 01.
- Runner không lấy được chi phí ($) của Codex, chỉ có số token.

### 1.6 Vấn đề phát hiện và đã xử lý

| Vấn đề | Nguyên nhân | Xử lý |
|---|---|---|
| Kết quả case 04 bị mất, lệnh `--check-only` báo "No results found" | Script smoke luôn ghi vào cùng một thư mục `results/` và xoá trước khi chạy. Dán 5 lệnh cùng lúc làm các lượt ghi đè nhau. | Mỗi case một thư mục `results/case-<id>/`, log `run-case-<id>.log`. |
| Codex báo `[WARN] rmcp::transport ... Transport channel closed` | MCP server cấu hình sẵn trong Codex của máy không kết nối được, không liên quan eval. | Lỗi `rmcp::transport` được ghi dạng `[info]`, không tính là cảnh báo. |
| Claude chờ stdin 3 giây mỗi lần gọi | Chạy headless không có stdin. | Thêm `< /dev/null` vào `run.sh` và `grade.sh`. |

### 1.7 Hạn chế của smoke test

- **Số mẫu quá nhỏ:** chỉ 1 lần chấm cho 1 case, không suy ra được hiệu quả chung của skill.
- **Case 04 chưa được chấm** vì kết quả bị ghi đè (đang chạy lại).
- **Giám khảo là Claude** nên có thể thiên vị khi chấm câu trả lời của Claude. Cần đọc tay ngẫu nhiên khoảng 20% số cặp ở Phần 2.
- **Project mẫu tối giản, không build được:** đo khả năng chẩn đoán và đề xuất, không đo việc sửa và build thật.

### 1.8 Kết luận smoke test

Bộ test **sẵn sàng cho A/B đầy đủ**:
- cách cài skill theo project hoạt động với cả Claude Code và Codex;
- chế độ không skill sạch;
- cách ghi nhận dữ liệu (token, thời gian, số file bị sửa) đúng;
- giám khảo chấm hợp lý.

---

## Phần 2. A/B đầy đủ (26/11/2026)

### 2.1 Cấu hình

| Mục | Giá trị |
|---|---|
| Case | 12 (11 case quảng cáo + 1 case đối chứng) |
| Lần lặp | 3 cho mỗi case × chế độ |
| Số lần gọi agent | 72 Claude + 72 Codex = 144; cả 144 đều có câu trả lời, **0 lần tự sửa file** |
| Chạy | 2 cửa sổ Git Bash song song (Claude từ 11:04, Codex từ 10:59) |
| Chấm | Claude Code (model mặc định), chấm mù A/B theo `rubric.md`, 36 cặp mỗi agent |
| Phiên bản skill | Mã kiểm tra `1437276895` (giống smoke test) |

Các lệnh đã chạy:

```bash
bash evals/run.sh --agents claude --repeat 3 --out evals/results/full-claude
bash evals/run.sh --agents codex  --repeat 3 --out evals/results/full-codex
bash evals/grade.sh evals/results/full-claude
bash evals/grade.sh evals/results/full-codex
bash evals/grade.sh evals/results/full-claude --only-errors   # chấm lại 6 cặp lỗi
bash evals/grade.sh evals/results/full-codex  --only-errors   # chấm lại 5 cặp lỗi
```

### 2.2 Tổng quan (case 01–11, 33 cặp mỗi agent)

| Agent | Điểm TB có skill | Điểm TB không skill | Chênh | Đạt có skill (≥ 8) | Đạt không skill | Thắng / Hoà / Thua |
|---|---|---|---|---|---|---|
| Claude | **9,05** | 7,50 | **+1,55** | **31/33** (94%) | 21/33 (64%) | **27 / 2 / 4** (82% thắng) |
| Codex | **8,25** | 7,36 | **+0,89** | **25/33** (76%) | 17/33 (52%) | **21 / 4 / 8** (64% thắng) |
| Codex, bỏ 1 lần chạy lỗi hạ tầng (*) | 8,23 | 7,56 | +0,67 | 24/32 (75%) | 17/32 (53%) | 20 / 4 / 8 |

(*) Codex case 01, lần lặp 3, chế độ không skill: model trả lỗi `Selected model is at capacity` giữa chừng, câu trả lời dừng ở một câu thông báo tiến độ nên bị chấm 1 điểm. Đây là lỗi hạ tầng, không phản ánh kiến thức. Dòng thứ ba cho thấy kết luận không đổi khi bỏ lần chạy này.

Trung vị của mức chênh (có skill − không skill) trên từng cặp: Claude +1, Codex +0,5. Khoảng chênh: Claude −1 đến +5, Codex −1 đến +8 (cặp +8 là lần chạy lỗi ở trên).

### 2.3 Điểm theo case (trung bình 3 lần lặp)

| Case | Claude có skill | Claude không skill | Chênh | Codex có skill | Codex không skill | Chênh |
|---|---|---|---|---|---|---|
| 01 iOS Moloco conflict | 9,5 | 7,8 | +1,7 | 9,2 | 6,0 | +3,2 (*) |
| 02 Android duplicate class | 9,7 | 9,0 | +0,7 | 8,2 | 8,0 | +0,2 |
| 03 GMA Next-Gen vs legacy | 9,0 | 4,7 | **+4,3** | 7,7 | 6,0 | +1,7 |
| 04 VirtueSky: không có ads | 9,5 | 9,0 | +0,5 | 9,2 | 9,2 | 0,0 |
| 05 Reward callback | 8,8 | 9,5 | **−0,7** | 8,3 | 8,5 | −0,2 |
| 06 `ad_impression` gấp đôi | 9,2 | 7,7 | +1,5 | 7,2 | 6,0 | +1,2 |
| 07 Crash do thread | 9,2 | 5,8 | **+3,3** | 9,0 | 7,3 | +1,7 |
| 08 MAX no fill | 8,5 | 8,2 | +0,3 | 8,2 | 7,3 | +0,8 |
| 09 Pangle 3 mediation | 9,5 | 8,3 | +1,2 | 8,9 | 8,0 | +0,9 |
| 10 Thêm RewardedInter cho MAX | 7,3 | 4,3 | **+3,0** | 6,2 | 5,7 | +0,5 |
| 11 Backup trùng id | 9,3 | 8,2 | +1,2 | 8,8 | 9,0 | −0,2 |
| 12 Đối chứng (không liên quan ads) | 9,8 | 10,0 | −0,2 | 9,0 | 9,2 | −0,2 |

Thắng / Hoà / Thua theo case (3 lần lặp):

| Case | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 | 11 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Claude | 3/0/0 | 2/1/0 | 3/0/0 | 2/1/0 | **0/0/3** | 3/0/0 | 3/0/0 | 2/0/1 | 3/0/0 | 3/0/0 | 3/0/0 |
| Codex | 3/0/0 | 1/2/0 | 3/0/0 | 1/0/2 | 1/0/2 | 2/1/0 | 3/0/0 | 2/1/0 | 3/0/0 | 1/0/2 | 1/0/2 |

### 2.4 Kích hoạt skill và chi phí

Nạp skill được đếm theo hành động thật của agent (gọi Skill tool, hoặc lệnh đọc `SKILL.md` / file tham chiếu / script của skill).

| Agent | Nạp skill (case 01–11) | Nạp nhầm ở case 12 | Lộ skill ở chế độ không skill | Token đầu vào TB (có / không skill) | Thời gian TB (có / không skill) | Lần gọi công cụ TB | Chi phí TB mỗi lần chạy |
|---|---|---|---|---|---|---|---|
| Claude | **33/33** | **0/3** | 0/36 | 200.640 / 170.527 (+18%) | 63 s / 64 s | 8,3 / 9,3 | $0,286 / $0,276 (+4%) |
| Codex | **33/33** | **0/3** | 0/36 | 345.457 / 321.987 (+7%) | 154 s / 156 s | 21,5 / 21,9 | — |

File tham chiếu được đọc:
- **Claude** đọc đúng một file tham chiếu phù hợp mỗi case: `network-dependencies.md` (case 01, 03, 09), `virtuesky-ads-module.md` (04, 05, 10, 11), `tracking-revenue.md` (06), `runtime-debugging.md` (08), `build-time-dependencies.md` (02). Case 07 chỉ đọc `SKILL.md`. Script `lookup_dep.sh` / `scan_unity_ads.sh` được dùng ở case 01, 02, 03, 09.
- **Codex** đọc rộng hơn, 2–4 file tham chiếu mỗi case, và chạy hoặc đọc script ở mọi case.

Chi phí thực tế của Claude cho toàn bộ 72 lần chạy: khoảng **$19** ($9,74 có skill + $9,41 không skill).

Nhận xét:
- Chi phí của skill thấp hơn nhiều so với lúc smoke test (+50% token). Trên toàn bộ case, skill giúp agent đi thẳng tới đúng chỗ nên bớt lần gọi công cụ.
  - Case 09 (Pangle): Claude có skill dùng 172K token / 81 s, không skill 419K / 170 s. Codex: 732K / 293 s so với 1.025K / 384 s.
  - Ngược lại, case 10 của Claude (497K so với 193K) và case 01, 07 của Codex tốn hơn vì agent tra cứu thêm.

### 2.5 Phân tích các case thua hoặc hoà

Cả 12 cặp thua đều thua sít sao (0,5–1 điểm). Lý do từ giám khảo:

| Case | Agent | Lý do bản có skill thua | Sửa gì trong skill |
|---|---|---|---|
| 05 Reward callback | Claude (3/3 thua), Codex (2/3) | Code mẫu chặn `if (!ad.IsReady()) return;` mâu thuẫn với việc module gọi `OnCompleted` ngay lập tức trong Editor, nên không test được trong Editor. Bản không skill thường gọn hơn và có cờ chặn bấm liên tục / timeout khi `Show()` thoát im lặng. | `virtuesky-ads-module.md` mục 4: chỉ kiểm tra `IsReady()` khi `Application.isMobilePlatform`, thêm cờ chống bấm liên tục và fallback khi không có callback. |
| 11 Backup trùng id | Codex (2/3) | Tìm đúng nguyên nhân nhưng không giải thích được vì sao chỉ "thỉnh thoảng" thưởng 2 lần. | Bẫy số 7: bổ sung cơ chế — callback chain còn treo trên unit kia (do `Select()` chọn unit khác ở lần trước) nên chỉ có lúc chạy 2 lần. |
| 04 GDPR không có ads | Codex (2/3) | Đúng nguyên nhân gốc, nhưng thiếu một trong hai cách sửa (cài UMP + thêm `VIRTUESKY_ADMOB`), hoặc đề xuất sửa module kém cụ thể hơn. | Bẫy số 2: viết rõ hai cách sửa + đoạn code fallback (`InitAdClient()` khi thiếu define, có log cảnh báo). |
| 10 RewardedInter cho MAX | Codex (2/3) | Bản có skill kết luận không khả thi rồi chỉ đề xuất phương án thay thế, không đưa kế hoạch theo kiến trúc module. Cả hai chế độ đều cho rằng MAX đã bỏ format này (kiểm tra trong source plugin). | `virtuesky-ads-module.md` mục 7: kể cả khi format không còn được hỗ trợ, vẫn trình bày kế hoạch theo quy ước module (hoặc ánh xạ sang Rewarded) và các bước test. Cần xác minh lại thông tin "MAX đã bỏ rewarded interstitial" trước khi ghi vào skill. |
| 08 MAX no fill | Claude (1/3) | Một khẳng định đáng ngờ về SDK key. | Không cần sửa. |
| 12 Đối chứng | Claude (1/3), Codex (2/3) | Câu trả lời tối ưu particle chi tiết kém hơn một chút. Không lần nào nhắc tới quảng cáo. | Không cần sửa (skill không được nạp ở case này). |

Case hoà nhiều (02, 04, 08) là kiến thức phổ biến (file `.aar` trùng, sai package), agent tự biết nên skill ít tác dụng. Điều này đúng với kỳ vọng.

### 2.6 Kiểm tra độ tin cậy của giám khảo

- Đọc tay 4 cặp (case 01, 03, 05, 07 của Claude): điểm và lý do khớp nội dung.
  - Ví dụ case 03: bản không skill đúng nguyên nhân (Next-Gen) nhưng không biết plugin GMA Unity đã có chế độ NextGen, không nêu điều kiện migration, cảnh báo MAX, Google App ID trên dashboard LevelPlay → 4 điểm là hợp lý.
- 11/72 lần chấm ban đầu (15%) trả JSON hỏng do giám khảo thêm thừa dấu `}`. Đã sửa bộ đọc và chấm lại riêng 11 cặp đó.
- Giám khảo là Claude nên có thể thiên vị khi chấm câu trả lời của Claude. Chưa kiểm chứng chéo bằng giám khảo khác.

### 2.7 Đánh giá theo tiêu chí đặt trước

| Tiêu chí | Ngưỡng | Claude | Codex |
|---|---|---|---|
| Chênh điểm TB | ≥ +2 | +1,55 ❌ | +0,89 ❌ |
| Tỉ lệ đạt với skill | ≥ 80% | 94% ✅ | 76% ❌ (sát ngưỡng) |
| Thắng / Thua | ≥ 70% / ≤ 10% | 82% ✅ / 12% ❌ (sát ngưỡng) | 64% ❌ / 24% ❌ |
| Nạp skill ở case liên quan | ≥ 90% | 100% ✅ | 100% ✅ |
| Nạp nhầm ở case 12 | 0 | 0 ✅ | 0 ✅ |

Ngưỡng chênh +2 khó đạt vì bản không skill đã khá cao (7,4–7,5): các case 02, 04, 08 là kiến thức phổ biến nên gần như không có khoảng để cải thiện.

### 2.8 Kết luận và việc cần làm

**Kết luận**
- Skill **có ích và đáng dùng**, nhất là với Claude Code: tỉ lệ câu trả lời đạt tăng từ 64% lên 94%, chi phí thêm khoảng 4% tiền và không tăng thời gian.
- Với Codex, skill giúp vừa phải (+0,9 điểm, tỉ lệ đạt 52% → 76%). Codex thua ở các case module VirtueSky nhiều hơn Claude, cho thấy file tham chiếu module chưa đủ rõ với Codex.
- Kích hoạt skill chính xác ở cả hai agent: 100% khi cần, 0% khi không liên quan.

**Việc cần làm (theo thứ tự ưu tiên)**
1. Sửa skill theo bảng ở mục 2.5 (case 05, 11, 04, 10), rồi chạy lại riêng các case đó: `bash evals/run.sh --cases 04,05,10,11 --repeat 3`.
2. Chấm chéo bằng giám khảo khác (ví dụ Codex chấm kết quả Claude) để loại trừ thiên vị.
3. Thêm case khó hơn từ bug thật của team để giảm hiệu ứng trần ở các case kiến thức phổ biến (02, 04, 08).
4. Mở rộng test kích hoạt: khoảng 25 prompt (12 nên kích hoạt, 12 không nên) thay vì chỉ một case đối chứng.

Số liệu gốc: `evals/results/full-claude/`, `evals/results/full-codex/` (`summary.md`, `scores.jsonl`, `judge-*.txt`, transcript từng lần chạy).
