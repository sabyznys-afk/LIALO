# LIALO — CI Architecture (Session 5, 2026-12-09)

> Status: designed and statically constructed on `audit/lialo-independent-review-20261209`.
> **No workflow run has ever executed — the pipeline is NOT operational until a real
> GitHub Actions run succeeds.** Every command below is sourced from committed repo
> docs/scripts or official Godot documentation, as noted.

## 1. Goals

Make LIALO's 60+ verification scripts reproducible and automated: catch regressions at
pull-request time without running expensive or unvalidated suites on every commit.

## 2. Inputs Established From the Repository

- Godot version: **4.7.2.stable** — pinned in `AGENTS.md`, `.agents/rules/*`, `version.json`; engine constraint in `project.godot`.
- Invocation conventions: tests are `tools/*.gd` scripts `extends SceneTree`, run as
  `godot --headless --path . --script res://tools/<name>.gd`, exiting `quit(0/1/124)`
  with an internal quit-timer (confirmed in `verify_ci_headless.gd` 30 s,
  `verify_progression_mp.gd` 60 s, both audit regression tests 30 s, `verify_audio_mix.gd` 60 s).
- Profile isolation: `LIALO_TEST_PROFILE_DIR` env var honored by `SaveStore.resolve_path()`
  (read in Session 1); mandatory per `testing-and-evidence.md` and `gameplay-and-save-safety.md`.
  `verify_progression_mp.gd` writes and restores the live profile — isolation is not optional.
- Import-first requirement: `--headless --import` creates `.godot/global_script_class_cache.cfg`;
  documented as needed after new `class_name` scripts (GEMINI.md); two-pass import per Godot CI practice.
- No `.github/` existed before Session 5 (finding C-01). No aggregate runner existed (C-02).
- Python gate exists: `tools/verify_i18n.py --require-all-10` (read in full) — the only
  repository check that needs no Godot: locale presence, JSON validity, 1580+ EN keys,
  100% key/placeholder parity, hardcoded-string guards, 8-font glyph coverage; single pip dep `fontTools`.

## 3. Two-Tier Design

| Stage | Runs on | Contents | Why |
|---|---|---|---|
| `i18n-static` | every PR and push | `python tools/verify_i18n.py --require-all-10` | Zero-Godot, seconds-fast, catches text regressions early |
| `headless-core` | every PR and push | download Godot (official tuxfamily mirror), version assert, 2× import, `verify_ci_headless.gd` + 2 audit regression tests | The reliable compile smoke + the audit's own new checks |
| `aggregate-extended` | manual dispatch / weekly | `tools/run_all_verifiers_headless.gd --extended` | Deeper suites, longer runtime — unsuitable per-PR initially |

GPU/capture suites are deliberately OUT of CI: they require `--rendering-driver opengl3`
non-headless runs and human image inspection (`testing-and-evidence.md` §2) — they stay
a local/release-stage responsibility.

## 4. Aggregate Runner Design (`tools/run_all_verifiers_headless.gd`)

- Executes only explicitly registered checks (CORE list: 5 entries whose headless
  behavior was confirmed by full code read this audit).
- Sequential blocking `OS.execute` per check; per-check timeout enforcement is delegated
  to each verifier's internal quit-timer (documented limitation: blocking calls cannot
  kill a hung child mid-run; the aggregate carries a global backstop deadline instead
  and only enables entries with confirmed internal timeouts).
- Continues after a failure; never suppresses child errors (stderr captured);
  distinguishes PASS / FAIL / SKIP (soft-skip token) / TIMEOUT / DISABLED / MISSING;
  final summary + exit 1 on any FAIL/TIMEOUT, SKIP tolerated as not-passed.
- EXTENDED registry ships disabled (`confirmed_headless=false`) — entries must be
  locally read and confirmed before enabling. No fake passing tests.

## 5. Environment & Operations

- Runner: `windows-latest` (project is Windows-first; batch launchers assume it).
- Godot acquisition: direct zip from the official `downloads.tuxfamily.org/godotengine`
  mirror, exact filename `Godot_v4.7.2-stable_win64.exe.zip` (official naming), cached
  by `actions/cache` keyed on version+channel. Version string asserted (`--version` must
  match `4.7.2.stable`) so a mirror/format drift fails visibly, not silently.
  No third-party "setup" actions introduced.
- Timeouts: job-level `timeout-minutes` (10/40/60) + per-verifier internal timers.
- Logs: `Tee-Object` per suite, uploaded via `actions/upload-artifact` on `always()`.
- Exit-code propagation: native `$LASTEXITCODE` checked/returned from every step;
  aggregate exits 1 on any failure.

## 6. Deliberate Non-Goals

No gameplay code changes, no version changes, no release export in CI (export presets
and windows builds are a separate release process per repo docs), no weakening of
existing checks, no flaky GPU steps, no third-party action dependencies beyond
checkout/setup-python/cache/upload-artifact.
