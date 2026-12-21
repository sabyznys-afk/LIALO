---
trigger: model_decision
description: "Apply when creating, analyzing, editing, or rendering LIALO short-form videos (TikTok, Instagram Reels, YouTube Shorts) or working inside Reels Studio."
---

# Reels Studio Rules (LIALO VIDEO ENGINE · V4)

## Folder Layout (`Reels Studio/`)
- `Reels Studio/.gdignore` MUST remain so Godot never imports videos, audio, or `.venv/`.
- `Reels Studio/raw videos/` — raw gameplay recordings and user voiceover audio.
- `Reels Studio/style reference/` — 2–3 viral reference reels to calibrate transitions, animations, pacing, and sound.
- `Reels Studio/export/` — final ready-to-upload MP4 files (`1080×1920`, 9:16).
- `Reels Studio/projects/<slug>/` — per-video HyperFrames HTML/CSS/JS composition, audio, and `transcript.json`.
- `Reels Studio/STYLE_SHEET.md` — single source of truth for transitions, animations, sound, typography, and safe zones.

## Exact Windows Tooling Commands
- Helper CLI (uses dedicated Python 3.11 venv with CPU PyTorch, `openai-whisper`, and `edge-tts`):
  - `& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" doctor`
  - `& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" voices --lang cs`
  - `& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" tts --text "..." --voice cs-CZ-AntoninNeural --out "Reels Studio\projects\<slug>\narration.mp3"`
  - `& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" transcribe --input "Reels Studio\projects\<slug>\narration.mp3" --out-dir "Reels Studio\projects\<slug>"`
  - `& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" analyze-refs`
- Global CLI tools: `hyperframes`, `ffmpeg`, `ffprobe` (WinGet `Gyan.FFmpeg`).
- If `ffmpeg`/`ffprobe` are missing from an older shell's `PATH`, prepend `%LOCALAPPDATA%\Microsoft\WinGet\Links` or let `reels_studio.py` auto-locate them.

## Production Workflow
1. **Calibrate style (first time or when new refs arrive):** Run `analyze-refs` on `Reels Studio/style reference/`, inspect the generated contact sheets (`Reels Studio/work/ref_analysis/*_contact_sheet.png`) via `read_file`, update `Reels Studio/STYLE_SHEET.md` (Transitions / Animations / Sound / pacing), and sync key rules here.
2. **Audio & timing:** Use the user's audio from `raw videos/` OR generate narration with `tts` (`edge-tts`). Always run `transcribe` (`whisper` `word_timestamps=True`) to get exact per-word timings for word-by-word pop-in captions.
3. **Composition & render:** Build a 9:16 (`1080×1920`, 30 fps) HTML/CSS/GSAP composition in `Reels Studio/projects/<slug>/` using `STYLE_SHEET.md` safe zones and LIALO Woodcut Renaissance palette (`#120D08`, `#17110C`, `#F0E4CB`, `#D6A84C`, `#FFE076`). Render to `Reels Studio/export/<slug>.mp4` with `hyperframes render`.
4. **Mandatory verification:** Confirm `ffprobe` reports `1080×1920`, video + audio streams, and expected duration; extract sample frame PNGs with `ffmpeg` and visually inspect them via `read_file` before reporting ready.
5. **Audio target:** `-14 LUFS`, True Peak `<= -1.0 dBTP`. Never commit `.venv/`, raw videos, or rendered MP4s to Git.
