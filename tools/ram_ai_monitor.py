#!/usr/bin/env python3
"""Simple Desktop UI Monitor for System RAM, GPU VRAM, Top Processes & Running AI Processes.

Usage:
  python tools/ram_ai_monitor.py          # Launch Tkinter UI
  python tools/ram_ai_monitor.py --check  # Print JSON snapshot once (for verification)
"""

from __future__ import annotations

import argparse
import ctypes
import json
import subprocess
import tkinter as tk
from pathlib import Path
from tkinter import ttk
import urllib.request

AI_KEYWORDS = (
    "ollama",
    "gemma",
    "wan2",
    "local_ai_connector",
    "antigravity",
    "claude",
    "mcp",
    "colab",
    "planner",
    "language_server",
    "llamacpp",
    "diffusers",
)

WINMEM_EXE = Path(r"D:\ai_tools\WinMemoryCleaner\WinMemoryCleaner.exe")


class _MEMORYSTATUSEX(ctypes.Structure):
    _fields_ = [
        ("dwLength", ctypes.c_ulong),
        ("dwMemoryLoad", ctypes.c_ulong),
        ("ullTotalPhys", ctypes.c_ulonglong),
        ("ullAvailPhys", ctypes.c_ulonglong),
        ("ullTotalPageFile", ctypes.c_ulonglong),
        ("ullAvailPageFile", ctypes.c_ulonglong),
        ("ullTotalVirtual", ctypes.c_ulonglong),
        ("ullAvailVirtual", ctypes.c_ulonglong),
        ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
    ]


def get_ram_stats() -> dict:
    st = _MEMORYSTATUSEX()
    st.dwLength = ctypes.sizeof(_MEMORYSTATUSEX)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(st))
    total_gb = st.ullTotalPhys / (1024 ** 3)
    avail_gb = st.ullAvailPhys / (1024 ** 3)
    used_gb = total_gb - avail_gb
    return {
        "total_gb": round(total_gb, 2),
        "used_gb": round(used_gb, 2),
        "free_gb": round(avail_gb, 2),
        "used_pct": int(st.dwMemoryLoad),
    }


def get_gpu_stats() -> str:
    try:
        out = subprocess.check_output(
            ["nvidia-smi", "--query-gpu=name,utilization.gpu,memory.used,memory.total", "--format=csv,noheader"],
            text=True,
            timeout=3,
            creationflags=subprocess.CREATE_NO_WINDOW if hasattr(subprocess, "CREATE_NO_WINDOW") else 0,
        ).strip()
        return out or "GPU nedostupna"
    except Exception:
        return "GPU nedostupna"


def get_ollama_loaded_models() -> list[str]:
    try:
        with urllib.request.urlopen("http://localhost:11434/api/ps", timeout=1.5) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        return [
            f"{m.get('name', '?')} ({round(m.get('size_vram', 0) / (1024 ** 3), 2)} GB VRAM)"
            for m in data.get("models", [])
        ]
    except Exception:
        return []


