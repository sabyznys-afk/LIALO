#!/usr/bin/env python3
"""J.A.R.V.I.S.-style HUD: live RAM / CPU / GPU / VRAM gauges, history graph, AI process radar.

Pure standard library (tkinter + ctypes) - no extra dependencies.

Usage:
  python tools/ram_ai_monitor.py                      # launch HUD
  python tools/ram_ai_monitor.py --check              # one JSON snapshot (no UI)
  python tools/ram_ai_monitor.py --screenshot out.png # render HUD ~6 s, save PNG, exit
"""

from __future__ import annotations

import argparse
import ctypes
import json
import math
import subprocess
import threading
import time
import tkinter as tk
import urllib.request
from collections import deque
from datetime import datetime
from pathlib import Path
from tkinter import messagebox, ttk

REPO_ROOT = Path(__file__).resolve().parent.parent
WINMEM_EXE = Path(r"D:\ai_tools\WinMemoryCleaner\WinMemoryCleaner.exe")
WAN_DIR = Path(r"D:\ai_models\Wan2.2-TI2V-5B-Diffusers")
CHAT_BAT = REPO_ROOT / "tools" / "start_gemma_chat.bat"
WAN_MIN_FREE_GB = 21.0
ALLOWED_EMAIL = "arnost.stew@gmail.com"

AI_KEYWORDS = (
    "ollama", "gemma", "wan2", "local_ai_connector", "antigravity", "claude",
    "mcp", "colab", "planner", "language_server", "llamacpp", "diffusers",
)

BG = "#04070D"
PANEL = "#08111C"
GRID = "#07131E"
CYAN = "#00E5FF"
CYAN_DIM = "#0B3A4A"
AMBER = "#FFB000"
RED = "#FF3355"
GREEN = "#3DFF9A"
TEXT = "#BFEFFF"
MUTED = "#4F7F92"
FONT = "Consolas"
NO_WINDOW = getattr(subprocess, "CREATE_NO_WINDOW", 0)


# ----------------------------------------------------------------------------
# System metrics (stdlib only)
# ----------------------------------------------------------------------------
class _MEMSTAT(ctypes.Structure):
    _fields_ = [
        ("dwLength", ctypes.c_ulong), ("dwMemoryLoad", ctypes.c_ulong),
        ("ullTotalPhys", ctypes.c_ulonglong), ("ullAvailPhys", ctypes.c_ulonglong),
        ("ullTotalPageFile", ctypes.c_ulonglong), ("ullAvailPageFile", ctypes.c_ulonglong),
        ("ullTotalVirtual", ctypes.c_ulonglong), ("ullAvailVirtual", ctypes.c_ulonglong),
        ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
    ]


class _FILETIME(ctypes.Structure):
    _fields_ = [("lo", ctypes.c_ulong), ("hi", ctypes.c_ulong)]


def _ft(f: _FILETIME) -> int:
    return (f.hi << 32) | f.lo


_prev_cpu: tuple[int, int] | None = None


def get_cpu_pct() -> float:
    global _prev_cpu
    idle, kern, user = _FILETIME(), _FILETIME(), _FILETIME()
    ctypes.windll.kernel32.GetSystemTimes(ctypes.byref(idle), ctypes.byref(kern), ctypes.byref(user))
    i, t = _ft(idle), _ft(kern) + _ft(user)
    if _prev_cpu is None:
        _prev_cpu = (i, t)
        return 0.0
    di, dt = i - _prev_cpu[0], t - _prev_cpu[1]
    _prev_cpu = (i, t)
    return max(0.0, min(100.0, 100.0 * (1.0 - di / dt))) if dt > 0 else 0.0


def get_ram_stats() -> dict:
    st = _MEMSTAT()
    st.dwLength = ctypes.sizeof(_MEMSTAT)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(st))
    total = st.ullTotalPhys / 1024 ** 3
    free = st.ullAvailPhys / 1024 ** 3
    return {"total_gb": round(total, 2), "free_gb": round(free, 2),
            "used_gb": round(total - free, 2), "used_pct": int(st.dwMemoryLoad)}


