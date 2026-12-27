#!/usr/bin/env python3
"""Compile SenTowerApkInstaller Godot 4 v2 plugin and inject into an exported APK.

Zero external Python dependencies (stdlib only). Discovers Android SDK, JDK, and
debug keystore from environment variables or Godot editor settings with no hardcoded
personal paths committed to the repository.

What it performs on the target APK:
1. Compiles android/plugins/sentower_apk_installer/src/**/*.java (javac --release 11)
   against android.jar + compile-only stubs, then dexes only plugin classes with d8
   into the next free classesN.dex slot (e.g. classes14.dex).
2. Patches binary AndroidManifest.xml (preserving existing string indices and
   resource map entries by appending new strings strictly at the end):
   - Injects <meta-data android:name="org.godotengine.plugin.v2.SenTowerApkInstaller"
     android:value="cn.tityneko.sentower.ApkInstallerPlugin" /> under <application>.
   - Ensures android.permission.INTERNET and
     android.permission.REQUEST_INSTALL_PACKAGES <uses-permission> exist.
   - Repairs Godot 4.8 CLI exporter bug where androidx.startup.InitializationProvider
     authorities may be rewritten to "<pkg>.fileprovider" (restores
     "<pkg>.androidx-startup" so it never conflicts with FileProvider on device).
3. Repacks preserving original entry compression types (STORED for .so / arsc),
   runs zipalign -p -f 4, signs via apksigner (v2 + v3), and verifies output with
   aapt2, dexdump, apksigner verify, and zipfile.testzip().
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path
from typing import Dict, List, Optional, Tuple


PLUGIN_META_NAME = "org.godotengine.plugin.v2.SenTowerApkInstaller"
PLUGIN_CLASS_NAME = "cn.tityneko.sentower.ApkInstallerPlugin"
REQUIRED_PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.REQUEST_INSTALL_PACKAGES",
]

# Android Binary XML chunk types
RES_XML_TYPE = 0x0003
RES_STRING_POOL_TYPE = 0x0001
RES_XML_RESOURCE_MAP_TYPE = 0x0180
RES_XML_START_ELEMENT_TYPE = 0x0102
RES_XML_END_ELEMENT_TYPE = 0x0103
RES_STRING_POOL_UTF8_FLAG = 0x0100
TYPE_STRING = 0x03


# ---------------------------------------------------------------------------
# Toolchain discovery (no hardcoded user-specific paths)
# ---------------------------------------------------------------------------

def _read_godot_editor_settings() -> Dict[str, str]:
    found: Dict[str, str] = {}
    appdata = os.environ.get("APPDATA", "")
    candidates: List[Path] = []
    if appdata:
        godot_dir = Path(appdata) / "Godot"
        if godot_dir.is_dir():
            candidates.extend(sorted(godot_dir.glob("editor_settings-4*.tres"), reverse=True))
    home = Path.home()
    linux_cfg = home / ".config" / "godot"
    if linux_cfg.is_dir():
        candidates.extend(sorted(linux_cfg.glob("editor_settings-4*.tres"), reverse=True))
    for cfg in candidates:
        try:
            text = cfg.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        for key in (
            "export/android/android_sdk_path",
            "export/android/java_sdk_path",
            "export/android/debug_keystore",
            "export/android/debug_keystore_user",
            "export/android/debug_keystore_pass",
        ):
            if key in found:
                continue
            m = re.search(rf'^{re.escape(key)}\s*=\s*"([^"]*)"', text, re.MULTILINE)
            if m and m.group(1):
                found[key] = m.group(1)
    return found


def _find_android_sdk(override: Optional[str], godot_cfg: Dict[str, str]) -> Path:
    for cand in (
        override,
        os.environ.get("ANDROID_SDK_ROOT"),
        os.environ.get("ANDROID_HOME"),
        godot_cfg.get("export/android/android_sdk_path"),
    ):
        if cand:
            p = Path(cand)
            if p.is_dir():
                return p
    raise FileNotFoundError("Android SDK not found; set ANDROID_SDK_ROOT or pass --sdk.")


def _find_latest_tool(sdk: Path, subdir: str, names: List[str]) -> Path:
    base = sdk / subdir
    if not base.is_dir():
        raise FileNotFoundError(f"Missing SDK directory: {base}")
    versions = sorted([d for d in base.iterdir() if d.is_dir()], key=lambda d: d.name, reverse=True)
    for ver in versions:
        for nm in names:
            cand = ver / nm
            if cand.is_file():
                return cand
    raise FileNotFoundError(f"Could not find any of {names} under {base}")


def _find_android_jar(sdk: Path) -> Path:
    platforms = sdk / "platforms"
    if not platforms.is_dir():
        raise FileNotFoundError(f"Missing SDK platforms dir: {platforms}")
    jars = sorted(platforms.glob("android-*/android.jar"), key=lambda p: p.parent.name, reverse=True)
    for j in jars:
        if j.is_file():
            return j
    raise FileNotFoundError(f"No android.jar found under {platforms}")


def _find_jdk_tool(name: str, godot_cfg: Dict[str, str]) -> str:
    exts = [".exe", ""] if os.name == "nt" else [""]
    for base in (os.environ.get("JAVA_HOME"), godot_cfg.get("export/android/java_sdk_path")):
        if base:
            for ext in exts:
                p = Path(base) / "bin" / f"{name}{ext}"
                if p.is_file():
                    return str(p)
    found = shutil.which(name)
    if found:
        return found
    raise FileNotFoundError(f"JDK tool '{name}' not found; set JAVA_HOME or add to PATH.")


# ---------------------------------------------------------------------------
# Binary AndroidManifest.xml (AXML) parser & surgical patcher
# ---------------------------------------------------------------------------

def _decode_utf8_len(buf: bytes, off: int) -> Tuple[int, int]:
    val = buf[off]
    if val & 0x80:
        return ((val & 0x7F) << 8) | buf[off + 1], off + 2
    return val, off + 1


def _decode_utf16_len(buf: bytes, off: int) -> Tuple[int, int]:
    val = struct.unpack_from("<H", buf, off)[0]
    if val & 0x8000:
        hi = val & 0x7FFF
        lo = struct.unpack_from("<H", buf, off + 2)[0]
        return (hi << 16) | lo, off + 4
    return val, off + 2


def _encode_utf8_string(s: str) -> bytes:
    raw = s.encode("utf-8")
    char_len = len(s)
    byte_len = len(raw)
    out = bytearray()
    for n in (char_len, byte_len):
        if n >= 0x80:
            out.append(((n >> 8) & 0x7F) | 0x80)
            out.append(n & 0xFF)
        else:
            out.append(n)
    out.extend(raw)
    out.append(0)
    return bytes(out)


def _encode_utf16_string(s: str) -> bytes:
    raw = s.encode("utf-16le")
    char_len = len(raw) // 2
    out = bytearray()
    if char_len >= 0x8000:
        out.extend(struct.pack("<HH", ((char_len >> 16) & 0x7FFF) | 0x8000, char_len & 0xFFFF))
    else:
        out.extend(struct.pack("<H", char_len))
    out.extend(raw)
    out.extend(b"\x00\x00")
    return bytes(out)


def _parse_string_pool(chunk: bytes) -> Tuple[List[str], bool, int, bytes]:
    _, header_size, chunk_size = struct.unpack_from("<HHI", chunk, 0)
    string_count, style_count, flags, strings_start, styles_start = struct.unpack_from("<IIIII", chunk, 8)
    is_utf8 = bool(flags & RES_STRING_POOL_UTF8_FLAG)
    offsets = list(struct.unpack_from(f"<{string_count}I", chunk, header_size))
    strings: List[str] = []
    for rel in offsets:
        pos = strings_start + rel
        if is_utf8:
            _, pos = _decode_utf8_len(chunk, pos)
            byte_len, pos = _decode_utf8_len(chunk, pos)
            strings.append(chunk[pos : pos + byte_len].decode("utf-8", errors="replace"))
        else:
            char_len, pos = _decode_utf16_len(chunk, pos)
            strings.append(chunk[pos : pos + char_len * 2].decode("utf-16le", errors="replace"))
    style_bytes = b""
    if style_count > 0 and styles_start > 0:
        style_bytes = chunk[styles_start:chunk_size]
    return strings, is_utf8, style_count, style_bytes


def _build_string_pool(strings: List[str], is_utf8: bool, style_count: int, style_bytes: bytes) -> bytes:
    header_size = 28
    string_count = len(strings)
    offsets: List[int] = []
    blob = bytearray()
    for s in strings:
        offsets.append(len(blob))
        blob.extend(_encode_utf8_string(s) if is_utf8 else _encode_utf16_string(s))
    while len(blob) % 4 != 0:
        blob.append(0)

    strings_start = header_size + string_count * 4 + style_count * 4
    styles_start = (strings_start + len(blob)) if style_count > 0 else 0
    total_size = strings_start + len(blob) + len(style_bytes)
    flags = RES_STRING_POOL_UTF8_FLAG if is_utf8 else 0

    out = bytearray()
    out.extend(struct.pack("<HHI", RES_STRING_POOL_TYPE, header_size, total_size))
    out.extend(struct.pack("<IIIII", string_count, style_count, flags, strings_start, styles_start))
    if offsets:
        out.extend(struct.pack(f"<{string_count}I", *offsets))
    # Original style offset table is not expected in AndroidManifest.xml, keep zero-padded if present
    if style_count > 0:
        raise ValueError("Styled StringPool in AndroidManifest.xml is unsupported.")
    out.extend(blob)
    out.extend(style_bytes)
    return bytes(out)


def _split_chunks(axml: bytes) -> Tuple[int, List[Tuple[int, bytearray]]]:
    chunk_type, header_size, total_size = struct.unpack_from("<HHI", axml, 0)
    if chunk_type != RES_XML_TYPE:
        raise ValueError(f"Not a binary AXML file (type=0x{chunk_type:04x})")
    chunks: List[Tuple[int, bytearray]] = []
    off = header_size
    while off < total_size:
        ct, chs, csz = struct.unpack_from("<HHI", axml, off)
        if csz < 8 or off + csz > len(axml):
            raise ValueError(f"Corrupt AXML chunk at offset {off}: type=0x{ct:04x}, size={csz}")
        chunks.append((ct, bytearray(axml[off : off + csz])))
        off += csz
    return header_size, chunks


def _make_start_elem(ns_idx: int, tag_idx: int, attrs: List[Tuple[int, int, int, int, int]]) -> bytearray:
    # attr tuple: (ns_idx, name_idx, raw_value_idx, data_type, data_val)
    header_size = 16
    attr_start = 20
    attr_size = 20
    chunk_size = 36 + len(attrs) * attr_size
    buf = bytearray()
    buf.extend(struct.pack("<HHI", RES_XML_START_ELEMENT_TYPE, header_size, chunk_size))
    buf.extend(struct.pack("<II", 0, 0xFFFFFFFF))  # lineNumber, comment
    buf.extend(struct.pack("<II", ns_idx, tag_idx))
    buf.extend(struct.pack("<HHHHHH", attr_start, attr_size, len(attrs), 0, 0, 0))
    for a_ns, a_name, a_raw, a_type, a_data in attrs:
        buf.extend(struct.pack("<II", a_ns, a_name))
        buf.extend(struct.pack("<I", a_raw))
        buf.extend(struct.pack("<HBB", 8, 0, a_type))
        buf.extend(struct.pack("<I", a_data))
    return buf


def _make_end_elem(ns_idx: int, tag_idx: int) -> bytearray:
    buf = bytearray()
    buf.extend(struct.pack("<HHI", RES_XML_END_ELEMENT_TYPE, 16, 24))
    buf.extend(struct.pack("<II", 0, 0xFFFFFFFF))
    buf.extend(struct.pack("<II", ns_idx, tag_idx))
    return buf


def patch_manifest_axml(axml: bytes) -> Tuple[bytes, List[str]]:
    actions: List[str] = []
    file_hdr_size, chunks = _split_chunks(axml)
    if not chunks or chunks[0][0] != RES_STRING_POOL_TYPE:
        raise ValueError("First AXML chunk is not StringPool.")

    strings, is_utf8, style_count, style_bytes = _parse_string_pool(bytes(chunks[0][1]))
    str_index: Dict[str, int] = {}
    for i, s in enumerate(strings):
        str_index.setdefault(s, i)

    def ensure_str(val: str) -> int:
        if val in str_index:
            return str_index[val]
        idx = len(strings)
        strings.append(val)
        str_index[val] = idx
        return idx

    # Locate Android namespace URI and exact attr name indices from existing attributes
    # (guaranteed to preserve resource-map IDs!).
    android_ns_idx = str_index.get("http://schemas.android.com/apk/res/android", -1)
    if android_ns_idx < 0:
        raise ValueError("Android XML namespace not found in manifest.")

    def find_attr_name_idx(label: str) -> int:
        for ct, ch in chunks:
            if ct != RES_XML_START_ELEMENT_TYPE:
                continue
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", ch, 24)
            base = 16 + attr_start
            for k in range(attr_count):
                off = base + k * attr_size
                a_ns, a_name = struct.unpack_from("<II", ch, off)
                if a_ns == android_ns_idx and 0 <= a_name < len(strings) and strings[a_name] == label:
                    return a_name
        return -1

    name_attr_idx = find_attr_name_idx("name")
    value_attr_idx = find_attr_name_idx("value")
    if name_attr_idx < 0 or value_attr_idx < 0:
        raise ValueError("Existing android:name / android:value attribute indices not found.")

    # Inspect manifest: package name, existing permissions, existing meta-data, provider conflict
    package_name = ""
    existing_perms = set()
    has_plugin_meta = False
    manifest_end_idx = -1
    app_end_idx = -1

    for i, (ct, ch) in enumerate(chunks):
        if ct == RES_XML_START_ELEMENT_TYPE:
            _, tag_idx = struct.unpack_from("<II", ch, 16)
            tag = strings[tag_idx] if 0 <= tag_idx < len(strings) else ""
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", ch, 24)
            base = 16 + attr_start
            attrs_map: Dict[str, Tuple[int, str]] = {}
            for k in range(attr_count):
                off = base + k * attr_size
                a_ns, a_name, a_raw, _sz, _r0, a_type, a_data = struct.unpack_from("<IIIHBBI", ch, off)
                nm = strings[a_name] if 0 <= a_name < len(strings) else ""
                val = strings[a_data] if a_type == TYPE_STRING and 0 <= a_data < len(strings) else ""
                attrs_map[nm] = (off, val)

            if tag == "manifest" and "package" in attrs_map:
                package_name = attrs_map["package"][1]
            elif tag == "uses-permission" and "name" in attrs_map:
                existing_perms.add(attrs_map["name"][1])
            elif tag == "meta-data" and attrs_map.get("name", (0, ""))[1] == PLUGIN_META_NAME:
                has_plugin_meta = True
            elif tag == "provider" and attrs_map.get("name", (0, ""))[1] == "androidx.startup.InitializationProvider":
                if "authorities" in attrs_map:
                    auth_off, cur_auth = attrs_map["authorities"]
                    if cur_auth.endswith(".fileprovider") and package_name:
                        fixed_auth = f"{package_name}.androidx-startup"
                        fixed_idx = ensure_str(fixed_auth)
                        # Overwrite rawValue and typedData indices
                        struct.pack_into("<I", ch, auth_off + 8, fixed_idx)
                        struct.pack_into("<I", ch, auth_off + 16, fixed_idx)
                        actions.append(f"repaired InitializationProvider authorities: {cur_auth} -> {fixed_auth}")
        elif ct == RES_XML_END_ELEMENT_TYPE:
            _, tag_idx = struct.unpack_from("<II", ch, 16)
            tag = strings[tag_idx] if 0 <= tag_idx < len(strings) else ""
            if tag == "application":
                app_end_idx = i
            elif tag == "manifest":
                manifest_end_idx = i

    # Collect insertions carefully (apply from highest index down to keep indices valid)
    insertions: List[Tuple[int, List[Tuple[int, bytearray]]]] = []

    if not has_plugin_meta:
        if app_end_idx < 0:
            raise ValueError("</application> end tag not found in manifest.")
        meta_tag_idx = ensure_str("meta-data")
        key_idx = ensure_str(PLUGIN_META_NAME)
        val_idx = ensure_str(PLUGIN_CLASS_NAME)
        meta_start = _make_start_elem(
            0xFFFFFFFF,
            meta_tag_idx,
            [
                (android_ns_idx, name_attr_idx, key_idx, TYPE_STRING, key_idx),
                (android_ns_idx, value_attr_idx, val_idx, TYPE_STRING, val_idx),
            ],
        )
        meta_end = _make_end_elem(0xFFFFFFFF, meta_tag_idx)
        insertions.append((app_end_idx, [(RES_XML_START_ELEMENT_TYPE, meta_start), (RES_XML_END_ELEMENT_TYPE, meta_end)]))
        actions.append(f"injected meta-data {PLUGIN_META_NAME}={PLUGIN_CLASS_NAME}")

    missing_perms = [p for p in REQUIRED_PERMISSIONS if p not in existing_perms]
    if missing_perms:
        if manifest_end_idx < 0:
            raise ValueError("</manifest> end tag not found in manifest.")
        perm_tag_idx = ensure_str("uses-permission")
        perm_nodes: List[Tuple[int, bytearray]] = []
        for perm in missing_perms:
            p_idx = ensure_str(perm)
            perm_nodes.append((
                RES_XML_START_ELEMENT_TYPE,
                _make_start_elem(
                    0xFFFFFFFF,
                    perm_tag_idx,
                    [(android_ns_idx, name_attr_idx, p_idx, TYPE_STRING, p_idx)],
                ),
            ))
            perm_nodes.append((RES_XML_END_ELEMENT_TYPE, _make_end_elem(0xFFFFFFFF, perm_tag_idx)))
            actions.append(f"injected uses-permission {perm}")
        insertions.append((manifest_end_idx, perm_nodes))

    # Apply insertions from end to start
    for idx, nodes in sorted(insertions, key=lambda pair: pair[0], reverse=True):
        chunks[idx:idx] = nodes

    # Rebuild StringPool chunk at index 0
    new_pool = _build_string_pool(strings, is_utf8, style_count, style_bytes)
    chunks[0] = (RES_STRING_POOL_TYPE, bytearray(new_pool))

    body = b"".join(bytes(ch) for _, ch in chunks)
    total_size = file_hdr_size + len(body)
    header = struct.pack("<HHI", RES_XML_TYPE, file_hdr_size, total_size)
    return header + body, actions


# ---------------------------------------------------------------------------
# Build plugin DEX
# ---------------------------------------------------------------------------

def build_plugin_dex(plugin_dir: Path, sdk: Path, godot_cfg: Dict[str, str], work_dir: Path) -> Path:
    javac = _find_jdk_tool("javac", godot_cfg)
    android_jar = _find_android_jar(sdk)
    d8_names = ["d8.bat", "d8"] if os.name == "nt" else ["d8"]
    d8 = _find_latest_tool(sdk, "build-tools", d8_names)

    src_files = sorted(str(p) for p in (plugin_dir / "src").rglob("*.java"))
    stub_files = sorted(str(p) for p in (plugin_dir / "stubs").rglob("*.java"))
    if not src_files:
        raise FileNotFoundError(f"No Java sources under {plugin_dir / 'src'}")

    classes_dir = work_dir / "classes"
    classes_dir.mkdir(parents=True, exist_ok=True)
    cmd_javac = [
        javac,
        "--release", "11",
        "-encoding", "UTF-8",
        "-cp", str(android_jar),
        "-d", str(classes_dir),
        *stub_files,
        *src_files,
    ]
    subprocess.run(cmd_javac, check=True)

    # Dex ONLY cn/tityneko/sentower/*.class (never stubs!)
    plugin_classes = sorted(str(p) for p in (classes_dir / "cn" / "tityneko" / "sentower").rglob("*.class"))
    if not plugin_classes:
        raise RuntimeError("Compiled plugin class files not found.")

    dex_out = work_dir / "dex"
    dex_out.mkdir(parents=True, exist_ok=True)
    cmd_d8 = [
        str(d8),
        "--min-api", "24",
        "--lib", str(android_jar),
        "--output", str(dex_out),
        *plugin_classes,
    ]
    subprocess.run(cmd_d8, check=True)

    out_dex = dex_out / "classes.dex"
    if not out_dex.is_file():
        raise RuntimeError("d8 did not emit classes.dex")
    return out_dex


def next_dex_entry_name(zf: zipfile.ZipFile) -> str:
    indices = []
    for name in zf.namelist():
        m = re.fullmatch(r"classes(\d*)\.dex", name)
        if m:
            indices.append(1 if m.group(1) == "" else int(m.group(1)))
    nxt = (max(indices) + 1) if indices else 1
    return "classes.dex" if nxt == 1 else f"classes{nxt}.dex"


def _read_env_file(env_path: Optional[str]) -> Dict[str, str]:
    out: Dict[str, str] = {}
    if not env_path:
        return out
    p = Path(env_path)
    if not p.is_file():
        raise FileNotFoundError(f"Env file not found: {p}")
    for line in p.read_text(encoding="utf-8", errors="ignore").splitlines():
        st = line.strip()
        if not st or st.startswith("#") or "=" not in st:
            continue
        k, v = st.split("=", 1)
        out[k.strip()] = v.strip().strip('"').strip("'")
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description="Inject SenTowerApkInstaller plugin into an exported Godot APK.")
    parser.add_argument("--apk", required=True, help="Path to exported Android APK (updated in place).")
    parser.add_argument("--sdk", default=None, help="Optional Android SDK root override.")
    parser.add_argument("--plugin-dir", default="android/plugins/sentower_apk_installer", help="Plugin directory.")
    parser.add_argument("--env-file", default=None, help="Optional .env file with ANDROID_KEYSTORE / ANDROID_KEY_ALIAS / ANDROID_KEYSTORE_PASS.")
    parser.add_argument("--keystore", default=None, help="Optional debug/release keystore path.")
    parser.add_argument("--ks-alias", default=None, help="Keystore alias.")
    parser.add_argument("--ks-pass", default=None, help="Keystore password (plain, or env:... / pass:...).")
    args = parser.parse_args()

    apk_path = Path(args.apk).resolve()
    if not apk_path.is_file():
        print(f"[ERROR] APK not found: {apk_path}", file=sys.stderr)
        return 2

    plugin_dir = Path(args.plugin_dir).resolve()
    godot_cfg = _read_godot_editor_settings()
    env_cfg = _read_env_file(args.env_file)
    sdk = _find_android_sdk(args.sdk, godot_cfg)
    zipalign = _find_latest_tool(sdk, "build-tools", ["zipalign.exe", "zipalign"])
    apksigner = _find_latest_tool(sdk, "build-tools", ["apksigner.bat", "apksigner"])
    aapt2 = _find_latest_tool(sdk, "build-tools", ["aapt2.exe", "aapt2"])
    dexdump = _find_latest_tool(sdk, "build-tools", ["dexdump.exe", "dexdump"])

    ks_path = args.keystore or os.environ.get("ANDROID_KEYSTORE") or env_cfg.get("ANDROID_KEYSTORE") or godot_cfg.get("export/android/debug_keystore", "")
    ks_alias = args.ks_alias or os.environ.get("ANDROID_KEY_ALIAS") or env_cfg.get("ANDROID_KEY_ALIAS") or godot_cfg.get("export/android/debug_keystore_user", "androiddebugkey")
    ks_pass = args.ks_pass or os.environ.get("ANDROID_KEYSTORE_PASS") or env_cfg.get("ANDROID_KEYSTORE_PASS") or godot_cfg.get("export/android/debug_keystore_pass", "android")
    if not ks_path or not Path(ks_path).is_file():
        print("[ERROR] Keystore not found; set ANDROID_KEYSTORE or pass --keystore.", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory(prefix="sentower_apk_inject_") as td:
        work = Path(td)
        dex_file = build_plugin_dex(plugin_dir, sdk, godot_cfg, work)
        subprocess.run([str(dexdump), "-c", str(dex_file)], check=True, stdout=subprocess.DEVNULL)
        print(f"[OK] Built & verified plugin DEX ({dex_file.stat().st_size} bytes)")

        repacked = work / "repacked.apk"
        aligned = work / "aligned.apk"
        signed = work / "signed.apk"

        with zipfile.ZipFile(apk_path, "r") as zin:
            dex_slot = next_dex_entry_name(zin)
            # Check if plugin dex already exists from a previous injection pass
            existing_plugin_slot: Optional[str] = None
            for n in zin.namelist():
                if re.fullmatch(r"classes\d+\.dex", n):
                    if b"cn/tityneko/sentower/ApkInstallerPlugin;" in zin.read(n):
                        existing_plugin_slot = n
                        break
            target_dex_slot = existing_plugin_slot or dex_slot

            orig_manifest = zin.read("AndroidManifest.xml")
            new_manifest, manifest_actions = patch_manifest_axml(orig_manifest)
            for act in manifest_actions:
                print(f"[MANIFEST] {act}")

            with zipfile.ZipFile(repacked, "w") as zout:
                for item in zin.infolist():
                    if item.filename.startswith("META-INF/") and item.filename.upper().endswith((".SF", ".RSA", ".DSA", ".EC", "MANIFEST.MF")):
                        continue
                    if item.filename == "AndroidManifest.xml":
                        zi = zipfile.ZipInfo("AndroidManifest.xml", date_time=item.date_time)
                        zi.compress_type = item.compress_type
                        zout.writestr(zi, new_manifest)
                    elif item.filename == target_dex_slot:
                        continue
                    else:
                        data = zin.read(item.filename)
                        zi = zipfile.ZipInfo(item.filename, date_time=item.date_time)
                        zi.compress_type = item.compress_type
                        zi.external_attr = item.external_attr
                        zout.writestr(zi, data)

                zi_dex = zipfile.ZipInfo(target_dex_slot)
                zi_dex.compress_type = zipfile.ZIP_DEFLATED
                zout.writestr(zi_dex, dex_file.read_bytes())
                print(f"[OK] Embedded {target_dex_slot}")

        subprocess.run([str(zipalign), "-p", "-f", "4", str(repacked), str(aligned)], check=True)
        pass_arg = ks_pass if ks_pass.startswith(("pass:", "env:", "file:")) else f"pass:{ks_pass}"
        subprocess.run(
            [
                str(apksigner), "sign",
                "--ks", ks_path,
                "--ks-key-alias", ks_alias,
                "--ks-pass", pass_arg,
                "--key-pass", pass_arg,
                "--v1-signing-enabled", "true",
                "--v2-signing-enabled", "true",
                "--v3-signing-enabled", "true",
                "--out", str(signed),
                str(aligned),
            ],
            check=True,
        )

        # Verify output thoroughly BEFORE replacing original APK
        verify_out = subprocess.check_output([str(apksigner), "verify", "--verbose", str(signed)], text=True)
        if "v2 scheme (APK Signature Scheme v2): true" not in verify_out or "v3 scheme (APK Signature Scheme v3): true" not in verify_out:
            raise RuntimeError("apksigner verification failed v2/v3 check:\n" + verify_out)

        perms_out = subprocess.check_output([str(aapt2), "dump", "permissions", str(signed)], text=True, errors="replace")
        for req in REQUIRED_PERMISSIONS:
            if req not in perms_out:
                raise RuntimeError(f"Missing permission in signed APK: {req}\n{perms_out}")

        xml_out = subprocess.check_output([str(aapt2), "dump", "xmltree", str(signed), "--file", "AndroidManifest.xml"], text=True, errors="replace")
        for needle in (PLUGIN_META_NAME, PLUGIN_CLASS_NAME, "androidx.core.content.FileProvider"):
            if needle not in xml_out:
                raise RuntimeError(f"Missing manifest marker '{needle}' after injection.")

        with zipfile.ZipFile(signed, "r") as zchk:
            bad = zchk.testzip()
            if bad is not None:
                raise RuntimeError(f"Zip integrity check failed on entry: {bad}")

        shutil.copy2(signed, apk_path)
        idsig = apk_path.with_suffix(apk_path.suffix + ".idsig")
        if idsig.is_file():
            idsig.unlink()

    print(f"[DONE] Verified & signed {apk_path} ({apk_path.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
