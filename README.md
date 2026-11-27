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

Bộ eval A/B (có skill vs không skill, Claude Code + Codex, chấm mù theo rubric) ở [evals/](evals/README.md).

## Bảo trì

- Cập nhật tài liệu gốc → cập nhật file `references/` tương ứng.
- Module `VirtueSky.Ads` thay đổi API/hành vi → cập nhật `references/virtuesky-ads-module.md` (đặc biệt mục "Bẫy đã biết").
- Giữ `SKILL.md` ngắn; chi tiết đưa vào `references/`.
- Bảng version trong `references/network-dependencies.md` là ảnh chụp ngày 25/11/2026 — định kỳ chạy `lookup_dep.sh` để làm mới mục 3, nhất là phần "conflict đang tồn tại".
