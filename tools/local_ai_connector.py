#!/usr/bin/env python3
"""Unified local AI connector for Gemma 4 12B (Ollama) and Wan 2.2 TI2V 5B (Diffusers).

Usage:
  python tools/local_ai_connector.py status
  python tools/local_ai_connector.py gemma "Your prompt" [--image path.png] [--system "..."]
  python tools/local_ai_connector.py wan-t2v "Your video prompt" --out out.mp4
  python tools/local_ai_connector.py wan-i2v "Your video prompt" --image first_frame.png --out out.mp4
"""

from __future__ import annotations

import argparse
import base64
import json
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

OLLAMA_URL = "http://localhost:11434"
DEFAULT_GEMMA_MODEL = "gemma4:12b"
WAN_MODEL_DIR = Path(r"D:\ai_models\Wan2.2-TI2V-5B-Diffusers")


def _ollama_request(endpoint: str, payload: dict | None = None, timeout: int = 180) -> dict:
    url = f"{OLLAMA_URL}{endpoint}"
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if payload is not None else {}
    req = urllib.request.Request(url, data=data, headers=headers, method="POST" if data else "GET")
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def ensure_ollama_running() -> list[str]:
    try:
        tags = _ollama_request("/api/tags", timeout=5)
        return [m["name"] for m in tags.get("models", [])]
    except Exception:
        subprocess.Popen(["ollama", "serve"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(15):
            time.sleep(1.0)
            try:
                tags = _ollama_request("/api/tags", timeout=3)
                return [m["name"] for m in tags.get("models", [])]
            except Exception:
                continue
        raise RuntimeError("Could not connect to Ollama on http://localhost:11434")


def cmd_status() -> int:
    models = ensure_ollama_running()
    gemma_ok = any("gemma4:12b" in m for m in models)
    wan_idx = (WAN_MODEL_DIR / "model_index.json").exists()
    wan_bytes = sum(f.stat().st_size for f in WAN_MODEL_DIR.rglob("*") if f.is_file()) if WAN_MODEL_DIR.exists() else 0
    wan_gb = wan_bytes / (1024 ** 3)
    print(json.dumps({
        "ollama_models": models,
        "gemma4_12b_ready": gemma_ok,
        "wan22_dir": str(WAN_MODEL_DIR),
        "wan22_index_exists": wan_idx,
        "wan22_downloaded_gb": round(wan_gb, 2),
    }, indent=2, ensure_ascii=False))
    return 0


def cmd_gemma(prompt: str, model: str, system: str | None, image_path: str | None) -> int:
    ensure_ollama_running()
    payload: dict = {"model": model, "prompt": prompt, "stream": False}
    if system:
        payload["system"] = system
    if image_path:
        img_bytes = Path(image_path).read_bytes()
        payload["images"] = [base64.b64encode(img_bytes).decode("ascii")]
    res = _ollama_request("/api/generate", payload, timeout=300)
    print(res.get("response", "").strip())
    return 0


def _unload_ollama_models() -> None:
    """Free GPU VRAM and RAM held by Ollama models before loading Wan 2.2."""
    try:
        ps = _ollama_request("/api/ps", timeout=3)
        for m in ps.get("models", []):
            name = m.get("name")
            if name:
                subprocess.run(["ollama", "stop", name], capture_output=True, timeout=10)
                _ollama_request("/api/generate", {"model": name, "prompt": "", "keep_alive": 0}, timeout=10)
    except Exception:
        pass


def _encode_wan_prompts_two_stage(prompt: str, negative_prompt: str, max_seq_len: int = 512):
    """Encode Wan 2.2 prompts with UMT5-XXL (4-bit on GPU when available) and immediately free VRAM/RAM."""
    import gc
    import torch
    from transformers import AutoTokenizer, BitsAndBytesConfig, UMT5EncoderModel

    t0 = time.time()
    _unload_ollama_models()
    tokenizer = AutoTokenizer.from_pretrained(str(WAN_MODEL_DIR / "tokenizer"))
    use_gpu_4bit = torch.cuda.is_available()
    if use_gpu_4bit:
        print("[Wan 2.2] Stage 1: loading 4-bit UMT5-XXL on GPU...", flush=True)
        bnb = BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4", bnb_4bit_compute_dtype=torch.bfloat16)
        text_encoder = UMT5EncoderModel.from_pretrained(
            str(WAN_MODEL_DIR / "text_encoder"),
            quantization_config=bnb,
            torch_dtype=torch.bfloat16,
            device_map={"": 0},
            low_cpu_mem_usage=True,
        )
    else:
        print("[Wan 2.2] Stage 1: loading float32 UMT5-XXL on CPU...", flush=True)
        text_encoder = UMT5EncoderModel.from_pretrained(
            str(WAN_MODEL_DIR / "text_encoder"),
            torch_dtype=torch.float32,
            low_cpu_mem_usage=True,
        )
    text_encoder.eval()
    dev = next(text_encoder.parameters()).device

    def _encode_one(txt: str) -> torch.Tensor:
        inputs = tokenizer(
            txt,
            padding="max_length",
            max_length=max_seq_len,
            truncation=True,
            add_special_tokens=True,
            return_attention_mask=True,
            return_tensors="pt",
        )
        with torch.no_grad():
            embeds = text_encoder(inputs.input_ids.to(dev), inputs.attention_mask.to(dev)).last_hidden_state
        seq_len = int(inputs.attention_mask.sum().item())
        trimmed = embeds[0, :seq_len].to("cpu", dtype=torch.bfloat16)
        if seq_len < max_seq_len:
            pad = trimmed.new_zeros((max_seq_len - seq_len, trimmed.shape[-1]))
            trimmed = torch.cat([trimmed, pad], dim=0)
        return trimmed.unsqueeze(0)

    pos_embeds = _encode_one(prompt)
    neg_embeds = _encode_one(negative_prompt)
    del text_encoder, tokenizer
    gc.collect()
    if torch.cuda.is_available():
        torch.cuda.empty_cache()
    print(f"[Wan 2.2] Stage 1 done in {time.time() - t0:.1f}s", flush=True)
    return pos_embeds, neg_embeds


def _load_wan_pipeline(is_i2v: bool):
    import torch
    from diffusers import WanImageToVideoPipeline, WanPipeline, WanTransformer3DModel

    if not (WAN_MODEL_DIR / "model_index.json").exists():
        raise FileNotFoundError(f"Wan 2.2 model not ready yet at {WAN_MODEL_DIR}")

    _unload_ollama_models()
    cls = WanImageToVideoPipeline if is_i2v else WanPipeline

    use_4bit = False
    transformer = None
    try:
        from diffusers import BitsAndBytesConfig as DiffusersBnBConfig

        bnb_cfg = DiffusersBnBConfig(
            load_in_4bit=True,
            bnb_4bit_quant_type="nf4",
            bnb_4bit_compute_dtype=torch.bfloat16,
        )
        transformer = WanTransformer3DModel.from_pretrained(
            str(WAN_MODEL_DIR / "transformer"),
            quantization_config=bnb_cfg,
            torch_dtype=torch.bfloat16,
            low_cpu_mem_usage=True,
        )
        use_4bit = True
        print("[Wan 2.2] Loaded 4-bit NF4 transformer (~3.2 GB VRAM)", flush=True)
    except Exception as exc:
        print(f"[Wan 2.2] 4-bit unavailable ({exc}), falling back to BF16 sequential offload", flush=True)

    pipe_kwargs: dict = {
        "text_encoder": None,
        "tokenizer": None,
        "torch_dtype": torch.bfloat16,
        "low_cpu_mem_usage": True,
    }
    if transformer is not None:
        pipe_kwargs["transformer"] = transformer

    pipe = cls.from_pretrained(str(WAN_MODEL_DIR), **pipe_kwargs)
    if use_4bit:
        pipe.enable_model_cpu_offload()
    else:
        pipe.enable_sequential_cpu_offload()
    if hasattr(pipe, "vae"):
        if hasattr(pipe.vae, "enable_tiling"):
            pipe.vae.enable_tiling()
        if hasattr(pipe.vae, "enable_slicing"):
            pipe.vae.enable_slicing()
    return pipe


def cmd_wan(
    prompt: str,
    out_path: str,
    image_path: str | None,
    frames: int,
    width: int,
    height: int,
    steps: int,
    guidance: float,
    fps: int,
) -> int:
    from diffusers.utils import export_to_video, load_image

    neg = "blurry, distorted, low quality, artifacts, watermark, text"
    pos_embeds, neg_embeds = _encode_wan_prompts_two_stage(prompt, neg)
    pipe = _load_wan_pipeline(is_i2v=bool(image_path))
    def _on_step(_pipe, step_idx, _t, cb_kwargs):
        print(f"  [Wan 2.2] Step {step_idx + 1}/{steps} done", flush=True)
        return cb_kwargs

    kwargs: dict = {
        "prompt_embeds": pos_embeds,
        "negative_prompt_embeds": neg_embeds,
        "num_frames": frames,
        "num_inference_steps": steps,
        "guidance_scale": guidance,
        "callback_on_step_end": _on_step,
    }
    if image_path:
        kwargs["image"] = load_image(image_path).resize((width, height))
    else:
        kwargs["width"] = width
        kwargs["height"] = height

    output = pipe(**kwargs).frames[0]
    Path(out_path).parent.mkdir(parents=True, exist_ok=True)
    export_to_video(output, out_path, fps=fps)
    print(f"WAN22_VIDEO_SAVED: {out_path}")
    return 0


def cmd_ram_check(min_free_gb: float = 21.0) -> int:
    """Check free physical RAM and list top RAM-consuming processes for user approval."""
    ps_cmd = (
        "$os = Get-CimInstance Win32_OperatingSystem; "
        "$free = [math]::Round($os.FreePhysicalMemory/1MB, 2); "
        "$tot = [math]::Round($os.TotalVisibleMemorySize/1MB, 2); "
        "$top = Get-Process | Group-Object ProcessName | ForEach-Object { "
        "[PSCustomObject]@{ Name=$_.Name; Count=$_.Count; RAM_MB=[math]::Round(($_.Group | Measure-Object WorkingSet64 -Sum).Sum/1MB, 0) } "
        "} | Sort-Object RAM_MB -Descending | Select-Object -First 12; "
        "@{ total_gb=$tot; free_gb=$free; top=$top } | ConvertTo-Json -Depth 3"
    )
    out = subprocess.check_output(["powershell", "-NoProfile", "-Command", ps_cmd], text=True)
    data = json.loads(out)
    data["enough_for_wan22"] = float(data.get("free_gb", 0.0)) >= min_free_gb
    data["min_required_gb"] = min_free_gb
    print(json.dumps(data, indent=2, ensure_ascii=False))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Local AI Connector (Gemma 4 12B + Wan 2.2)")
    sub = ap.add_subparsers(dest="cmd", required=True)

    sub.add_parser("status")
    rc = sub.add_parser("ram-check")
    rc.add_argument("--min-gb", type=float, default=21.0)

    gp = sub.add_parser("gemma")
    gp.add_argument("prompt")
    gp.add_argument("--model", default=DEFAULT_GEMMA_MODEL)
    gp.add_argument("--system", default=None)
    gp.add_argument("--image", default=None)

    for name in ("wan-t2v", "wan-i2v"):
        wp = sub.add_parser(name)
        wp.add_argument("prompt")
        wp.add_argument("--out", required=True)
        wp.add_argument("--image", default=None, required=(name == "wan-i2v"))
        wp.add_argument("--frames", type=int, default=49)
        wp.add_argument("--width", type=int, default=832)
        wp.add_argument("--height", type=int, default=480)
        wp.add_argument("--steps", type=int, default=30)
        wp.add_argument("--guidance", type=float, default=5.0)
        wp.add_argument("--fps", type=int, default=16)

    args = ap.parse_args()
    if args.cmd == "status":
        return cmd_status()
    if args.cmd == "ram-check":
        return cmd_ram_check(args.min_gb)
    if args.cmd == "gemma":
        return cmd_gemma(args.prompt, args.model, args.system, args.image)
    return cmd_wan(
        args.prompt,
        args.out,
        getattr(args, "image", None),
        args.frames,
        args.width,
        args.height,
        args.steps,
        args.guidance,
        args.fps,
    )


if __name__ == "__main__":
    raise SystemExit(main())
