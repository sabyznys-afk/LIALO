# LIALO — Reusable Black & White Motion-Comics Production Pipeline

> **Purpose:** Standard operating pipeline derived from Chapter 1 (*Global Opening + Prehistory Ukraine + Ancient Egypt + Imperial Rome*) for rapid, consistent expansion to:  
> **Vikings** (`vikings`) → **Inca** (`inca`) → **Samurai** (`samurai`) → **Maori / Pacific** (`pacific`) → **Industrial England** (`england_industrial`) → **Prohibition 1929** (`prohibicia`) → **Japan 1945** (`japan_1945`) → **America 2027** (`usa_2027`).

---

## 1. Core Principles

1. **Pure Black & White Visual Identity:** Black ink linework on white/off-white rag paper (`R == G == B`), woodcut/copperplate cross-hatching, strong silhouettes, cinematic 16:9 widescreen framing. No sepia, no gold tint, no pseudo-text, no watermarks.
2. **Selective Motion Over Full Video:** Keep illustrations static and crisp; animate only **1–3 natural elements per panel** (fire, smoke, snow, aurora, marching silhouettes, galloping horses, banners, water ripples, temporal motes) plus gentle camera zoom/pan.
3. **Reuse Existing Infrastructure:** Always use `LialoStoryData` (`CINEMATIC_16_9`, `monochrome: true`), `ComicCutscenePlayer`, `LialoI18n`, and `tools/build_bw_motion_comic_layers.py`. Never invent a parallel player.
4. **Era Guardians Rule:** Historical bosses guard their era's anomaly/Seal rather than abusing it as cartoon villains.

---

## 2. Step-by-Step Era Production Recipe

### Step 1 — Audit & Backup (Phase A)
- Inspect existing maps, 2.5D character sheets (`assets/characters/25d/`, `assets/story/sheets/`), and any legacy `COMIC_*` folders.
- Back up any replaced color comic folder under `art_src/backup_story_comics_color/<SCENE_ID>/`.
- Create `assets/story/source/<SCENE_ID>/` (protected by `assets/story/source/.gdignore`).

### Step 2 — Gold Standard Anchor (Phase B)
- Generate **1–2 anchor images** per era using Krea Native Browser → **Nano Banana 3** with **Unlimited** active (`16:9`, `2K`, `PNG`, `Batch size = 1`).
- Stage any existing character/map PNG reference via `+ → Upload` to preserve likeness and geography.
- Verify strict grayscale fidelity, zero pseudo-text, and authentic historical attire/architecture via visual inspection (`read_file`) before scaling.

### Step 3 — Panel Generation (Phase C)
- Typical era scope: **6–8 panels** for `<ERA>_INTRO` + **2 panels** for `<ERA>_WIN` (transition hook to next era).
- Generate each panel individually, reusing the anchor image as style/character reference.
- Log exact prompt, reference path, model, and saved filename in `assets/story/source/generation_manifest.json`.

### Step 4 — Deterministic Monochrome Layer Processing (Phase D)
Run `tools/build_bw_motion_comic_layers.py`:
```powershell
python tools/build_bw_motion_comic_layers.py --manifest assets/story/ch1_bw_layer_build_manifest.json
python tools/build_bw_motion_comic_layers.py --verify-dir assets/story/comics
```
Output per panel (`1600×900` 16:9):
- `p<N>_composite.png` — QA composite preview
- `p<N>_L0_bg.png` — strict grayscale background (`R == G == B`)
- `p<N>_L1_mid.png` — feathered parallax midground cutout (RGBA)
- `p<N>_L2_fx.png` — monochrome atmospheric overlay (`snow`, `aurora`, `bw_smoke`, `bw_sand`, `bw_sparks`, `temporal_particles`, `rain`)
- `p<N>_L3_fg.png` — ink framing vignette (RGBA)
- `p<N>_emissive.png` — additive white-ink highlight mask

### Step 5 — Selective Animation Overlays (Phase E)
Reuse the 10 seamless looping overlay packs in `assets/story/animations/`:
`fire_flicker`, `smoke_rise`, `mammoth_walk_silhouette`, `horses_gallop_distant`, `banner_wave`, `aurora_veil`, `temporal_motes`, `carving_spark`, `nile_shimmer`, `legion_march_distant`.
Add new era-specific silhouettes (e.g., `longship_sail`, `sakura_drift`, `steam_puff`) directly into `generate_all_animations()` in `tools/build_bw_motion_comic_layers.py`.

### Step 6 — Voiceover, Subtitles & 10-Locale i18n (Phase F)
- Author EN master script + CS translation with delivery, SFX timing, and music cue.
- Add to `assets/story/ch1_voiceover_manifest.json` (or era manifest).
- Place licensed/recorded VO audio drops at `res://assets/audio/vo/<SCENE_ID>_p<N>_<lang>.ogg` — `ComicCutscenePlayer` picks them up automatically.
- Extract & verify all 10 locales:
  ```powershell
  python tools/extract_i18n.py
  python tools/verify_i18n.py --require-all-10
  ```

### Step 7 — Godot Registration & Legacy ID Safety (Phase G)
- Register scene in `scripts/campaign/campaign_story_data.gd` (`COMIC_ORDER`, `COMIC_SCENES`, `CAMPAIGN_INTRO_COMICS`, `CAMPAIGN_WIN_COMICS`).
- Do **not** rename existing IDs (`COMIC_ERA1_*` through `COMIC_ERA5_*`) to preserve old save `seen_comics` compatibility.
- Add new era ID to `CampaignNarrativeDirector.ERA_ARC_BEATS` and `StoryLoreDevTool.ERA_TITLES`.

### Step 8 — Automated & GPU Visual QA (Phase H)
1. Headless:
   - `tools/verify_story_comics.gd`
   - `tools/verify_cinematic_system.gd`
   - `tools/verify_campaign_hud_and_narrative.gd`
   - `tools/verify_save_migration.gd`
2. OpenGL 3.3 GPU captures at `1366×768` and `1920×1080` via `tools/capture_ch1_comics_gpu.gd`.
3. Visually inspect rendered screenshots via `read_file` and regenerate HTML review gallery.
4. Confirm Reduced Motion freezes camera zoom/pan, weather particles, and overlay loops cleanly on frame 0.
