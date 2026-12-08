# LIALO Art Pipeline — Setup (2026-12-07)

## 0. UPDATE 2026-12-08: FREE LOCAL ROUTE IS LIVE (Phase A passed)
The user declined paid fal credit and chose the free local route. Installed:
- **ComfyUI v0.47.0** (portable, NVIDIA) in `D:\LialoAI\ComfyUI_windows_portable`, started with `D:\LialoAI\start_server.bat` (127.0.0.1:8188). Custom nodes: ComfyUI_IPAdapter_plus, comfyui-tooling-nodes, comfyui-inpaint-nodes.
- **Models** in `C:\LialoAI\models` (via `extra_model_paths.yaml`): DreamShaperXL_Lightning (SDXL, OpenRAIL++ licence, commercial use allowed), IP-Adapter SDXL ViT-H plus CLIP-Vision ViT-H for character references. Background removal: `rembg` isnet-general-use.
- **Krita AI Diffusion 1.53.0** plugin in `%APPDATA%\krita\pykrita` (enabled; kritarc backed up as `kritarc.bak-lialo`). In Krita, connect it to the custom server `127.0.0.1:8188`.
- **Blender 5.3.0** with `tools/art_generation/blender/render_prop.py` (procedural props with ink outlines on transparent backgrounds).
- CLI: `tools/art_generation/lialo_local.py`, with the same presets, identity specs (now all 29, references in `art_src/refs/`), manifest and validation as the cloud tool. Cost $0. Each image takes about 35–60 s on the RTX 4060 (the first run is slower while the model loads).

Phase A proof (generated, validated, imported by Godot 4/4; see `assets/_generated/gallery.html`):
| Asset | File | Size | Check |
| :--- | :--- | :--- | :--- |
| Portrait (Caesar, rig reference) | `assets/_generated/portrait/caesar_portrait_v001.png` | 1024×1317 RGB | valid; identity close, laurel missing |
| Comic panel (Theodoric, tavern door) | `assets/_generated/comic_panel/theodoric_tavern_door_v001.png` | 1024×1280 RGB | valid; face visible (the rig hides it), so raise `--ref-weight` |
| Transparent prop (lantern) | `assets/_generated/prop/brass_lantern_v001.png` | 1024×1024 RGBA | valid alpha; small baked floor shadow |
| Blender prop (lantern) | `assets/_generated/prop/brass_lantern_blender_v001.png` | 1024×1024 RGBA | valid; reads as 3D, not woodcut |

**Disk warning:** C: has 2.8 GB free and D: has 9.9 GB. Free space before large batches.

## 1. STATUS (cloud route, 2026-12-07)
- **Krita route: working.** Implemented and tested: rig → `.ora` → Krita (`krita.exe --export`) → `.ora` → exported PNGs → Godot import. The round trip was lossless on `exp_ptolemos` (alpha and all visible pixels identical); Godot loaded 4/4 exported layers.
- **Cloud route: built, blocked on billing.** The fal key authenticates, but fal answered *"User is locked. Reason: Exhausted balance."* No image has been generated and nothing was charged. Reference upload also returned 403 while the account is locked.
- **Blender 5.3.0 installed** from the official MSI (SHA-256 matches blender.org).

## 2. WHAT IS NEEDED FROM YOU
1. Top up fal credit: https://fal.ai/dashboard/billing (≈ $10 covers dozens of tests).
2. Rotate the key (it was pasted in chat): new key at https://fal.ai/dashboard/keys → replace `FAL_KEY=` in `D:\downpour-godot-art\.env`.
3. Then run the three proof assets (commands in the guide, §A); total ≈ $0.50.

## 3. PROVIDER CHOICE
| Option | Verdict |
| :--- | :--- |
| **fal.ai** (chosen) | One key reaches Gemini 3 Pro Image (`fal-ai/nano-banana-pro`, `/edit` with multiple references: best character consistency), FLUX Kontext, and background removal (`fal-ai/bria/background/remove`) for true transparency. Pay per image, outputs usable commercially (check each model's licence page before shipping). |
| OpenAI image API | Good quality and transparent PNG output; needs a separate org key/verification. Fallback if fal is unavailable. |
| Replicate | Similar catalogue; more per-model setup, no advantage here. |
| Magnific / Freepik | No integration or key found on this machine; mostly upscaling, useful later as a finishing step. |
| Local models / ComfyUI | Excluded by request. |

Estimated cost (in `config.json`, verify on fal's pricing page): $0.15 per 1K/2K image, $0.30 at 4K, +$0.02 for background removal. Monthly hard cap: **$65 (≈ €60)**.

## 4. INSTALLED / CONFIGURED
- Python packages: `fal-client 0.14.1`, `python-dotenv`, `pillow` (`tools/art_generation/requirements.txt`).
- `.env` (gitignored, verified with `git check-ignore`) holds `FAL_KEY`. The template is `tools/art_generation/.env.example`. The spend ledger and `.ora/.kra` work files are also gitignored.
- Krita: existing install `C:\Program Files\Krita (x64)`; LIALO palette `tools/art_generation/krita/lialo_palette.gpl`.
- Blender: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`.

## 5. FILES
`tools/art_generation/`: `lialo_art.py` (cloud CLI), `config.json` (models, prices, cap, style, presets), `characters/*.json` (identity specs: rim_caesar, theodoric), `krita/ora_tool.py`, `krita/lialo_palette.gpl`, `verify_import.gd`, `gallery.py`, `requirements.txt`, `.env.example`. Usage: `LIALO_AI_ART_PIPELINE_GUIDE.md`.

## 6. REMAINING
- Proof assets (portrait, comic panel, transparent prop) pending fal credit; the test gallery will be built from them with `gallery.py`.
- Only 2 character identity specs written; add one per character as they are needed.
