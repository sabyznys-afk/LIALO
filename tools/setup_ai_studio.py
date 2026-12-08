#!/usr/bin/env python3
"""Portable installer and verifier for LIALO AI Studio in Antigravity.

Standard-library-only setup tool that lets any developer clone the LIALO
repository to any drive or directory and connect Antigravity natively to all
26 specialist Skills, 8 scoped Rules, AGENTS.md, and GEMINI.md with one command.

Usage:
    python tools/setup_ai_studio.py
    python tools/setup_ai_studio.py --workspace /path/to/antigravity/workspace
    python tools/setup_ai_studio.py --verify [--workspace /path/to/workspace]
    python tools/setup_ai_studio.py --dry-run [--workspace /path/to/workspace]
    python tools/setup_ai_studio.py --uninstall [--workspace /path/to/workspace]

Generated Discovery Manifests (<workspace>/.agents/skills.json and rules.json)
are always placed OUTSIDE the Git repository so machine-specific absolute paths
are never committed.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Any

EXPECTED_MIN_SKILLS = 26
EXPECTED_MIN_RULES = 8


def normalize_key(path_value: str | Path) -> str:
    """Return a canonical comparison key for path deduplication across slash/case variants."""
    raw = str(path_value).strip()
    # Expand ~ if present, convert to absolute normalized path, fold case on Windows.
    expanded = os.path.expanduser(raw)
    abs_path = os.path.abspath(expanded)
    return os.path.normcase(os.path.normpath(abs_path))


def to_manifest_path(path: Path) -> str:
    """Serialize an absolute path using forward slashes (cross-platform Antigravity format)."""
    return path.resolve().as_posix()


def is_subpath(candidate: Path, parent: Path) -> bool:
    """Return True if candidate is equal to or nested inside parent."""
    c_norm = normalize_key(candidate)
    p_norm = normalize_key(parent)
    if c_norm == p_norm:
        return True
    sep = os.path.sep
    prefix = p_norm if p_norm.endswith(sep) else p_norm + sep
    return c_norm.startswith(prefix)


def detect_repo_root(explicit_repo: str | None) -> Path:
    """Detect the LIALO repository root from --repo or this script's location."""
    if explicit_repo:
        return Path(explicit_repo).expanduser().resolve()
    return Path(__file__).resolve().parent.parent


def resolve_workspace_root(explicit_workspace: str | None, repo_root: Path) -> tuple[Path, str]:
    """Select the target Antigravity workspace root and explain how it was chosen."""
    if explicit_workspace:
        return Path(explicit_workspace).expanduser().resolve(), "explicit --workspace"
    cwd = Path.cwd().resolve()
    if not is_subpath(cwd, repo_root):
        return cwd, "current working directory (outside repository)"
    parent = repo_root.parent.resolve()
    return parent, "repository parent directory (default outside Git)"


def inspect_repo_inventory(repo_root: Path) -> dict[str, Any]:
    """Inspect Skills, Rules, root instruction files, and hooks inside repo_root."""
    skills_dir = repo_root / ".agents" / "skills"
    rules_dir = repo_root / ".agents" / "rules"
    agents_md = repo_root / "AGENTS.md"
    gemini_md = repo_root / "GEMINI.md"
    hooks_json = repo_root / ".agents" / "hooks.json"

    skill_names: list[str] = []
    if skills_dir.is_dir():
        for entry in sorted(skills_dir.iterdir()):
            if entry.is_dir() and (entry / "SKILL.md").is_file():
                skill_names.append(entry.name)

    rule_names: list[str] = []
    if rules_dir.is_dir():
        for entry in sorted(rules_dir.iterdir()):
            if entry.is_file() and entry.suffix.lower() == ".md":
                rule_names.append(entry.name)

    errors: list[str] = []
    if not agents_md.is_file():
        errors.append(f"Missing required root instruction file: {agents_md}")
    if not skills_dir.is_dir():
        errors.append(f"Missing skills directory: {skills_dir}")
    elif len(skill_names) < EXPECTED_MIN_SKILLS:
        errors.append(
            f"Expected at least {EXPECTED_MIN_SKILLS} skills in {skills_dir}, found {len(skill_names)}"
        )
    if not rules_dir.is_dir():
        errors.append(f"Missing rules directory: {rules_dir}")
    elif len(rule_names) < EXPECTED_MIN_RULES:
        errors.append(
            f"Expected at least {EXPECTED_MIN_RULES} rules in {rules_dir}, found {len(rule_names)}"
        )

    return {
        "repo_root": to_manifest_path(repo_root),
        "skills_dir": skills_dir,
        "rules_dir": rules_dir,
        "agents_md": agents_md if agents_md.is_file() else None,
        "gemini_md": gemini_md if gemini_md.is_file() else None,
        "hooks_json": hooks_json if hooks_json.is_file() else None,
        "skill_count": len(skill_names),
        "rule_count": len(rule_names),
        "skill_names": skill_names,
        "rule_names": rule_names,
        "errors": errors,
    }


