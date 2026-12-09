# LIALO — CI Architecture (Session 5 design; reconciled Session 9, 2026-12-09)

> Status: implemented on `audit/lialo-independent-review-20261209`. The push-validation tier (`i18n-static`, `headless-core`) completed successfully on run #10 (run ID `48385831774`, commit `7bf2f51`). The extended tier (`aggregate-extended`) has never run. The Session 5 statement that no workflow run had ever executed is superseded. The real run history, including the failed runs that shaped the final design, is in `LIALO_CI_IMPLEMENTATION_REPORT.md` §3. The workflow exists on the audit branch only, not on `main`.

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
- No `.github/` existed before Session 5 (finding C-01 in the Session 4 report; C-10 in the findings register). No aggregate runner existed (C-02 there; C-11 in the register).
- Python gate exists: `tools/verify_i18n.py --require-all-10` (read in full) — the only
  repository check that needs no Godot: locale presence, JSON validity, 1580+ EN keys,
  100% key/placeholder parity, hardcoded-string guards, 8-font glyph coverage; single pip dep `fontTools`.

## 3. Two-Tier Design

| Stage | Runs on | Contents | Why | Run #10 |
|---|---|---|---|---|
| `i18n-static` | every PR and push | `python tools/verify_i18n.py --require-all-10` | Zero-Godot, seconds-fast, catches text regressions early | PASS |
| `headless-core` | every PR and push | download Godot from the official `godotengine/godot-builds` release (SHA-256 asserted), version assert, 2x import, `verify_ci_headless.gd` + 2 audit regression tests | The reliable compile smoke + the audit's own new checks | PASS |
| `aggregate-extended` | manual dispatch / weekly | `tools/run_all_verifiers_headless.gd --extended` | Deeper suites, longer runtime — unsuitable per-PR initially | SKIPPED by design; never executed |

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
- **Status:** never executed in CI or locally (extended job skipped in run #10). Its child-process working-directory behavior remains unverified.

## 5. Environment & Operations (as implemented at `7bf2f51`)

- Runner: `windows-latest` (project is Windows-first; batch launchers assume it).
- Godot acquisition: direct zip from the official `godotengine/godot-builds` GitHub release, exact filename `Godot_v4.7.2-stable_win64.exe.zip`, URL `https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip`. Integrity: file exists, size above 40 MB, SHA-256 equals `731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953`, `Expand-Archive` must succeed. No third-party setup actions.
- Executable selection: `GODOT_BIN` is the absolute path of the original `Godot_v4.7.2-stable_win64_console.exe`. Its sibling `Godot_v4.7.2-stable_win64.exe` must exist. The GUI binary (original name) is a loud fallback. The wrapper is never renamed.
- Version gate: `--version` output must match `4.7.2.stable`, so drift or a wrong archive fails visibly.
- Cache: `actions/cache` on `.godot-ci/godot`, key `godot-4.7.2-stable-win64-v2`. The archive hash is verified on every run, including cache hits.
- Profile isolation: a step creates `$env:RUNNER_TEMP/lialo_test_profile` and writes `LIALO_TEST_PROFILE_DIR` to `$env:GITHUB_ENV`, in each Godot job. Job-level `env` does not use the `runner` context.
- Timeouts: job-level `timeout-minutes` (10/40/60) + per-verifier internal timers.
- Logs: `Tee-Object` per suite, uploaded via `actions/upload-artifact` on `always()`.
- Exit-code propagation: native `$LASTEXITCODE` checked/returned from every step; failing tests failed the job in runs #4, #6 and #8.

## 6. Deliberate Non-Goals

No gameplay code changes, no version changes, no release export in CI (export presets
and windows builds are a separate release process per repo docs), no weakening of
existing checks, no flaky GPU steps, no third-party action dependencies beyond
checkout/setup-python/cache/upload-artifact.

## 7. Design Corrections Learned From Real Runs

1. **Expression contexts:** `runner.*` is unavailable in job-level `env`; set per-job values inside steps. A YAML parse is not workflow validation (run #1).
2. **Do not guess download hosts:** the original TuxFamily path returned HTTP 404. Use the official release asset and pin its digest.
3. **Never rename the Windows console wrapper:** it derives its editor sibling from its own filename, and a rename produced "Invalid wrapper executable name" (run #4). Version the cache key when a cached layout changes.
4. **Test code needs its own CI scrutiny:** a static call to an instance method (run #6) and a nonexistent `AudioStreamWAV.is_valid()` (run #8) were test defects, not production defects. Use `is_instance_valid()` for object validity.
5. **No silent skips in gating tests:** a missing fixture must fail the test. The WAV test now hard-fails if `sfx_ui_click.wav` is absent.

## 8. Coverage Boundary

CI currently proves: localization packs are consistent, 18 core scripts compile under Godot 4.7.2, the texture cache does not poison null results (limited, see implementation report §5.2), and WAV loop configuration is isolated between consumers (14 assertions). It does not prove gameplay correctness, multiplayer safety, rendering, or the behavior of any EXTENDED-registry suite.
