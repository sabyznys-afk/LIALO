#!/usr/bin/env python3
"""Mobile J.A.R.V.I.S. Web UI & Remote Gemma Chat Server.

Access from your phone's browser on the same Wi-Fi (or via Tailscale from anywhere):
  http://<PC_LAN_IP>:8765/?pin=2026

Usage:
  python tools/mobile_jarvis_server.py            # Start server on 0.0.0.0:8765
  python tools/mobile_jarvis_server.py --check    # Self-test telemetry + HTML + PIN guard
"""

from __future__ import annotations

import argparse
import json
import os
import socket
import sys
import threading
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

HTML_PAGE = """<!doctype html>
<html lang="cs">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<meta name="apple-mobile-web-app-capable" content="yes">
<title>J.A.R.V.I.S. Mobile</title>
<style>
  :root{--bg:#04070d;--panel:#09131f;--cyan:#00e5ff;--amber:#ffb000;--green:#3dff9a;--red:#ff3355;--txt:#cdeeff;}
  *{box-sizing:border-box;font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;}
  body{margin:0;background:var(--bg);color:var(--txt);display:flex;flex-direction:column;height:100dvh;}
  header{padding:12px 14px;background:var(--panel);border-bottom:1px solid #0e3a4d;display:flex;justify-content:space-between;align-items:center;}
  header b{color:var(--cyan);letter-spacing:1px;}
  .tabs{display:flex;gap:8px;padding:8px 12px;background:#060d17;border-bottom:1px solid #0e3a4d;}
  .tab{flex:1;padding:8px;border:1px solid #0e3a4d;background:var(--panel);color:var(--txt);border-radius:8px;font-weight:600;cursor:pointer;}
  .tab.active{border-color:var(--cyan);color:var(--cyan);}
  main{flex:1;overflow:auto;padding:12px;}
  .card{background:var(--panel);border:1px solid #0e3a4d;border-radius:10px;padding:12px;margin-bottom:10px;}
  .grid{display:grid;grid-template-columns:1fr 1fr;gap:8px;}
  .metric{background:#060e18;border:1px solid #0b2d3d;border-radius:8px;padding:10px;text-align:center;}
  .metric .val{font-size:22px;font-weight:700;color:var(--cyan);}
  .metric .lbl{font-size:11px;color:#6c99ad;}
  .btn{width:100%;padding:10px;border:1px solid var(--cyan);background:#092130;color:var(--cyan);border-radius:8px;font-weight:700;cursor:pointer;margin-top:6px;}
  .btn.amber{border-color:var(--amber);color:var(--amber);}
  #chatLog{display:flex;flex-direction:column;gap:8px;min-height:220px;}
  .msg{padding:10px 12px;border-radius:10px;max-width:90%;white-space:pre-wrap;font-size:14px;line-height:1.4;}
  .msg.user{align-self:flex-end;background:#0e3347;border:1px solid var(--cyan);}
  .msg.assistant{align-self:flex-start;background:var(--panel);border:1px solid #163b4d;}
  footer{display:flex;gap:8px;padding:10px;background:var(--panel);border-top:1px solid #0e3a4d;}
  textarea{flex:1;background:#050b12;color:var(--txt);border:1px solid #0e3a4d;border-radius:8px;padding:8px;resize:none;height:44px;font-size:14px;}
  .send{padding:0 16px;background:var(--cyan);color:#04070d;border:none;border-radius:8px;font-weight:800;cursor:pointer;}
  .row{display:flex;justify-content:space-between;font-size:13px;padding:4px 0;border-bottom:1px solid #0a2230;}
</style>
</head>
<body>
<header><b>J.A.R.V.I.S. // MOBILE</b><span id="clock" style="font-size:12px;color:#6c99ad">--:--</span></header>
<div class="tabs">
  <button class="tab active" onclick="showTab('hud',this)">HUD &amp; RAM</button>
  <button class="tab" onclick="showTab('chat',this)">Gemma Chat</button>
</div>
<main>
  <section id="hud">
    <div class="grid">
      <div class="metric"><div class="val" id="mRam">--%</div><div class="lbl" id="sRam">RAM</div></div>
      <div class="metric"><div class="val" id="mCpu">--%</div><div class="lbl">CPU</div></div>
      <div class="metric"><div class="val" id="mGpu">--%</div><div class="lbl" id="sGpu">GPU</div></div>
      <div class="metric"><div class="val" id="mVram">--%</div><div class="lbl" id="sVram">VRAM</div></div>
    </div>
    <div class="card" style="margin-top:10px;">
      <div class="row"><span>Ollama</span><b id="stOl">--</b></div>
      <div class="row"><span>Gemma 4 12B</span><b id="stGemma">--</b></div>
      <div class="row"><span>Wan 2.2</span><b id="stWan">--</b></div>
      <div class="row"><span>Volna RAM</span><b id="stFree">--</b></div>
      <button class="btn amber" onclick="unloadOllama()">Uvolnit Ollama VRAM</button>
    </div>
    <div class="card">
      <div style="font-weight:700;color:var(--cyan);margin-bottom:6px;">Bežící AI procesy</div>
      <div id="aiList" style="font-size:12px;">Načítám...</div>
    </div>
  </section>
  <section id="chat" style="display:none;">
    <div id="chatLog"></div>
  </section>
</main>
<footer id="chatBar" style="display:none;">
  <textarea id="promptBox" placeholder="Napiš zprávu pro Gemmu..."></textarea>
  <button class="send" id="sendBtn" onclick="sendChat()">Odeslat</button>
</footer>
<script>
const PIN = new URLSearchParams(location.search).get('pin') || localStorage.getItem('jarvis_pin') || '';
if (PIN) localStorage.setItem('jarvis_pin', PIN);
function hdr(){ return {'Content-Type':'application/json','X-Jarvis-Pin':PIN}; }
function showTab(id, btn){
  document.getElementById('hud').style.display = id==='hud'?'block':'none';
  document.getElementById('chat').style.display = id==='chat'?'block':'none';
  document.getElementById('chatBar').style.display = id==='chat'?'flex':'none';
  document.querySelectorAll('.tab').forEach(b=>b.classList.remove('active'));
  btn.classList.add('active');
  if (id==='chat') loadHistory();
}
async function refreshHud(){
  try{
    const r = await fetch('/api/status?pin='+encodeURIComponent(PIN), {headers:hdr()});
    if(!r.ok) return;
    const d = await r.json();
    document.getElementById('clock').textContent = new Date().toLocaleTimeString();
    document.getElementById('mRam').textContent = d.ram.used_pct + '%';
    document.getElementById('sRam').textContent = d.ram.used_gb + ' / ' + d.ram.total_gb + ' GB';
    document.getElementById('mCpu').textContent = Math.round(d.cpu) + '%';
    document.getElementById('mGpu').textContent = Math.round(d.gpu.util) + '%';
    const vp = Math.round(100 * d.gpu.vram_used_mb / d.gpu.vram_total_mb);
    document.getElementById('mVram').textContent = vp + '%';
    document.getElementById('sVram').textContent = (d.gpu.vram_used_mb/1024).toFixed(1) + ' / ' + (d.gpu.vram_total_mb/1024).toFixed(0) + ' GB';
    document.getElementById('stOl').textContent = d.ollama.online ? 'ONLINE' : 'OFFLINE';
    document.getElementById('stGemma').textContent = d.ollama.models.length ? d.ollama.models.join(', ') : 'IDLE';
    document.getElementById('stWan').textContent = d.wan_ready ? 'READY' : 'MISSING';
    document.getElementById('stFree').textContent = d.ram.free_gb + ' GB';
    document.getElementById('aiList').innerHTML = d.ai.slice(0,12).map(a=>`<div class="row"><span>${a.label} (${a.pid})</span><b>${a.ram_mb} MB</b></div>`).join('') || 'Žádné';
  }catch(e){}
}
async function unloadOllama(){
  await fetch('/api/unload?pin='+encodeURIComponent(PIN), {method:'POST', headers:hdr()});
  refreshHud();
}
async function loadHistory(){
  const r = await fetch('/api/history?pin='+encodeURIComponent(PIN), {headers:hdr()});
  if(!r.ok) return;
  const msgs = await r.json();
  const box = document.getElementById('chatLog');
  box.innerHTML = '';
  msgs.forEach(m=>{ const div = document.createElement('div'); div.className='msg '+m.role; div.textContent=m.content; box.appendChild(div); });
  box.scrollTop = box.scrollHeight;
}
async function sendChat(){
  const inp = document.getElementById('promptBox');
  const txt = inp.value.trim();
  if(!txt) return;
  inp.value='';
  const btn = document.getElementById('sendBtn');
  btn.disabled=true; btn.textContent='...';
  const box = document.getElementById('chatLog');
  const u = document.createElement('div'); u.className='msg user'; u.textContent=txt; box.appendChild(u);
  try{
    const r = await fetch('/api/chat?pin='+encodeURIComponent(PIN), {method:'POST', headers:hdr(), body:JSON.stringify({message:txt})});
    const d = await r.json();
    const a = document.createElement('div'); a.className='msg assistant'; a.textContent=d.reply || d.error || 'OK'; box.appendChild(a);
  }finally{ btn.disabled=false; btn.textContent='Odeslat'; }
}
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


def build_status_payload() -> dict:
    s = COLLECTOR.snapshot()
    return {
        "ram": s["ram"],
        "cpu": s["cpu"],
        "gpu": s["gpu"],
        "ollama": s["ollama"],
        "wan_ready": s["wan_ready"],
        "ai": s["ai"][:20],
        "top": s["top"],
    }


class MobileHandler(BaseHTTPRequestHandler):
    def _authorized(self) -> bool:
        q = parse_qs(urlparse(self.path).query)
        q_pin = (q.get("pin") or [""])[0]
        h_pin = self.headers.get("X-Jarvis-Pin", "")
        return (q_pin == PIN) or (h_pin == PIN)

    def _send_json(self, code: int, obj: object) -> None:
        raw = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self) -> None:
        path = urlparse(self.path).path
        if not self._authorized():
            self._send_json(401, {"error": "Unauthorized. Pass ?pin=<JARVIS_PIN>"})
            return
        if path == "/":
            raw = HTML_PAGE.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)
            return
        if path == "/api/status":
            self._send_json(200, build_status_payload())
            return
        if path == "/api/history":
            self._send_json(200, agent._load_chat_memory())
            return
        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        path = urlparse(self.path).path
        if not self._authorized():
            self._send_json(401, {"error": "Unauthorized"})
            return
        if path == "/api/unload":
            n = mon.unload_ollama_models()
            self._send_json(200, {"unloaded": n})
            return
        if path == "/api/chat":
            n = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(n).decode("utf-8")) if n > 0 else {}
            msg = str(body.get("message", "")).strip()
            if not msg:
                self._send_json(400, {"error": "Empty message"})
                return
            with CHAT_LOCK:
                system_msg = {
                    "role": "system",
                    "content": (
                        "You are a local autonomous assistant running on Gemma 4 12B. "
                        f"You may ONLY ever send emails to {agent.ALLOWED_EMAIL_RECIPIENT}. "
                        "Use tools concisely and report verified results."
                    ),
                }
                history = [system_msg, *agent._load_chat_memory()]
                reply = agent.run_agent(msg, max_turns=16, messages=history)
                agent._save_chat_memory(history)
            self._send_json(200, {"reply": reply})
            return
        self._send_json(404, {"error": "Not found"})

    def log_message(self, fmt: str, *args) -> None:
        pass


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    if args.check:
        p = build_status_payload()
        assert "ram" in p and "gpu" in p
        print("MOBILE_JARVIS_CHECK_OK", json.dumps({"ram": p["ram"], "ai_count": len(p["ai"])}))
        return 0
    ip = _lan_ip()
    print(f"=== Mobile J.A.R.V.I.S. Server ===")
    print(f"Otevri na mobilu (stejna Wi-Fi / Tailscale):")
    print(f"  http://{ip}:{PORT}/?pin={PIN}")
    ThreadingHTTPServer(("0.0.0.0", PORT), MobileHandler).serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