def get_processes_snapshot() -> tuple[list[dict], list[dict]]:
    ps_cmd = (
        "$procs = Get-CimInstance Win32_Process | Select-Object ProcessId, Name, WorkingSetSize, CommandLine; "
        "$procs | ConvertTo-Json -Compress"
    )
    flags = subprocess.CREATE_NO_WINDOW if hasattr(subprocess, "CREATE_NO_WINDOW") else 0
    raw = subprocess.check_output(["powershell", "-NoProfile", "-Command", ps_cmd], text=True, timeout=10, creationflags=flags)
    rows = json.loads(raw) if raw.strip() else []
    if isinstance(rows, dict):
        rows = [rows]

    grouped: dict[str, dict] = {}
    ai_list: list[dict] = []

    for r in rows:
        name = str(r.get("Name") or "")
        pid = int(r.get("ProcessId") or 0)
        ws_mb = float(r.get("WorkingSetSize") or 0) / (1024 * 1024)
        cmd = str(r.get("CommandLine") or "")

        base = name.removesuffix(".exe")
        if base not in grouped:
            grouped[base] = {"name": base, "count": 0, "ram_mb": 0.0}
        grouped[base]["count"] += 1
        grouped[base]["ram_mb"] += ws_mb

        hay = f"{name} {cmd}".lower()
        if any(kw in hay for kw in AI_KEYWORDS):
            label = name
            if "gemma_autonomous_agent" in hay:
                label = "Gemma Autonomous Agent"
            elif "local_ai_connector" in hay:
                label = "Local AI Connector (Wan/Gemma)"
            elif "mcp-for-blender" in hay:
                label = "MCP Blender"
            elif "mcp-for-unity" in hay:
                label = "MCP Unity"
            elif "colab" in hay:
                label = "Colab MCP"
            elif "planner" in hay:
                label = "Goal Planner MCP"
            ai_list.append({
                "pid": pid,
                "label": label,
                "ram_mb": round(ws_mb, 1),
                "cmd": cmd[:110] if cmd else name,
            })

    top_ram = sorted(grouped.values(), key=lambda x: x["ram_mb"], reverse=True)[:15]
    for t in top_ram:
        t["ram_mb"] = round(t["ram_mb"], 0)
    ai_list.sort(key=lambda x: x["ram_mb"], reverse=True)
    return top_ram, ai_list


