#!/usr/bin/env python3
"""Varianta B: 100% Local Autonomous Gemma 4 12B Agent (Wan 2.2 + Git/GitHub + Locked Email).

SECURITY INVARIANTS (HARD-CODED):
1. Emails may ONLY ever be sent TO `arnost.stew@gmail.com`. Any other recipient is blocked.
2. Personal mailbox `arnost.stew@gmail.com` is NEVER read, modified, or accessed.
3. Git/GitHub tool blocks destructive flags (`--force`, `-f`, `reset --hard`, `clean -f`, `branch -D`).

Usage:
  python tools/gemma_autonomous_agent.py "Generate a short Wan 2.2 tavern video and email status to me"
  python tools/gemma_autonomous_agent.py --self-test
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import smtplib
import subprocess
import sys
import tempfile
import urllib.request
from email.message import EmailMessage
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
CONNECTOR = REPO_ROOT / "tools" / "local_ai_connector.py"
OLLAMA_CHAT_URL = "http://localhost:11434/api/chat"
GEMMA_MODEL = "gemma4:12b"

# HARD-CODED SECURITY LOCK: ONLY this recipient is ever allowed.
ALLOWED_EMAIL_RECIPIENT = "arnostju@gmail.com"
MEMORY_FILE = Path.home() / ".gemma_agent_memory.json"
MAX_MEMORY_MESSAGES = 24

ALLOWED_GIT_PREFIXES = ("status", "log", "diff", "branch", "show", "add", "commit", "push", "pull", "fetch")
FORBIDDEN_GIT_TOKENS = {"--force", "-f", "--hard", "reset", "clean", "-D", "--delete"}

TOOLS_SCHEMA = [
    {
        "type": "function",
        "function": {
            "name": "generate_wan_video",
            "description": "Generate a local MP4 video using Wan 2.2 TI2V 5B.",
            "parameters": {
                "type": "object",
                "properties": {
                    "prompt": {"type": "string", "description": "Visual English prompt for Wan 2.2"},
                    "out_path": {"type": "string", "description": "Absolute or repo-relative .mp4 output path"},
                    "frames": {"type": "integer", "default": 17},
                    "width": {"type": "integer", "default": 512},
                    "height": {"type": "integer", "default": 320},
                    "steps": {"type": "integer", "default": 12},
                },
                "required": ["prompt", "out_path"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "run_git_command",
            "description": "Run a safe, non-destructive git command in D:\\downpour-godot (status, log, diff, add, commit, push, pull).",
            "parameters": {
                "type": "object",
                "properties": {
                    "args": {
                        "type": "array",
                        "items": {"type": "string"},
                        "description": "Arguments after 'git', e.g. ['status', '--short']",
                    }
                },
                "required": ["args"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "send_email_to_owner",
            "description": f"Send a report or generated video strictly to {ALLOWED_EMAIL_RECIPIENT}. No other recipient is permitted.",
            "parameters": {
                "type": "object",
                "properties": {
                    "subject": {"type": "string"},
                    "body_markdown": {"type": "string"},
                    "attachment_path": {"type": "string", "default": ""},
                    "attachment_paths": {
                        "type": "array",
                        "items": {"type": "string"},
                        "description": "Optional list of file paths to attach",
                    },
                    "to": {"type": "string", "default": ALLOWED_EMAIL_RECIPIENT},
                },
                "required": ["subject", "body_markdown"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "list_project_files",
            "description": "List files in a directory inside D:\\downpour-godot (read-only).",
            "parameters": {
                "type": "object",
                "properties": {
                    "rel_dir": {"type": "string", "default": "docs"},
                },
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "read_project_file",
            "description": "Read a text/markdown/GDScript file inside D:\\downpour-godot (max 12000 chars).",
            "parameters": {
                "type": "object",
                "properties": {
                    "rel_path": {"type": "string"},
                },
                "required": ["rel_path"],
            },
        },
    },
]


def _assert_allowed_recipient(to_addr: str | None) -> str:
    clean = (to_addr or ALLOWED_EMAIL_RECIPIENT).strip().lower()
    if clean != ALLOWED_EMAIL_RECIPIENT.lower():
        raise PermissionError(
            f"BLOCKED: Recipient '{to_addr}' is forbidden. Emails may ONLY be sent to {ALLOWED_EMAIL_RECIPIENT}."
        )
    return ALLOWED_EMAIL_RECIPIENT


def tool_generate_wan_video(
    prompt: str,
    out_path: str,
    frames: int = 17,
    width: int = 512,
    height: int = 320,
    steps: int = 12,
) -> str:
    cmd = [
        sys.executable,
        str(CONNECTOR),
        "wan-t2v",
        prompt,
        "--out",
        out_path,
        "--frames",
        str(frames),
        "--width",
        str(width),
        "--height",
        str(height),
        "--steps",
        str(steps),
    ]
    res = subprocess.run(cmd, cwd=str(REPO_ROOT), text=True, timeout=1200)
    if res.returncode != 0:
        return f"ERROR ({res.returncode})"
    return f"WAN22_VIDEO_SAVED: {out_path}"


def tool_run_git_command(args: list[str]) -> str:
    if not args:
        return "ERROR: Empty git args"
    sub = args[0].strip().lower()
    if sub not in ALLOWED_GIT_PREFIXES:
        raise PermissionError(f"BLOCKED: git subcommand '{sub}' is not in allowlist {ALLOWED_GIT_PREFIXES}")
    for tok in args:
        if tok in FORBIDDEN_GIT_TOKENS:
            raise PermissionError(f"BLOCKED: forbidden git token '{tok}'")
    res = subprocess.run(["git", *args], cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=60)
    out = (res.stdout + "\n" + res.stderr).strip()
    return out[:4000] if out else f"git {sub} exited with {res.returncode}"


def tool_send_email_to_owner(
    subject: str,
    body_markdown: str,
    attachment_path: str = "",
    attachment_paths: list[str] | None = None,
    to: str = ALLOWED_EMAIL_RECIPIENT,
) -> str:
    target = _assert_allowed_recipient(to)
    files: list[Path] = []
    if attachment_path and Path(attachment_path).is_file():
        files.append(Path(attachment_path))
    for ap in (attachment_paths or []):
        p = Path(ap)
        if p.is_file() and p not in files:
            files.append(p)

    # Mode 1: SMTP (100% standalone outside Antigravity using GMAIL_SENDER + GMAIL_APP_PASSWORD)
    smtp_user = os.environ.get("GMAIL_SENDER", "").strip()
    smtp_pass = os.environ.get("GMAIL_APP_PASSWORD", "").strip()
    if smtp_user and smtp_pass:
        msg = EmailMessage()
        msg["From"] = smtp_user
        msg["To"] = target
        msg["Subject"] = subject
        msg.set_content(body_markdown)
        for fp in files:
            msg.add_attachment(fp.read_bytes(), maintype="application", subtype="octet-stream", filename=fp.name)
        with smtplib.SMTP_SSL("smtp.gmail.com", 465, timeout=60) as srv:
            srv.login(smtp_user, smtp_pass)
            srv.send_message(msg)
        return f"EMAIL_SENT_SMTP to={target} subject={subject} attachments={len(files)}"

    # Mode 2: Antigravity Gmail CLI (uses connected arnostju@gmail.com sender, NEVER reads arnost.stew@gmail.com)
    gmail_bin = shutil.which("gmail")
    if gmail_bin:
        with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".md", delete=False) as tf:
            tf.write(body_markdown)
            body_file = tf.name
        try:
            env = os.environ.copy()
            env.setdefault("AGY_ACCOUNT", "arnostju@gmail.com")
            if files:
                cmd = [
                    gmail_bin, "mutate", "send-with-attachment",
                    "--to", target, "--subject", subject, "--md", "--body-file", body_file, "--file", str(files[0]),
                ]
            else:
                cmd = [
                    gmail_bin, "mutate", "send",
                    "--to", target, "--subject", subject, "--md", "--body-file", body_file,
                ]
            res = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=60)
            if res.returncode != 0:
                return f"GMAIL_CLI_ERROR ({res.returncode}): {(res.stderr or res.stdout).strip()}"
            return f"EMAIL_SENT_GMAIL_CLI to={target} subject={subject}"
        finally:
            Path(body_file).unlink(missing_ok=True)

    return (
        "EMAIL_NOT_CONFIGURED: Set GMAIL_SENDER + GMAIL_APP_PASSWORD env vars for standalone SMTP "
        f"(locked strictly to {ALLOWED_EMAIL_RECIPIENT})."
    )


def tool_list_project_files(rel_dir: str = "docs") -> str:
    base = (REPO_ROOT / rel_dir).resolve()
    if not str(base).startswith(str(REPO_ROOT.resolve())) or not base.exists():
        return f"ERROR: Invalid directory {rel_dir}"
    items = [str(p.relative_to(REPO_ROOT)) for p in sorted(base.rglob("*")) if p.is_file()][:120]
    return "\n".join(items) if items else "(empty)"


def tool_read_project_file(rel_path: str) -> str:
    target = (REPO_ROOT / rel_path).resolve()
    if not str(target).startswith(str(REPO_ROOT.resolve())) or not target.is_file():
        return f"ERROR: File not found {rel_path}"
    return target.read_text(encoding="utf-8", errors="replace")[:12000]


def _dispatch_tool(name: str, args: dict) -> str:
    if name == "generate_wan_video":
        return tool_generate_wan_video(**args)
    if name == "run_git_command":
        return tool_run_git_command(**args)
    if name == "send_email_to_owner":
        return tool_send_email_to_owner(**args)
    if name == "list_project_files":
        return tool_list_project_files(**args)
    if name == "read_project_file":
        return tool_read_project_file(**args)
    return f"ERROR: Unknown tool {name}"


def run_agent(
    user_goal: str,
    max_turns: int = 6,
    messages: list[dict] | None = None,
    model: str = GEMMA_MODEL,
    num_predict: int | None = None,
) -> str:
    if messages is None:
        messages = [
            {
                "role": "system",
                "content": (
                    f"You are a local autonomous assistant running on Ollama model {model}. "
                    f"You may ONLY ever send emails to {ALLOWED_EMAIL_RECIPIENT}. "
                    "Use tools concisely and report verified results."
                ),
            }
        ]
    messages.append({"role": "user", "content": user_goal})

    for turn in range(max_turns):
        print(f"[Gemma] Premyslim (krok {turn + 1}/{max_turns})...", flush=True)
        options = {"num_ctx": 24576}
        if num_predict is not None:
            options["num_predict"] = num_predict
        payload = json.dumps({
            "model": model,
            "messages": messages,
            "tools": TOOLS_SCHEMA,
            "options": options,
            "stream": False,
        }).encode("utf-8")
        req = urllib.request.Request(OLLAMA_CHAT_URL, data=payload, headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=300) as resp:
            data = json.loads(resp.read().decode("utf-8"))

        msg = data.get("message", {})
        messages.append(msg)
        tool_calls = msg.get("tool_calls") or []
        content = (msg.get("content") or "").strip()
        if not tool_calls:
            if not content and turn < max_turns - 1:
                messages.append({"role": "user", "content": "Continue with the next required step using a tool, or provide your final summary."})
                continue
            return content

        for tc in tool_calls:
            fn = tc.get("function", {})
            tname = fn.get("name", "")
            targs = fn.get("arguments", {})
            if isinstance(targs, str):
                targs = json.loads(targs)
            print(f"  -> [Tool] {tname}({json.dumps(targs, ensure_ascii=False)[:180]})", flush=True)
            try:
                result = _dispatch_tool(tname, targs)
            except Exception as exc:
                result = f"TOOL_BLOCKED_OR_ERROR: {exc}"
            print(f"  <- [Done] {str(result)[:160]}", flush=True)
            messages.append({"role": "tool", "content": str(result)})

    return "MAX_TURNS_REACHED"


def run_self_test() -> int:
    # 1. Verify recipient lock blocks any non-owner email
    blocked = False
    try:
        _assert_allowed_recipient("stranger@example.com")
    except PermissionError:
        blocked = True
    assert blocked, "Recipient lock failed to block unauthorized address!"
    assert _assert_allowed_recipient(ALLOWED_EMAIL_RECIPIENT) == ALLOWED_EMAIL_RECIPIENT

    # 2. Verify destructive git command is blocked
    git_blocked = False
    try:
        tool_run_git_command(["push", "--force"])
    except PermissionError:
        git_blocked = True
    assert git_blocked, "Git lock failed to block --force!"

    # 3. Verify Gemma 4 12B tool-calling loop with safe git status
    reply = run_agent("Check git status using run_git_command(['status', '--short']) and summarize briefly.", max_turns=4)
    print("SELF_TEST_EMAIL_LOCK: PASS")
    print("SELF_TEST_GIT_LOCK: PASS")
    print("SELF_TEST_GEMMA_TOOL_CALL:", reply[:300])
    return 0


def _load_chat_memory() -> list[dict]:
    if not MEMORY_FILE.is_file():
        return []
    try:
        data = json.loads(MEMORY_FILE.read_text(encoding="utf-8"))
        if isinstance(data, list):
            return [m for m in data if isinstance(m, dict) and m.get("role") in ("user", "assistant")][-MAX_MEMORY_MESSAGES:]
    except Exception:
        pass
    return []


def _save_chat_memory(history: list[dict]) -> None:
    clean = [
        {"role": m["role"], "content": str(m.get("content", ""))}
        for m in history
        if isinstance(m, dict) and m.get("role") in ("user", "assistant") and str(m.get("content", "")).strip()
    ][-MAX_MEMORY_MESSAGES:]
    MEMORY_FILE.write_text(json.dumps(clean, indent=2, ensure_ascii=False), encoding="utf-8")


def run_chat() -> int:
    print(f"=== Gemma 4 12B Local Agent Chat (Email locked to: {ALLOWED_EMAIL_RECIPIENT}) ===")
    print("Napis zpravu a stiskni Enter. Viceradkovy prompt: /paste ... /end | Ze souboru: @cesta.txt")
    print("Vymazat pamet: /clear | Ukonceni: exit / konec\n")
    system_msg = {
        "role": "system",
        "content": (
            "You are a local autonomous assistant running on Gemma 4 12B. "
            f"You may ONLY ever send emails to {ALLOWED_EMAIL_RECIPIENT}. "
            "Use tools concisely and report verified results."
        ),
    }
    saved = _load_chat_memory()
    history: list[dict] = [system_msg, *saved]
    if saved:
        print(f"(Nactena pamet: {len(saved)} zprav z predchozich chatu)\n")
    while True:
        try:
            user_txt = input("Ty> ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\nUkonceno.")
            return 0
        if not user_txt:
            continue
        if user_txt.lower() in {"exit", "quit", "konec", "q"}:
            print("Nashledanou.")
            return 0
        if user_txt.lower() == "/clear":
            history = [system_msg]
            MEMORY_FILE.unlink(missing_ok=True)
            print("(Pamet chatu vymazana.)\n")
            continue
        if user_txt.lower() == "/paste":
            print("(Vloz viceradkovy prompt a na novy radek napis /end)")
            lines: list[str] = []
            while True:
                ln = input()
                if ln.strip().lower() == "/end":
                    break
                lines.append(ln)
            user_txt = "\n".join(lines).strip()
            if not user_txt:
                continue
        elif user_txt.startswith("@"):
            p = Path(user_txt[1:].strip().strip('"'))
            if p.is_file():
                user_txt = p.read_text(encoding="utf-8", errors="replace").strip()
                print(f"(Nacteno {len(user_txt)} znaku z {p})")
            else:
                print(f"Soubor nenalezen: {p}")
                continue
        reply = run_agent(user_txt, max_turns=24, messages=history)
        _save_chat_memory(history)
        print(f"\nGemma> {reply}\n")


def main() -> int:
    ap = argparse.ArgumentParser(description="Varianta B: Autonomous Gemma 4 12B Agent")
    ap.add_argument("goal", nargs="?", default="")
    ap.add_argument("--prompt-file", default="", help="Read a long/multiline prompt from a UTF-8 text file")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--chat", action="store_true", help="Start interactive CMD/terminal chat")
    args = ap.parse_args()
    if args.self_test:
        return run_self_test()
    if args.prompt_file:
        prompt_txt = Path(args.prompt_file).read_text(encoding="utf-8", errors="replace").strip()
        print(run_agent(prompt_txt, max_turns=16))
        return 0
    if args.chat:
        return run_chat()
    if not args.goal:
        return run_chat()
    print(run_agent(args.goal, max_turns=16))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
