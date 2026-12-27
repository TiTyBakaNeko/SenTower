#!/usr/bin/env python3
"""Pure-stdlib Godot 4 PCK v2 patch packager & hot-update manifest generator.

Examples:
  python tools/build_patch.py --files data/vocab_n5.json scripts/scenes/TitleScene.gd \
      --patch-version 1.1.0-p1 --patch-code 1 --base-version 1.1.0 --base-version-code 16

  python tools/build_patch.py --base v1.0.0 \
      --patch-version 1.1.0-p1 --patch-code 1 --base-version 1.1.0 --base-version-code 16 \
      --apk build/SenTower-v1.1.0-debug.apk --verify-godot
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Iterable, List, Sequence, Tuple


PCK_MAGIC = 0x43504447  # "GDPC" little-endian
PCK_FORMAT_VERSION = 2
ENGINE_MAJOR = 4
ENGINE_MINOR = 8
ENGINE_PATCH = 0
HEADER_RESERVED_U32 = 16

EXCLUDED_TOP_DIRS = {
    ".git",
    ".godot",
    ".ga-tmp",
    ".agents",
    "android",
    "build",
    "docs",
    "godot_v8_qa",
    "godot_v9_qa",
    "tests",
    "tools",
}
EXCLUDED_ROOT_FILES = {
    ".gitignore",
    "AGENTS.md",
    "CLAUDE.md",
    "GEMINI.md",
    "HANDOFF.md",
    "LICENSE",
    "README.md",
    "export_presets.cfg",
    "open_editor.bat",
    "play_pc.bat",
    "project.godot",
}
EXCLUDED_SUFFIXES = (".uid", ".tmp", ".bak", ".corrupt", ".apk", ".idsig", ".pck")

DEFAULT_PRIMARY_BASE = "https://tityneko.cn/sentower"
DEFAULT_FALLBACK_BASE = "https://github.com/TiTyBakaNeko/SenTower/releases/latest/download"


def should_include_relpath(rel_posix: str) -> bool:
    rel = rel_posix.strip().lstrip("/").replace("\\", "/")
    if not rel or rel.startswith("../"):
        return False
    parts = rel.split("/")
    if parts[0] in EXCLUDED_TOP_DIRS:
        return False
    if len(parts) == 1 and parts[0] in EXCLUDED_ROOT_FILES:
        return False
    low = rel.lower()
    if low.endswith(EXCLUDED_SUFFIXES):
        return False
    return True


def collect_git_changed_files(repo_root: Path, base_ref: str) -> List[str]:
    out = subprocess.check_output(
        ["git", "diff", "--name-only", "--diff-filter=ACMR", base_ref, "HEAD"],
        cwd=str(repo_root),
        text=True,
        encoding="utf-8",
    )
    files: List[str] = []
    for line in out.splitlines():
        rel = line.strip().replace("\\", "/")
        if rel and should_include_relpath(rel) and (repo_root / rel).is_file():
            files.append(rel)
    return sorted(set(files))


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest().lower()


def _pad_to(n: int, align: int) -> int:
    rem = n % align
    return 0 if rem == 0 else (align - rem)


def write_godot4_pck_v2(
    out_pck: Path,
    entries: Sequence[Tuple[str, bytes]],
    engine_ver: Tuple[int, int, int] = (ENGINE_MAJOR, ENGINE_MINOR, ENGINE_PATCH),
) -> None:
    """Write a valid Godot 4 PCK v2 archive matching FileAccess/PackSourcePCK layout."""
    out_pck.parent.mkdir(parents=True, exist_ok=True)
    # Fixed header size: magic(4) + fmt(4) + maj/min/patch(12) + flags(4) + file_base(8) + reserved(64) + count(4) = 100
    header_len = 4 + 4 + 12 + 4 + 8 + (HEADER_RESERVED_U32 * 4) + 4

    encoded_paths: List[bytes] = []
    dir_size = 0
    for res_path, _data in entries:
        rp = res_path.replace("\\", "/")
        if not rp.startswith("res://"):
            rp = "res://" + rp.lstrip("/")
        raw_p = rp.encode("utf-8")
        # Godot 4 pads path string to 4-byte boundary (path_len stores padded byte length)
        pad = _pad_to(len(raw_p), 4)
        padded_p = raw_p + (b"\x00" * pad)
        encoded_paths.append(padded_p)
        # path_len(4) + padded_path + offset(8) + size(8) + md5(16) + flags(4)
        dir_size += 4 + len(padded_p) + 8 + 8 + 16 + 4

    file_base = header_len + dir_size
    file_base += _pad_to(file_base, 16)

    rel_offsets: List[int] = []
    cur = 0
    for _res_path, data in entries:
        rel_offsets.append(cur)
        cur += len(data)
        cur += _pad_to(cur, 16)

    with out_pck.open("wb") as f:
        f.write(struct.pack("<I", PCK_MAGIC))
        f.write(struct.pack("<I", PCK_FORMAT_VERSION))
        f.write(struct.pack("<III", engine_ver[0], engine_ver[1], engine_ver[2]))
        f.write(struct.pack("<I", 0))  # pack flags
        f.write(struct.pack("<Q", file_base))
        f.write(b"\x00" * (HEADER_RESERVED_U32 * 4))
        f.write(struct.pack("<I", len(entries)))

        for idx, (_res_path, data) in enumerate(entries):
            padded_p = encoded_paths[idx]
            md5 = hashlib.md5(data).digest()
            f.write(struct.pack("<I", len(padded_p)))
            f.write(padded_p)
            f.write(struct.pack("<Q", rel_offsets[idx]))
            f.write(struct.pack("<Q", len(data)))
            f.write(md5)
            f.write(struct.pack("<I", 0))  # file flags

        pos = f.tell()
        if pos < file_base:
            f.write(b"\x00" * (file_base - pos))

        for _res_path, data in entries:
            f.write(data)
            pad = _pad_to(len(data), 16)
            if pad:
                f.write(b"\x00" * pad)


def verify_pck_with_godot(pck_path: Path, sample_res_path: str, expected_bytes: bytes, repo_root: Path) -> None:
    godot = shutil.which("godot") or os.environ.get("GODOT_BIN")
    if not godot:
        raise RuntimeError("Godot executable not found on PATH (set GODOT_BIN).")
    expected_sha = hashlib.sha256(expected_bytes).hexdigest().lower()
    script_src = f"""extends SceneTree
