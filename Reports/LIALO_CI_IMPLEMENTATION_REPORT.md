# LIALO — CI Implementation Report (Session 5; reconciled Session 9, 2026-12-09)

> **Status:** the configured GitHub Actions push-validation pipeline has successfully completed its required localization and headless validation gates on **run #10** (run ID `48385831774`, commit `7bf2f51`). It is the first successful run; every earlier recorded run failed (§3). The extended suite was skipped by design, and GPU, capture, multiplayer and manual verification are not covered (§7).
>
> The Session 5 statement "the workflow has never run" is **superseded**. The original Session 5 record is preserved in §8 for chronology.

## 1. Status Summary

| Dimension | Status | Evidence |
|---|---|---|
| CI workflow operational status | Push-validation gates (`i18n-static`, `headless-core`) completed successfully on run #10. The workflow file exists on the audit branch only, not on `main`. | Run #10, ID `48385831774` |
| Actual automated test coverage | 1 Python localization gate (10 locales), 1 headless compile smoke (18 core scripts), 2 audit regression tests (texture: 7 assertions; WAV: 14 assertions). | Run #10 logs, inspected by the repository owner |
| Executed but limited | Texture regression does not prove failed-load-then-successful-reload (§5.2). | Test output and source |
| Not run | `aggregate-extended` (manual/weekly only) was skipped by its `if:` condition. `tools/run_all_verifiers_headless.gd` has never executed. | Run #10 job list |
| Not covered by CI | GPU/capture suites, visual inspection, gameplay suites beyond the compile smoke, multiplayer behavior (F-MP1, F-MP2), joypad alias F-01, infusion double-application C-02, human playtests. | §7 and the findings register |

Passing CI does not mean the game is production-ready. It means the configured gates passed.

## 2. Implemented (audit branch)

| File | What it is | Introduced / last changed |
|---|---|---|
| `.github/workflows/lialo-validation.yml` | 3-job workflow: `i18n-static`, `headless-core`, `aggregate-extended` (manual/weekly) | `5385f12`; fixed in `4be848c`, `31a1acb`, `f434f30` |
| `tools/run_all_verifiers_headless.gd` | Aggregate runner: 5 CORE checks + 12 EXTENDED entries (disabled until validated). Never executed. | `5385f12` |
| `tools/verify_audio_wav_isolation.gd` | FX-2 regression test (WAV isolation) | `725b8e7`; rewritten in `e8fec1f`; fixed in `7bf2f51` |
| `tools/verify_texture_cache_recovery.gd` | FX-1 regression test (texture cache) | `725b8e7`; unchanged since |
| `Reports/LIALO_CI_ARCHITECTURE.md`, this file | Design and evidence records | `5385f12`; reconciled in Session 9 |

Production code changed only in `725b8e7` (`scripts/core/game_audio.gd`, `scripts/toon_style.gd`). Every later commit on the audit branch touches CI configuration, tests or reports.

## 3. CI Execution History (workflow: LIALO Validation)

"Run #" is GitHub's sequential run number. "Run ID" is the unique identifier in the run URL. Run IDs are authoritative. Run numbers and IDs not listed here were not part of the evidence available when this report was written, and none are invented.

| Run # | Run ID | Commit under test | Result | Cause | Fix commit (UTC) |
|---|---|---|---|---|---|
| 1 | not recorded | `5385f12` (workflow introduced) | FAIL — workflow validation, no jobs ran | `runner` context is not available in job-level `env` (`${{ runner.temp }}`, workflow lines 55 and 130) | `4be848c` (18:13:48Z): profile dir now created in a step from `$env:RUNNER_TEMP`, exported through `$env:GITHUB_ENV` |
| not recorded | not recorded | the run after `4be848c` | FAIL — download | HTTP 404 from the TuxFamily mirror (guessed directory). Independent of the validation fix. | `31a1acb` (18:27:12Z): official `godotengine/godot-builds` release asset plus SHA-256 assertion |
| 4 | `48373989693` | `31a1acb` | FAIL — version check | i18n PASS, download PASS, SHA-256 PASS, extraction PASS. `--version` failed with "Invalid wrapper executable name": the workflow had renamed `Godot_v4.7.2-stable_win64_console.exe` to `Godot.exe`, and the Windows console wrapper locates its editor sibling by stripping its own `_console.exe` suffix. | `f434f30` (18:38:29Z): never rename; `GODOT_BIN` is the original absolute path; cache key bumped to `-v2` |
| 6 | `48376291272` | `f434f30` | FAIL — WAV regression | Version PASS, both imports PASS, compile smoke PASS (18 scripts), texture PASS (7 assertions). WAV test hit a GDScript parse error: `get_stream()` is an instance method but was called statically on the class (`tools/verify_audio_wav_isolation.gd` lines 51-52). | `e8fec1f` (19:18:09Z): all calls through a `GameAudio` instance; missing fixture is now a hard failure |
| 8 | `48384254648` | `e8fec1f` | FAIL — WAV regression | 13 assertions passed, then a runtime error at line 85: `Nonexistent function 'is_valid' in base 'AudioStreamWAV'`. | `7bf2f51` (19:26:00Z): `is_instance_valid(shared)` |
| 10 | `48385831774` | `7bf2f51` | **SUCCESS** | — | — |

