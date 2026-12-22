# LIALO — Reels Studio (VIDEO ENGINE · V4)

Lokální studio pro tvorbu animovaných short-form videí (TikTok, Instagram Reels, YouTube Shorts) přímo v Google Antigravity, postavené podle workflow `@reelsuniai`.

## Struktura složek
- `raw videos/` — sem nahraj hrubé screen recordingy ze hry, klipy nebo vlastní audio nahrávky (`audio.mp3` / `.wav`).
- `style reference/` — sem vlož **2–3 virální videa**, ze kterých máme vyčíst styl (tempo střihů, animace titulků, zvuk).
- `export/` — finální vyrenderovaná `.mp4` videa připravená k nahrání na sítě.
- `projects/` — pracovní HTML/HyperFrames kompozice pro jednotlivá videa.
- `scripts/reels_studio.py` — pomocný CLI skript (`doctor`, `voices`, `tts`, `transcribe`, `analyze-refs`).
- `.venv/` — izolované Python 3.11 prostředí pro `openai-whisper` a `edge-tts` (mimo Git).
- `.gdignore` — brání Godotu skenovat tuto složku jako herní assety.

## Nainstalované nástroje (zdarma)
1. **HyperFrames** — HTML/CSS/GSAP animace a render do MP4 (`hyperframes`)
2. **FFmpeg & FFprobe** — střih, detekce scén, hlasitost EBU R128, kódování (`ffmpeg`, `ffprobe`)
3. **Whisper** — přepis audia s časovými značkami po jednotlivých slovech (`Reels Studio\.venv\Scripts\python.exe`)
4. **Edge TTS** — generování přirozeného hlasu (CZ/EN i další jazyky) (`edge-tts`)

## Rychlý start pro zítřejší první video
1. Hoď klipy / audio do `Reels Studio/raw videos/`.
2. Hoď 2–3 referenční reels do `Reels Studio/style reference/`.
3. Napiš mi jen **1 prompt**, např.:
   > „Analyzuj reference v `Reels Studio/style reference/`, aktualizuj `STYLE_SHEET.md` i pravidlo `.agents/rules/reels-studio.md` a z `raw videos/` udělej 9:16 reel (jazyk CZ/EN, bez/s Edge TTS).“

## Užitečné příkazy
```powershell
# Kontrola všech nástrojů
& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" doctor

# Výpis českých nebo anglických hlasů
& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" voices --lang cs

# Analýza referenčních videí
& "Reels Studio\.venv\Scripts\python.exe" "Reels Studio\scripts\reels_studio.py" analyze-refs
```
