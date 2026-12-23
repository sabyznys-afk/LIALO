# LIALO — External Playtest Package (`v0.5.0-demo-phase8`)

> **Build Commit:** `f193d98f8f0e9aa0999bd1c058df0031d9148671` (`feat/ch1-bw-motion-comics`)  
> **Engine & Renderer:** Godot `4.7.2.stable` • `GL Compatibility` (`OpenGL 3.3`)  
> **Platform:** Windows x64  
> **Build Provenance:** Built from a clean isolated checkout (`dirty=false`, `dirty_source=false` for Demo; `reports_entries=0`, `STDERR_LINES=0`).

---

## 1. Verified Distribution Files & SHA-256 Checksums

> **Share ONLY `LIALO_Demo.exe` for external playtesting.** Do not distribute legacy builds in `build/windows/v0.3–v0.4.3.1` or `dist/qa/`.

| Target | Local File Path | Size (Bytes) | Size (MB) | SHA-256 |
|---|---|---:|---:|---|
| **Windows Demo (External Testers)** | `dist/demo/LIALO_Demo.exe` | `855,264,952` | `815.64 MB` | `B9C94A47427124541B236B339D367E526A6B19C849A60BF32FF0F6BA40C268EA` |
| **Windows Desktop (Internal Reference)** | `build/windows/v0.5.0/LIALO.exe` | `855,264,904` | `815.64 MB` | `36BB776CF35CC6C3AE0A160F2673DED08B66491EFDBE0400148F679FEA1DD585` |

Verify checksum in PowerShell before launching:
```powershell
Get-FileHash -Algorithm SHA256 .\LIALO_Demo.exe
```

On launch, the game banner printed to stdout MUST match:
```
LIALO BUILD | f193d98 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY
```

---

## 2. Clean Windows Install & Launch Instructions

1. **System Requirements:**
   - Windows 10/11 (64-bit)
   - GPU & driver supporting **OpenGL 3.3** *(verified on NVIDIA GeForce RTX 4060; integrated Intel/AMD GPUs are currently untested — please report your GPU model & driver!)*
   - ~1.0 GB free disk space
2. **Installation:** Copy `LIALO_Demo.exe` into any dedicated folder (e.g., `C:\Games\LIALO_Demo\`). No installer or external runtime dependencies are required; the PCK is embedded.
3. **Windows SmartScreen Note:** The executable is **unsigned** (`codesign/enable=false`). If Windows SmartScreen displays *"Windows protected your PC"*, click **More info → Run anyway** after verifying the SHA-256 checksum above.
4. **Save Profile Location:** Player saves & settings are written to:
   ```
   %APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\
   ```
   To test from a completely fresh profile without touching existing saves, launch from PowerShell with:
   ```powershell
   $env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_fresh_playtest"
   .\LIALO_Demo.exe
   ```
5. **Logs:** Godot runtime logs appear under `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\logs\godot.log` (or stdout when launched from a terminal).

---

## 3. Available Demo Features

- **World Globe & Direct Era Access (No Prior Unlock Required):** Fresh Demo profiles can immediately enter all three implemented campaign eras without completing previous eras or mutating save progression:
  - **Prehistoric Ukraine (`pravek_ua`)** — 5 encounters, tightened strategic zoom-in (`0.34–0.52`), graded flush bridge-to-road junction, primitive rough-logs & tree-trunks duel table, cached cold/warm loading.
  - **Ancient Egypt (`antika`)** — 10 encounters, Sandstone Temple Sanctum arena.
  - **Imperial Rome (`rim`)** — 10 encounters, continuous mitered basalt *Via Appia* roads, Imperial Praetorium Atrium arena.
- **Core Card Combat (*Prší* Roguelike):** Legal card play, draw pile, `7` draw penalty stacking, `Ace` skip/freeze, `Queen/Ober` wild suit change, multi-card combo slams, Power Cards, Shields, Florins, and reactive living opponents with physical card draw/play choreography.
- **Onboarding & Tools:** 4-lesson interactive Tutorial Academy, Practice Duel, Deck Forge, Graphics Quality presets (`Auto`, `Low`, `Medium`, `High`, `Ultra`), Reduced Motion toggle, 5-bus Audio mixer (`Master`, `Music`, `SFX`, `Ambience`, `UI`), and **10 full languages** (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`).

---

## 4. Known Limitations & Unverified Items

