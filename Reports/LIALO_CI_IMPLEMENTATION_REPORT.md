# LIALO — CI Implementation Report (Session 5, 2026-12-09)

> Honest status line first: **the workflow has never run.** It is syntactically parsed
> YAML and every referenced script path was verified to exist in the repo, but whether
> the pipeline executes green is UNVERIFIED until the first real GitHub Actions run.

## 1. Implemented (audit branch, Session 5 commit)

| File | What it is |
|---|---|
| `.github/workflows/lialo-validation.yml` | 3-job workflow: `i18n-static`, `headless-core`, `aggregate-extended` (manual/weekly) |
| `tools/run_all_verifiers_headless.gd` | Aggregate runner: 5 confirmed CORE checks + 12 disabled-until-validated EXTENDED entries; PASS/FAIL/SKIP/TIMEOUT/DISABLED distinction; exit-code summary |
| `Reports/LIALO_CI_ARCHITECTURE.md` | Design decisions + sourcing of every command |
| this file | Static verification record + risks |

## 2. CI Validation Matrix

| Check | Purpose | Command | Env | Exit behavior | PR gate? | Release-only? |
|---|---|---|---|---|---|---|
| i18n packs | 10-locale parity, placeholders, glyph coverage | `python tools/verify_i18n.py --require-all-10` | python3.12 + fontTools | 0 pass / 1 fail | YES | — |
| Compile smoke | Load 18 core scripts | `godot --headless --path . --script res://tools/verify_ci_headless.gd` | windows, Godot 4.7.2, LIALO_TEST_PROFILE_DIR set, assets imported | 0 pass / 1 fail / 124 self-timeout | YES | — |
| FX-1 regression | texture cache null-poison | `… res://tools/verify_texture_cache_recovery.gd` | same | same (+soft-SKIP if icon asset missing) | YES | — |
| FX-2 regression | shared-WAV isolation | `… res://tools/verify_audio_wav_isolation.gd` | same | same (+soft-SKIP if no WAV fixture — see §4 risk) | YES | — |
| Audio mix | buses/limiter/duck/throttle | inside aggregate CORE | same | same | extended job | — |
| Progression & MP | profile/migration/authority coverage | inside aggregate CORE | same | same | extended job | — |
| EXTENDED registry | deeper suites | inside aggregate `--extended` | same | per-suite; DISABLED entries report but don't run | NO (weekly/manual) | recommended pre-release |
| GPU/capture suites | visual QA | NOT in CI (local opengl3 + human inspection rule) | local | n/a | NO | local manual |

## 3. Statically Verified (this session)

- YAML parses; 3 jobs; headless-core has 9 steps incl. cache, download, version assert, 2× import, 3 suite steps, artifact upload.
- Every Godot `--script` path referenced by workflow and runner exists in the repo (checked against the committed tree).
- Runner GDScript: structural lint passed (balanced quotes per line, 4 funcs, tab indentation consistent with project style).
- Runner CORE entries all confirmed headless-safe by full read: internal quit-timers present, `quit(0/1/124)` conventions match, GPU-unfriendly calls absent.
- Download URL uses the official `downloads.tuxfamily.org/godotengine` host with the standard release-zip naming; version is asserted after extract (fails visibly on drift).
- Cache-hit safety: `Expand-Archive -Force` + `Copy-Item -Force` instead of rename (rename would collide on cache hits).

## 4. Known Risks / Requires a Real GitHub Actions Run

1. **First-run unknowns** — headless import of the full asset tree (~1.4 GB) duration unknown; 40-min job budget is a guess that may need raising; first import failures would surface only on a run.
2. **FX-2 soft-skip** — if neither guessed WAV fixture exists, the check SKIPS (exit 0 as SKIP) and proves nothing until a real fixture path is chosen locally.
3. **`LIALO_TEST_PROFILE_DIR` path separator** — set with `\` for Windows; honored by `SaveStore` via env; validate on first run.
4. **Aggregate child spawning** — `OS.execute` with `--path .` relies on the child resolving the cwd project; correct when the workflow `run` executes from the checkout root (it does), but must be observed on a real run.
5. **EXTENDED registry entries are unvalidated** — they ship disabled; enabling requires the local screen-in-style review promised in the local checklist.
6. MP suites here run in **localhost/logic mode only**; per `multiplayer-safety.md` §4, WAN/NAT/Steam behavior must never be claimed from these runs.

## 5. Remaining Work After First Green Run

Raise EXTENDED entries one-by-one; consider running `i18n-static` on ubuntu for speed;
add the malformed-RPC host-robustness verifier once `MpAuthority._validate_play` is reviewed;
document suite ownership in `AGENTS.md` next to verify_ci_headless.