def desired_manifest_targets(inventory: dict[str, Any]) -> tuple[list[str], list[str]]:
    """Compute dynamic absolute POSIX targets for skills.json and rules.json."""
    skill_targets = [to_manifest_path(inventory["skills_dir"])]
    rule_targets = [to_manifest_path(inventory["rules_dir"])]
    if inventory["agents_md"] is not None:
        rule_targets.append(to_manifest_path(inventory["agents_md"]))
    if inventory["gemini_md"] is not None:
        rule_targets.append(to_manifest_path(inventory["gemini_md"]))
    return skill_targets, rule_targets


def load_manifest(path: Path) -> tuple[dict[str, Any], bool]:
    """Load an existing Antigravity manifest JSON file, or return a fresh skeleton."""
    if not path.exists():
        return {"entries": []}, False
    raw_text = path.read_text(encoding="utf-8")
    try:
        data = json.loads(raw_text)
    except json.JSONDecodeError as exc:
        raise ValueError(f"Existing manifest is not valid JSON ({path}): {exc}") from exc
    if not isinstance(data, dict):
        raise ValueError(f"Existing manifest root must be a JSON object ({path})")
    entries = data.get("entries")
    if entries is None:
        data["entries"] = []
    elif not isinstance(entries, list):
        raise ValueError(f"Existing manifest 'entries' must be a JSON array ({path})")
    return data, True


def merge_manifest_entries(
    existing_data: dict[str, Any], target_paths: list[str]
) -> tuple[dict[str, Any], list[str], list[str], int]:
    """Merge target_paths into existing_data['entries'] without duplicates or losing foreign entries.

    Returns (updated_data, added_paths, already_present_paths, preserved_foreign_count).
    """
    updated = dict(existing_data)
    existing_entries = list(existing_data.get("entries", []))

    target_keys = {normalize_key(p) for p in target_paths}
    seen_keys: set[str] = set()
    cleaned_entries: list[Any] = []
    preserved_foreign = 0

    for item in existing_entries:
        if isinstance(item, dict) and isinstance(item.get("path"), str) and item["path"].strip():
            key = normalize_key(item["path"])
            if key in target_keys:
                if key in seen_keys:
                    # Drop duplicate registration of this repo's own entry only.
                    continue
                seen_keys.add(key)
                cleaned_entries.append(item)
            else:
                preserved_foreign += 1
                cleaned_entries.append(item)
        else:
            # Preserve unknown entry schemas untouched so other tools/projects never break.
            preserved_foreign += 1
            cleaned_entries.append(item)

    added: list[str] = []
    already_present: list[str] = []
    for target in target_paths:
        key = normalize_key(target)
        if key in seen_keys:
            already_present.append(target)
        else:
            cleaned_entries.append({"path": target})
            seen_keys.add(key)
            added.append(target)

    updated["entries"] = cleaned_entries
    return updated, added, already_present, preserved_foreign


