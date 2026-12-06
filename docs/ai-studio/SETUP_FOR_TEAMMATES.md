# LIALO AI Studio — Setup Guide for Teammates

Set up the full **LIALO AI Studio** (`26` specialist Skills, `8` scoped Rules, [`AGENTS.md`](../../AGENTS.md), [`GEMINI.md`](../../GEMINI.md), lifecycle hooks, and studio memory) on your machine in one command — with **zero** hardcoded paths, **zero** manual JSON editing, and **zero** impact on other projects in your Antigravity workspace.

---

## 1. Prerequisites

- **Git** (configured with access to the LIALO GitHub repository)
- **Python 3.9+** (`python --version`; `tools/setup_ai_studio.py` uses Python standard library only — no `pip install` required)
- **Antigravity IDE** (e.g., `2.38.0.0+`)
- **Godot `4.7.2.stable`** (only required when running LIALO's game verification suites `tools/verify_*.gd` or exporting builds)

---

## 2. Clone the Repository

Clone LIALO to **any drive or directory** you prefer (Windows, macOS, or Linux):

```powershell
git clone https://github.com/sabyznys-afk/LIALO.git
cd LIALO
git checkout chore/lialo-ai-studio-portable
```

> [!TIP]
> If the AI Studio branch has already been merged into `main` or a release branch, simply check out that branch instead.

---

## 3. Run the One-Command Portable Installer

From inside your cloned LIALO repository, run:

```powershell
python tools/setup_ai_studio.py
```

### How Workspace Detection Works

Choose whichever Antigravity workflow matches how you organize projects:

| Your Antigravity Workspace Setup | Command to Run | What the Installer Does |
| :--- | :--- | :--- |
| **Option A — Parent / Multi-Project Workspace** *(e.g. you open `C:\Projects` or `~/dev` containing `LIALO` alongside other repos)* | `python tools/setup_ai_studio.py` *(defaults to the parent folder of the repo, or your current working directory if run from outside the repo)* | Creates or safely merges `<workspace>/.agents/skills.json` and `<workspace>/.agents/rules.json` using dynamically detected absolute paths for your machine. Preserves all existing entries for other projects and prevents duplicates. |
| **Option B — Custom Workspace Folder** *(you keep a different Antigravity workspace root)* | `python tools/setup_ai_studio.py --workspace "<your_workspace_path>"` | Creates or merges Discovery Manifests inside `<your_workspace_path>/.agents/` pointing to your local LIALO clone. |
| **Option C — Direct Repository Workspace** *(you open the cloned `LIALO` folder itself as your Antigravity workspace)* | `python tools/setup_ai_studio.py --workspace .` | Confirms Antigravity native direct discovery is ready and runs full studio validation **without** writing local manifests inside the Git repository. |

### Useful Installer Options

- **Preview without writing files:** `python tools/setup_ai_studio.py --dry-run [--workspace "<path>"]`
- **Read-only verification:** `python tools/setup_ai_studio.py --verify [--workspace "<path>"]`
- **Clean uninstall (keeps other projects intact):** `python tools/setup_ai_studio.py --uninstall [--workspace "<path>"]`
- **Machine-readable JSON output:** `python tools/setup_ai_studio.py --verify --json`

> [!IMPORTANT]
> **Keep Machine-Specific Manifests Outside Git:** Generated `skills.json` and `rules.json` files contain your local absolute paths and must always live outside the cloned LIALO repository (in your workspace root's `.agents/` folder). `tools/setup_ai_studio.py` automatically refuses to write manifests inside the Git repo.

---

## 4. Refresh Antigravity Discovery

Antigravity loads Discovery Manifests (`skills.json` and `rules.json`) at conversation turn initialization:

1. Open Antigravity with your chosen workspace root (the folder where `.agents/skills.json` and `.agents/rules.json` live, or the cloned LIALO repo directly).
2. Start a **new conversation** (or send a fresh turn / refresh Customizations if Antigravity was already open).
3. Confirm native discovery by invoking `/game-task-orchestrator` or asking Antigravity to list the natively discovered LIALO Skills and Rules.

---

## 5. Verify Your Installation

Run the built-in read-only verification checks:

```powershell
# 1. Verify workspace manifests + 26 Skills + 8 Rules + AGENTS.md/GEMINI.md + studio validator
python tools/setup_ai_studio.py --verify

# 2. (Optional) Pass --workspace if you installed to a custom folder
python tools/setup_ai_studio.py --verify --workspace "<your_workspace_path>"

# 3. Inspect repo suites, assets, and Git status
python tools/ai_studio_inspect.py summary
```

A healthy installation reports:
- `26 Skills | 8 Rules | AGENTS.md=YES | GEMINI.md=YES | hooks.json=YES`
- `0 duplicates` in `skills.json` and `rules.json`
- `Validator : PASS` (`0 error(s), 0 warning(s)`)
- `RESULT: PASS`

---

## 6. Safe Re-Runs & Troubleshooting

- **Safe to run repeatedly:** Running `python tools/setup_ai_studio.py` again after `git pull` is completely idempotent — it never duplicates entries and never overwrites other projects in your manifests.
- **Permission error on drive root (e.g. `C:\`):** If you cloned directly under a read-only or protected system root, pass an explicit writable workspace folder: `python tools/setup_ai_studio.py --workspace "C:\Users\<you>\Work"`.
- **Moved or renamed your LIALO folder:** Run `--uninstall` (or delete the old LIALO path entry from your workspace's `.agents/*.json`) and run `python tools/setup_ai_studio.py` from the new location.
- **Further reading:** [`AI_STUDIO_ARCHITECTURE.md`](AI_STUDIO_ARCHITECTURE.md) · [`TEAM_COLLABORATION_PROTOCOL.md`](TEAM_COLLABORATION_PROTOCOL.md) · [`TASK_BRIEF_TEMPLATE.md`](TASK_BRIEF_TEMPLATE.md).
