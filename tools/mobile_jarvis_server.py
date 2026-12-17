#!/usr/bin/env python3
"""Mobile J.A.R.V.I.S. v2.1 — Clean PWA HUD, Per-Agent Persistent Chat & Account Switcher.

Access from phone (Wi-Fi or Tailscale):
  http://<PC_IP>:8765/?pin=2026
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import socket
import subprocess
import sys
import threading
import time
import urllib.request
from collections import deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tools"))

import gemma_autonomous_agent as agent  # noqa: E402
import ram_ai_monitor as mon  # noqa: E402

PIN = os.environ.get("JARVIS_PIN", "2026")
PORT = int(os.environ.get("JARVIS_PORT", "8765"))
CHAT_LOCK = threading.Lock()
COLLECTOR = mon.Collector()
COLLECTOR.start()
HIST = {k: deque([0.0] * 40, maxlen=40) for k in ("ram", "cpu", "gpu", "vram")}
HIST_LOCK = threading.Lock()

CLAUDE_BIN = shutil.which("claude") or str(Path.home() / "AppData/Roaming/npm/claude.cmd")
AGY_ADDR = os.environ.get("ANTIGRAVITY_LS_ADDRESS", "")
AGY_CSRF = os.environ.get("ANTIGRAVITY_CSRF_TOKEN", "")
AGY_PROJ = os.environ.get("ANTIGRAVITY_PROJECT_ID", "")

AGENT_HIST_FILE = Path.home() / ".jarvis_mobile_history.json"
ACCOUNTS_FILE = Path.home() / ".jarvis_mobile_accounts.json"
CLAUDE_PROFILES = {
    "1": str(Path.home() / ".claude"),
    "2": str(Path.home() / ".claude-2"),
}


def _default_accounts() -> dict:
    return {
        "claude_active": "1",
        "claude": {
            "1": {"label": "Účet 1 (.claude)", "dir": CLAUDE_PROFILES["1"]},
            "2": {"label": "Účet 2 (.claude-2)", "dir": CLAUDE_PROFILES["2"]},
        },
        "agy_active": "1",
        "antigravity": {
            "1": {"label": "Antigravity Účet 1", "ls_address": "", "csrf_token": "", "project_id": ""},
            "2": {"label": "Antigravity Účet 2", "ls_address": "", "csrf_token": "", "project_id": ""},
            "3": {"label": "Antigravity Účet 3", "ls_address": "", "csrf_token": "", "project_id": ""},
        },
    }


def _load_accounts() -> dict:
    cfg = _default_accounts()
    if ACCOUNTS_FILE.exists():
        try:
            raw = json.loads(ACCOUNTS_FILE.read_text(encoding="utf-8"))
            if isinstance(raw, dict):
                if raw.get("claude_active") in cfg["claude"]:
                    cfg["claude_active"] = raw["claude_active"]
                if raw.get("agy_active") in cfg["antigravity"]:
                    cfg["agy_active"] = raw["agy_active"]
                for k in ("claude", "antigravity"):
                    if isinstance(raw.get(k), dict):
                        for slot, vals in raw[k].items():
                            if slot in cfg[k] and isinstance(vals, dict):
                                cfg[k][slot].update({sk: str(sv) for sk, sv in vals.items() if sk in cfg[k][slot]})
        except Exception:
            pass
    return cfg


def _save_accounts(cfg: dict) -> None:
    ACCOUNTS_FILE.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding="utf-8")


def _accounts_status() -> dict:
    cfg = _load_accounts()
    claude_list = []
    for k, info in cfg["claude"].items():
        p = Path(info["dir"])
        ready = p.exists() and (p / ".credentials.json").exists()
        claude_list.append({
            "id": k,
            "label": info["label"],
            "ready": ready,
            "status": "Připraven" if ready else "Chybí přihlášení",
        })
    agy_list = []
    env_ready = bool(AGY_ADDR and AGY_CSRF)
    for k, info in cfg["antigravity"].items():
        custom_ready = bool(info.get("ls_address") and info.get("csrf_token"))
        bridge_ready = custom_ready or env_ready
        status = "Vlastní bridge" if custom_ready else ("Bridge aktivní (env)" if env_ready else "Bez bridge")
        agy_list.append({
            "id": k,
            "label": info["label"],
            "ready": bridge_ready,
            "custom": custom_ready,
            "status": status,
        })
    return {
        "claude_active": cfg["claude_active"],
        "claude": claude_list,
        "agy_active": cfg["agy_active"],
        "antigravity": agy_list,
    }


def _load_agent_hist(ag: str) -> list[dict]:
    if ag == "gemma":
        return agent._load_chat_memory()
    if not AGENT_HIST_FILE.is_file():
        return []
    try:
        all_h = json.loads(AGENT_HIST_FILE.read_text(encoding="utf-8"))
        return list(all_h.get(ag, []))[-30:]
    except Exception:
        return []


def _append_agent_hist(ag: str, user_msg: str, assistant_msg: str) -> None:
    if ag == "gemma":
        return
    try:
        all_h = json.loads(AGENT_HIST_FILE.read_text(encoding="utf-8")) if AGENT_HIST_FILE.is_file() else {}
    except Exception:
        all_h = {}
    lst = list(all_h.get(ag, []))
    lst.append({"role": "user", "content": user_msg})
    lst.append({"role": "assistant", "content": assistant_msg})
    all_h[ag] = lst[-30:]
    AGENT_HIST_FILE.write_text(json.dumps(all_h, indent=2, ensure_ascii=False), encoding="utf-8")


def _record_hist_loop() -> None:
    while True:
        s = COLLECTOR.snapshot()
        g = s["gpu"]
        vp = 100.0 * g["vram_used_mb"] / max(1.0, g["vram_total_mb"])
        with HIST_LOCK:
            HIST["ram"].append(float(s["ram"]["used_pct"]))
            HIST["cpu"].append(float(s["cpu"]))
            HIST["gpu"].append(float(g["util"]))
            HIST["vram"].append(vp)
        time.sleep(2.0)


threading.Thread(target=_record_hist_loop, daemon=True).start()

MANIFEST_JSON = {
    "name": "J.A.R.V.I.S. // LIALO",
    "short_name": "JARVIS",
    "start_url": f"/?pin={PIN}",
    "display": "standalone",
    "background_color": "#07101a",
    "theme_color": "#07101a",
    "icons": [{"src": f"/icon.svg?pin={PIN}", "sizes": "any", "type": "image/svg+xml"}],
}

ICON_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
<rect width="128" height="128" rx="24" fill="#04070d"/>
<circle cx="64" cy="64" r="46" fill="none" stroke="#0b3a4a" stroke-width="8"/>
<circle cx="64" cy="64" r="46" fill="none" stroke="#00e5ff" stroke-width="6" stroke-dasharray="200 90"/>
<circle cx="64" cy="64" r="24" fill="none" stroke="#ffb000" stroke-width="4"/>
<circle cx="64" cy="64" r="10" fill="#00e5ff"/>
</svg>"""