def remove_manifest_entries(
    existing_data: dict[str, Any], target_paths: list[str]
) -> tuple[dict[str, Any], list[str], int]:
    """Remove only this repo's entries while preserving every other project's entries."""
    updated = dict(existing_data)
    target_keys = {normalize_key(p) for p in target_paths}
    kept: list[Any] = []
    removed: list[str] = []
    preserved_foreign = 0

    for item in existing_data.get("entries", []):
        if isinstance(item, dict) and isinstance(item.get("path"), str):
            if normalize_key(item["path"]) in target_keys:
                removed.append(item["path"])
                continue
        kept.append(item)
        preserved_foreign += 1

    updated["entries"] = kept
    return updated, removed, preserved_foreign


def write_manifest(path: Path, data: dict[str, Any]) -> None:
    """Write formatted JSON manifest cleanly with UTF-8 encoding."""
    path.parent.mkdir(parents=True, exist_ok=True)
    rendered = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    path.write_text(rendered, encoding="utf-8")


def run_repo_validator(repo_root: Path) -> tuple[bool, str]:
    """Run tools/validate_ai_studio.py inside repo_root when available."""
    validator = repo_root / "tools" / "validate_ai_studio.py"
    if not validator.is_file():
        return True, "tools/validate_ai_studio.py not present (skipped)"
    proc = subprocess.run(
        [sys.executable, str(validator)],
        cwd=str(repo_root),
        capture_output=True,
        text=True,
        timeout=60,
        check=False,
    )
    output = (proc.stdout or proc.stderr or "").strip()
    return proc.returncode == 0, output


def verify_manifest_file(
    manifest_path: Path, expected_targets: list[str], label: str
) -> tuple[list[str], dict[str, Any]]:
    """Verify an installed manifest file exists, parses cleanly, and registers all expected paths."""
    errors: list[str] = []
    info: dict[str, Any] = {
        "manifest": to_manifest_path(manifest_path),
        "exists": manifest_path.is_file(),
        "registered_expected": 0,
        "expected_total": len(expected_targets),
        "preserved_other_entries": 0,
        "duplicate_count": 0,
    }
    if not manifest_path.is_file():
        errors.append(f"Missing {label} manifest: {manifest_path}")
        return errors, info

    try:
        data, _ = load_manifest(manifest_path)
    except ValueError as exc:
        errors.append(str(exc))
        return errors, info

    entries = data.get("entries", [])
    seen: dict[str, int] = {}
    expected_keys = {normalize_key(p): p for p in expected_targets}
    found_expected: set[str] = set()
    other_count = 0

    for item in entries:
        if not isinstance(item, dict) or not isinstance(item.get("path"), str):
            other_count += 1
            continue
        raw_path = item["path"]
        key = normalize_key(raw_path)
        seen[key] = seen.get(key, 0) + 1
        if key in expected_keys:
            found_expected.add(key)
            if not Path(raw_path).exists():
                errors.append(f"{label} manifest entry does not exist on disk: {raw_path}")
        else:
            other_count += 1

    duplicates = [k for k, cnt in seen.items() if cnt > 1]
    info["duplicate_count"] = len(duplicates)
    info["registered_expected"] = len(found_expected)
    info["preserved_other_entries"] = other_count

    if duplicates:
        errors.append(f"{label} manifest contains {len(duplicates)} duplicate path entry(ies)")

    for exp_key, exp_path in expected_keys.items():
        if exp_key not in found_expected:
            errors.append(f"{label} manifest missing expected path: {exp_path}")

    return errors, info


