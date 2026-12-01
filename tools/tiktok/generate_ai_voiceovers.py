import asyncio
import json
import subprocess
from pathlib import Path
from typing import Dict, List

import edge_tts

ROOT = Path("d:/downpour-godot")
ASSET_DIR = ROOT / "social_output" / "invideo_assets"
VO_DIR = ASSET_DIR / "voiceovers"
VO_DIR.mkdir(parents=True, exist_ok=True)
FFMPEG = "C:/Users/arnos/scoop/shims/ffmpeg.exe"
FFPROBE = "C:/Users/arnos/scoop/shims/ffprobe.exe"

VIDEOS: Dict[str, Dict] = {
    "v1_uno_roguelike": {
        "voice": "en-US-AndrewMultilingualNeural",
        "fallback_voices": ["en-US-ChristopherNeural", "en-US-GuyNeural"],
        "rate": "+5%",
        "pitch": "+0Hz",
        "lines": [
            {"id": "l1", "text": "Remember Uno?", "pause_ms": 220},
            {"id": "l2", "text": "Now imagine playing it against historical legends... for your actual life.", "pause_ms": 300},
            {"id": "l3", "text": "Match suits, stack brutal Sevens to bury your rival, or strike their heart straight with an Ace.", "pause_ms": 350},
            {"id": "l4", "text": "Every card fills your golden chalice. Then you drop a Power Card.", "pause_ms": 420},
            {"id": "l5", "text": "Vampire Leech steals points right out of the chalice. Mirror Gate shatters their strike back in their face.", "pause_ms": 260},
            {"id": "l6", "text": "Upgrade your deck, collect cursed relics, and survive five eras — all the way to Al Capone.", "pause_ms": 280},
            {"id": "l7", "text": "This is LIALO. Would you survive Act One?", "pause_ms": 650},
        ],
    },
    "v2_power_cards": {
        "voice": "en-US-AndrewMultilingualNeural",
        "fallback_voices": ["en-US-ChristopherNeural", "en-US-GuyNeural"],
        "rate": "+5%",
        "pitch": "+0Hz",
        "lines": [
            {"id": "l1", "text": "Most card games give you a tiny sparkle when you play a rare card.", "pause_ms": 240},
            {"id": "l2", "text": "In my indie game, one card hijacks the entire 3D tavern.", "pause_ms": 360},
            {"id": "l3", "text": "Play Vampire Leech when you're behind — it drags fifteen points straight out of your rival's chalice.", "pause_ms": 240},
            {"id": "l4", "text": "Drop Mirror Gate right before a heavy turn, and bounce their strike back in shards of glass.", "pause_ms": 240},
            {"id": "l5", "text": "Freeze the whole room solid with Frost Blight...", "pause_ms": 200},
            {"id": "l6", "text": "...or crack open Shadow Hex to turn their own hand into a curse.", "pause_ms": 340},
            {"id": "l7", "text": "There are fifteen 3D Power Cards in LIALO. Which one goes in your deck?", "pause_ms": 650},
        ],
    },
    "v3_caesar_capone": {
        "voice": "en-US-AndrewMultilingualNeural",
        "fallback_voices": ["en-US-ChristopherNeural", "en-US-GuyNeural"],
        "rate": "+5%",
        "pitch": "+0Hz",
        "lines": [
            {"id": "l1", "text": "Wait — why are Julius Caesar, a pirate queen, and Al Capone all playing cards at the same haunted table?", "pause_ms": 300},
            {"id": "l2", "text": "Welcome to LIALO — a tavern stuck outside of time, guided by a cursed monk named Magister Theodoric.", "pause_ms": 280},
            {"id": "l3", "text": "To break the Five Seals, you battle through five hand-sculpted eras.", "pause_ms": 320},
            {"id": "l4", "text": "Pharaoh Ramesses the Second in Egypt. Julius Caesar in Rome. King Charles in Gothic Bohemia. Pirate Queen Anne Bonny.", "pause_ms": 360},
            {"id": "l5", "text": "And waiting at the final table in 1929 Chicago... Al Capone himself.", "pause_ms": 300},
            {"id": "l6", "text": "Every character, comic, and landmark is hand-inked in woodcut 3D by a two-person indie team. Who's beating you first?", "pause_ms": 650},
        ],
    },
    "v4_meme_cozy": {
        "voice": "en-US-BrianMultilingualNeural",
        "fallback_voices": ["en-US-GuyNeural", "en-US-ChristopherNeural"],
        "rate": "+4%",
        "pitch": "-2Hz",
        "lines": [
            {"id": "l1", "text": "Me telling my friends I'm making a chill, cozy little European card game...", "pause_ms": 720},
            {"id": "l2", "text": "Day two-fifteen: one card summons a giant blood chalice, sets the tavern on fire...", "pause_ms": 240},
            {"id": "l3", "text": "...and now you're fighting Al Capone for your soul.", "pause_ms": 420},
            {"id": "l4", "text": "Very cozy. Ten out of ten.", "pause_ms": 650},
        ],
    },
    "v5_meme_scope_creep": {
        "voice": "en-US-BrianMultilingualNeural",
        "fallback_voices": ["en-US-GuyNeural", "en-US-ChristopherNeural"],
        "rate": "+7%",
        "pitch": "+0Hz",
        "lines": [
            {"id": "l1", "text": "My brain at three AM: Keep the indie game small. Basic main menu. Simple 2D cards.", "pause_ms": 520},
            {"id": "l2", "text": "Also me by sunrise: let's code a hundred and nine secret card animations for the main menu.", "pause_ms": 220},
            {"id": "l3", "text": "Fifteen room-transforming 3D ultimates.", "pause_ms": 180},
            {"id": "l4", "text": "Twenty-two hand-inked comic cutscenes.", "pause_ms": 180},
            {"id": "l5", "text": "And Al Capone with a cigar.", "pause_ms": 560},
            {"id": "l6", "text": "Scope creep? Never heard of her.", "pause_ms": 650},
        ],
    },
}


