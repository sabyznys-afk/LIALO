# LIALO — Reels Studio Style Sheet

> Stav: **Výchozí LIALO šablona — čeká na kalibraci z 2–3 referenčních videí** (`[PENDING]`).
> Až nahraješ 2–3 virální reels do `Reels Studio/style reference/`, spustí se `analyze-refs` a tato šablona + pravidlo `.agents/rules/reels-studio.md` se automaticky doplní podle reálných střihů, tempa, animací a zvuku.

---

## 1. Formát a bezpečné zóny (9:16 Vertical)
- **Rozlišení:** `1080×1920` (9:16), `30 fps` (nebo `60 fps` pro rychlé gameplay záběry), MP4 (`H.264`, `yuv420p`, audio `AAC 48 kHz`).
- **TikTok / Reels / Shorts Safe Zones:**
  - Nahoře: `>= 150 px` volno (uživatelské lišty / stavový řádek).
  - Dole: `>= 290 px` volno (popis videa, audio tag, progress bar).
  - Vpravo: `>= 140 px` volno (lajk, komentář, sdílení).
  - Hlavní titulky a klíčové karty držet v bezpečném středu (`y: 340–1520 px`).

## 2. Three Core Pillars (podle @reelsuniai workflow)
- **Transitions:** Rychlé střihy na beat / důraznou slabiku; mezi scénami krátký ink/gold whip-fade (`0.12–0.20 s`), žádné pomalé generické přechody.
  - *Kalibrace z referencí:* `[PENDING — avg shot duration & cut rhythm]`
- **Animations:** Word-by-word pop-in titulky synchronizované z Whisper `word_timestamps` (`scale 0.88 -> 1.04 -> 1.0`, `0.10–0.16 s`), zvýraznění klíčových slov zlatě (`#FFE076`), jemný Ken Burns / zoom na záběrech ze hry.
  - *Kalibrace z referencí:* `[PENDING — hook visual & motion curve]`
- **Sound:** Čistý voiceover (`Edge TTS` nebo vlastní nahraný hlas) jako hlavní stopa, jemné whoosh / paper-flip / card-slam SFX z `assets/audio/`, podkres tichá LIALO hudba (`bgm_*`) s duckingem pod hlasem. Cílová hlasitost: `-14 LUFS`, True Peak `<= -1.0 dBTP`.
  - *Kalibrace z referencí:* `[PENDING — loudness & SFX density]`

## 3. LIALO Visual Identity (Woodcut Renaissance)
- **Ink / obrys:** `#120D08`
- **Tmavý ořech (panely):** `#17110C`
- **Pergamen (text / karty):** `#F0E4CB`
- **Antické zlato (akcent):** `#D6A84C` / `#FFE076`
- **Karmínová (CTA / důraz):** `#A82828`
- **Písma:**
  - Nadpisy / hooky: `assets/fonts/LialoDisplay.ttf` (Cinzel-style)
  - Tělo / titulky: `assets/fonts/LialoBody.ttf` (čitelné s tmavým obrysem `text-shadow` / `paint-order: stroke fill`), případně čistý sans-serif (`Inter`) pro maximální mobilní čitelnost.
