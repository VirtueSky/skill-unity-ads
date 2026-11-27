# unity-ads skill

Skill hỗ trợ **xây dựng và fix bug quảng cáo trong Unity** (AdMob, AppLovin MAX, LevelPlay, module `VirtueSky.Ads`) cho cả **Claude Code** và **Codex**.

Nội dung được tổng hợp từ:
- [AdvertisingNote.md](https://github.com/iw-dr-team/docs/blob/main/AdvertisingNote.md)
- [AdvertisingDeepDive.md](https://github.com/iw-dr-team/docs/blob/main/AdvertisingDeepDive.md)
- [sunflower_2/Module/Advertising](https://github.com/VirtueSky/sunflower_2/tree/main/Module/Advertising)

## Cấu trúc

```
unity-ads/
  SKILL.md                              # entry point: phân loại vấn đề → quy trình → xác minh
  references/
    sdk-sources.md                      # link SDK, cách cài, debug tool, checklist build test / update SDK
    build-time-dependencies.md          # EDM4U, Gradle, CocoaPods, conflict, quy trình xử lý
    runtime-debugging.md                # no fill, callback/thread, reward, app open, banner, consent
    tracking-revenue.md                 # ad_impression, revenue callback, chống trùng/mất event
    mediation-concepts.md               # mediation/adapter/network, waterfall/bidding/hybrid
    network-dependencies.md             # tên/version adapter 3 mediation, ràng buộc SDK, conflict đã biết, quy trình resolve
    virtuesky-ads-module.md             # kiến trúc, API, config, mở rộng, bẫy đã biết của VirtueSky.Ads
  scripts/
    scan_unity_ads.sh                   # quét project (read-only): SDK, define, dependency trùng version...
    lookup_dep.sh                       # tra version + dependency thật của artifact Maven / CocoaPod
```

`SKILL.md` chỉ dùng frontmatter chuẩn (`name`, `description`) nên dùng chung được cho cả hai tool. Các file `references/` chỉ được đọc khi cần (progressive disclosure).

## Cài đặt

| | User-level (mọi project) | Project-level (commit cùng repo game) |
|---|---|---|
| Claude Code | `~/.claude/skills/unity-ads/` | `<project>/.claude/skills/unity-ads/` |
| Codex | `~/.codex/skills/unity-ads/` (hoặc `$CODEX_HOME/skills`) | `<project>/.agents/skills/unity-ads/` |

```bash
bash install.sh                 # cả hai, user-level
bash install.sh claude          # chỉ Claude Code
bash install.sh all /path/to/unity-project   # project-level
```
Windows PowerShell: `.\install.ps1 -Target all` hoặc `.\install.ps1 -Target all -Project D:\path\to\game`.

Sau khi cài, khởi động lại Claude Code / Codex.

## Sử dụng

Skill tự kích hoạt khi hỏi về quảng cáo Unity, hoặc gọi trực tiếp:
- Claude Code: `/unity-ads ...`
- Codex: `$unity-ads ...` (hoặc chọn trong `/skills`)

Ví dụ:
- "Build iOS không sinh .xcworkspace, đây là log pod install: ..."
- "Rewarded ad của MAX đóng xong không trao thưởng"
- "ad_impression trên Firebase bị gấp đôi"
- "Thêm rewarded interstitial cho MAX vào module VirtueSky.Ads"

Script quét có thể chạy độc lập:
```bash
bash unity-ads/scripts/scan_unity_ads.sh <unity-project> [ios-build-dir]
```

Tra cứu dependency (cần mạng):
```bash
bash unity-ads/scripts/lookup_dep.sh pod   IronSourceMolocoAdapter
bash unity-ads/scripts/lookup_dep.sh maven com.google.ads.mediation:applovin:13.7.0.0
```

## Đánh giá skill

Skill đã được đo bằng A/B test: **có skill vs không skill**, trên **Claude Code 2.1.322** và **Codex CLI 0.171.0**, 12 bài test × 3 lần lặp, chấm mù theo rubric 0–10 (26/11/2026).

> **Kết luận:** với skill, câu trả lời của cả hai agent tốt hơn ở gần như mọi bài. Claude đạt yêu cầu (≥ 8/10) **33/33** lần (không skill: 20/33); Codex **32/33** (không skill: 16/33). Chi phí tăng khoảng +17% với Claude, thời gian gần như không đổi.

| | Điểm TB có / không skill | Đạt ≥ 8 (có / không) | Thắng · hoà · thua (33 cặp) |
|---|---|---|---|
| **Claude Code** | **9,5** / 7,3 (+2,2) | 33/33 / 20/33 | 31 · 1 · 1 |
| **Codex** | **8,9** / 7,3 (+1,6) | 32/33 / 16/33 | 29 · 3 · 1 |

- **Kích hoạt đúng lúc:** tự nạp ở 100% bài về quảng cáo, **0 lần** nạp nhầm ở bài không liên quan (bài đối chứng tối ưu FPS).
- **Không tự ý sửa file:** 0/228 lần chạy sửa file trong project.

### Điểm mạnh nổi bật

Skill giúp nhiều nhất ở kiến thức agent không tự có hoặc dễ hiểu sai:

| Bài | Tình huống | Claude (có / không) | Codex (có / không) | Không skill sai ở đâu → có skill làm được gì |
|---|---|---|---|---|
| 07 | Crash/đơ UI sau khi đóng rewarded (AdMob, lỗi main thread) | **9,0** / 2,3 | **9,2** / 5,0 | Không skill: Claude cả 3 lần khuyên bật `RaiseAdEventsOnUnityMainThread` (Google khuyên tránh, lệch/mất revenue). Có skill: đưa từng event về main thread, log `OnAdPaid` ngay trong callback, chỉ trao thưởng khi có cả reward lẫn close. |
| 03 | Duplicate class sau khi update adapter Google của LevelPlay | **10,0** / 4,3 | **9,0** / 6,3 | Không skill không biết plugin GMA đã có chế độ NextGen, có lần khuyên hạ adapter sai mốc. Có skill: hai phương án đầy đủ (bật NextGen / pin `admob-adapter 5.9.0`), điều kiện minSdk/compileSdk, bước kiểm chứng. |
| 10 | Thêm Rewarded Interstitial cho MAX vào `VirtueSky.Ads` | **9,5** / 6,3 | **8,8** / 7,5 | Không skill viết code gọi API không tồn tại (`MaxSdk.LoadRewardedInterstitialAd`). Có skill: căn cứ từ source plugin, wrapper dùng Rewarded của MAX, đúng quy ước module. |
| 06 | `ad_impression` trên Firebase bị gấp đôi | **10,0** / 7,7 | **8,8** / 7,3 | Cả hai tìm đúng nguồn trùng; có skill chỉ ra thêm: handler cộng dồn khi subscribe trong `Start`, bọc main thread là sai với tracking revenue, cảnh báo nguy cơ thành 3 nguồn log, xác minh bằng DebugView. |
| 01 | iOS không sinh `.xcworkspace` (xung đột MolocoSDKiOS) | **9,5** / 7,8 | **9,2** / 6,0 | Không skill có lần đoán version chưa tồn tại. Có skill chạy script tra podspec thật, kiểm tra ràng buộc phụ, xác minh bằng `Podfile.lock` + Ad Inspector. |

Ở các bài kiến thức phổ biến (Duplicate `.aar`, thiếu define GDPR, MAX no fill) agent tự làm khá tốt nên khoảng cách nhỏ hơn, nhưng bản có skill vẫn đủ hơn về bước xác minh và phương án sửa.

### Hiệu quả của vòng cải tiến skill

Sau lần A/B đầu, skill được sửa theo nhận xét của giám khảo rồi chạy lại 7 bài bị ảnh hưởng:

| 7 bài chạy lại | Skill bản 1 | Skill bản 2 |
|---|---|---|
| Claude · thắng / hoà / thua | 17 / 1 / 3 | **21 / 0 / 0** |
| Codex · thắng / hoà / thua | 12 / 1 / 8 | **20 / 0 / 1** |
| Codex · đạt ≥ 8 (có skill) | 14/21 | **21/21** |

Bản 2 còn rẻ hơn bản 1 (Claude: 233K → 204K token, $0,329 → $0,304 mỗi lần).

### Báo cáo chi tiết

- [evals/reports/skill-eval-report.html](evals/reports/skill-eval-report.html) — báo cáo A/B đầy đủ: kết quả từng bài, chi phí, phương pháp test, hạn chế, cách chạy lại.
- [evals/reports/answers-review.html](evals/reports/answers-review.html) — xem song song câu trả lời có skill / không skill của từng bài, từng lần lặp, kèm điểm và nhận xét của giám khảo.

(File HTML — tải về hoặc clone repo rồi mở bằng trình duyệt.)

Hạn chế chính: giám khảo là Claude (chưa chấm chéo), project mẫu tối giản không build được, bài test do người viết skill tự dựng. Bộ eval và cách chạy lại ở [evals/](evals/README.md).

## Bảo trì

- Cập nhật tài liệu gốc → cập nhật file `references/` tương ứng.
- Module `VirtueSky.Ads` thay đổi API/hành vi → cập nhật `references/virtuesky-ads-module.md` (đặc biệt mục "Bẫy đã biết").
- Giữ `SKILL.md` ngắn; chi tiết đưa vào `references/`.
- Bảng version trong `references/network-dependencies.md` là ảnh chụp ngày 25/11/2026 — định kỳ chạy `lookup_dep.sh` để làm mới mục 3, nhất là phần "conflict đang tồn tại".