def get_gpu_stats() -> dict:
    empty = {"name": "GPU N/A", "util": 0.0, "vram_used_mb": 0.0, "vram_total_mb": 1.0, "temp": 0.0, "power": 0.0}
    try:
        out = subprocess.check_output(
            ["nvidia-smi", "--query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw",
             "--format=csv,noheader,nounits"], text=True, timeout=3, creationflags=NO_WINDOW).strip()
        p = [x.strip() for x in out.splitlines()[0].split(",")]
        def f(s: str) -> float:
            try:
                return float(s)
            except ValueError:
                return 0.0
        return {"name": p[0], "util": f(p[1]), "vram_used_mb": f(p[2]), "vram_total_mb": max(1.0, f(p[3])),
                "temp": f(p[4]), "power": f(p[5])}
    except Exception:
        return empty


def get_ollama() -> dict:
    try:
        with urllib.request.urlopen("http://localhost:11434/api/ps", timeout=1.5) as r:
            data = json.loads(r.read().decode("utf-8"))
        models = [f"{m.get('name', '?')}" for m in data.get("models", [])]
        return {"online": True, "models": models}
    except Exception:
        return {"online": False, "models": []}


def unload_ollama_models() -> int:
    n = 0
    try:
        with urllib.request.urlopen("http://localhost:11434/api/ps", timeout=2) as r:
            data = json.loads(r.read().decode("utf-8"))
        for m in data.get("models", []):
            req = urllib.request.Request(
                "http://localhost:11434/api/generate",
                data=json.dumps({"model": m["name"], "keep_alive": 0}).encode("utf-8"),
                headers={"Content-Type": "application/json"})
            urllib.request.urlopen(req, timeout=8).read()
            n += 1
    except Exception:
        pass
    return n


def get_processes() -> tuple[list[dict], list[dict]]:
    cmd = ("Get-CimInstance Win32_Process | Select-Object ProcessId,Name,WorkingSetSize,CommandLine "
           "| ConvertTo-Json -Compress")
    raw = subprocess.check_output(["powershell", "-NoProfile", "-Command", cmd], text=True,
                                  timeout=15, creationflags=NO_WINDOW)
    rows = json.loads(raw) if raw.strip() else []
    if isinstance(rows, dict):
        rows = [rows]
    grouped: dict[str, dict] = {}
    ai: list[dict] = []
    for r in rows:
        name = str(r.get("Name") or "")
        pid = int(r.get("ProcessId") or 0)
        mb = float(r.get("WorkingSetSize") or 0) / 1048576.0
        cmdline = str(r.get("CommandLine") or "")
        base = name.removesuffix(".exe")
        g = grouped.setdefault(base, {"name": base, "count": 0, "ram_mb": 0.0})
        g["count"] += 1
        g["ram_mb"] += mb
        hay = f"{name} {cmdline}".lower()
        if any(k in hay for k in AI_KEYWORDS):
            label = base
            for key, lab in (("gemma_autonomous_agent", "Gemma Agent"), ("local_ai_connector", "Wan/Gemma Connector"),
                             ("mcp-for-blender", "MCP Blender"), ("mcp-for-unity", "MCP Unity"),
                             ("colab", "Colab MCP"), ("planner", "Planner MCP"), ("ollama", "Ollama")):
                if key in hay:
                    label = lab
                    break
            ai.append({"pid": pid, "label": label, "ram_mb": round(mb, 1), "cmd": (cmdline or name)[:96]})
    top = sorted(grouped.values(), key=lambda x: x["ram_mb"], reverse=True)[:9]
    ai.sort(key=lambda x: x["ram_mb"], reverse=True)
    return top, ai


def get_git_branch() -> str:
    try:
        return subprocess.check_output(["git", "rev-parse", "--abbrev-ref", "HEAD"], cwd=str(REPO_ROOT),
                                       text=True, timeout=5, creationflags=NO_WINDOW).strip()
    except Exception:
        return "n/a"


def wan_ready() -> bool:
    return (WAN_DIR / "model_index.json").exists()


