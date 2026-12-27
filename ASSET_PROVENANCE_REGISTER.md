# LIALO — Asset Provenance & Secrets Register (`release/v0.5.0-rc`)

**Baseline SHA:** `ef255ea094ab0b345efd5449eb02efbba21e6c28` (`origin/main`)  
**Audit Date:** 2026-12-27  
**Policy:** Unknown provenance is NEVER reported as cleared. Every shipped asset domain requires documented commercial-use rights before public Steam demo distribution (Phase 9 / Phase 11).

---

## 1. Secrets, Credentials & Private-Data Audit

| Check | Command / Scope | Result |
| :--- | :--- | :--- |
| Automated secret scan | `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | **PASS** — exit `0`, **`0` leaked credentials** across git-tracked text files |
| Runtime email/PII scan | Regex scan across `scripts/`, `scenes/` | **PASS** — `0` email addresses found |
| Sensitive filename audit | All `4,705` tracked paths matching `.env`, `.pem`, `.key`, `credential`, `secret`, `token`, `ledger.jsonl`, `assets_raw_human` | **PASS** — `4` benign hits only: `assets/models/vfx/scoring_tokens_pack.glb`, `tools/blender_vfx/previews/preview_tokens.png`, `tools/ai_toolchain/setup/.env.example`, `tools/art_generation/.env.example` |
| `.gitignore` protection | Verified rules | Blocks `.env`, `.env.*` (except `!.env.example`), `tools/art_generation/ledger.jsonl`, `assets_raw_human/`, `build/`, `*.zip`, `social_output/`, `screenshots/`, `Reels Studio/.venv/`, `Reels Studio/work/`, raw/export video media |

---

## 2. Existing License & Provenance Files on `main`

| File | Contents Observed |
| :--- | :--- |
| `LEGAL_NOTICE.md` | Claims © 2026 Fujira Studios copyright on original code/shaders; flags **Suno AI Free vs Pro/Premier** commercial requirement; flags Steamworks **AI Content Disclosure** requirement; notes Godot `4.7.2` MIT license & `OFL-1.1` fonts |
| `assets/fonts/CINZEL_OFL.txt` | **SIL Open Font License 1.1** (`Cinzel`, 2020 The Cinzel Project Authors) |
| `assets/fonts/fallbacks/OFL.txt` | **SIL Open Font License 1.1** (Noto fallback fonts) |
| `assets/_generated/manifest.jsonl` | `3` entries only (`caesar_portrait_v001`, `theodoric_tavern_door_v001`, `brass_lantern_v001`) via local ComfyUI `DreamShaperXL_Lightning.safetensors`, all marked `"review": "UNREVIEWED"` (in `assets/_generated/`, excluded from export) |
| `docs/art_review/metadata/asset_manifest.json` | SHA-256 hashes + Pillow/NumPy pipeline notes for `4` hand-drawn suit candidates referencing gitignored `assets_raw_human/suits/*_raw.jpg` (`AWAITING_OWNER_REVIEW`) |

---

## 3. Domain-by-Domain Asset Provenance Register

| Asset Domain | Path / Count | Observed Evidence on `main` | Distribution Status | Required Action Before Phase 9 / 11 |
| :--- | :--- | :--- | :---: | :--- |
| **Game Source Code & Shaders** | `scripts/` (`106` `.gd`), `shaders/` (`71` `.gdshader`), `scenes/` (`3`) | Original Fujira Studios code (`LEGAL_NOTICE.md`) | **VERIFIED** | Include copyright notice in credits |
| **Godot Engine `4.7.2` Runtime** | Export template `4.7.2.stable` | MIT License (`LEGAL_NOTICE.md`) | **VERIFIED** | Bundle Godot MIT license text / credits notice |
| **Fonts (Display / Body / CJK / Symbols)** | `assets/fonts/` (`9` TTF/OTF) | `CINZEL_OFL.txt`, `fallbacks/OFL.txt` (`OFL-1.1`). *Confirm exact upstream mapping for `LialoDisplay.ttf`, `LialoBody.ttf`, `LialoCampaignTitle.ttf`.* | **NEEDS_CONFIRMATION** | Verify license metadata inside all 3 renamed TTFs (`Lialo*.ttf`) and include copyright headers in build per OFL-1.1 §2 |
| **Audio — BGM (`11` MP3)** | `assets/audio/bgm_*.mp3` | `LEGAL_NOTICE.md` references Suno AI; **no per-track tier/receipt manifest** proving Suno Pro/Premier vs Free | **NEEDS_CONFIRMATION** | Attach subscription receipts / per-track provenance in Phase 5 (`AUDIO_ASSET_LICENSE_REGISTER.md`); confirm status for 4 missing tracks |
| **Audio — Ambience (`2` WAV) & SFX (`135` files)** | `assets/audio/amb_*.wav`, `sfx_*` | No per-file generator/license manifest on `main` | **UNKNOWN** | Complete per-file or batch source register in Phase 5 (Suno/ElevenLabs/Freesound/recorded) |
| **Card Faces & Backs (`53` images)** | `assets/cards/` | No per-file manifest on `main`; `LEGAL_NOTICE.md` mentions generative AI concept textures | **UNKNOWN** | Document tool/model/edits & prepare Steamworks AI Disclosure text |
| **2.5D Character Rigs (`46` + `116` PNGs)** | `assets/characters/25d/`, `25d_multi/` (`29` dirs) | No per-character provenance manifest on `main` | **UNKNOWN** | Confirm generator/artist + commercial rights & hand-edit status |
| **3D Option C Character Models (`4` GLBs)** | `assets/characters_renaissance/models/` | Procedural/Blender Python scripts (`tools/character_renaissance/`) exist in repo/PR #7 | **NEEDS_CONFIRMATION** | Verify texture inputs and confirm original authorship |
| **3D GLB Models & Env Kits (`253` GLBs)** | `assets/models/` | Mix of Blender procedural scripts & possibly generated/external assets; no unified manifest | **UNKNOWN** | Audit `assets/models/` sources before Steam page launch |
| **Maps, Terrain & Globe Cartography** | `assets/maps/`, `assets/map/` (`planet_lod_manifest.json`) | `PROJECT_CONTEXT.md` cites Natural Earth 50m (public domain) + woodcut textures; **no citation file on `main`** | **NEEDS_CONFIRMATION** | Add Natural Earth credit + document texture generation tool |
| **Motion-Comic Plates (`342` images)** | `assets/story/` | No per-plate provenance manifest on `main` | **UNKNOWN** | Document source tool / edits; verify zero IP/watermark issues |
| **UI Icons, Suit Candidates & Relics** | `assets/ui/`, `assets/relics/`, `docs/art_review/assets/suits/` | Hand-drawn suit sketches referenced in `docs/art_review/metadata/asset_manifest.json` (`assets_raw_human/`) without written artist release | **NEEDS_CONFIRMATION** | Obtain written contributor/artist ownership or license note before promoting PR #6 suits |
| **Intro Video (`1` `.ogv`)** | `assets/video/` | No provenance file on `main` | **UNKNOWN** | Record creation method & commercial rights |
| **Generated Staging Assets** | `assets/_generated/` (`13` files, `manifest.jsonl`) | Excluded from export (`export_presets.cfg`), all `UNREVIEWED` | **EXCLUDED** | Keep excluded from builds |
| **Archived Assets** | `assets/_archive/` (`14` files) | `.gdignore` + excluded from export | **EXCLUDED** | Keep excluded from builds |
| **Reels Studio / Press Kit Audio** | `Reels Studio/`, `docs/press_kit/audio/` | Excluded from game export (`docs/*`, `.gdignore`) | **EXCLUDED** | Still check BGM rights before publishing marketing clips |

---

## 4. Open Provenance Gates Before Public Steam Demo

1. **Audio Commercial Rights (P0 for release):** Confirm active **Suno Pro/Premier** (or other commercial-safe license) for every shipped `bgm_*`, `amb_*`, and `sfx_*` file — and confirm rights for the 4 missing tracks before commissioning/generating them in Phase 5.
2. **Font Attribution (P1):** Verify embedded copyright notices in `LialoDisplay.ttf`, `LialoBody.ttf`, `LialoCampaignTitle.ttf` and package `OFL.txt` / `CINZEL_OFL.txt` + Godot MIT notice alongside the release build.
3. **Human Artist Release (P1 if PR #6 suits are used):** Record explicit authorship/license sign-off for the 4 hand-drawn suits from `assets_raw_human/`.
4. **Steamworks AI Content Disclosure (P0 for Steam):** Prepare accurate disclosure covering pre-generated AI audio, card/character/comic/map art, and procedural/AI-assisted assets.
