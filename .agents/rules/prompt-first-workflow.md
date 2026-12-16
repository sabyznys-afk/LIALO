# Prompt-First Workflow for LIALO Game Tasks

Whenever the user submits an informal, voice-dictated, multi-part, or screenshot-based request to change LIALO (code, scenes, 3D models, shaders, UI, or art):

1. **Phase 1 — Read-Only Diagnosis & Prompt Crafting (DO NOT EDIT YET):**
   - Investigate the codebase read-only to identify exact files, symbols, root causes, and measurements (e.g., asset resolutions, shader math, anchor offsets).
   - Do **not** edit project files, export builds, or modify Git state in this phase.
   - Reply with:
     - Verified factual findings (confirming/clarifying any open questions from the user's request).
     - A concise fix plan + a **single, detailed, copy-pasteable execution prompt** containing exact file paths, surgical changes, preservation guardrails (Main Menu, Campaign Globe/Regional Maps, Loading Screen, Battle), and mandatory headless + OpenGL visual verification gates.
2. **Phase 2 — Strict Execution:**
   - Begin editing only after the user pastes back or explicitly confirms the refined execution prompt (or when the user's prompt is already an approved execution prompt / explicitly says to execute immediately).
   - Follow the pasted prompt strictly without expanding scope into unrelated screens or deferred TODO items.