def probe_duration(path: Path) -> float:
    out = subprocess.check_output(
        [
            FFPROBE,
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            str(path),
        ],
        text=True,
    ).strip()
    return float(out)


def make_silence(ms: int, out_path: Path) -> None:
    if out_path.exists() and out_path.stat().st_size > 500:
        return
    dur = max(0.05, ms / 1000.0)
    subprocess.run(
        [
            FFMPEG,
            "-y",
            "-f",
            "lavfi",
            "-i",
            "anullsrc=r=48000:cl=stereo",
            "-t",
            f"{dur:.3f}",
            "-c:a",
            "libmp3lame",
            "-b:a",
            "192k",
            str(out_path),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


async def synth_line_with_retry(text: str, voices: List[str], rate: str, pitch: str, out_raw: Path) -> None:
    last_err = None
    for attempt in range(4):
        v = voices[min(attempt, len(voices) - 1)]
        try:
            comm = edge_tts.Communicate(text, v, rate=rate, pitch=pitch)
            await asyncio.wait_for(comm.save(str(out_raw)), timeout=18.0)
            if out_raw.exists() and out_raw.stat().st_size > 1000:
                return
        except Exception as exc:
            last_err = exc
            print(f"Retry {attempt + 1} ({v}) for '{text[:28]}...': {exc}", flush=True)
            await asyncio.sleep(1.5 * (attempt + 1))
    raise RuntimeError(f"Failed TTS after retries: {last_err}")


async def synth_all() -> Dict:
    manifest: Dict = {}
    for vid_id, cfg in VIDEOS.items():
        v_dir = VO_DIR / vid_id
        v_dir.mkdir(parents=True, exist_ok=True)
        concat_parts: List[Path] = []
        line_entries: List[Dict] = []
        cursor = 0.0
        voices = [cfg["voice"]] + cfg.get("fallback_voices", [])
        for ln in cfg["lines"]:
            raw_mp3 = v_dir / f"{ln['id']}_raw.mp3"
            trim_mp3 = v_dir / f"{ln['id']}.mp3"
            if not (trim_mp3.exists() and trim_mp3.stat().st_size > 2000):
                await synth_line_with_retry(ln["text"], voices, cfg["rate"], cfg["pitch"], raw_mp3)
                subprocess.run(
                    [
                        FFMPEG,
                        "-y",
                        "-i",
                        str(raw_mp3),
                        "-af",
                        "aformat=sample_rates=48000:channel_layouts=stereo,silenceremove=start_periods=1:start_threshold=-46dB:detection=peak,areverse,silenceremove=start_periods=1:start_threshold=-46dB:detection=peak,areverse",
                        "-c:a",
                        "libmp3lame",
                        "-b:a",
                        "192k",
                        str(trim_mp3),
                    ],
                    check=True,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                await asyncio.sleep(0.55)
            dur = probe_duration(trim_mp3)
            start_s = round(cursor, 3)
            end_s = round(cursor + dur, 3)
            line_entries.append({
                "id": ln["id"],
                "text": ln["text"],
                "start": start_s,
                "end": end_s,
                "dur": round(dur, 3),
                "pause_after_s": round(ln["pause_ms"] / 1000.0, 3),
            })
            concat_parts.append(trim_mp3)
            sil_mp3 = v_dir / f"{ln['id']}_sil.mp3"
            make_silence(ln["pause_ms"], sil_mp3)
            concat_parts.append(sil_mp3)
            cursor += dur + (ln["pause_ms"] / 1000.0)

        concat_txt = v_dir / "concat.txt"
        concat_txt.write_text(
            "\n".join(f"file '{p.as_posix()}'" for p in concat_parts),
            encoding="utf-8",
        )
        full_mp3 = VO_DIR / f"{vid_id}_vo.mp3"
        subprocess.run(
            [
                FFMPEG,
                "-y",
                "-f",
                "concat",
                "-safe",
                "0",
                "-i",
                str(concat_txt),
                "-c:a",
                "libmp3lame",
                "-b:a",
                "192k",
                "-ar",
                "48000",
                str(full_mp3),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        total_dur = probe_duration(full_mp3)
        manifest[vid_id] = {
            "voiceover_path": str(full_mp3),
            "duration_s": round(total_dur, 3),
            "lines": line_entries,
        }
        print(f"OK VO {vid_id}: {total_dur:.2f}s ({len(line_entries)} lines) -> {full_mp3.name}", flush=True)

    man_path = ASSET_DIR / "voice_manifest.json"
    man_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print("Saved", man_path, flush=True)
    return manifest


if __name__ == "__main__":
    asyncio.run(synth_all())
