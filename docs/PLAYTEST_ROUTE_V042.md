# LIALO v0.4.2 — Player Test Route & Visual QA Verification Log

> **Important Distinction:** The 15-step test route below was executed and captured end-to-end on the **real Windows OpenGL 3.3 GPU** (`NVIDIA GeForce RTX 4060`) via `tools/run_v042_playtest_route_gpu.gd` (a programmatic scene/state driver without `--headless`). It proves live GPU rendering, shader visuals, 2.5D multi-layer cutouts, HUD placement across resolutions, and dynamic modal/filter behavior; interactive human mouse/keyboard playtesting on the exported executable should still supplement automated GPU routes for tactile feel and long-session pacing.

---

## Execution Summary

- **Runner Script:** `tools/run_v042_playtest_route_gpu.gd` (`exit 0`, `13/13` PNG screenshots captured)
- **GPU Adapter:** `NVIDIA GeForce RTX 4060` (`OpenGL API 3.3.0 NVIDIA 610.88`, `gl_compatibility`)
- **Screenshot Directory:** `d:\downpour-godot\screenshots\v042_world_identity\`
- **Visual Defects Found During Pass 1 & Fixed Before Pass 2:**
  1. `_contextual_event_banner` at `offset_top = 68` overlapped the World Map top HUD strip in Pass 1 (`02_world_map_synergy_event.png`); relocated cleanly to `offset_top = 92.0` (`offset_bottom = 136.0`) in `scripts/downpour_root.gd`.
  2. `launch_side_contract()` passed an un-overridden Era dictionary so Act VI's banner displayed `"King Charles IV"` instead of `"The Unnamed Scribe"` in Pass 1 (`08_duel_act6_unnamed_scribe.png`); updated `CampaignExpansionData.build_contract_stage_data()` + `DownpourRoot.launch_side_contract()`.
  3. Searching `"Barnabáš"` in `ChronicleCodexPanel` Tab 2 kept unmatched Faction cards above the search results in Pass 1 (`10_codex_search_and_relationships.png`); added `_tag_codex_card()` to Faction cards in `scripts/ui/chronicle_codex_panel.gd`.

---

## 15-Step Route & Screenshot Ledger

| Step | Scene / Flow Tested | Action / Fixture Applied | Observed Result | Screenshot Artifact |
| :--- | :--- | :--- | :--- | :--- |
| **1–2** | 3D Main Lobby (`1920×1080`) | Boot `scenes/main.tscn`, bypass intro & inspect preserved Lobby UI + `v0.4.2` badge | Preserved candlelit 3D lobby, menu plaques, settings desk trigger intact | `01_main_lobby.png` |
| **3** | 3D World Map (`1920×1080`) | Switch to `WORLD_3D`, set Patron/Curia state & queue `EVT_ANTIKA_SPECTACLES` | `MapDeckSynergyPill` (`Guillotine A • Mage ×2 • 2R`) visible in top toolbar; contextual banner positioned cleanly below top bar (`y=92`) | `02_world_map_synergy_event.png` |
| **4** | 2.5D Regional Map (`Bohemia`, `1920×1080`) | Open `"stredovek"` on `RegionalMap25D` | Per-stop subtitle (`Third Seal Assay — Kutná Hora Silver Vault`), tactical hint, synergy `DECK (MAG)` pill & `EVENT` badge cleanly displayed | `03_regional_map_stop_identity.png` |
| **5** | Campaign Duel `antika:0` (`1920×1080`) | Launch Era 1 Stage 0 (`NILE_FLOOD_CYCLE` + `exp_ptolemos`) | Bespoke 4-layer woodcut Scribe Ptolemios peering through magnifying glass; `Nile Flood Cycle • Score Race` pill active | `04_duel_antika_ptolemos.png` |
| **6** | Campaign Duel `stredovek:1` (`1920×1080`) | Launch Era 3 Stage 1 (`FLORIN_BUYOUT` + `exp_barnabas`, Patron `+30`) | Bespoke Lord Barnabáš in velvet cape & hat; `Golden Goose Buyout • Score Race`; fireplace lighting warm | `05_duel_venice_barnabas.png` |
| **7** | Campaign Duel `objavy:0` (`1920×1080`) | Launch Era 4 Stage 0 (`POWDER_KEG_FUSE` + `exp_barnacle_bob`) | Bespoke Barnacle Bob tricorn woodcut; HUD displays `Black Powder Fuse • Score Race [Fuse: 0/5]`; tempest blue windows | `06_duel_piracy_bob_keg.png` |
| **8** | Campaign Duel `prohibicia:0` (`1920×1080`) | Launch Era 5 Stage 0 (`SPEAKEASY_CONTRABAND` + `exp_tommy_twohats`) | Bespoke Tommy "Two-Hats" McGinty double-fedora rig; `Speakeasy Contraband` active | `07_duel_speakeasy_tommy.png` |
| **9** | Act VI Final Contract (`1920×1080`) | `launch_side_contract("SIDE_ACT_VI_SCRIBES_DOOR")` | Displays `"The Unnamed Scribe"`, hooded ink-gold 2.5D cutout, deep indigo `act_vi` atmosphere | `08_duel_act6_unnamed_scribe.png` |
| **10** | Contextual Tavern Event Modal | `open_tavern_event_for_era("rim", "EVT_REP_CURIA_SUBPOENA")` | Bailiff subpoena choice modal opens over World Map with reputation/gold outcomes | `09_contextual_tavern_event_modal.png` |
| **11** | Codex Search & Relationship Standing | Open Codex Tab 2 (`Factions & Characters`), query `"Barnabáš"` | Unmatched faction/character cards hidden; `Lord Barnabáš of the Golden Goose` snaps directly to top | `10_codex_search_and_relationships.png` |
| **12–13** | 4-Player MP FFA (`1366×768`) | Spawn 4 seats with 28-char UTF-8 names (`Pražský Alchymista Mistr 02`, etc.) | All 3 opponent 2D HUD seat nameplates float cleanly over table felt with zero overlap against top bar or right target list | `11_mp_1366x768_long_names.png` |
| **14** | 4-Player Co-op Raid (`1920×1080`) | Host `GAME_MODE_RAID` (`320 HP` scaling) | Raid HUD & seat nameplates render cleanly in full HD | `12_mp_1920x1080_coop_raid.png` |
| **15** | King of the Table Ultrawide (`3440×1440`) | Host `GAME_MODE_KING`, assign crown to Seat 1 | Crown mesh clearly visible on Seat 1; ultrawide seat nameplates & HUD margins clean | `13_mp_3440x1440_king_ultrawide.png` |