Labelling inconsistencies kept as history rather than rewritten: the message of `7bf2f51` calls run `48384254648` "run #7", whereas the owner's inspection records it as run #8. The header comment inside the workflow file numbers runs imprecisely. The workflow was intentionally not modified in the documentation commit.

Observations from the history:

- Every failure was a CI-configuration or test-code defect. None exposed a defect in the production fixes from `725b8e7`.
- Failing tests failed the job (runs #4, #6 and #8), so exit-code propagation is demonstrated for the failure path.
- The first static verification of the workflow ("YAML parses") was insufficient: it could not detect run #1's context error.

## 4. Integrity and Reproducibility

- **Source:** `https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip` (release page: `https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable`). Standard (non-Mono) Windows x86_64 editor, version 4.7.2 stable.
- **SHA-256:** `731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953`.
- **Provenance of the digest:** the documenting session could not read it directly from GitHub release metadata (the API fetch failed). It was cross-checked against independent public records (mirror listings, a VirusTotal object page, third-party version trackers) before being hard-coded. Run #10 then verified it operationally: the workflow hashed the downloaded official asset and the equality assertion passed. A mismatch aborts the job.
- **Workflow order:** download (only if not cached) -> file exists -> size above 40 MB -> SHA-256 equality -> `Expand-Archive` (fails on an invalid ZIP) -> locate `Godot_v4.7.2-stable_win64_console.exe` and require its sibling `Godot_v4.7.2-stable_win64.exe` -> export the absolute path as `GODOT_BIN` -> `--version` must match `4.7.2.stable`.
- **Console wrapper rule:** never rename the wrapper. A GUI-binary fallback exists and also keeps its original filename.
- **Cache:** key `godot-4.7.2-stable-win64-v2`, path `.godot-ci/godot`. The `-v2` suffix prevents restoring an earlier cache entry that held a renamed `Godot.exe`. The archive hash is re-checked on every run, including cache hits.
- **Imports:** two `--headless --import` passes, each exit code checked.
- **Profile isolation:** `LIALO_TEST_PROFILE_DIR` is created in a step under `$env:RUNNER_TEMP/lialo_test_profile` and exported via `$env:GITHUB_ENV`, in both Godot jobs. No job-level expression references the `runner` context.
- **Logs:** `ci_headless.log`, `tex_cache.log`, `wav_iso.log` are uploaded as `lialo-headless-logs` with `if: always()`. The upload passed in run #10.

## 5. Test Results (run #10)

| Check | Result |
|---|---|
| Localization (`tools/verify_i18n.py --require-all-10`, 10 locales) | PASS |
| Official Godot download | PASS |
| SHA-256 integrity | PASS |
| Godot version `4.7.2.stable` | PASS |
| Two asset-import passes | PASS |
| Headless compile smoke (`verify_ci_headless.gd`) | PASS, 18 scripts |
| Texture-cache regression | PASS, 7 assertions |
| WAV isolation regression | PASS, `14 passed, 0 failed` |
| Log artifact upload | PASS |
| Extended suite | SKIPPED by design (manual/weekly only) |

### 5.1 WAV isolation regression (14 assertions)

Fixture `res://assets/audio/sfx_ui_click.wav` exists (19,448 bytes on the audit branch), and no `SKIP` occurred. The 14 assertions cover: fixture exists; `GameAudio` access; shared cached WAV loads; both configured streams returned and both are `AudioStreamWAV`; loop=true and loop=false are different instances; loop=true has `LOOP_FORWARD`; loop=false has `LOOP_DISABLED`; repeated requests return the cached instances (2 assertions); mutating one consumer's stream leaves the other's configuration intact; the original shared WAV loop mode is unchanged.

Corrections to earlier statements: the expected count was previously estimated as 15, and the real count is 14. The run #10 log shows `GameAudio` was reached through the autoload, so the local-instance fallback was not exercised in CI. The comment in the test claiming that `--script` runs do not instantiate autoloads is therefore inaccurate for this configuration. It is harmless, and this commit does not edit test code (finding C-13).

### 5.2 Texture-cache regression: coverage limitation

The test passes 7 assertions, and its output includes `PASS [01]: test fixture path is absent`. It verifies that a failed load returns null and is not cached as a permanent null, and that an existing texture loads and is cached. It does **not** demonstrate a failed request for a path followed by a successful reload of the same path, because that needs a deterministic fixture that appears mid-run. This limitation was already recorded statically in the Session 4 report (§7). It remains open as finding C-12. Do not cite this test as proof that failed-load recovery works end to end.

## 6. Risks From Session 5, Status After Run #10

| Risk (Session 5) | Status |
|---|---|
| Full-asset import duration vs the 40-minute budget | The import passes completed and the job succeeded within the budget. Duration was not recorded here. |
| WAV fixture soft-skip | **Resolved**: the fixture is the real `sfx_ui_click.wav`, and its absence is a hard failure. |
| `LIALO_TEST_PROFILE_DIR` path handling | No failure observed. Whether `SaveStore` honored the directory is not specifically asserted by any CI step. |
| Aggregate runner child spawning / working directory | **Still unverified**: the aggregate runner never executed. |
| EXTENDED registry entries unvalidated | Unchanged; entries remain disabled. |
| MP suites run in localhost/logic mode only | Unchanged; WAN/NAT/Steam behavior must not be claimed from CI. |

## 7. Not Covered / Next Actions

- Run the `aggregate-extended` job once via `workflow_dispatch` with `extended=true` and fix what it reveals. Enable EXTENDED entries one at a time after local review.
- Extend the texture regression with a deterministic failed-then-succeeded fixture (C-12).
- Run the local verification checklist, including the P1/P1-risk reads (F-MP2, C-02, F-01), GPU/capture suites and human-tagged smoke tests.
- The workflow and corrected tests exist on the audit branch only. `main` (`85d39ed`) contains the PR #2 merge and not these changes (B-01).
- Consider a follow-up that fixes the inaccurate WAV-test comment and the run-numbering comment in the workflow header (C-13, G-04).

## 8. Original Session 5 Record (historical)

The text below is the Session 5 statement of what was verified before any run. Annotations in brackets reflect later evidence.

- YAML parses; 3 jobs; `headless-core` has 9 steps. [Parsing did not catch the run #1 validation error.]
- Every Godot `--script` path referenced by the workflow and runner exists in the committed tree.
- Runner GDScript structural lint passed; CORE entries confirmed headless-safe by full read. [The aggregate runner has still never run.]
- Download URL used the official TuxFamily host. [Superseded: HTTP 404; see §3.]
- Cache-hit safety via `Expand-Archive -Force` plus `Copy-Item -Force` to `Godot.exe`. [Superseded: the rename broke the console wrapper; see §3 run #4.]
- Known Session 5 risks are tracked in §6.

## 9. Reproduction Commands

These mirror the workflow steps. The documentation session did not execute them locally.

```powershell
python -m pip install fonttools
python tools/verify_i18n.py --require-all-10

Get-FileHash Godot_v4.7.2-stable_win64.exe.zip -Algorithm SHA256   # expect 731980f9...e953
$env:LIALO_TEST_PROFILE_DIR = Join-Path $env:TEMP 'lialo_test_profile'
New-Item -ItemType Directory -Force $env:LIALO_TEST_PROFILE_DIR | Out-Null
$godot = '<dir>/Godot_v4.7.2-stable_win64_console.exe'   # keep the original filename
& $godot --version                                        # must start with 4.7.2.stable
& $godot --headless --path . --import                     # run twice
& $godot --headless --path . --script res://tools/verify_ci_headless.gd
& $godot --headless --path . --script res://tools/verify_texture_cache_recovery.gd
& $godot --headless --path . --script res://tools/verify_audio_wav_isolation.gd
```

## 10. Evidence Provenance

- **Verified directly through the GitHub connector:** branch heads, commit SHAs, messages and timestamps, file contents, and the file set of the `main` merge commit.
- **Reported from the repository owner's inspection of GitHub Actions:** run numbers, run IDs, per-step results, log lines (including `14 passed, 0 failed`). The connector used for this documentation cannot read Actions runs or logs.
- **Not evidenced:** run IDs for runs not listed in §3, job durations, and cache-hit behavior in run #10.
