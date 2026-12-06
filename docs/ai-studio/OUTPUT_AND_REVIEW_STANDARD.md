# LIALO — Output & Review Standard

Every substantial implementation, audit, or creative delivery must open with these five concise, scannable sections so the developer can verify outcomes rapidly.

---

## Mandatory 5-Section Response Layout

### 1. STATUS
One of: **Completed** | **Partially Completed** | **Blocked** | **Not Completed**.  
Follow with a one-sentence verdict stating the scope delivered and branch/target state.

### 2. WHAT NEEDS MY ATTENTION
Bulleted decisions, human playtests required, external dependencies (e.g., friend branch commits, ElevenLabs stems, hardware WAN tests), or approval gates waiting on the developer. Write *"None"* if fully self-contained.

### 3. WHAT CHANGED
Grouped, concise summary of actual files modified/created with clickable `[filename](file:///...)` links. Separate **Implemented** code/docs from **Created Assets** vs **Integrated Assets**.

### 4. VERIFICATION
Exact observed results from commands run **after the last edit**:
- Tag every claim with its evidence level:
  - **Tested (Automated):** `verify_*.gd` / `verify_i18n.py` exact pass/fail counts.
  - **Visually Inspected (OpenGL GPU):** Screenshot paths inspected via `read_file` at target resolutions (`1920×1080`, `1366×768`).
  - **Interactively Tested:** Simulated SceneTree UI/input events or smoke launches (`WorkingSet64`, `STDERR` count).
  - **Human Tested:** Foreground playtest by a real person (never fabricated from scripts).
  - **Unverified:** Explicitly list anything skipped, mocked, or blocked by headless/background limits.

### 5. REMAINING ISSUES
Any known limitations, deferred follow-ups queued in [`NEVER_GET_TO_BACKLOG.md`](NEVER_GET_TO_BACKLOG.md), or merge risks.

---

## Formatting Rules
- Keep detailed multi-page evidence in `docs/` or release reports (`*_REPORT.md`) and link them rather than pasting walls of raw logs into chat.
- Use compact comparison tables or visual contact sheets for multi-asset art reviews.
- Report exact file paths, symbol names, counts, and timings directly observed in tool output.
