# LIALO — Project Agent Rules

## Anti-Hang Watchdog (Max 5 min)

- **Shell Commands (`run_command`)**: Every non-daemon `run_command` MUST set `NotificationTimeoutSeconds <= 300` (for Godot headless runs and tests `<= 120`).
- **On Command Timeout**: Immediately inspect `manage_task(Action="status")`. If the log is stalled or the process is hung, call `manage_task(Action="kill")`, diagnose why it hung, and retry with a different approach (max 2 retries; never blindly re-run the same hung command).
- **Subagents (`invoke_subagent`)**: Every `invoke_subagent` MUST be paired with `schedule(DurationSeconds=300, TimerCondition=<subagent_id>, Prompt="[WATCHDOG 5m] Check subagent status; kill and retry with narrowed scope if stalled.")`. On wakeup, inspect `manage_subagents(Action="list")` and logs; if stalled, `kill` and retry with narrowed scope (max 2 retries, then report).
- **Swarms (`/teamwork`)**: Always include a `monitor` worker using `swarm_monitor` on `*/3 * * * *`.

## Godot Headless Guardrails

- Never run scripts that `await RenderingServer.frame_post_draw` under `Godot --headless` — the dummy renderer never emits `frame_post_draw`, causing an infinite hang.
- Every headless verification script (`tools/verify_*.gd`) should include an internal fail-safe timer (`create_timer(60.0).timeout.connect(func(): quit(124))`) and skip viewport pixel capture when `DisplayServer.get_name() == "headless"`.
- After `git pull` adds new `class_name` scripts, if headless runs fail with `Could not find type "..."`, run `Godot_v4.7.2-stable_win64_console.exe --headless --import` to refresh `.godot/global_script_class_cache.cfg` (do not commit unrelated `*.import` diffs created by `--import`).

## Git Push Workflow

- **Auto-commit & auto-push after every verified phase**: after every completed and verified phase with zero errors and no open questions, automatically commit (staging ONLY task files — never `git add -A` or stray `*.import`/`*.uid` churn) and push to the current branch (`origin/main` or current working branch), unless the user explicitly instructs not to push.
- If a check fails, could not run, or a question is open, do not commit/push: report it and ask.
- Fetch first. Push only the current branch; never commit or push v0.5.0 work to `main`, never force-push, never merge art into release automatically. If the push is rejected, stop and ask.