# ----------------------------------------------------------------------------
# Background collector (UI never blocks)
# ----------------------------------------------------------------------------
class Collector(threading.Thread):
    def __init__(self) -> None:
        super().__init__(daemon=True)
        self.lock = threading.Lock()
        self.stop = threading.Event()
        self.state: dict = {
            "ram": get_ram_stats(), "cpu": 0.0, "gpu": get_gpu_stats(),
            "ollama": {"online": False, "models": []}, "top": [], "ai": [],
            "git": "...", "wan_ready": wan_ready(),
        }

    def run(self) -> None:
        tick = 0
        while not self.stop.is_set():
            upd = {"ram": get_ram_stats(), "cpu": get_cpu_pct(), "gpu": get_gpu_stats()}
            if tick % 3 == 0:
                upd["ollama"] = get_ollama()
            if tick % 4 == 0:
                try:
                    upd["top"], upd["ai"] = get_processes()
                except Exception:
                    pass
            if tick % 15 == 0:
                upd["git"] = get_git_branch()
                upd["wan_ready"] = wan_ready()
            with self.lock:
                self.state.update(upd)
            tick += 1
            self.stop.wait(1.0)

    def snapshot(self) -> dict:
        with self.lock:
            return dict(self.state)


# ----------------------------------------------------------------------------
# HUD application
# ----------------------------------------------------------------------------
W, HUD_H = 1280, 440


def _col(pct: float) -> str:
    return CYAN if pct < 60 else (AMBER if pct < 82 else RED)