HTML_PAGE = """<!doctype html>
<html lang="cs">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,viewport-fit=cover">
<meta name="theme-color" content="#07101a">
<meta name="apple-mobile-web-app-capable" content="yes">
<link rel="manifest" href="/manifest.json?pin=__PIN__">
<link rel="icon" href="/icon.svg?pin=__PIN__">
<title>J.A.R.V.I.S.</title>
<style>
:root{color-scheme:dark;--bg:#07101a;--surface:#101e2d;--surface2:#0b1723;--line:rgba(143,177,200,.16);--cyan:#62d7f4;--amber:#f3bb70;--green:#67d6a2;--red:#fb7586;--txt:#e8f0f7;--muted:#8299ac;--ease:cubic-bezier(.2,.75,.25,1)}
*,*::before,*::after{box-sizing:border-box}html{background:var(--bg)}body{position:relative;isolation:isolate;margin:0;height:100dvh;overflow:hidden;display:flex;flex-direction:column;color:var(--txt);background:radial-gradient(ellipse at 86% -10%,rgba(35,113,143,.2),transparent 43%),radial-gradient(ellipse at 8% 52%,rgba(25,64,87,.13),transparent 43%),var(--bg);font-family:"Avenir Next","Segoe UI Variable","Trebuchet MS",sans-serif;-webkit-font-smoothing:antialiased}body::before{content:"";position:fixed;z-index:-1;width:340px;height:340px;right:-170px;top:28%;border-radius:50%;pointer-events:none;background:rgba(48,151,185,.09);filter:blur(80px);animation:ambient 14s ease-in-out infinite alternate}button,input,textarea,select{font:inherit}button{-webkit-tap-highlight-color:transparent}
.topbar{position:relative;z-index:4;flex:none;min-height:68px;padding:10px 18px;display:flex;align-items:center;justify-content:space-between;gap:12px;background:rgba(8,17,27,.9);border-bottom:1px solid var(--line);backdrop-filter:blur(22px);animation:drop-in .55s var(--ease) both}.brand{display:flex;align-items:center;gap:11px}.brand-mark{width:40px;height:40px;display:grid;place-items:center;border:1px solid rgba(98,215,244,.25);border-radius:13px;color:var(--cyan);background:linear-gradient(145deg,rgba(42,115,144,.32),rgba(11,25,38,.78));animation:glow 4.5s ease-in-out infinite}.brand-mark svg{width:23px}.brand-copy{display:flex;flex-direction:column;gap:2px}.brand-copy b{font-size:13px;letter-spacing:1.6px}.brand-copy small{color:#7890a3;font-size:8px;font-weight:700;letter-spacing:1.2px}.topbar-right{display:flex;align-items:center;gap:10px}#clock{color:#a9bac9;font-size:11px;font-variant-numeric:tabular-nums}.status-pill,.live-mini{display:inline-flex;align-items:center;gap:7px;color:#a9c5d2;font-size:9px;font-weight:800;letter-spacing:.7px;text-transform:uppercase}.status-pill{padding:7px 9px;border:1px solid var(--line);border-radius:99px;background:rgba(19,42,54,.58)}.status-pill i,.live-mini i{width:6px;height:6px;border-radius:50%;background:var(--amber);animation:pulse 2.2s ease-in-out infinite}.status-pill.is-online i{background:var(--green)}.status-pill.is-offline i{background:var(--red)}
main{position:relative;z-index:1;flex:1;width:100%;max-width:900px;margin:0 auto;overflow:auto;overscroll-behavior:contain;scrollbar-width:thin;scrollbar-color:#244255 transparent;padding:22px 16px 96px;scroll-behavior:smooth}body.chat-open main{padding-bottom:176px}section{width:100%}.page-heading{display:flex;align-items:flex-end;justify-content:space-between;gap:14px;margin:3px 2px 20px;animation:rise .55s var(--ease) both}.eyebrow{margin:0 0 6px;color:var(--cyan);font-size:9px;font-weight:800;letter-spacing:1.6px;text-transform:uppercase}.page-heading h1{margin:0;font-size:clamp(25px,7vw,32px);line-height:1.08;letter-spacing:-.7px;font-weight:720}.page-subtitle{margin:7px 0 0;color:var(--muted);font-size:12px;line-height:1.45}.heading-mark{width:42px;height:42px;flex:none;display:grid;place-items:center;color:var(--cyan);border:1px solid var(--line);border-radius:14px;background:rgba(18,38,53,.72);animation:float 4s ease-in-out infinite}.heading-mark svg{width:21px}.tab-enter{animation:tab-in .42s var(--ease) both}
.card,.gbox{position:relative;overflow:hidden;border:1px solid var(--line);border-radius:17px;background:linear-gradient(145deg,rgba(20,35,51,.94),rgba(11,21,33,.96));box-shadow:0 16px 42px rgba(0,0,0,.24),inset 0 1px 0 rgba(255,255,255,.035);transition:transform .26s var(--ease),border-color .25s,box-shadow .25s}.card{margin-bottom:14px;padding:16px}.card:hover,.gbox:hover{transform:translateY(-2px);border-color:rgba(98,215,244,.28);box-shadow:0 20px 46px rgba(0,0,0,.3)}.tab-enter .card,.tab-enter .gbox{animation:rise .54s var(--ease) both}.card h3{margin:0;color:#e7f0f6;font-size:13px;font-weight:700}.card-head{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:13px}.card-head .eyebrow{margin-bottom:4px}.live-mini{font-size:8px;color:#90b4c3}.live-mini i{width:5px;height:5px;background:var(--green)}
.gauges{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin-bottom:14px}.gbox{min-width:0;min-height:135px;padding:12px 8px 10px;text-align:center}.gbox svg{position:relative;z-index:1;display:block;width:94px;max-width:100%;height:75px;margin:auto;overflow:visible}.gbox svg circle:nth-of-type(2){transform-origin:46px 42px;animation:gauge-in .8s var(--ease) both}.gbox .sub{margin-top:2px;color:var(--muted);font-size:10px;line-height:1.25}#spark{display:block;width:100%;height:96px;border:1px solid rgba(132,172,199,.08);border-radius:12px;background:linear-gradient(180deg,rgba(6,15,24,.8),rgba(8,19,29,.45))}.chart-legend{display:flex;flex-wrap:wrap;gap:12px;margin-top:11px}.legend-item{display:flex;align-items:center;gap:5px;color:var(--muted);font-size:9px}.legend-item i{width:7px;height:7px;border-radius:50%;background:var(--legend);box-shadow:0 0 9px var(--legend)}
.pills{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px;margin:0 0 13px}.pill{display:flex;align-items:center;gap:10px;min-width:0;min-height:64px;padding:10px;border:1px solid rgba(130,170,197,.12);border-radius:13px;background:rgba(6,16,25,.5);transition:transform .22s var(--ease),background .22s,border-color .22s}.pill:hover{transform:translateY(-2px);background:rgba(18,42,58,.65);border-color:rgba(92,207,240,.3)}.service-icon{width:32px;height:32px;flex:none;display:grid;place-items:center;color:var(--cyan);border:1px solid rgba(98,215,244,.16);border-radius:10px;background:rgba(50,126,151,.12)}.service-icon svg{width:16px}.pill>div:last-child{min-width:0;display:flex;flex-direction:column;gap:5px}.pill span{overflow:hidden;color:var(--muted);font-size:9px;text-overflow:ellipsis;white-space:nowrap}.pill b{display:flex;align-items:center;gap:6px;overflow:hidden;color:#cfe3ed;font-size:10px;text-overflow:ellipsis;white-space:nowrap}.pill b::before{content:"";width:5px;height:5px;flex:none;border-radius:50%;background:var(--cyan);box-shadow:0 0 7px rgba(98,215,244,.45)}
.btn-row{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px}.btn{position:relative;overflow:hidden;min-height:43px;padding:10px 12px;display:flex;align-items:center;justify-content:center;gap:8px;border:1px solid rgba(98,215,244,.24);border-radius:12px;color:var(--cyan);background:linear-gradient(145deg,rgba(35,91,112,.3),rgba(16,36,51,.68));font-size:11px;font-weight:750;cursor:pointer;transition:transform .2s var(--ease),border-color .2s,box-shadow .2s}.btn svg{width:15px;height:15px;flex:none}.btn::after{content:"";position:absolute;inset:-120% auto -120% -40%;width:28%;transform:rotate(22deg) translateX(-190%);background:linear-gradient(90deg,transparent,rgba(255,255,255,.14),transparent);transition:transform .7s}.btn:hover{transform:translateY(-2px);border-color:rgba(98,215,244,.5);box-shadow:0 8px 18px rgba(0,0,0,.18)}.btn:hover::after{transform:rotate(22deg) translateX(600%)}.btn:active{transform:scale(.97)}.btn.amber{color:var(--amber);border-color:rgba(243,187,112,.28);background:rgba(85,60,30,.24)}.btn.green{color:var(--green);border-color:rgba(103,214,162,.25);background:rgba(24,72,58,.26)}
details{border-top:1px solid rgba(130,170,197,.1);padding-top:12px}details summary{display:flex;align-items:center;justify-content:space-between;cursor:pointer;color:#c7dce7;font-size:11px;font-weight:700;list-style:none}details summary::-webkit-details-marker{display:none}details summary::after{content:"⌄";color:var(--cyan);font-size:16px;transition:transform .25s}details[open] summary::after{transform:rotate(180deg)}.row{display:flex;justify-content:space-between;gap:12px;padding:9px 0;border-bottom:1px solid rgba(130,170,197,.09);color:var(--soft);font-size:10px}.row:last-child{border:0}
.agent-bar{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;padding:5px;margin-bottom:11px;border:1px solid var(--line);border-radius:14px;background:rgba(9,19,29,.72)}.agent-bar button{min-height:39px;padding:8px 4px;border:1px solid transparent;border-radius:10px;color:var(--muted);background:transparent;font-size:10px;font-weight:700;cursor:pointer;transition:color .2s,background .2s,border-color .2s,transform .2s}.agent-bar button:hover{color:#d3e6ee}.agent-bar button.active{color:#dcf7ff;border-color:rgba(98,215,244,.2);background:linear-gradient(145deg,rgba(49,126,151,.32),rgba(20,54,72,.38));animation:select-pop .28s var(--ease)}.chat-settings{display:grid;grid-template-columns:1fr 1fr;gap:9px;margin-bottom:8px}.chat-setting{display:flex;flex-direction:column;gap:6px;color:var(--muted);font-size:9px;font-weight:700;letter-spacing:.4px;text-transform:uppercase}.chat-setting select,.acc-bar select,input{min-width:0;width:100%;min-height:40px;padding:8px 10px;outline:0;border:1px solid rgba(130,170,197,.17);border-radius:10px;color:var(--txt);background:rgba(5,14,23,.82);font-size:11px;font-weight:600;transition:border-color .2s,box-shadow .2s}.chat-setting select:focus,.acc-bar select:focus,input:focus,textarea:focus{border-color:rgba(98,215,244,.62);box-shadow:0 0 0 3px rgba(98,215,244,.09)}.control-note{min-height:13px;margin:1px 2px 9px;color:#71899b;font-size:9px;line-height:1.4}.acc-bar{display:flex;align-items:center;gap:10px;margin:0 0 11px;padding:8px 10px;border:1px solid var(--line);border-radius:12px;background:rgba(12,24,36,.72);color:var(--muted);font-size:10px}.acc-bar select{flex:1}.account-status{max-width:82px;overflow:hidden;color:var(--muted);font-size:9px;text-align:right;text-overflow:ellipsis;white-space:nowrap}
#chatLog{display:flex;min-height:220px;flex-direction:column;gap:9px;padding:4px 0 16px}.msg{max-width:90%;padding:11px 13px;border-radius:15px;color:#dce8f0;font-size:12px;line-height:1.55;white-space:pre-wrap;overflow-wrap:anywhere;animation:message-in .35s var(--ease) both}.msg.user{align-self:flex-end;border:1px solid rgba(98,215,244,.25);border-bottom-right-radius:5px;background:linear-gradient(145deg,rgba(32,87,109,.56),rgba(16,47,64,.78))}.msg.assistant{align-self:flex-start;border:1px solid rgba(130,170,197,.14);border-bottom-left-radius:5px;background:linear-gradient(145deg,rgba(19,33,48,.94),rgba(13,24,37,.97))}.msg.assistant::before{content:"J";display:inline-grid;width:17px;height:17px;margin:0 6px 3px 0;place-items:center;vertical-align:middle;border-radius:6px;color:#07131d;background:var(--cyan);font-size:9px;font-weight:900}
#chatBar{position:fixed;z-index:5;left:50%;bottom:calc(70px + env(safe-area-inset-bottom));transform:translateX(-50%);width:calc(100% - 24px);max-width:868px;display:none;align-items:flex-end;gap:8px;padding:8px;border:1px solid rgba(130,170,197,.18);border-radius:16px;background:rgba(13,25,38,.94);box-shadow:0 14px 40px rgba(0,0,0,.38);backdrop-filter:blur(22px);animation:composer-in .35s var(--ease) both}#chatBar textarea{flex:1;min-width:0;min-height:42px;max-height:110px;padding:11px 10px;resize:vertical;outline:0;border:1px solid transparent;border-radius:10px;color:var(--txt);background:rgba(5,14,23,.7);font-size:12px;line-height:1.4;transition:border-color .2s,box-shadow .2s}#chatBar textarea::placeholder{color:#647d8e}#chatBar button{min-width:82px;min-height:42px;padding:0 13px;border:1px solid rgba(98,215,244,.4);border-radius:11px;color:#07131c;background:linear-gradient(145deg,#91e7f8,#54c7e7);font-size:11px;font-weight:850;cursor:pointer;box-shadow:0 5px 16px rgba(53,168,199,.16);transition:transform .2s,filter .2s}#chatBar button:hover{transform:translateY(-2px);filter:brightness(1.06)}#chatBar button:disabled{opacity:.8;cursor:wait;animation:breathe .8s ease-in-out infinite alternate}#chatBar button:disabled::after{content:"";display:inline-block;width:10px;height:10px;margin-left:6px;vertical-align:-1px;border:2px solid rgba(7,19,28,.25);border-top-color:#07131c;border-radius:50%;animation:spin .65s linear infinite}
nav{position:fixed;z-index:6;right:0;bottom:0;left:0;display:flex;gap:4px;padding:7px 10px calc(7px + env(safe-area-inset-bottom));border-top:1px solid rgba(130,170,197,.14);background:rgba(8,17,27,.94);box-shadow:0 -12px 35px rgba(0,0,0,.2);backdrop-filter:blur(24px)}nav button{flex:1;min-width:0;min-height:48px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px;border:0;border-radius:12px;color:#71899b;background:transparent;font-size:8px;font-weight:750;letter-spacing:.3px;cursor:pointer;transition:color .2s,background .2s,transform .2s}nav button svg{width:17px;height:17px;opacity:.8;transition:transform .24s,opacity .2s}nav button.active{color:var(--cyan);background:rgba(56,132,157,.15)}nav button.active svg{opacity:1;transform:translateY(-1px) scale(1.08)}nav button:active{transform:scale(.94)}
input{color:var(--txt)}pre{max-height:300px;margin:10px 0 0;padding:12px;overflow:auto;border:1px solid rgba(130,170,197,.12);border-radius:12px;color:#bad1dc;background:rgba(4,12,20,.8);font:10px/1.55 ui-monospace,SFMono-Regular,Consolas,monospace;white-space:pre-wrap;overflow-wrap:anywhere}video,img.prev{width:100%;margin-top:10px;border:1px solid var(--line);border-radius:14px;background:#02070c;box-shadow:0 12px 32px rgba(0,0,0,.24);animation:rise .5s var(--ease)}#mediaList .row a{color:var(--cyan)!important;text-decoration:none}#fileOut{color:#9fb6c4}
@keyframes drop-in{from{opacity:0;transform:translateY(-10px)}to{opacity:1;transform:translateY(0)}}@keyframes rise{from{opacity:0;transform:translateY(11px)}to{opacity:1;transform:translateY(0)}}@keyframes tab-in{from{opacity:0;transform:translateY(7px) scale(.995)}to{opacity:1;transform:translateY(0) scale(1)}}@keyframes message-in{from{opacity:0;transform:translateY(7px) scale(.985)}to{opacity:1;transform:translateY(0) scale(1)}}@keyframes composer-in{from{opacity:0;transform:translate(-50%,9px)}to{opacity:1;transform:translate(-50%,0)}}@keyframes glow{0%,100%{box-shadow:inset 0 1px 0 rgba(255,255,255,.07),0 5px 18px rgba(30,133,166,.1)}50%{box-shadow:inset 0 1px 0 rgba(255,255,255,.1),0 5px 25px rgba(30,180,210,.24)}}@keyframes float{0%,100%{transform:translateY(0) rotate(0)}50%{transform:translateY(-3px) rotate(2deg)}}@keyframes ambient{from{transform:translate3d(0,-14px,0) scale(.9);opacity:.6}to{transform:translate3d(-38px,28px,0) scale(1.14);opacity:1}}@keyframes pulse{0%,100%{opacity:1;box-shadow:0 0 0 3px rgba(103,214,162,.08)}50%{opacity:.65;box-shadow:0 0 0 6px rgba(103,214,162,0)}}@keyframes gauge-in{from{opacity:.25;transform:scale(.86)}to{opacity:1;transform:scale(1)}}@keyframes select-pop{from{transform:scale(.96)}to{transform:scale(1)}}@keyframes breathe{from{filter:brightness(.92)}to{filter:brightness(1.1)}}@keyframes spin{to{transform:rotate(360deg)}}
@media(min-width:720px){main{padding:30px 24px 110px}.gauges{grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}.gbox{min-height:145px}.card{padding:19px}.topbar{padding-right:max(22px,calc((100vw - 852px)/2));padding-left:max(22px,calc((100vw - 852px)/2))}nav{right:50%;left:50%;width:min(500px,calc(100% - 32px));bottom:12px;transform:translateX(-50%);border:1px solid var(--line);border-radius:18px;padding:6px}#chatBar{bottom:84px}}
@media(max-width:380px){.topbar{padding-right:12px;padding-left:12px}.brand-copy small{letter-spacing:.8px}.status-pill{padding:6px 7px;font-size:8px}#clock{font-size:10px!important}main{padding-right:12px;padding-left:12px}.gbox{min-height:126px}.pill{gap:7px;padding:8px}.service-icon{width:28px;height:28px;flex-basis:28px}.agent-bar button{font-size:9px}}
@media(prefers-reduced-motion:reduce){*,*::before,*::after{scroll-behavior:auto!important;animation-duration:.01ms!important;animation-iteration-count:1!important;transition-duration:.01ms!important}}
</style>
</head>
<body>
<header class="topbar"><div class="brand"><div class="brand-mark" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M12 2.8 20 7v10l-8 4.2L4 17V7l8-4.2Z" stroke="currentColor" stroke-width="1.35"/><path d="M8.2 12h7.6M12 8.2v7.6" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/><circle cx="12" cy="12" r="2.2" fill="currentColor"/></svg></div><div class="brand-copy"><b>J.A.R.V.I.S.</b><small>PERSONAL SYSTEMS</small></div></div><div class="topbar-right"><div id="connectionPill" class="status-pill"><i></i><span id="connectionState">Připojuji</span></div><time id="clock">--:--</time></div></header>
<main id="mainContent">
<section id="tab-hud" class="tab-enter">
<div class="page-heading"><div><p class="eyebrow">STAV ZAŘÍZENÍ</p><h1>Přehled</h1><p class="page-subtitle">Výkon počítače a připojené služby v reálném čase.</p></div><div class="heading-mark"><svg viewBox="0 0 24 24" fill="none"><path d="M3 13h4l2.2-6 4.1 11 2.2-6H21" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg></div></div>
<div class="gauges"><div class="gbox" id="g-ram"></div><div class="gbox" id="g-cpu"></div><div class="gbox" id="g-gpu"></div><div class="gbox" id="g-vram"></div></div>
<div class="card"><div class="card-head"><div><p class="eyebrow">TELEMETRIE</p><h3>Historie výkonu</h3></div><span class="live-mini"><i></i>ŽIVĚ</span></div><svg id="spark" viewBox="0 0 320 68" preserveAspectRatio="none"></svg><div class="chart-legend"><span class="legend-item" style="--legend:#62d7f4"><i></i>RAM</span><span class="legend-item" style="--legend:#67d6a2"><i></i>CPU</span><span class="legend-item" style="--legend:#f3bb70"><i></i>GPU</span><span class="legend-item" style="--legend:#b998f8"><i></i>VRAM</span></div></div>
<div class="card"><div class="card-head"><div><p class="eyebrow">PŘIPOJENÉ SLUŽBY</p><h3>Stav a rychlé akce</h3></div></div><div class="pills">
<div class="pill"><div class="service-icon">◉</div><div><span>Lokální model</span><b id="stOl">--</b></div></div>
<div class="pill"><div class="service-icon">↗</div><div><span>Generování videa</span><b id="stWan">--</b></div></div>
<div class="pill"><div class="service-icon">▤</div><div><span>Claude Code</span><b id="stClaude">--</b></div></div>
<div class="pill"><div class="service-icon">✦</div><div><span>Antigravity</span><b id="stAgy">--</b></div></div>
</div><div class="btn-row"><button class="btn amber" onclick="postApi('/api/unload')">↓ &nbsp;Uvolnit modely</button><button class="btn green" onclick="postApi('/api/winmem')">⌁ &nbsp;Vyčistit paměť</button></div></div>
<div class="card"><details><summary id="aiSum">Procesy AI · načítám</summary><div id="aiList" style="margin-top:9px;">Načítám procesy…</div></details></div>
</section>
<section id="tab-chat" style="display:none;">
<div class="page-heading"><div><p class="eyebrow">KONVERZACE</p><h1>Asistent</h1><p class="page-subtitle">Vyber model a pošli mu úkol nebo otázku.</p></div><div class="heading-mark">✦</div></div>
<div class="agent-bar"><button class="active" onclick="setAgent('gemma',this)">Gemma</button><button onclick="setAgent('claude',this)">Claude Code</button><button onclick="setAgent('antigravity',this)">Antigravity</button></div>
<div class="card"><div class="chat-settings"><label class="chat-setting"><span id="modelLbl">Model</span><select id="modelSel"></select></label><label class="chat-setting" id="effortWrap"><span>Úsilí</span><select id="effortSel"><option value="low">Nízké</option><option value="medium">Střední</option><option value="high">Vysoké</option></select></label></div><div class="control-note" id="controlNote"></div><div class="acc-bar" id="accBar" style="display:none;"><span id="accLbl">Claude účet</span><select id="accSel"></select><span id="accStatus" class="account-status"></span></div></div><div id="chatLog"></div>
</section>
<section id="tab-git" style="display:none;">
<div class="page-heading"><div><p class="eyebrow">VÝVOJÁŘSKÉ NÁSTROJE</p><h1>Repozitář</h1><p class="page-subtitle">Git stav, poslední změny a nástroje Godot.</p></div><div class="heading-mark">⌘</div></div>
<div class="card"><div class="card-head"><div><p class="eyebrow">PROJEKT</p><h3>Git a Godot</h3></div></div><div class="btn-row"><button class="btn" onclick="loadGit()">Obnovit Git</button><button class="btn green" onclick="runTests()">Spustit Godot testy</button></div><pre id="gitOut">Načítám stav repozitáře…</pre></div>
<div class="card"><div class="card-head"><div><p class="eyebrow">PROHLÍŽEČ</p><h3>Soubor v projektu</h3></div></div><div style="display:flex;gap:8px;align-items:center;"><input id="filePath" value="docs/LORE_BIBLE.md" aria-label="Cesta k souboru"><button class="btn" style="width:auto;min-width:74px;" onclick="readRepoFile()">Načíst</button></div><pre id="fileOut">Zadej cestu k souboru.</pre></div>
</section>
<section id="tab-media" style="display:none;">
<div class="page-heading"><div><p class="eyebrow">GALERIE</p><h1>Média</h1><p class="page-subtitle">Nedávno vytvořené obrázky a videa.</p></div><div class="heading-mark">▧</div></div>
<div class="card"><div class="card-head"><div><p class="eyebrow">VÝSTUPY</p><h3>Videa a obrázky</h3></div></div><button class="btn" onclick="loadMedia()">Obnovit galerii</button><div id="mediaList" style="margin-top:10px;">Načítám média…</div><div id="mediaPreview"></div></div>
</section>
</main>
<div id="chatBar"><textarea id="promptBox" placeholder="Napiš zprávu…" aria-label="Zpráva pro asistenta"></textarea><button id="sendBtn" onclick="sendChat()">Odeslat</button></div>
<nav aria-label="Hlavní navigace">
<button class="active" aria-current="page" onclick="showTab('hud',this)"><svg viewBox="0 0 24 24" fill="none"><path d="m3.5 10 8.5-7 8.5 7v9a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 19v-9ZM9 20v-6h6v6" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/></svg><span>Přehled</span></button>
<button onclick="showTab('chat',this)"><svg viewBox="0 0 24 24" fill="none"><path d="M4 5h16v11H9l-5 3V5Z" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/><path d="M8 9h8M8 12.5h5" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg><span>Asistent</span></button>
<button onclick="showTab('git',this)"><svg viewBox="0 0 24 24" fill="none"><circle cx="7" cy="6" r="2" stroke="currentColor" stroke-width="1.6"/><circle cx="17" cy="18" r="2" stroke="currentColor" stroke-width="1.6"/><circle cx="17" cy="6" r="2" stroke="currentColor" stroke-width="1.6"/><path d="M9 6h4a4 4 0 0 1 4 4v6M7 8v8a2 2 0 0 0 2 2h6" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg><span>Repo</span></button>
<button onclick="showTab('media',this)"><svg viewBox="0 0 24 24" fill="none"><rect x="3.5" y="4.5" width="17" height="15" rx="2.5" stroke="currentColor" stroke-width="1.6"/><circle cx="9" cy="10" r="1.7" stroke="currentColor" stroke-width="1.4"/><path d="m5 17 4.5-4 3 2.5 2.2-2 4.3 3.5" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/></svg><span>Média</span></button>
</nav>

<script>
const PIN = new URLSearchParams(location.search).get('pin') || localStorage.getItem('jarvis_pin') || '';
if (PIN) localStorage.setItem('jarvis_pin', PIN);
let AGENT = 'gemma';
let OLLAMA_MODELS = [];
let ACCOUNTS = null;
function q(u){ return u + (u.includes('?')?'&':'?') + 'pin=' + encodeURIComponent(PIN); }
function hdr(){ return {'Content-Type':'application/json','X-Jarvis-Pin':PIN}; }
function col(p){ return p<60?'#00e5ff':(p<82?'#ffb000':'#ff3355'); }
function gaugeSvg(title, pct, sub){
  const r=32, cx=46, cy=42, c=2*Math.PI*r*0.75, off=c*(1-Math.min(100,Math.max(0,pct))/100), k=col(pct);
  return `<svg viewBox="0 0 92 74">
    <circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="#0d2c3a" stroke-width="7" stroke-dasharray="${c} 999" stroke-linecap="round" transform="rotate(135 ${cx} ${cy})"/>
    <circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="${k}" stroke-width="7" stroke-dasharray="${c-off} 999" stroke-linecap="round" transform="rotate(135 ${cx} ${cy})"/>
    <text x="${cx}" y="${cy+3}" text-anchor="middle" fill="${k}" font-size="16" font-weight="bold">${Math.round(pct)}%</text>
    <text x="${cx}" y="${cy+19}" text-anchor="middle" fill="#cdeeff" font-size="9" font-weight="bold">${title}</text>
  </svg><div class="sub">${sub}</div>`;
}
function showTab(name, btn){
  ['hud','chat','git','media'].forEach(t=>{
    const panel=document.getElementById('tab-'+t), active=t===name;
    panel.style.display=active?'block':'none';
    if(active){panel.classList.remove('tab-enter');void panel.offsetWidth;panel.classList.add('tab-enter');}
  });
  document.body.classList.toggle('chat-open',name==='chat');
  document.getElementById('chatBar').style.display=(name==='chat'?'flex':'none');
  document.querySelectorAll('nav button').forEach(b=>{b.classList.remove('active');b.removeAttribute('aria-current');});
  btn.classList.add('active');btn.setAttribute('aria-current','page');
  if(name==='chat'){updateChatControls();loadHistory();}
  if(name==='git') loadGit();
  if(name==='media') loadMedia();
}
function fillSelect(sel, items, storageKey, fallback){
  const saved=localStorage.getItem(storageKey);
  sel.replaceChildren();
  items.forEach(([value,label])=>{const opt=document.createElement('option');opt.value=value;opt.textContent=label;sel.appendChild(opt);});
  const values=items.map(([value])=>value);
  sel.value=values.includes(saved)?saved:(values.includes(fallback)?fallback:values[0][0]);
  localStorage.setItem(storageKey,sel.value);
  sel.onchange=()=>localStorage.setItem(storageKey,sel.value);
}
function updateChatControls(){
  const modelSel=document.getElementById('modelSel'), effortSel=document.getElementById('effortSel');
  const effortWrap=document.getElementById('effortWrap'), modelLbl=document.getElementById('modelLbl');
  const note=document.getElementById('controlNote'), accBar=document.getElementById('accBar');
  let models=[], modelKey='jarvis_model_'+AGENT, fallback='', supportsEffort=true;
  if(AGENT==='gemma'){
    modelLbl.textContent='Ollama model';
    models=(OLLAMA_MODELS.length?OLLAMA_MODELS:['gemma4:12b']).map(m=>[m,m]);
    fallback=OLLAMA_MODELS.includes('gemma4:12b')?'gemma4:12b':(OLLAMA_MODELS[0]||'gemma4:12b');
    note.textContent=OLLAMA_MODELS.length?'Modely z Ollama. Effort řídí počet kroků a délku generování.':'Ollama není dostupná; výchozí model se ověří při odeslání.';
  } else if(AGENT==='claude'){
    modelLbl.textContent='Claude model';
    models=[['','Výchozí'],['haiku','Haiku'],['sonnet','Sonnet'],['opus','Opus']];
    note.textContent='Model a effort se předají do Claude Code CLI.';
  } else {
    modelLbl.textContent='Antigravity model';
    models=[['flash','Flash'],['pro','Pro'],['flash_lite','Flash Lite']];
    fallback='flash'; supportsEffort=false;
    note.textContent='Tento Antigravity bridge nemá parametr effort; model se přepíná samostatně.';
  }
  if(AGENT==='antigravity'&&!localStorage.getItem(modelKey)&&localStorage.getItem('agy_prof')){
    localStorage.setItem(modelKey,localStorage.getItem('agy_prof'));
  }
  fillSelect(modelSel,models,modelKey,fallback);
  if(AGENT==='antigravity'){
    modelSel.onchange=()=>{localStorage.setItem(modelKey,modelSel.value);localStorage.setItem('agy_prof',modelSel.value);};
  }
  effortWrap.style.display=supportsEffort?'flex':'none';
  if(supportsEffort){
    fillSelect(effortSel,[['low','Nízký'],['medium','Střední'],['high','Vysoký']], 'jarvis_effort_'+AGENT, 'medium');
  }
  accBar.style.display=(AGENT==='claude'||AGENT==='antigravity')?'flex':'none';
  if(AGENT==='claude'||AGENT==='antigravity'){
    renderAccountControl();
  }
}
function renderAccountControl(){
  const accLbl=document.getElementById('accLbl'), accSel=document.getElementById('accSel'), accSt=document.getElementById('accStatus');
  if(!accSel) return;
  const isClaude = AGENT==='claude';
  accLbl.textContent = isClaude ? 'Claude účet:' : 'Antigravity účet:';
  const fallbackItems = isClaude
    ? [['1','Účet 1 (.claude)'],['2','Účet 2 (.claude-2)']]
    : [['1','Antigravity Účet 1'],['2','Antigravity Účet 2'],['3','Antigravity Účet 3']];
  const list = ACCOUNTS ? (isClaude ? ACCOUNTS.claude : ACCOUNTS.antigravity) : null;
  const items = list && list.length ? list.map(a=>[a.id, `${a.label} · ${a.status}`]) : fallbackItems;
  const activeId = ACCOUNTS ? (isClaude ? ACCOUNTS.claude_active : ACCOUNTS.agy_active) : '1';
  const storeKey = isClaude ? 'claude_acc' : 'agy_acc';
  fillSelect(accSel, items, storeKey, activeId || '1');
  if(activeId && items.some(([v])=>v===activeId) && !localStorage.getItem(storeKey)){
    accSel.value = activeId;
    localStorage.setItem(storeKey, activeId);
  }
  const updateSt = ()=>{
    const cur = (list||[]).find(a=>a.id===accSel.value);
    if(accSt) accSt.textContent = cur ? (cur.ready ? '● ' + cur.status : '○ ' + cur.status) : '';
  };
  updateSt();
  accSel.onchange = async ()=>{
    localStorage.setItem(storeKey, accSel.value);
    updateSt();
    try{
      const r=await fetch(q('/api/accounts'),{method:'POST',headers:hdr(),body:JSON.stringify({agent:AGENT,active:accSel.value})});
      if(r.ok){ ACCOUNTS=await r.json(); updateSt(); }
    }catch(e){}
  };
}
async function loadAccounts(){
  try{
    const r=await fetch(q('/api/accounts'),{headers:hdr()});
    if(r.ok){ ACCOUNTS=await r.json(); if(AGENT==='claude'||AGENT==='antigravity') renderAccountControl(); }
  }catch(e){}
}
function setAgent(a, btn){
  AGENT = a;
  document.querySelectorAll('.agent-bar button').forEach(b=>b.classList.remove('active'));
  btn.classList.add('active');
  updateChatControls();
  loadHistory();
}
function drawSpark(hist){
  const svg=document.getElementById('spark'), colors={ram:'#00e5ff',cpu:'#3dff9a',gpu:'#ffb000',vram:'#c070ff'};
  let out='<line x1="0" y1="34" x2="320" y2="34" stroke="#0b2230" stroke-dasharray="3 3"/>';
  for(const [k,c] of Object.entries(colors)){
    const arr=hist[k]||[]; if(arr.length<2) continue;
    const pts=arr.map((v,i)=>`${(i*320/(arr.length-1)).toFixed(1)},${(64-60*Math.min(100,v)/100).toFixed(1)}`).join(' ');
    out += `<polyline fill="none" stroke="${c}" stroke-width="1.8" points="${pts}"/>`;
  }
  svg.innerHTML = out;
}
async function refreshHud(){
  try{
    const r = await fetch(q('/api/status'), {headers:hdr()}); if(!r.ok) return;
    const d = await r.json();
    const connection=document.getElementById('connectionPill');
    connection.classList.add('is-online');connection.classList.remove('is-offline');
    document.getElementById('connectionState').textContent='Připojeno';
    const models=Array.isArray(d.ollama?.models)?d.ollama.models:[];
    if(models.join('\\n')!==OLLAMA_MODELS.join('\\n')){OLLAMA_MODELS=models;if(AGENT==='gemma')updateChatControls();}
    document.getElementById('clock').textContent = new Date().toLocaleTimeString();
    const vp = 100*d.gpu.vram_used_mb/Math.max(1,d.gpu.vram_total_mb);
    document.getElementById('g-ram').innerHTML = gaugeSvg('RAM', d.ram.used_pct, `Volno ${d.ram.free_gb} GB`);
    document.getElementById('g-cpu').innerHTML = gaugeSvg('CPU', d.cpu, 'Zátěž');
    document.getElementById('g-gpu').innerHTML = gaugeSvg('GPU', d.gpu.util, `${d.gpu.temp} °C`);
    document.getElementById('g-vram').innerHTML = gaugeSvg('VRAM', vp, `${(d.gpu.vram_used_mb/1024).toFixed(1)}/${(d.gpu.vram_total_mb/1024).toFixed(0)} GB`);
    drawSpark(d.hist);
    document.getElementById('stOl').textContent = d.ollama.online ? (d.ollama.models.join(', ') || 'READY') : 'OFFLINE';
    document.getElementById('stWan').textContent = d.wan_ready ? 'READY' : 'STAHUJE SE';
    document.getElementById('stClaude').textContent = d.claude_ready ? 'READY' : 'MISSING';
    document.getElementById('stAgy').textContent = d.agy_ready ? 'CONNECTED' : 'LOCAL';
    document.getElementById('aiSum').textContent = `Běžící AI procesy (${d.ai.length}) — klepni pro detail`;
    document.getElementById('aiList').innerHTML = d.ai.slice(0,12).map(a=>`<div class="row"><span>${a.label} (${a.pid})</span><b>${a.ram_mb} MB</b></div>`).join('') || 'Žádné';
  }catch(e){
    const connection=document.getElementById('connectionPill');
    connection.classList.remove('is-online');connection.classList.add('is-offline');
    document.getElementById('connectionState').textContent='Offline';
  }
}
async function postApi(u){ await fetch(q(u), {method:'POST', headers:hdr()}); refreshHud(); }
async function loadHistory(){
  const r = await fetch(q('/api/history?agent='+encodeURIComponent(AGENT)), {headers:hdr()}); if(!r.ok) return;
  const msgs = await r.json(); const box=document.getElementById('chatLog'); box.innerHTML='';
  if(!msgs.length){ box.innerHTML=`<div class="msg assistant">Historie pro <b>${AGENT.toUpperCase()}</b> je zatím prázdná. Napiš úkol dolů.</div>`; return; }
  msgs.forEach(m=>{ const d=document.createElement('div'); d.className='msg '+m.role; d.textContent=m.content; box.appendChild(d); });
  box.scrollTop = box.scrollHeight;
}
async function sendChat(){
  const inp=document.getElementById('promptBox'), txt=inp.value.trim(); if(!txt) return;
  const prof = AGENT==='claude' ? (document.getElementById('accSel').value || '1') : '';
  const account = AGENT==='antigravity' ? (document.getElementById('accSel').value || '1') : '';
  const model = document.getElementById('modelSel').value || '';
  const effort = document.getElementById('effortSel').value || 'medium';
  inp.value=''; const btn=document.getElementById('sendBtn'); btn.disabled=true; btn.textContent='...';
  const box=document.getElementById('chatLog');
  const u=document.createElement('div'); u.className='msg user'; u.textContent=txt; box.appendChild(u);
  try{
    const r=await fetch(q('/api/chat'), {method:'POST', headers:hdr(), body:JSON.stringify({message:txt, agent:AGENT, profile:prof, account, model, effort})});
    const d=await r.json();
    const a=document.createElement('div'); a.className='msg assistant'; a.textContent=d.reply||d.error||'OK'; box.appendChild(a);
  }finally{ btn.disabled=false; btn.textContent='Odeslat'; }
}
async function loadGit(){
  const r=await fetch(q('/api/git'), {headers:hdr()}); const d=await r.json();
  document.getElementById('gitOut').textContent = d.output;
}
async function runTests(){
  document.getElementById('gitOut').textContent = 'Spouštím Godot headless testy...';
  const r=await fetch(q('/api/tests'), {method:'POST', headers:hdr()}); const d=await r.json();
  document.getElementById('gitOut').textContent = d.output;
}
async function readRepoFile(){
  const p=document.getElementById('filePath').value;
  const r=await fetch(q('/api/file?path='+encodeURIComponent(p)), {headers:hdr()}); const d=await r.json();
  document.getElementById('fileOut').textContent = d.content || d.error;
}
async function loadMedia(){
  const r=await fetch(q('/api/media'), {headers:hdr()}); const d=await r.json();
  document.getElementById('mediaList').innerHTML = d.files.map(f=>`<div class="row"><a href="#" style="color:var(--cyan)" onclick="prevMedia('${f.rel}');return false">${f.rel}</a><b>${f.mb} MB</b></div>`).join('') || 'Žádná média';
}
function prevMedia(rel){
  const u = q('/media/' + encodeURIComponent(rel));
  document.getElementById('mediaPreview').innerHTML = rel.endsWith('.mp4') ? `<video controls src="${u}"></video>` : `<img class="prev" src="${u}">`;
}
loadAccounts();
updateChatControls();
refreshHud();
setInterval(refreshHud, 3000);
</script>
</body>
</html>
"""


