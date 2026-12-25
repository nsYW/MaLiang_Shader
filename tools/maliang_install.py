"""Preflight Track A copies and guard Track B overrides by recorded file hashes."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
import re
import tempfile


def checked_target(root: Path, path: Path) -> Path:
    # Refuse symlinked directories and junctions, even on a dry run.
    if not path.is_relative_to(root) or path.resolve() != path or path.is_symlink():
        raise SystemExit(f"CONFLICT: unsafe installation path {path}")
    if path.exists() and not path.is_file():
        raise SystemExit(f"CONFLICT: expected a regular file at {path}")
    parent = path.parent
    while parent != root and not parent.exists():
        parent = parent.parent
    if parent.exists() and not parent.is_dir():
        raise SystemExit(f"CONFLICT: expected a directory at {parent}")
    return path


def atomic_write(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = tempfile.NamedTemporaryFile(dir=path.parent, delete=False)
    staging = Path(tmp.name)
    try:
        with tmp:
            tmp.write(data)
        staging.replace(path)
    finally:
        staging.unlink(missing_ok=True)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


# Before the shadow migration, 420f361 shipped these entry points without
# recording ownership. Recognize the distributed text with either LF or CRLF.
LEGACY_ENTRIES = {
    "maliang.shader": "62556cb06d8c5787c0b02fd422e02b0d74cef91d5e0982715045ed461d7ba9db",
    "maliang_pbr.shader": "5ccd4a10e4121f69bae8d835c3a28a023b8e9a7b91822d4974c88eeca46a8a39",
    "maliang_vfx_particles.shader": "b03d4ec2535a199858846cb547f53d8993abf8785b4e2ec1fec331b4f324b70d",
    "maliang_vfx_volumetric.shader": "622ebdf496f52f779315fc14402fc050daef2b21580a89fad7363a80de8b3cba",
    "maliang_vfx_procedural.shader": "6e55f1cf9cec219845595183c99f535bf43a2ed5c7e004e285deb28afdccdd32",
}


def install_core(root: Path, plan: list[tuple[Path, Path]], entries: dict[Path, Path],
                 engine: str, dry_run: bool) -> int:
    changes: dict[Path, bytes | None] = {}
    conflicts = False
    planned = {dst for _, dst in plan}
    if dry_run:
        print(f"[DRY-RUN] Track A [{engine.upper()}] -> {root}")
    for dst, src in entries.items():
        if not checked_target(root, dst).exists():
            continue
        current = dst.read_bytes().replace(b"\r\n", b"\n")
        if digest(current) != LEGACY_ENTRIES.get(dst.name) and current != src.read_bytes().replace(b"\r\n", b"\n"):
            print(f"  [CONFLICT] {dst.relative_to(root)} is customized. Move it aside before installing.")
            conflicts = True
        elif dst not in planned:
            changes[dst] = None
            print(f"  [REMOVE] {dst.relative_to(root)}")

    for src, dst in plan:
        checked_target(root, dst)
        if not src.is_file():
            raise SystemExit(f"Error: missing source {src}")
        if dst.exists() and (dst.name == "maliang_user_config.fxh" or dst.match("maliang_cfg_*.fxh")):
            print(f"  [KEEP CONFIG] {dst.relative_to(root)}")
            continue
        data = src.read_bytes()
        note = ""
        if engine == "eu5" and src.name == "maliang_states.fxh":
            data = data.replace(b"DepthBias = 40000", b"DepthBias = 500")
            note = " (DepthBias=500)"
        action = "ADD"
        if dst.exists():
            action = "UNCHANGED" if dst.read_bytes() == data else "UPDATE"
        if action != "UNCHANGED":
            changes[dst] = data
        if dry_run:
            print(f"  [{action}] {dst.relative_to(root)}{note}")

    if conflicts:
        print("Installation blocked. No files changed.")
        return 1
    if not dry_run:
        for path, data in changes.items():
            if data is not None:
                atomic_write(path, data)
        for path, data in changes.items():
            if data is None:
                path.unlink()
        print(f"Installed MaLiang Track A ({len(changes)} changes, engine={engine.upper()}) -> {root}")
    return 0


def read_manifest(path: Path, engine: str) -> dict[str, str]:
    if not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (ValueError, OSError) as exc:
        raise SystemExit(f"Error: cannot read {path}: {exc}") from exc
    if (not isinstance(data, dict) or data.get("engine") != engine or data.get("version") != 1
            or not isinstance(data.get("files"), dict)
            or not all(isinstance(v, str) and re.fullmatch("[a-f0-9]{64}", v) for v in data["files"].values())):
        raise SystemExit(f"Error: invalid Track B manifest {path}")
    return data["files"]


def manage_patches(root: Path, engine: str, avail: dict, selected: list[str], action: str,
                   built: dict[str, bytes], dry_run: bool, adopt: bool) -> int:
    manifest = checked_target(root, root / f".maliang-patches-{engine}.json")
    recorded = read_manifest(manifest, engine)
    updated = recorded.copy()
    changes: dict[Path, bytes | None] = {}
    conflicts = False
    print(f"{'[DRY-RUN] ' if dry_run else ''}Track B {action} [{engine.upper()}] {root}")
    # Destinations come exclusively from the patcher, never the mod's manifest.
    for key in selected:
        label, files = avail[key]
        counts: list[str] = []
        for _, rel, _ in files:
            path = checked_target(root, root / rel)
            old = path.read_bytes() if path.exists() else None
            if old is None:
                state = "MISSING"
            elif rel not in recorded:
                state = "UNTRACKED"
            elif digest(old) != recorded[rel]:
                state = "MODIFIED"
            else:
                state = "INSTALLED"
            counts.append(state)
            if action == "status":
                if state in ("UNTRACKED", "MODIFIED"):
                    print(f"  [{state}] {rel}")
                continue
            new = built[rel] if action == "install" else None
            if state == "UNTRACKED" and adopt and old == new:
                print(f"  [ADOPT {key}] {rel}")
            elif state in ("UNTRACKED", "MODIFIED"):
                print(f"  [CONFLICT {state}] {rel}. Move it aside before retrying.")
                if state == "UNTRACKED" and old == new:
                    print("    Identical legacy patch. Use patches install --adopt-existing to register it.")
                conflicts = True
                continue
            elif old != new:
                changes[path] = new
                operation = "REMOVE" if new is None else ("ADD" if old is None else "UPDATE")
                print(f"  [{operation} {key}] {rel}")
            elif new is not None:
                print(f"  [UNCHANGED {key}] {rel}")
            if new is None:
                updated.pop(rel, None)
            else:
                updated[rel] = digest(new)
        if action == "status":
            summary = counts[0] if len(set(counts)) == 1 else f"PARTIAL ({counts.count('INSTALLED')}/{len(files)})"
            print(f"  [{'NOT INSTALLED' if summary == 'MISSING' else summary}] {key} {label}")
    if conflicts:
        print("Track B operation blocked. No files changed.")
        return 1
    if updated != recorded:
        print(f"  [{'WRITE' if updated else 'REMOVE'}] {manifest.name}")
    if dry_run or action == "status":
        return 0
    for path, data in changes.items():
        if data is None:
            path.unlink()
        else:
            atomic_write(path, data)
    if updated != recorded:
        if updated:
            doc = {"version": 1, "engine": engine, "files": updated}
            atomic_write(manifest, (json.dumps(doc, indent=2, sort_keys=True) + "\n").encode("utf-8"))
        else:
            manifest.unlink()
    print(f"Track B {action} completed ({len(changes)} override file changes).")
    return 0