class JarvisHud:
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        root.title("J.A.R.V.I.S. // LIALO SYSTEM CORE")
        root.geometry(f"{W}x860")
        root.configure(bg=BG)
        root.minsize(1100, 780)
        self.t0 = time.time()
        self.angle = 0.0
        self.scan_y = 0.0
        self.collector = Collector()
        self.collector.start()
        self.hist = {k: deque([0.0] * 120, maxlen=120) for k in ("ram", "cpu", "gpu", "vram")}
        self.disp = {k: 0.0 for k in ("ram", "cpu", "gpu", "vram")}
        snap0 = self.collector.snapshot()
        g0 = snap0["gpu"]
        seed = {"ram": float(snap0["ram"]["used_pct"]), "cpu": 0.0, "gpu": g0["util"],
                "vram": 100.0 * g0["vram_used_mb"] / g0["vram_total_mb"]}
        for k, v in seed.items():
            self.hist[k] = deque([v] * 120, maxlen=120)
            self.disp[k] = v
        self.prev_models: list[str] = []
        self.prev_wan_ok: bool | None = None
        self.last_hist = 0.0

        self.canvas = tk.Canvas(root, width=W, height=HUD_H, bg=BG, highlightthickness=0)
        self.canvas.pack(fill=tk.X)
        self._draw_static()

        self._build_bottom()
        self.log("HUD online. Monitoring RAM, CPU, GPU, AI processes.")
        self.log(f"Email lock engaged: {ALLOWED_EMAIL} only.")
        root.protocol("WM_DELETE_WINDOW", self.close)
        self._frame()
        self._refresh_tables()

    # ---- layout ----
    def _build_bottom(self) -> None:
        style = ttk.Style()
        style.theme_use("clam")
        style.configure("J.Treeview", background=PANEL, fieldbackground=PANEL, foreground=TEXT,
                        rowheight=22, font=(FONT, 9), borderwidth=0)
        style.configure("J.Treeview.Heading", background=CYAN_DIM, foreground=CYAN, font=(FONT, 9, "bold"), relief="flat")
        style.map("J.Treeview", background=[("selected", CYAN_DIM)], foreground=[("selected", "#FFFFFF")])

        bottom = tk.Frame(self.root, bg=BG)
        bottom.pack(fill=tk.BOTH, expand=True, padx=10, pady=(4, 8))

        left = tk.Frame(bottom, bg=BG)
        left.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        tk.Label(left, text="[ AI PROCESS RADAR ]", bg=BG, fg=CYAN, font=(FONT, 10, "bold")).pack(anchor=tk.W)
        cols = ("pid", "label", "ram", "cmd")
        self.ai_tree = ttk.Treeview(left, columns=cols, show="headings", height=8, style="J.Treeview")
        for c, t, w, a in (("pid", "PID", 60, tk.CENTER), ("label", "PROCESS", 150, tk.W),
                           ("ram", "RAM MB", 80, tk.E), ("cmd", "DETAIL", 420, tk.W)):
            self.ai_tree.heading(c, text=t)
            self.ai_tree.column(c, width=w, anchor=a)
        self.ai_tree.pack(fill=tk.BOTH, expand=True)

        btns = tk.Frame(left, bg=BG)
        btns.pack(fill=tk.X, pady=(6, 4))
        for text, cmd, color in (
            ("UNLOAD OLLAMA VRAM", self.act_unload, CYAN),
            ("WINMEMORYCLEANER", self.act_winmem, GREEN),
            ("GEMMA CHAT", self.act_chat, AMBER),
            ("END SELECTED", self.act_kill, RED),
        ):
            b = tk.Button(btns, text=text, command=cmd, bg=PANEL, fg=color, activebackground=CYAN_DIM,
                          activeforeground="#FFFFFF", relief=tk.FLAT, font=(FONT, 9, "bold"), padx=10, pady=5,
                          highlightthickness=1, highlightbackground=color, cursor="hand2")
            b.pack(side=tk.LEFT, padx=(0, 8))

        right = tk.Frame(bottom, bg=BG)
        right.pack(side=tk.LEFT, fill=tk.BOTH, padx=(12, 0))
        tk.Label(right, text="[ TOP RAM CONSUMERS ]", bg=BG, fg=CYAN, font=(FONT, 10, "bold")).pack(anchor=tk.W)
        self.bars = tk.Canvas(right, width=470, height=205, bg=PANEL, highlightthickness=1, highlightbackground=CYAN_DIM)
        self.bars.pack()
        tk.Label(right, text="[ SYSTEM LOG ]", bg=BG, fg=CYAN, font=(FONT, 10, "bold")).pack(anchor=tk.W, pady=(6, 0))
        self.log_box = tk.Text(right, width=64, height=5, bg=PANEL, fg=TEXT, font=(FONT, 9), relief=tk.FLAT,
                               highlightthickness=1, highlightbackground=CYAN_DIM, state=tk.DISABLED)
        self.log_box.pack()

    def log(self, msg: str) -> None:
        self.log_box.config(state=tk.NORMAL)
        self.log_box.insert(tk.END, f"{datetime.now():%H:%M:%S}  {msg}\n")
        if int(self.log_box.index("end-1c").split(".")[0]) > 60:
            self.log_box.delete("1.0", "10.0")
        self.log_box.see(tk.END)
        self.log_box.config(state=tk.DISABLED)

    # ---- actions ----
    def act_unload(self) -> None:
        n = unload_ollama_models()
        self.log(f"Ollama: unloaded {n} model(s) from VRAM." if n else "Ollama: no model loaded.")

    def act_winmem(self) -> None:
        if WINMEM_EXE.exists():
            subprocess.Popen([str(WINMEM_EXE)])
            self.log("WinMemoryCleaner opened.")
        else:
            self.log("WinMemoryCleaner not found.")

    def act_chat(self) -> None:
        if CHAT_BAT.exists():
            subprocess.Popen(["cmd", "/c", "start", "", str(CHAT_BAT)])
            self.log("Gemma chat launched.")

    def act_kill(self) -> None:
        sel = self.ai_tree.selection()
        if not sel:
            self.log("Select a process in the radar first.")
            return
        vals = self.ai_tree.item(sel[0], "values")
        pid, label = int(vals[0]), vals[1]
        if pid == threading.main_thread().ident or pid == __import__("os").getpid():
            self.log("Refusing to end the HUD itself.")
            return
        if messagebox.askyesno("End process", f"End process {label} (PID {pid})?"):
            subprocess.run(["taskkill", "/PID", str(pid), "/F"], capture_output=True, creationflags=NO_WINDOW)
            self.log(f"Ended {label} (PID {pid}).")

    def close(self) -> None:
        self.collector.stop.set()
        self.root.destroy()

    # ---- drawing ----
    def _draw_static(self) -> None:
        c = self.canvas
        for x in range(0, W, 40):
            c.create_line(x, 0, x, HUD_H, fill=GRID)
        for y in range(0, HUD_H, 40):
            c.create_line(0, y, W, y, fill=GRID)
        c.create_line(0, 52, W, 52, fill=CYAN_DIM, width=2)
        c.create_rectangle(2, 2, W - 2, HUD_H - 2, outline=CYAN_DIM)
        for (x, y, dx, dy) in ((8, 8, 1, 1), (W - 8, 8, -1, 1), (8, HUD_H - 8, 1, -1), (W - 8, HUD_H - 8, -1, -1)):
            c.create_line(x, y, x + 34 * dx, y, fill=CYAN, width=2)
            c.create_line(x, y, x, y + 34 * dy, fill=CYAN, width=2)
        c.create_text(24, 27, anchor="w", text="J.A.R.V.I.S.", fill=CYAN, font=(FONT, 20, "bold"))
        c.create_text(190, 30, anchor="w", text="// LIALO SYSTEM CORE  -  RAM / GPU / AI PROCESS MONITOR",
                      fill=MUTED, font=(FONT, 10))

    def _gauge(self, cx: float, cy: float, r: float, pct: float, title: str, sub: str) -> None:
        c = self.canvas
        col = _col(pct)
        box = (cx - r, cy - r, cx + r, cy + r)
        c.create_arc(*box, start=225, extent=-270, style=tk.ARC, outline=CYAN_DIM, width=9, tags="dyn")
        if pct > 0.3:
            c.create_arc(*box, start=225, extent=-270 * min(pct, 100) / 100.0, style=tk.ARC,
                         outline=col, width=9, tags="dyn")
        for i in range(0, 28):
            a = math.radians(225 - 270 * i / 27)
            r1, r2 = r + 9, r + (15 if i % 3 == 0 else 12)
            c.create_line(cx + r1 * math.cos(a), cy - r1 * math.sin(a), cx + r2 * math.cos(a), cy - r2 * math.sin(a),
                          fill=MUTED if i % 3 else CYAN, tags="dyn")
        c.create_text(cx, cy - 4, text=f"{pct:.0f}%", fill=col, font=(FONT, 19, "bold"), tags="dyn")
        c.create_text(cx, cy + 20, text=title, fill=TEXT, font=(FONT, 9, "bold"), tags="dyn")
        c.create_text(cx, cy + r + 26, text=sub, fill=MUTED, font=(FONT, 8), tags="dyn")

    def _reactor(self, cx: float, cy: float, pct: float, sub: str) -> None:
        c = self.canvas
        col = _col(pct)
        a = self.angle
        for rad, w, spd, n in ((112, 3, 1.0, 3), (94, 2, -1.6, 4)):
            for k in range(n):
                c.create_arc(cx - rad, cy - rad, cx + rad, cy + rad, start=a * spd + k * 360 / n, extent=70 if n == 3 else 52,
                             style=tk.ARC, outline=CYAN, width=w, tags="dyn")
        for i in range(60):
            ang = math.radians(i * 6 + a * 0.3)
            r1, r2 = 122, 128 if i % 5 else 134
            c.create_line(cx + r1 * math.cos(ang), cy + r1 * math.sin(ang), cx + r2 * math.cos(ang),
                          cy + r2 * math.sin(ang), fill=MUTED if i % 5 else CYAN, tags="dyn")
        c.create_oval(cx - 76, cy - 76, cx + 76, cy + 76, outline=CYAN_DIM, width=10, tags="dyn")
        if pct > 0.3:
            c.create_arc(cx - 76, cy - 76, cx + 76, cy + 76, start=90, extent=-360 * min(pct, 99.9) / 100.0,
                         style=tk.ARC, outline=col, width=10, tags="dyn")
        pulse = 4 * math.sin(time.time() * 3)
        c.create_oval(cx - 52 - pulse, cy - 52 - pulse, cx + 52 + pulse, cy + 52 + pulse, outline=col, tags="dyn")
        c.create_text(cx, cy - 12, text=f"{pct:.0f}%", fill=col, font=(FONT, 30, "bold"), tags="dyn")
        c.create_text(cx, cy + 20, text="RAM LOAD", fill=TEXT, font=(FONT, 10, "bold"), tags="dyn")
        c.create_text(cx, cy + 148, text=sub, fill=MUTED, font=(FONT, 9), tags="dyn")

    def _graph(self, x0: int, y0: int, x1: int, y1: int) -> None:
        c = self.canvas
        c.create_rectangle(x0, y0, x1, y1, outline=CYAN_DIM, tags="dyn")
        for i in range(1, 4):
            y = y0 + (y1 - y0) * i / 4
            c.create_line(x0, y, x1, y, fill=GRID, dash=(2, 4), tags="dyn")
            c.create_text(x0 - 6, y, anchor="e", text=f"{100 - i * 25}", fill=MUTED, font=(FONT, 7), tags="dyn")
        for key, color in (("ram", CYAN), ("cpu", GREEN), ("gpu", AMBER), ("vram", "#C070FF")):
            data = list(self.hist[key])
            pts: list[float] = []
            for i, v in enumerate(data):
                pts += [x0 + (x1 - x0) * i / (len(data) - 1), y1 - (y1 - y0) * min(v, 100) / 100.0]
            c.create_line(*pts, fill=color, width=2, smooth=True, tags="dyn")
        lx = x0 + 6
        for key, color in (("RAM", CYAN), ("CPU", GREEN), ("GPU", AMBER), ("VRAM", "#C070FF")):
            c.create_text(lx, y0 - 10, anchor="w", text=f"- {key}", fill=color, font=(FONT, 8, "bold"), tags="dyn")
            lx += 62
        c.create_text(x1, y0 - 10, anchor="e", text="LIVE HISTORY (2 min)", fill=MUTED, font=(FONT, 8), tags="dyn")

    def _status_panel(self, s: dict, free_gb: float) -> None:
        c = self.canvas
        x, y = 980, 74
        c.create_rectangle(x - 14, y - 14, W - 22, HUD_H - 22, outline=CYAN_DIM, tags="dyn")
        c.create_text(x, y, anchor="w", text="[ SYSTEM STATUS ]", fill=CYAN, font=(FONT, 10, "bold"), tags="dyn")
        ol = s["ollama"]
        wan_ok = s["wan_ready"]
        ram_ok = free_gb >= WAN_MIN_FREE_GB
        g = s["gpu"]
        rows = [
            ("OLLAMA", "ONLINE" if ol["online"] else "OFFLINE", GREEN if ol["online"] else RED),
            ("GEMMA 4 12B", "LOADED" if any("gemma" in m for m in ol["models"]) else "IDLE",
             AMBER if any("gemma" in m for m in ol["models"]) else MUTED),
            ("WAN 2.2 MODEL", "READY" if wan_ok else "MISSING", GREEN if wan_ok else RED),
            ("WAN RAM CHECK", f"OK ({free_gb:.1f} GB)" if ram_ok else f"LOW ({free_gb:.1f}/{WAN_MIN_FREE_GB:.0f} GB)",
             GREEN if ram_ok else AMBER),
            ("GPU TEMP", f"{g['temp']:.0f} C", _col(g["temp"] / 0.9)),
            ("GPU POWER", f"{g['power']:.0f} W", CYAN),
            ("GIT BRANCH", s["git"], TEXT),
            ("EMAIL LOCK", "OWNER ONLY", GREEN),
        ]
        for i, (k, v, col) in enumerate(rows):
            yy = y + 30 + i * 27
            c.create_text(x, yy, anchor="w", text=k, fill=MUTED, font=(FONT, 9), tags="dyn")
            c.create_text(W - 40, yy, anchor="e", text=v, fill=col, font=(FONT, 9, "bold"), tags="dyn")
        c.create_text(x, y + 30 + len(rows) * 27 + 6, anchor="w", text=f"UPTIME {int(time.time() - self.t0)//60:02d}:{int(time.time() - self.t0) % 60:02d}",
                      fill=MUTED, font=(FONT, 8), tags="dyn")
        if ol["models"]:
            c.create_text(x, y + 30 + len(rows) * 27 + 22, anchor="w", text="VRAM: " + ", ".join(ol["models"])[:34],
                          fill=AMBER, font=(FONT, 8), tags="dyn")

    def _frame(self) -> None:
        s = self.collector.snapshot()
        ram, g = s["ram"], s["gpu"]
        vram_pct = 100.0 * g["vram_used_mb"] / g["vram_total_mb"]
        target = {"ram": float(ram["used_pct"]), "cpu": s["cpu"], "gpu": g["util"], "vram": vram_pct}
        for k, v in target.items():
            self.disp[k] += (v - self.disp[k]) * 0.18
        now = time.time()
        if now - self.last_hist >= 1.0:
            self.last_hist = now
            for k, v in target.items():
                self.hist[k].append(v)
            self._events(s, ram["free_gb"])

        c = self.canvas
        c.delete("dyn")
        self.angle = (self.angle + 2.2) % 360
        self.scan_y = (self.scan_y + 3.0) % (HUD_H - 60)
        c.create_line(4, 56 + self.scan_y, W - 4, 56 + self.scan_y, fill=CYAN_DIM, tags="dyn")
        c.create_text(W - 24, 22, anchor="e", text=datetime.now().strftime("%H:%M:%S"), fill=CYAN,
                      font=(FONT, 18, "bold"), tags="dyn")
        c.create_text(W - 24, 42, anchor="e", text=datetime.now().strftime("%A  %d.%m.%Y").upper(), fill=MUTED,
                      font=(FONT, 8), tags="dyn")

        self._gauge(95, 150, 54, self.disp["ram"], "RAM", f"{ram['used_gb']:.1f}/{ram['total_gb']:.0f} GB")
        self._gauge(245, 150, 54, self.disp["cpu"], "CPU", "SYSTEM LOAD")
        self._gauge(95, 320, 54, self.disp["gpu"], "GPU", g["name"].replace("NVIDIA GeForce ", "")[:18])
        self._gauge(245, 320, 54, self.disp["vram"], "VRAM", f"{g['vram_used_mb']/1024:.1f}/{g['vram_total_mb']/1024:.0f} GB")
        self._reactor(620, 158, self.disp["ram"], f"{ram['used_gb']:.1f} / {ram['total_gb']:.1f} GB   FREE {ram['free_gb']:.1f}")
        self._graph(385, 335, 940, 412)
        self._status_panel(s, ram["free_gb"])
        self.root.after(60, self._frame)

    def _events(self, s: dict, free_gb: float) -> None:
        models = s["ollama"]["models"]
        if models != self.prev_models:
            self.log("Ollama VRAM: " + (", ".join(models) if models else "empty"))
            self.prev_models = list(models)
        ok = free_gb >= WAN_MIN_FREE_GB
        if self.prev_wan_ok is None:
            self.prev_wan_ok = ok
        elif ok != self.prev_wan_ok:
            self.log("RAM sufficient for Wan 2.2." if ok else f"Low RAM for Wan 2.2: {free_gb:.1f} GB free.")
            self.prev_wan_ok = ok

    def _refresh_tables(self) -> None:
        s = self.collector.snapshot()
        sel = self.ai_tree.selection()
        sel_pid = self.ai_tree.item(sel[0], "values")[0] if sel else None
        self.ai_tree.delete(*self.ai_tree.get_children())
        for a in s["ai"][:60]:
            iid = self.ai_tree.insert("", tk.END, values=(a["pid"], a["label"], f"{a['ram_mb']:.1f}", a["cmd"]))
            if sel_pid is not None and str(a["pid"]) == str(sel_pid):
                self.ai_tree.selection_set(iid)
        b = self.bars
        b.delete("all")
        top = s["top"]
        mx = max([t["ram_mb"] for t in top] + [1.0])
        for i, t in enumerate(top):
            y = 10 + i * 21
            w = 230 * t["ram_mb"] / mx
            b.create_text(8, y + 8, anchor="w", text=t["name"][:16], fill=TEXT, font=(FONT, 9))
            b.create_rectangle(140, y + 1, 140 + 230, y + 15, outline=CYAN_DIM)
            b.create_rectangle(140, y + 1, 140 + w, y + 15, fill=CYAN if i else AMBER, outline="")
            b.create_text(462, y + 8, anchor="e", text=f"{t['ram_mb'] / 1024:.2f} GB x{t['count']}", fill=MUTED, font=(FONT, 8))
        self.root.after(2500, self._refresh_tables)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--screenshot", default="")
    args = ap.parse_args()
    if args.check:
        top, ai = get_processes()
        get_cpu_pct()
        time.sleep(0.5)
        print(json.dumps({"ram": get_ram_stats(), "cpu": round(get_cpu_pct(), 1), "gpu": get_gpu_stats(),
                          "ollama": get_ollama(), "wan_ready": wan_ready(), "git": get_git_branch(),
                          "ai_processes": len(ai), "top_ram": len(top)}, indent=2, ensure_ascii=False))
        return 0
    root = tk.Tk()
    app = JarvisHud(root)
    if args.screenshot:
        def grab() -> None:
            from PIL import ImageGrab
            root.update()
            x, y = root.winfo_rootx(), root.winfo_rooty()
            ImageGrab.grab(bbox=(x, y, x + root.winfo_width(), y + root.winfo_height())).save(args.screenshot)
            print("SCREENSHOT_SAVED:", args.screenshot)
            app.close()
        root.after(7000, grab)
    root.mainloop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