func _initialize() -> void:
\tvar ok: bool = ProjectSettings.load_resource_pack("{pck_path.resolve().as_posix()}", true)
\tif not ok:
\t\tpush_error("load_resource_pack failed")
\t\tquit(2)
\t\treturn
\tvar f := FileAccess.open("{sample_res_path}", FileAccess.READ)
\tif f == null:
\t\tpush_error("open packed resource failed: {sample_res_path}")
\t\tquit(3)
\t\treturn
\tvar raw := f.get_buffer(f.get_length())
\tf.close()
\tvar ctx := HashingContext.new()
\tctx.start(HashingContext.HASH_SHA256)
\tctx.update(raw)
\tvar got := ctx.finish().hex_encode().to_lower()
\tif got != "{expected_sha}":
\t\tpush_error("SHA mismatch: " + got)
\t\tquit(4)
\t\treturn
\tprint("[PCK VERIFY OK] " + got)
\tquit(0)
"""
    with tempfile.NamedTemporaryFile("w", suffix=".gd", delete=False, encoding="utf-8") as tf:
        tf.write(script_src)
        gd_path = Path(tf.name)
    try:
        res = subprocess.run(
            [godot, "--headless", "--path", str(repo_root), "--script", str(gd_path)],
            text=True,
            capture_output=True,
            check=False,
        )
        if res.returncode != 0:
            raise RuntimeError(f"Godot PCK verification failed (rc={res.returncode}):\n{res.stdout}\n{res.stderr}")
    finally:
        gd_path.unlink(missing_ok=True)


def build_manifest(
    *,
    latest_app_version: str,
    latest_version_code: int,
    min_supported_version_code: int,
    patch_version: str,
    patch_code: int,
    base_app_version: str,
    base_version_code: int,
    patch_filename: str,
    patch_size: int,
    patch_sha256: str,
    patch_notes: str,
    apk_path: Path | None,
    apk_version: str,
    apk_version_code: int,
    apk_force: bool,
    apk_notes: str,
    primary_base: str,
    fallback_base: str,
) -> dict:
    p_base = primary_base.rstrip("/")
    f_base = fallback_base.rstrip("/")
    apk_name = apk_path.name if apk_path else f"SenTower-v{apk_version}-debug.apk"
    apk_size = apk_path.stat().st_size if (apk_path and apk_path.is_file()) else 0
    apk_sha = sha256_file(apk_path) if (apk_path and apk_path.is_file()) else ""
    return {
        "schema_version": 1,
        "app_id": "cn.tityneko.sentower",
        "engine_version": "4.8",
        "latest_app_version": latest_app_version,
        "latest_version_code": latest_version_code,
        "min_supported_version_code": min_supported_version_code,
        "patch": {
            "version": patch_version,
            "patch_code": patch_code,
            "base_app_version": base_app_version,
            "base_version_code": base_version_code,
            "size_bytes": patch_size,
            "sha256": patch_sha256,
            "notes": patch_notes,
            "urls": [
                f"{p_base}/patches/{patch_filename}",
                f"{f_base}/{patch_filename}",
            ] if patch_filename else [],
        },
        "apk": {
            "version": apk_version,
            "version_code": apk_version_code,
            "force": apk_force,
            "size_bytes": apk_size,
            "sha256": apk_sha,
            "notes": apk_notes,
            "urls": [
                f"{p_base}/apk/{apk_name}",
                f"{f_base}/{apk_name}",
            ],
        },
    }


def main(argv: Iterable[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Build a Godot 4 PCK v2 hot-update patch and manifest.json.")
    parser.add_argument("--repo-root", default=".", help="Godot project root.")
    parser.add_argument("--base", default=None, help="Git ref to diff changed files from.")
    parser.add_argument("--files", nargs="*", default=[], help="Explicit repo-relative files to include.")
    parser.add_argument("--out-dir", default="build/hotupdate", help="Output directory for .pck and manifest.json.")
    parser.add_argument("--patch-version", default="1.1.0-p1", help="Patch display version.")
    parser.add_argument("--patch-code", type=int, default=1, help="Monotonic integer patch code.")
    parser.add_argument("--base-version", default="1.1.0", help="Base APK versionName required by this patch.")
    parser.add_argument("--base-version-code", type=int, default=16, help="Base APK versionCode required by this patch.")
    parser.add_argument("--patch-notes", default="", help="Patch release notes.")
    parser.add_argument("--apk", default=None, help="Optional APK path to hash into manifest.json.")
    parser.add_argument("--apk-version", default="1.1.0", help="APK versionName for manifest.")
    parser.add_argument("--apk-version-code", type=int, default=16, help="APK versionCode for manifest.")
    parser.add_argument("--min-supported-version-code", type=int, default=15, help="Minimum supported APK versionCode.")
    parser.add_argument("--apk-force", action="store_true", help="Mark APK update as forced.")
    parser.add_argument("--apk-notes", default="", help="APK release notes.")
    parser.add_argument("--primary-base", default=DEFAULT_PRIMARY_BASE, help="Primary CN mirror base URL.")
    parser.add_argument("--fallback-base", default=DEFAULT_FALLBACK_BASE, help="Fallback GitHub Releases base URL.")
    parser.add_argument("--verify-godot", action="store_true", help="Mount generated .pck in headless Godot to verify.")
    args = parser.parse_args(list(argv) if argv is not None else None)

    repo_root = Path(args.repo_root).resolve()
    out_dir = Path(args.out_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    rel_files: List[str] = []
    if args.base:
        rel_files.extend(collect_git_changed_files(repo_root, args.base))
    for rf in args.files:
        norm = rf.strip().replace("\\", "/")
        if norm and should_include_relpath(norm) and (repo_root / norm).is_file():
            rel_files.append(norm)
    rel_files = sorted(set(rel_files))

    if not rel_files and not args.apk:
        print("[ERROR] No files selected for patch and no --apk specified.", file=sys.stderr)
        return 2

    patch_filename = ""
    patch_size = 0
    patch_sha = ""
    if rel_files:
        entries: List[Tuple[str, bytes]] = []
        for rel in rel_files:
            data = (repo_root / rel).read_bytes()
            entries.append((f"res://{rel}", data))
        patch_filename = f"sentower-{args.patch_version}.pck"
        pck_path = out_dir / patch_filename
        write_godot4_pck_v2(pck_path, entries)
        patch_size = pck_path.stat().st_size
        patch_sha = sha256_file(pck_path)
        print(f"[OK] Built PCK v2: {pck_path} ({len(entries)} files, {patch_size} bytes, sha256={patch_sha})")
        if args.verify_godot:
            sample_res, sample_bytes = entries[0]
            verify_pck_with_godot(pck_path, sample_res, sample_bytes, repo_root)
            print(f"[OK] Godot load_resource_pack verified: {sample_res}")

    apk_path = Path(args.apk).resolve() if args.apk else None
    manifest = build_manifest(
        latest_app_version=args.apk_version,
        latest_version_code=args.apk_version_code,
        min_supported_version_code=args.min_supported_version_code,
        patch_version=args.patch_version,
        patch_code=args.patch_code,
        base_app_version=args.base_version,
        base_version_code=args.base_version_code,
        patch_filename=patch_filename,
        patch_size=patch_size,
        patch_sha256=patch_sha,
        patch_notes=args.patch_notes,
        apk_path=apk_path,
        apk_version=args.apk_version,
        apk_version_code=args.apk_version_code,
        apk_force=args.apk_force,
        apk_notes=args.apk_notes,
        primary_base=args.primary_base,
        fallback_base=args.fallback_base,
    )
    manifest_path = out_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"[OK] Wrote manifest: {manifest_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
