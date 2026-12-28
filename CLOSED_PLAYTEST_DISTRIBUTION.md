# LIALO — Restricted Closed Playtest Distribution Plan

## 1. Why the Current GitHub Actions Artifact Is Not Restricted

- The source repository `sabyznys-afk/LIALO` is **`PUBLIC`**.
- On a public GitHub repository, **GitHub Actions artifacts are downloadable by any authenticated GitHub user** who visits the run URL — they cannot be restricted to 3–5 invited testers.
- Per policy, **do not** change `sabyznys-afk/LIALO` repository visibility or upload builds to an external service without explicit approval.
- The `package-closed-playtest` job has been removed from `.github/workflows/lialo-validation.yml` so future CI runs on the public repo do **not** publish additional downloadable build artifacts.

### Preserved Build `0.1` Provenance (Untouched)
- **Commit:** `19d53a26e6268093de27231e648889fd4df806dd`
- **Local ZIP:** `build/dist/closed_playtest_0.1/LIALO_Closed_Playtest_0.1_win64.zip` (`666,853,890` bytes, SHA-256: `989a534e388c2fb1b74547c7a883bf1c58c08c4b1b2f12ebad4adac16451607b`)
- **Existing CI Artifact (from run `52300503564`):** `LIALO-Closed-Playtest-0.1-win64` (ID: `18053231909`, `665,547,130` bytes, CI ZIP SHA-256: `9a9c774b3c48fa5cfa6fd6de56a7c9bfc45170cba8d1a658effc7e140c516c96`)
- *(Note: Build `0.1` predates the Build `0.1.1` QA telemetry source fix and UI polish — distribute **Build `0.1.1`** to testers once uploaded to your chosen restricted channel.)*

---

## 2. Recommended Restricted Distribution Options (Choose One)

| Option | Access Control | Best When | Revocation | External Upload Needed? |
| :--- | :--- | :--- | :--- | :---: |
| **A. Dedicated Private GitHub Repo *(Recommended)*** | Private repo (`sabyznys-afk/LIALO-playtest-builds`, **no source code**) + Release assets; invite 3–5 testers as Read collaborators | Testers have GitHub accounts; supports SHA-256 checksums, clean release notes, zero extra accounts | Remove collaborator in 1 click | Only after explicit approval |
| **B. itch.io Restricted Page + Download Keys** | Password-protected or Restricted page with individual claimable download keys | Testers do **not** have GitHub accounts; clean browser download UX | Revoke single tester key anytime | Only after explicit approval |
| **C. Google Drive / OneDrive Named-Recipient Folder** | Link sharing **OFF**; explicitly share to 3–5 verified email addresses as Viewer with re-sharing disabled | Fastest zero-setup sharing for trusted friends/family | Remove email from share list | Only after explicit approval |

---

## 3. Step-by-Step Operator Checklist (Option A — Private GitHub Release Repo)

1. **Create a separate private repository** (no source code copied):
   - Name: `sabyznys-afk/LIALO-playtest-builds`, Visibility: **Private**.
2. **Upload the verified local Build `0.1.1` archive as a Draft/Private Release:**
   - Tag: `closed-playtest-0.1.1`
   - Assets: `LIALO_Closed_Playtest_0.1.1_win64.zip` + `LIALO_Closed_Playtest_0.1.1_win64.zip.sha256`
   - Paste the SHA-256 checksum in the release notes.
3. **Grant access to 3–5 invited testers:**
   - Go to **Settings → Collaborators → Add people** and invite each tester by exact GitHub username (read access only).
   - Send testers the direct private release URL and the SHA-256 checksum separately.
4. **Collect feedback (offline only):**
   - Ask each tester to return their completed `PLAYTEST_GUIDE_6_SESSIONS.md` and the `playtest_data\playtest_sessions\` folder (and `playtest_data_ftue\playtest_sessions\` if they used `Play_LIALO_Session1_FTUE.bat`).
   - Run `python tools\analyze_playtest_sessions.py --input <collected_dir> --out <report_dir>` locally — only unanimous `source == "human"` sessions enter human metrics.
5. **Close the playtest cleanly:**
   - Remove collaborators under **Settings → Collaborators** (or archive the private release repo).
   - Optionally delete the old public Actions artifact `18053231909` in `sabyznys-afk/LIALO` if you no longer want Build `0.1` downloadable there.