def _lan_ip() -> str:
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"


def _agy_create_conversation(prompt: str, model_tier: str = "flash", account_id: str = "1") -> str:
    cfg = _load_accounts()["antigravity"].get(account_id, {})
    addr = (cfg.get("ls_address") or "").strip() or AGY_ADDR
    csrf = (cfg.get("csrf_token") or "").strip() or AGY_CSRF
    proj = (cfg.get("project_id") or "").strip() or AGY_PROJ
    if not addr or not csrf:
        return f"Antigravity Účet {account_id} nemá aktivní bridge (spusť server z Antigravity nebo nastav ls_address/csrf_token)."
    payload = {"title": f"Mobile: {prompt[:40]}", "model": model_tier or "flash", "prompt": [{"text": prompt}]}
    if proj:
        payload["projectId"] = proj
    req = urllib.request.Request(
        f"http://{addr}/product.v1.ConversationService/CreateConversation",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json", "Connect-Protocol-Version": "1", "x-antigravity-csrf-token": csrf},
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            res = json.loads(resp.read().decode("utf-8"))
        conv = res.get("conversation", {})
        return f"Antigravity Účet {account_id} ({model_tier}) úkol vytvořen (ID: {conv.get('id', '?')}, stav: {conv.get('state', {}).get('runState', 'RUNNING')})."
    except Exception as exc:
        return f"Antigravity Účet {account_id} chyba: {exc}"


def _run_claude(prompt: str, profile: str = "1", model: str = "", effort: str = "medium") -> str:
    if not Path(CLAUDE_BIN).exists():
        return "Claude Code CLI nenalezeno."
    if profile not in CLAUDE_PROFILES:
        return "Neznámý Claude účet."
    if model not in {"", "haiku", "sonnet", "opus"}:
        return "Neznámý Claude model."
    if effort not in {"low", "medium", "high"}:
        return "Neplatná úroveň effortu."
    env = os.environ.copy()
    cfg_dir = CLAUDE_PROFILES[profile]
    Path(cfg_dir).mkdir(parents=True, exist_ok=True)
    env["CLAUDE_CONFIG_DIR"] = cfg_dir
    cmd = [CLAUDE_BIN, "--effort", effort]
    if model:
        cmd.extend(["--model", model])
    cmd.extend(["-p", prompt])
    res = subprocess.run(cmd, cwd=str(REPO_ROOT), env=env, capture_output=True, text=True, timeout=180)
    out = (res.stdout or res.stderr or "").strip()
    return out[:6000] if out else f"Claude (účet {profile}) skončil s kódem {res.returncode}"


def build_status_payload() -> dict:
    s = COLLECTOR.snapshot()
    with HIST_LOCK:
        hist = {k: list(v) for k, v in HIST.items()}
    return {
        "ram": s["ram"], "cpu": s["cpu"], "gpu": s["gpu"], "ollama": s["ollama"],
        "wan_ready": s["wan_ready"], "claude_ready": Path(CLAUDE_BIN).exists(),
        "agy_ready": bool(AGY_ADDR and AGY_CSRF), "ai": s["ai"][:20], "top": s["top"], "hist": hist,
    }


def _list_media() -> list[dict]:
    out: list[dict] = []
    for sub in ("videos", "social_output", "art_src/nanobanana_tavern_pilot"):
        base = REPO_ROOT / sub
        if not base.exists():
            continue
        for p in sorted(base.rglob("*"), key=lambda x: x.stat().st_mtime, reverse=True):
            if p.is_file() and p.suffix.lower() in (".mp4", ".png", ".jpg"):
                out.append({"rel": str(p.relative_to(REPO_ROOT)).replace("\\", "/"), "mb": round(p.stat().st_size / 1048576, 2)})
    return out[:30]


class MobileHandler(BaseHTTPRequestHandler):
    def _auth(self) -> bool:
        q = parse_qs(urlparse(self.path).query)
        return ((q.get("pin") or [""])[0] == PIN) or (self.headers.get("X-Jarvis-Pin", "") == PIN)

    def _send(self, code: int, ctype: str, data: bytes) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _json(self, code: int, obj: object) -> None:
        self._send(code, "application/json; charset=utf-8", json.dumps(obj, ensure_ascii=False).encode("utf-8"))

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if not self._auth():
            self._json(401, {"error": "Unauthorized"})
            return
        if parsed.path == "/":
            self._send(200, "text/html; charset=utf-8", HTML_PAGE.replace("__PIN__", PIN).encode("utf-8"))
        elif parsed.path == "/manifest.json":
            self._json(200, MANIFEST_JSON)
        elif parsed.path == "/icon.svg":
            self._send(200, "image/svg+xml", ICON_SVG.encode("utf-8"))
        elif parsed.path == "/api/status":
            self._json(200, build_status_payload())
        elif parsed.path == "/api/accounts":
            self._json(200, _accounts_status())
        elif parsed.path == "/api/history":
            ag = (parse_qs(parsed.query).get("agent") or ["gemma"])[0].lower()
            self._json(200, _load_agent_hist(ag))
        elif parsed.path == "/api/git":
            st = subprocess.check_output(["git", "status", "--short"], cwd=str(REPO_ROOT), text=True, timeout=10)
            lg = subprocess.check_output(["git", "log", "-n", "8", "--oneline"], cwd=str(REPO_ROOT), text=True, timeout=10)
            self._json(200, {"output": f"=== STATUS ===\n{st}\n=== LOG ===\n{lg}"})
        elif parsed.path == "/api/file":
            rel = (parse_qs(parsed.query).get("path") or [""])[0]
            self._json(200, {"content": agent.tool_read_project_file(rel)})
        elif parsed.path == "/api/media":
            self._json(200, {"files": _list_media()})
        elif parsed.path.startswith("/media/"):
            rel = parsed.path[len("/media/"):]
            target = (REPO_ROOT / rel).resolve()
            if not str(target).startswith(str(REPO_ROOT.resolve())) or not target.is_file():
                self._json(404, {"error": "Not found"})
                return
            ct = "video/mp4" if target.suffix.lower() == ".mp4" else "image/png"
            self._send(200, ct, target.read_bytes())
        else:
            self._json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        path = urlparse(self.path).path
        if not self._auth():
            self._json(401, {"error": "Unauthorized"})
            return
        if path == "/api/unload":
            self._json(200, {"unloaded": mon.unload_ollama_models()})
        elif path == "/api/winmem":
            if mon.WINMEM_EXE.exists():
                subprocess.Popen([str(mon.WINMEM_EXE), "/Optimize"])
                self._json(200, {"ok": True})
            else:
                self._json(404, {"error": "WinMemoryCleaner not found"})
        elif path == "/api/tests":
            godot = r"C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
            env = os.environ.copy()
            env["LIALO_TEST_PROFILE_DIR"] = str(REPO_ROOT / ".tmp_mobile_test_profile")
            res = subprocess.run([godot, "--headless", "--path", ".", "--script", "tools/run_all_verifiers_headless.gd"],
                                 cwd=str(REPO_ROOT), env=env, capture_output=True, text=True, timeout=110)
            self._json(200, {"output": (res.stdout + "\n" + res.stderr)[-4000:]})
        elif path == "/api/accounts":
            n = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(n).decode("utf-8")) if n > 0 else {}
            ag = str(body.get("agent", "")).lower()
            act = str(body.get("active", "")).strip()
            cfg = _load_accounts()
            if ag == "claude":
                if act and act not in cfg["claude"]:
                    self._json(400, {"error": "Unknown Claude account"})
                    return
                if act:
                    cfg["claude_active"] = act
                    if body.get("label"):
                        cfg["claude"][act]["label"] = str(body["label"])[:48]
            elif ag == "antigravity":
                if act and act not in cfg["antigravity"]:
                    self._json(400, {"error": "Unknown Antigravity account"})
                    return
                if act:
                    cfg["agy_active"] = act
                    for field in ("label", "ls_address", "csrf_token", "project_id"):
                        if field in body and body[field] is not None:
                            cfg["antigravity"][act][field] = str(body[field]).strip()
            else:
                self._json(400, {"error": "Unknown agent"})
                return
            _save_accounts(cfg)
            self._json(200, _accounts_status())
        elif path == "/api/chat":
            n = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(n).decode("utf-8")) if n > 0 else {}
            msg = str(body.get("message", "")).strip()
            ag = str(body.get("agent", "gemma")).lower()
            prof = str(body.get("profile", "")).strip()
            model = str(body.get("model", "")).strip()
            effort = str(body.get("effort", "medium")).strip().lower()
            if not msg:
                self._json(400, {"error": "Empty message"})
                return
            if ag not in {"gemma", "claude", "antigravity"}:
                self._json(400, {"error": "Unknown agent"})
                return
            if effort not in {"low", "medium", "high"}:
                self._json(400, {"error": "Invalid effort"})
                return
            with CHAT_LOCK:
                cfg = _load_accounts()
                if ag == "claude":
                    sel_prof = prof or cfg["claude_active"] or "1"
                    if sel_prof not in CLAUDE_PROFILES:
                        self._json(400, {"error": "Unknown Claude account"})
                        return
                    if model not in {"", "haiku", "sonnet", "opus"}:
                        self._json(400, {"error": "Unknown Claude model"})
                        return
                    reply = _run_claude(msg, sel_prof, model, effort)
                    _append_agent_hist("claude", msg, reply)
                elif ag == "antigravity":
                    acc_id = str(body.get("account", "")).strip() or cfg["agy_active"] or "1"
                    if acc_id not in cfg["antigravity"]:
                        self._json(400, {"error": "Unknown Antigravity account"})
                        return
                    model = model or prof or "flash"
                    if model not in {"flash", "pro", "flash_lite"}:
                        self._json(400, {"error": "Unknown Antigravity model"})
                        return
                    reply = _agy_create_conversation(msg, model, acc_id)
                    _append_agent_hist("antigravity", msg, reply)
                else:
                    try:
                        with urllib.request.urlopen("http://localhost:11434/api/tags", timeout=3) as tr:
                            installed = [m.get("name", "") for m in json.loads(tr.read().decode("utf-8")).get("models", [])]
                    except Exception:
                        installed = [agent.GEMMA_MODEL]
                    model = model or agent.GEMMA_MODEL
                    if installed and model not in installed:
                        self._json(400, {"error": f"Ollama model is not installed: {model}"})
                        return
                    gemma_budget = {"low": (6, 1024), "medium": (10, 2048), "high": (16, 4096)}[effort]
                    sys_msg = {"role": "system", "content": (
                        f"You are a local autonomous assistant running on Ollama model {model}. "
                        f"You may ONLY ever send emails to {agent.ALLOWED_EMAIL_RECIPIENT}. Use tools concisely.")}
                    hist = [sys_msg, *agent._load_chat_memory()]
                    reply = agent.run_agent(msg, max_turns=gemma_budget[0], messages=hist,
                                            model=model, num_predict=gemma_budget[1])
                    agent._save_chat_memory(hist)
            self._json(200, {"reply": reply})
        else:
            self._json(404, {"error": "Not found"})

    def log_message(self, fmt: str, *args) -> None:
        pass


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    if args.check:
        p = build_status_payload()
        assert "ram" in p and "hist" in p
        print("MOBILE_JARVIS_V21_OK", json.dumps({"claude": p["claude_ready"], "agy": p["agy_ready"]}))
        return 0
    print(f"Mobile J.A.R.V.I.S. v2.1 listening on http://{_lan_ip()}:{PORT}/?pin={PIN}")
    ThreadingHTTPServer(("0.0.0.0", PORT), MobileHandler).serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
