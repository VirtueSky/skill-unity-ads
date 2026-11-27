# Smoke test

Chạy 1 case × (có skill, không skill) trên Claude Code và/hoặc Codex để xác nhận bộ eval hoạt động trước khi chạy đầy đủ.

## Chạy

Từ thư mục gốc `Skill_AI` (Git Bash):

```bash
bash evals/smoke/run_smoke.sh                    # case 01, claude + codex (4 run, vài phút)
bash evals/smoke/run_smoke.sh --agents claude    # chỉ Claude Code
bash evals/smoke/run_smoke.sh --case 04          # thử case cần module VirtueSky
bash evals/smoke/run_smoke.sh --check-only       # chỉ kiểm tra lại kết quả lần trước
bash evals/smoke/run_smoke.sh --grade            # chạy + chấm mù bằng giám khảo
```

## Script tự kiểm tra

Với mỗi agent:

| Kiểm tra | Mong đợi |
|---|---|
| Chế độ `skill` có nạp skill | `skill_used = true` |
| Chế độ `baseline` không thấy skill | `skill_used = false` |
| Có câu trả lời | `answer.md` không rỗng |
| Không tự sửa file | `modified_files = 0` |
| stderr | Không có lỗi đăng nhập / kết nối (chỉ cảnh báo) |

Exit code = số mục FAIL (0 = sẵn sàng chạy đầy đủ).

## Kết quả nằm ở đâu

```
evals/smoke/
  run-case-<id>.log                         # log của runner theo case
  results/case-<id>/                        # mỗi case một thư mục, không ghi đè nhau
    run-info.txt                            # version CLI, model, thời gian
    01-ios-moloco-conflict/<agent>/
      skill-1/     answer.md  meta.json  raw.jsonl  changes.txt  stderr.txt
      baseline-1/  ...
      judge-1.txt                           # nếu chạy --grade
    scores.jsonl  summary.md                # nếu chạy --grade
```

## Khi có FAIL

- **skill NOT loaded** (thường là Codex): Codex có thể không đọc skill ở `.agents/skills` trong project. Xem `raw.jsonl` của run `skill-1` để biết agent có nhìn thấy skill không, rồi báo lại để đổi cách cài.
- **empty answer**: xem `stderr.txt` — thường do chưa đăng nhập, proxy của Codex (`local-proxy`) chưa chạy, hoặc hết quota.
- **modified files**: agent không tuân thủ "không sửa file"; xem `changes.txt`.
- **skill leaked into baseline**: skill đang được cài user-level (`~/.claude/skills`, `~/.codex/skills`, `~/.agents/skills`) — runner thường chặn trước, nếu vẫn xảy ra hãy báo lại.

Thư mục `results/` đã nằm trong `.gitignore` của `evals/`.
