# LIALO — Fujira Studios (`Closed Beta v0.3.0`)

**Historical *Prší* Roguelike Deckbuilder & 3D Tavern Strategy** *(Godot Engine 4.7.2, OpenGL 3.3 GL Compatibility)*

![LIALO Main Lobby](docs/media/02_lobby.jpg)

> **Quick Navigation:**  
> [Art Review Portal](docs/art_review/README.md) · [Complete Comics Gallery (27 Sequences)](docs/art_review/comics/COMICS_GALLERY.md) · [Complete Character Gallery (29 Rigs)](docs/art_review/characters/CHARACTER_GALLERY.md) · [Suit Symbols Usage Map](docs/art_review/suits/SYMBOL_USAGE_MAP.md) · [Active To-Do List](TO-DO-LIST.md) · [Critics & Press Dossier](docs/press_kit/LIALO_CRITICS_REVIEW_DOSSIER.md) · [Real GPU FPS Benchmark](docs/press_kit/BENCHMARK_GPU_REPORT.md) · [Audio Samples (4 MP3s)](docs/press_kit/audio/README_AUDIO_SAMPLES.md) · [Tester Guide (CZ / EN)](docs/alpha/README_TESTERS_CZ_EN.txt)

---

## Screenshots Showcase

| Fujira Studios 3D Intro | Main Tavern Lobby | 3D Chronicle World Map |
| :---: | :---: | :---: |
| ![Fujira Intro](docs/media/01_fujira_intro.jpg) | ![Main Lobby](docs/media/02_lobby.jpg) | ![World Map 3D](docs/media/03_world_map_3d.jpg) |
| **Ancient Egypt & Greece Map** | **Live 3D Battle Table** | **Woodcut Power & Mythic Cards** |
| ![Antika Map](docs/media/04_region_antika.jpg) | ![Battle Table](docs/media/05_battle_table.jpg) | ![Power Cards](docs/media/06_cards_showcase.jpg) |
| **4-Player Candlelit Tavern Arena** | **10 World Languages Showcase** | **Closed Beta Tester Quickstart** |
| ![4P MP Arena](docs/media/07_mp_arena_4p.jpg) | ![10 Languages UI](docs/media/08_i18n_10_languages.jpg) | [See Full 16-Shot Dossier](docs/press_kit/LIALO_CRITICS_REVIEW_DOSSIER.md) |

---

## Overview & Key Features

*LIALO* transforms the classic Central European tavern card game ***Prší*** into a tactile 3D roguelike deckbuilder inside the timeless halls of the **Ouroboros Tavern**.

- **Tactical *Prší* Combo-Slam Engine:** Classic shed-to-zero threat combined with target-score duels driven by same-rank Combo Slams, card classes, passive/3D tabletop relics, forged swords, and era boss modifiers.
- **5 Historical Eras × 4 Duels (20 Opponents) + Endless & Ascension 1–10:**
  1. **Ancient Egypt & Greece** *(Abu Simbel, Luxor, Karnak, Alexandria)*
  2. **Imperial Rome** *(Pompeii, Ostia, Rome Colosseum, Londinium)*
  3. **Medieval Bohemia & Europe** *(Kutná Hora, Prague, Vienna, Venice)*
  4. **Age of Piracy & Caribbean** *(Port Royal, Tortuga, Whydah Gally, HMS Pearl)*
  5. **1920s Prohibition America** *(Speakeasy Cellar, Brooklyn Docks, Chicago Mint, Alcatraz)*
- **Deep Arsenal & Narrative Content:**
  - **20 Power Cards (`SPEC_*`)** across 15 tactical powers and 5 Mythic Era cards with 3D VFX showcases
  - **4 Heraldic Card Classes** (`MAGE`, `KNIGHT`, `THIEF`, `MERCHANT`) forged in the Deck Builder
  - **13 Passive Relics**, **10 Interactive 3D Tabletop Relics**, **5 Forged Swords**, and **7 Elixirs**
  - **27 Layered Woodcut Motion-Comics** (`80` illustrated panels), **21 4-layer 2.5D characters**, **144 GLB 3D assets**, **51 custom shaders**, **13 BGM/ambience tracks** & **134 SFX**