- **No human external playtest completed yet** (all current checks are automated headless, PCK forensic, OpenGL 3.3 smoke, and GPU screenshot/runtime checks).
- **Hardware coverage:** Verified on **RTX 4060 (OpenGL 3.3.0 NVIDIA 610.88)** only. Integrated Intel/AMD GPUs, older laptops, and non-English OS setups are **untested**.
- **Unsigned binary:** SmartScreen warning may appear on clean Windows machines (`TD-03`).
- **Pre-existing test teardown leaks:** Headless suites record teardown leaks (`verify_campaign_overhaul: 175`, `verify_pre_playtest_gameplay: 11`); please note any slowdowns or memory growth during extended 30+ minute sessions (`TD-01`).
- **Deferred Phase 8 Batch B/C features (not in this build):** Flagship per-card Power-Card cinematics (`P8-04`/`P8-07`), character-free opening comic rework (`P8-22`), 5× Roman map expansion (`P8-33`), Egyptian opponent redesign (`P8-29`), and Siberia/Agartha/Moon destinations (`P8-19..21`).
- **Export provenance quirk (`TD-09`):** Only affects internal sequential Desktop exports; the shared `LIALO_Demo.exe` (`B9C94A47...`) has `dirty=false` cleanly.

---

## 5. Structured 12-Area Tester Checklist

Please check `[ ]` PASS / FAIL / ISSUE for each area:

1. **Startup & Audio Layout:** Launches cleanly, prints `LIALO BUILD | f193d98`, audio plays across Music/SFX/Ambience/UI without clipping or distortion (Master limiter active).
2. **Lobby & Navigation:** Main menu buttons responsive, card animations smooth, opening comic plays and can be skipped cleanly.
3. **World Globe & Demo Unlocks:** Fresh profile can select **Prehistoric Ukraine**, **Ancient Egypt**, and **Imperial Rome** directly from the Globe without playing in order.
4. **Loading & Transitions:** Enter/exit each era repeatedly (Globe ↔ Region ↔ Duel ↔ Region ↔ Globe). Confirm **no** rotating/shifting loading spinner, black frames, stuck overlays, or camera snaps.
5. **Prehistoric Ukraine Map:** Confirm zoomed-in camera stays controlled (not overly close), bridge meets both roads flush with no gap/cliff burial, zero obvious floating props/locations.
6. **Ancient Egypt & Imperial Rome Maps:** Confirm Egypt sanctum/oasis loads cleanly and Rome continuous basalt roads look connected and grounded.
7. **Duel Arenas & Tables:** Confirm Prehistoric Ukraine shows the rough-logs & tree-trunks table (no ornate brass rim), Egypt shows sandstone sanctum, and Rome shows Imperial atrium.
8. **Core Duel Gameplay:** Play a full duel — select cards, play combos, draw from deck, trigger `7` penalty, `Ace` freeze, `Ober` suit change, and at least one Power Card. Confirm victory and defeat screens return cleanly to the campaign.
9. **Living Opponents:** Confirm opponent breathes/gazes/thinks, reaches physically during draws/plays, reacts to strong plays, and arena cloth/banners sway (or freeze when Reduced Motion is ON).
10. **Performance & Graphics Presets:** Test `Low`, `Medium`, `High`, `Ultra`. Note FPS smoothness, loading time into Ukraine (first cold vs second warm entry), and any stuttering.
11. **Window Resize, Reduced Motion & Languages:** Resize between `1366×768` and `1920×1080` (or fullscreen), toggle Reduced Motion, and switch languages if desired. Check for cut-off text or misaligned UI.
12. **Save Persistence & Clean Exit:** Exit cleanly, relaunch, confirm settings persist and Demo unlocks did **not** corrupt progression flags.

---

## 6. Bug-Report Template & Evidence Guide

Please include the following when reporting any bug:

```markdown
### Bug Report
- **Build Commit / SHA-256:** f193d98 / B9C94A47...
- **OS & GPU:** Windows __ / GPU Model __ / Driver Version __
- **Resolution & Quality Preset:** e.g. 1920x1080 / High / Reduced Motion: Off
- **Checklist Area (1–12):**
- **Severity:** Blocker (crash/softlock) | Major | Minor | Visual
- **Steps to Reproduce:**
  1.
  2.
  3.
- **Expected vs Actual Result:**
- **Reproducibility:** Always | Sometimes (X/Y tries) | Once
- **Attachments:** Screenshot(s) / short screen clip + `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\logs\godot.log`
```