def verify_setup(
    repo_root: Path,
    workspace_root: Path,
    inventory: dict[str, Any],
    skip_validator: bool = False,
) -> dict[str, Any]:
    """Perform read-only verification of repo AI Studio files and workspace discovery manifests."""
    errors = list(inventory["errors"])
    warnings: list[str] = []

    # Check that generated machine-specific manifests are not leaking inside the Git repo.
    for leaked_name in ("skills.json", "rules.json"):
        leaked = repo_root / ".agents" / leaked_name
        if leaked.exists():
            errors.append(
                f"Generated manifest must stay outside the Git repository; found {leaked}"
            )

    direct_mode = normalize_key(workspace_root) == normalize_key(repo_root)
    manifest_checks: dict[str, Any] = {}

    if direct_mode:
        manifest_checks["mode"] = "direct_repo_workspace"
        manifest_checks["note"] = (
            "Workspace root equals repository root; Antigravity discovers AGENTS.md, "
            "GEMINI.md, .agents/rules, and .agents/skills natively without external manifests."
        )
    else:
        skill_targets, rule_targets = desired_manifest_targets(inventory)
        skills_manifest = workspace_root / ".agents" / "skills.json"
        rules_manifest = workspace_root / ".agents" / "rules.json"
        s_errs, s_info = verify_manifest_file(skills_manifest, skill_targets, "skills")
        r_errs, r_info = verify_manifest_file(rules_manifest, rule_targets, "rules")
        errors.extend(s_errs)
        errors.extend(r_errs)
        manifest_checks["mode"] = "cross_directory_manifest"
        manifest_checks["skills_manifest"] = s_info
        manifest_checks["rules_manifest"] = r_info

    validator_ok = True
    validator_output = "skipped"
    if not skip_validator:
        validator_ok, validator_output = run_repo_validator(repo_root)
        if not validator_ok:
            errors.append(f"validate_ai_studio.py failed: {validator_output}")

    return {
        "ok": len(errors) == 0,
        "repo_root": to_manifest_path(repo_root),
        "workspace_root": to_manifest_path(workspace_root),
        "skills_count": inventory["skill_count"],
        "rules_count": inventory["rule_count"],
        "has_agents_md": inventory["agents_md"] is not None,
        "has_gemini_md": inventory["gemini_md"] is not None,
        "has_hooks_json": inventory["hooks_json"] is not None,
        "manifest_checks": manifest_checks,
        "validator_ok": validator_ok,
        "validator_output": validator_output,
        "errors": errors,
        "warnings": warnings,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Install or verify portable LIALO AI Studio Discovery Manifests for Antigravity."
    )
    parser.add_argument(
        "--workspace",
        help=(
            "Target Antigravity workspace root where .agents/skills.json and .agents/rules.json "
            "should be created/verified. Defaults to CWD (if outside repo) or the repo parent folder."
        ),
    )
    parser.add_argument(
        "--repo",
        help="Optional explicit path to the LIALO repository root (auto-detected by default).",
    )
    parser.add_argument(
        "--verify",
        action="store_true",
        help="Read-only verification mode: inspect repo and workspace manifests without writing files.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Preview manifest changes without writing files.",
    )
    parser.add_argument(
        "--uninstall",
        action="store_true",
        help="Remove only this LIALO repository's entries from the workspace manifests.",
    )
    parser.add_argument(
        "--skip-validator",
        action="store_true",
        help="Skip invoking tools/validate_ai_studio.py during verification.",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Emit machine-readable JSON output.",
    )
    args = parser.parse_args(argv)

    repo_root = detect_repo_root(args.repo)
    if not repo_root.is_dir():
        msg = f"Repository directory does not exist: {repo_root}"
        if args.json:
            print(json.dumps({"ok": False, "errors": [msg]}, indent=2))
        else:
            print(f"ERROR: {msg}", file=sys.stderr)
        return 1

    workspace_root, workspace_reason = resolve_workspace_root(args.workspace, repo_root)
    inventory = inspect_repo_inventory(repo_root)

    # Guardrail: never allow manifests to be written into a subfolder nested inside the Git repo.
    if is_subpath(workspace_root, repo_root) and normalize_key(workspace_root) != normalize_key(repo_root):
        msg = (
            f"Refusing to place manifests inside the Git repository ({workspace_root}). "
            f"Pass --workspace <folder_outside_repo> or open {repo_root} directly in Antigravity."
        )
        if args.json:
            print(json.dumps({"ok": False, "errors": [msg]}, indent=2))
        else:
            print(f"ERROR: {msg}", file=sys.stderr)
        return 1

    if args.verify:
        result = verify_setup(repo_root, workspace_root, inventory, skip_validator=args.skip_validator)
        result["workspace_selection"] = workspace_reason
        if args.json:
            print(json.dumps(result, indent=2))
        else:
            print("=== LIALO AI STUDIO VERIFICATION ===")
            print(f"Repository : {result['repo_root']}")
            print(f"Workspace  : {result['workspace_root']} ({workspace_reason})")
            print(
                f"Inventory  : {result['skills_count']} Skills | {result['rules_count']} Rules | "
                f"AGENTS.md={'YES' if result['has_agents_md'] else 'NO'} | "
                f"GEMINI.md={'YES' if result['has_gemini_md'] else 'NO'} | "
                f"hooks.json={'YES' if result['has_hooks_json'] else 'NO'}"
            )
            mc = result["manifest_checks"]
            if mc.get("mode") == "direct_repo_workspace":
                print("Discovery  : Direct repo workspace (native Antigravity discovery; no external manifests needed)")
            else:
                sm = mc["skills_manifest"]
                rm = mc["rules_manifest"]
                print(
                    f"skills.json: {sm['registered_expected']}/{sm['expected_total']} LIALO entries | "
                    f"{sm['preserved_other_entries']} other-project entries | {sm['duplicate_count']} duplicates"
                )
                print(
                    f"rules.json : {rm['registered_expected']}/{rm['expected_total']} LIALO entries | "
                    f"{rm['preserved_other_entries']} other-project entries | {rm['duplicate_count']} duplicates"
                )
            if not args.skip_validator:
                print(f"Validator  : {'PASS' if result['validator_ok'] else 'FAIL'}")
            for err in result["errors"]:
                print(f"  [ERROR] {err}")
            print(f"RESULT: {'PASS' if result['ok'] else 'FAIL'}")
        return 0 if result["ok"] else 1

    # Fail early if repo inventory itself is invalid before modifying any manifests.
    if inventory["errors"] and not args.uninstall:
        if args.json:
            print(json.dumps({"ok": False, "errors": inventory["errors"]}, indent=2))
        else:
            print("ERROR: LIALO AI Studio repository structure is incomplete:", file=sys.stderr)
            for err in inventory["errors"]:
                print(f"  - {err}", file=sys.stderr)
        return 1

    direct_mode = normalize_key(workspace_root) == normalize_key(repo_root)
    skill_targets, rule_targets = desired_manifest_targets(inventory)
    skills_manifest = workspace_root / ".agents" / "skills.json"
    rules_manifest = workspace_root / ".agents" / "rules.json"

    if args.uninstall:
        if direct_mode:
            msg = "Direct repo workspace uses native discovery; no external manifests to uninstall."
            if args.json:
                print(json.dumps({"ok": True, "note": msg}, indent=2))
            else:
                print(msg)
            return 0
        actions: dict[str, Any] = {}
        try:
            for label, mpath, targets in (
                ("skills.json", skills_manifest, skill_targets),
                ("rules.json", rules_manifest, rule_targets),
            ):
                if not mpath.exists():
                    actions[label] = {"status": "absent", "removed": [], "preserved_other": 0}
                    continue
                existing, _ = load_manifest(mpath)
                updated, removed, preserved = remove_manifest_entries(existing, targets)
                if removed and not args.dry_run:
                    write_manifest(mpath, updated)
                actions[label] = {
                    "status": "dry-run" if args.dry_run else ("updated" if removed else "unchanged"),
                    "removed": removed,
                    "preserved_other": preserved,
                }
        except (OSError, ValueError) as exc:
            if args.json:
                print(json.dumps({"ok": False, "errors": [str(exc)]}, indent=2))
            else:
                print(f"ERROR: {exc}", file=sys.stderr)
            return 1
        if args.json:
            print(json.dumps({"ok": True, "action": "uninstall", "manifests": actions}, indent=2))
        else:
            print("=== LIALO AI STUDIO UNINSTALL ===")
            for label, info in actions.items():
                print(
                    f"  {label}: {info['status']} (removed={len(info['removed'])}, "
                    f"preserved_other={info['preserved_other']})"
                )
        return 0

    # Standard Install (or --dry-run)
    install_summary: dict[str, Any] = {
        "repo_root": to_manifest_path(repo_root),
        "workspace_root": to_manifest_path(workspace_root),
        "workspace_selection": workspace_reason,
        "dry_run": args.dry_run,
        "direct_repo_workspace": direct_mode,
        "manifests": {},
    }

    if not direct_mode:
        if not workspace_root.exists():
            msg = f"Target workspace root does not exist: {workspace_root}"
            if args.json:
                print(json.dumps({"ok": False, "errors": [msg]}, indent=2))
            else:
                print(f"ERROR: {msg}", file=sys.stderr)
            return 1

        try:
            for label, mpath, targets in (
                ("skills.json", skills_manifest, skill_targets),
                ("rules.json", rules_manifest, rule_targets),
            ):
                existing, existed = load_manifest(mpath)
                updated, added, already, preserved = merge_manifest_entries(existing, targets)
                changed = (not existed) or (updated != existing)
                if changed and not args.dry_run:
                    write_manifest(mpath, updated)
                install_summary["manifests"][label] = {
                    "path": to_manifest_path(mpath),
                    "status": (
                        "would-write"
                        if (args.dry_run and changed)
                        else ("written" if changed else "unchanged")
                    ),
                    "added": added,
                    "already_present": already,
                    "preserved_other_entries": preserved,
                }
        except (OSError, ValueError) as exc:
            hint = (
                " Try passing --workspace <writable_folder> if the default parent folder "
                "is read-only or protected."
                if isinstance(exc, PermissionError)
                else ""
            )
            msg = f"{exc}{hint}"
            if args.json:
                print(json.dumps({"ok": False, "errors": [msg]}, indent=2))
            else:
                print(f"ERROR: {msg}", file=sys.stderr)
            return 1

    verification = None
    if not args.dry_run:
        verification = verify_setup(
            repo_root, workspace_root, inventory, skip_validator=args.skip_validator
        )
        install_summary["verification"] = verification
        install_summary["ok"] = verification["ok"]
    else:
        install_summary["ok"] = True

    if args.json:
        print(json.dumps(install_summary, indent=2))
    else:
        print("=== LIALO AI STUDIO PORTABLE SETUP ===")
        print(f"Repository : {install_summary['repo_root']}")
        print(f"Workspace  : {install_summary['workspace_root']} ({workspace_reason})")
        print(
            f"Detected   : {inventory['skill_count']} Skills | {inventory['rule_count']} Rules | "
            f"AGENTS.md={'YES' if inventory['agents_md'] else 'NO'} | "
            f"GEMINI.md={'YES' if inventory['gemini_md'] else 'NO'}"
        )
        if direct_mode:
            print(
                "Mode       : Direct repository workspace — Antigravity discovers LIALO AI Studio "
                "natively without writing manifests inside Git."
            )
        else:
            for label, info in install_summary["manifests"].items():
                print(
                    f"  {label}: {info['status']} -> {info['path']} "
                    f"(added={len(info['added'])}, existing={len(info['already_present'])}, "
                    f"other_projects_preserved={info['preserved_other_entries']})"
                )
        if verification is not None:
            print(f"Verify     : {'PASS' if verification['ok'] else 'FAIL'}")
            for err in verification["errors"]:
                print(f"  [ERROR] {err}")
        if install_summary["ok"]:
            print(
                "\nNext step: Open Antigravity with your chosen workspace root and start a new turn "
                "(or refresh Customizations) so all 26 Skills, 8 Rules, and project instructions load."
            )

    return 0 if install_summary["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
