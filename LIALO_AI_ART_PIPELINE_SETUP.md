# LIALO Art Pipeline — Setup (2026-12-07)

## 1. STATUS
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