class RamAiMonitorApp:
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.root.title("LIALO — RAM & AI Process Monitor")
        self.root.geometry("920x640")
        self.root.configure(bg="#17110C")

        style = ttk.Style()
        style.theme_use("clam")
        style.configure("TFrame", background="#17110C")
        style.configure("TLabel", background="#17110C", foreground="#F0E4CB", font=("Segoe UI", 10))
        style.configure("Header.TLabel", background="#17110C", foreground="#D6A84C", font=("Segoe UI", 12, "bold"))
        style.configure("Treeview", background="#221912", fieldbackground="#221912", foreground="#F0E4CB", rowheight=24)
        style.configure("Treeview.Heading", background="#2E2218", foreground="#FFE076", font=("Segoe UI", 9, "bold"))

        top = ttk.Frame(root, padding=12)
        top.pack(fill=tk.X)

        self.ram_lbl = ttk.Label(top, text="RAM: nacitam...", style="Header.TLabel")
        self.ram_lbl.pack(anchor=tk.W)
        self.ram_bar = ttk.Progressbar(top, length=880, mode="determinate", maximum=100)
        self.ram_bar.pack(fill=tk.X, pady=(4, 6))

        self.gpu_lbl = ttk.Label(top, text="GPU: nacitam...")
        self.gpu_lbl.pack(anchor=tk.W)
        self.ollama_lbl = ttk.Label(top, text="Ollama modely ve VRAM: ...")
        self.ollama_lbl.pack(anchor=tk.W, pady=(2, 8))

        btns = ttk.Frame(top)
        btns.pack(fill=tk.X)
        tk.Button(btns, text="Obnovit ted", command=self.refresh, bg="#2E2218", fg="#FFE076", relief=tk.FLAT, padx=10, pady=4).pack(side=tk.LEFT, padx=(0, 8))
        tk.Button(btns, text="Uvolnit Ollama VRAM", command=self.unload_ollama, bg="#3B2314", fg="#F0E4CB", relief=tk.FLAT, padx=10, pady=4).pack(side=tk.LEFT, padx=(0, 8))
        if WINMEM_EXE.exists():
            tk.Button(btns, text="Otevrit WinMemoryCleaner", command=lambda: subprocess.Popen([str(WINMEM_EXE)]), bg="#243520", fg="#F0E4CB", relief=tk.FLAT, padx=10, pady=4).pack(side=tk.LEFT)

        mid = ttk.Frame(root, padding=(12, 4))
        mid.pack(fill=tk.BOTH, expand=True)

        ttk.Label(mid, text="Bežící AI procesy (Gemma / Wan / Ollama / Antigravity / Claude / MCP)", style="Header.TLabel").pack(anchor=tk.W, pady=(4, 4))
        self.ai_tree = ttk.Treeview(mid, columns=("pid", "label", "ram", "cmd"), show="headings", height=9)
        self.ai_tree.heading("pid", text="PID")
        self.ai_tree.heading("label", text="AI Proces")
        self.ai_tree.heading("ram", text="RAM (MB)")
        self.ai_tree.heading("cmd", text="Detail / Prikaz")
        self.ai_tree.column("pid", width=70, anchor=tk.CENTER)
        self.ai_tree.column("label", width=210)
        self.ai_tree.column("ram", width=95, anchor=tk.E)
        self.ai_tree.column("cmd", width=500)
        self.ai_tree.pack(fill=tk.BOTH, expand=True, pady=(0, 8))

        ttk.Label(mid, text="Top procesy podle vyuziti RAM", style="Header.TLabel").pack(anchor=tk.W, pady=(4, 4))
        self.ram_tree = ttk.Treeview(mid, columns=("name", "count", "ram_mb", "ram_gb"), show="headings", height=9)
        self.ram_tree.heading("name", text="Proces")
        self.ram_tree.heading("count", text="Pocet")
        self.ram_tree.heading("ram_mb", text="RAM (MB)")
        self.ram_tree.heading("ram_gb", text="RAM (GB)")
        self.ram_tree.column("name", width=340)
        self.ram_tree.column("count", width=90, anchor=tk.CENTER)
        self.ram_tree.column("ram_mb", width=120, anchor=tk.E)
        self.ram_tree.column("ram_gb", width=120, anchor=tk.E)
        self.ram_tree.pack(fill=tk.BOTH, expand=True)

        self.refresh()
        self.root.after(2500, self._auto_loop)

    def unload_ollama(self) -> None:
        try:
            with urllib.request.urlopen("http://localhost:11434/api/ps", timeout=2) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            for m in data.get("models", []):
                payload = json.dumps({"model": m["name"], "keep_alive": 0}).encode("utf-8")
                req = urllib.request.Request("http://localhost:11434/api/generate", data=payload, headers={"Content-Type": "application/json"})
                urllib.request.urlopen(req, timeout=5).read()
        except Exception:
            pass
        self.refresh()

    def _auto_loop(self) -> None:
        self.refresh()
        self.root.after(2500, self._auto_loop)

    def refresh(self) -> None:
        ram = get_ram_stats()
        self.ram_lbl.config(
            text=f"RAM: pouzito {ram['used_gb']} GB / {ram['total_gb']} GB ({ram['used_pct']} %)  |  Volno: {ram['free_gb']} GB"
        )
        self.ram_bar["value"] = ram["used_pct"]
        self.gpu_lbl.config(text=f"GPU: {get_gpu_stats()}")
        models = get_ollama_loaded_models()
        self.ollama_lbl.config(text="Ollama modely ve VRAM: " + (", ".join(models) if models else "zadne (VRAM volna)"))

        top_ram, ai_list = get_processes_snapshot()
        self.ai_tree.delete(*self.ai_tree.get_children())
        for a in ai_list:
            self.ai_tree.insert("", tk.END, values=(a["pid"], a["label"], f"{a['ram_mb']:.1f}", a["cmd"]))

        self.ram_tree.delete(*self.ram_tree.get_children())
        for t in top_ram:
            self.ram_tree.insert("", tk.END, values=(t["name"], t["count"], f"{int(t['ram_mb'])}", f"{t['ram_mb'] / 1024.0:.2f}"))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    if args.check:
        top_ram, ai_list = get_processes_snapshot()
        print(json.dumps({
            "ram": get_ram_stats(),
            "gpu": get_gpu_stats(),
            "ollama_models": get_ollama_loaded_models(),
            "ai_processes_count": len(ai_list),
            "top_ram_count": len(top_ram),
        }, indent=2, ensure_ascii=False))
        return 0
    root = tk.Tk()
    RamAiMonitorApp(root)
    root.mainloop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