- **Multiplayer (`2–4` Players):** Direct **LAN / VPN Private Table** (Friends via ENet UDP) plus **Offline Practice vs. AI Bots**.
- **Localization:** **10 world languages (`cs`, `en`, `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, `ko`)** powered by `LialoI18n` (`2,103` keys × 10 locales), CLDR pluralization, SIL OFL serif/CJK/Cyrillic font fallbacks & live hot-switching.

---

## Verified Benchmarks & Release Notes (`Closed Beta v0.3.0`)

- **Real OpenGL 3.3 GPU Benchmark (`1920×1080`, VSync OFF — NVIDIA GeForce RTX 4060 / i5-12400F):**
  - **Main Lobby (3D Table + Menu):** `706.3 FPS` avg (`1% Low 526.3 FPS`, VRAM `608.7 MB`)
  - **3D World Map / 2.5D Regional Map:** `98.6` / `95.6 FPS` avg (`1% Low 86.6` / `79.3 FPS`)
  - **Active Battle + Power Card 3D VFX:** `58.7 FPS` avg (`5% Low 50.8 FPS`, `1% Low 38.0 FPS`)
  - **4-Player MP Tavern Arena (vs. 3 Bots):** `56.6 FPS` avg (`5% Low 49.5 FPS`, `1% Low 46.0 FPS`)
  - **Ultrawide `3440×1440` UI Anchoring Audit:** `LobbyOptions3D`, `DeckBuilderPanel`, and `MpLobbyOverlay` — **100% PASS** (`0` clipping/NaN, `0` orphan nodes).
- **250-Run Monte Carlo Balance Telemetry (`sim_balance_telemetry.gd`):** `20/20` stages verified, `15` unique non-opener boss modifiers, clear rates `52.0%` (`Traveler`), `46.4%` (`Classic`), `40.0%` (`Master`), max single-hand combo `1,576 pts`.
- **Windows SmartScreen Note:** `LIALO.exe` in `Closed Beta v0.3.0` is an unsigned test binary (*More info -> Run anyway* if SmartScreen prompts); digital code-signing is scheduled ahead of the public Steam Next Fest demo.

---

## Architecture Highlights

| Module / File | Responsibility |
| :--- | :--- |
| `scripts/core/game_audio.gd` + `default_bus_layout.tres` | 5-bus audio mixer (`Master`, `BGM`, `SFX`, `Ambience`, `UI`), `-0.5 dB` limiter, lazy stream cache & SFX anti-spam throttling |
| `scripts/core/game_events.gd` | Central global event & signal bus decoupling UI overlays, audio, battle events, and screen state |
| `scripts/core/save_store.gd` | Atomic temp-file write + verified `.bak` recovery for `ConfigFile` & JSON profile saves |
| `scripts/scoring_engine.gd` & `scripts/lialo_catalog.gd` | Deterministic scoring & modifier calculations (`Base + Chips × Mult`), cards, relics, swords, elixirs & 20 opponents |
| `scripts/ui/lialo_theme.gd` & `scripts/ui/lialo_icons.gd` | Unified walnut/parchment/brass design system, cached woodcut fonts, and vector/atlas iconography |
| `scripts/sword_card_animator.gd` & `scripts/toon_style.gd` | 4-beat 2D hand-drawn King Sword diorama VFX (`BattleTable3D` & `MpBattleTable3D`) + shared Toon material cache |
| `scripts/mp/` (`mp_authority.gd`, `mp_network.gd`, `mp_lobby_overlay.gd`, `mp_battle_table_3d.gd`) | Authoritative 2–4P LAN/VPN tavern multiplayer host, lobby, and 3D arena |

---

## Controls Reference (Default `InputMap`)

| Action (`project.godot`) | Mouse / Keyboard | Gamepad | Function |
| :--- | :--- | :--- | :--- |
| `lialo_play` | Double-click / `[W]` | `A` | Play selected card(s) |
| Stage Combo | Right-click | `Y` | Stage / unstage same-rank combo cards |
| `lialo_draw` | `[D]` / `[S]` | `X` | Draw from deck (or take penalty) |
| `lialo_sort` | `[R]` / `[1][2][3]` | `Y` *(alt)* | Sort hand |
| `lialo_veto` | `[V]` | `LB` | Pre-turn opening hand veto |
| `lialo_view_toggle` | `[TAB]` | `RS` / Guide | Toggle Hand View ↔ 3D Table View |
| `lialo_confirm` | `[SPACE]` / `[ENTER]` | `A` | Confirm modal / Advance tutorial |
| `lialo_cancel` | `[ESC]` | `B` | Pause / Cancel / Back |
| `lialo_deck_inspect` | `[I]` | `D-Pad Up` | Open Draw & Discard Pile Inspector |
| `lialo_combat_log` | `[L]` | `LS` | Open Combat Log drawer |
| `lialo_card_prev` / `lialo_card_next` | `[A]` / `[←]` / `[→]` | `D-Pad Left/Right` | Cycle selected card |
| `lialo_help` | `[F1]` | `Start` | Rules & Effects Guide |
| Bug Diagnostics | `[F12]` | — | Save PNG screenshot + `alpha_reports/` TXT & copy to clipboard |

---

## Quick Start, Export & Verification (English)

### Prerequisites
- **Godot Engine 4.7+** (verified on **Godot Engine v4.7.2.stable**, `gl_compatibility` renderer, `1366×768` viewport, main scene `res://scenes/main.tscn`).
- Place `Godot.exe` on `PATH`, set `%GODOT_EXE%`, or install via `winget install GodotEngine.GodotEngine`.

### Clone, Run & Export
```bash
git clone https://github.com/sabyznys-afk/LIALO.git
cd LIALO
```
- **Run game:** Double-click `Spusti_Hru.bat` or run `godot --path .`
- **Open Godot Editor:** Double-click `Otvor_Godot_Editor.bat` or run `godot -e --path .`
- **Export Windows Release:** Run `Exportuj_Hru.bat` or:
  ```bash
  godot --headless --export-release "Windows Desktop" "build/windows/LIALO.exe" --path .
  ```

### Headless Verification Suites
```bash
godot --headless --path . -s "res://tools/verify_alpha_readiness.gd"
godot --headless --path . -s "res://tools/verify_engine_overhaul.gd"
godot --headless --path . -s "res://tools/verify_gameplay_overhaul.gd"
godot --headless --path . -s "res://tools/verify_battle_redesign.gd"
godot --headless --path . -s "res://tools/verify_progression_mp.gd"
godot --headless --path . -s "res://tools/verify_story_comics.gd"
godot --headless --path . -s "res://tools/verify_catalog_cleanup.gd"
godot --headless --path . -s "res://tools/verify_era_opponents.gd"
godot --headless --path . -s "res://tools/verify_blender_vfx.gd"
godot --headless --path . -s "res://tools/verify_cinematic_system.gd"
```

---

## Návod na spuštění (CZ / SK)

1. Naklonujte repozitář `https://github.com/sabyznys-afk/LIALO.git` a nainstalujte Godot 4.7+ (např. `winget install GodotEngine.GodotEngine`).
2. **Spuštění hry:** `Spusti_Hru.bat` automaticky vyhledá nainstalovaný Godot a hru spustí.
3. **Otevření v editoru:** `Otvor_Godot_Editor.bat`.
4. **Export Windows sestavení (`build/windows/LIALO.exe`):** `Exportuj_Hru.bat`.
5. **Hlášení chyb při testování:** Kdykoli stiskněte `[F12]` (`AlphaDiagnostics`).

---

## Repository Structure

```text
LIALO/
├── assets/         # Woodcut 2.5D characters, 51-card decks, maps, 27 comics, 144 GLB models, audio, fonts
├── docs/           # Living documentation (Master Plan v0.3.0, tester guides, press kit, media/, archive/)
├── html/           # Static HTML companion / marketing playbook
├── scenes/         # Main scene entry (res://scenes/main.tscn)
├── scripts/        # Core, battle, campaign, MP & UI GDScript architecture (55 scripts)
├── shaders/        # Custom woodcut, toon, mirror, ocean, ink-halftone & transition shaders
└── tools/          # Headless verification suites, GPU QA captures & Critics Press Kit builder
```
