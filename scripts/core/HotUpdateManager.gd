extends Node

## SenTower (千言塔) Hot Update Manager (Scheme 1a + 2b)
## - Dual-source manifest check: Aliyun CN mirror -> GitHub Releases fallback
## - Godot 4 native .pck incremental hot-patch with streaming SHA-256 verification
## - Base-version binding & automatic stale-patch cleanup
## - Crash-loop guard (pending_boot.flag) with blacklist & automatic rollback
## - Android APK download + native FileProvider/REQUEST_INSTALL_PACKAGES installer bridge
##   (gracefully falls back to HTTPS browser link on non-Android platforms)

signal check_started
signal check_finished(result: Dictionary)
signal download_progress(percent: float, downloaded_bytes: int, total_bytes: int, source_label: String)
signal download_finished(result: Dictionary)
signal state_changed

const APP_ID: String = "cn.tityneko.sentower"
const APP_VERSION_NAME: String = "1.1.5"
const APP_VERSION_CODE: int = 21
const MANIFEST_SCHEMA_VERSION: int = 1
const DEFAULT_MANIFEST_TIMEOUT_SEC: float = 4.0
const DEFAULT_DOWNLOAD_TIMEOUT_SEC: float = 300.0
const HASH_CHUNK_BYTES: int = 65536
const MAX_BLACKLIST_ENTRIES: int = 32
const ANDROID_INSTALLER_SINGLETON: String = "SenTowerApkInstaller"

const DEFAULT_MANIFEST_URLS: Array[String] = [
	"https://tityneko.cn/sentower/manifest.json",
	"https://github.com/TiTyBakaNeko/SenTower/releases/latest/download/manifest.json",
]

const DEFAULT_STORAGE_ROOT: String = "user://hotupdate"
const DEFAULT_BOOT_HEALTH_DELAY_SEC: float = 3.0

var auto_boot_enabled: bool = true
var storage_root: String = DEFAULT_STORAGE_ROOT
var manifest_urls: Array[String] = []
var manifest_timeout_sec: float = DEFAULT_MANIFEST_TIMEOUT_SEC
var download_timeout_sec: float = DEFAULT_DOWNLOAD_TIMEOUT_SEC
var current_version_code_override: int = -1
var current_version_name_override: String = ""

var state: Dictionary = {}
var last_check_result: Dictionary = {}
var last_update_info: Dictionary = {}
var last_manifest: Dictionary = {}
var last_downloaded_path: String = ""
var last_downloaded_kind: String = ""
var last_error: String = ""
var active_source_label: String = ""
var mounted_patch_code: int = 0
var mounted_patch_version: String = ""
var rollback_notice: String = ""
var pending_reload_patch: bool = false

var _is_checking: bool = false
var _is_downloading: bool = false
var _check_silent: bool = true
var _check_idx: int = 0
var _dl_idx: int = 0
var _dl_urls: Array[String] = []
var _dl_expected_sha256: String = ""
var _dl_expected_size: int = 0
var _dl_kind: String = ""
var _dl_tmp_path: String = ""
var _dl_final_path: String = ""
var _http_check: HTTPRequest = null
var _http_dl: HTTPRequest = null
var _health_timer_started: bool = false
var _active_check_urls: Array[String] = []
var _last_reported_bytes: int = -1


func _ready() -> void:
	set_process(false)
	if manifest_urls.is_empty():
		manifest_urls = DEFAULT_MANIFEST_URLS.duplicate()
	_ensure_storage_dirs()
	state = _load_state()
	if auto_boot_enabled:
		boot_verify_and_mount()


func _process(_delta: float) -> void:
	if not _is_downloading or _http_dl == null:
		set_process(false)
		return
	var dl_bytes: int = _http_dl.get_downloaded_bytes()
	var body_size: int = _http_dl.get_body_size()
	var total: int = body_size if body_size > 0 else _dl_expected_size
	if dl_bytes != _last_reported_bytes:
		_last_reported_bytes = dl_bytes
		var pct: float = 0.0
		if total > 0:
			pct = clampf(float(dl_bytes) * 100.0 / float(total), 0.0, 100.0)
		download_progress.emit(pct, dl_bytes, total, active_source_label)


# ---------------------------------------------------------------------------
# Path & config helpers (cleanly overridable for isolated tests)
# ---------------------------------------------------------------------------

func configure_for_test(custom_root: String, custom_manifest_urls: Array[String] = [], custom_ver_code: int = -1, custom_ver_name: String = "") -> void:
	cancel_download()
	storage_root = custom_root.trim_suffix("/")
	manifest_urls = custom_manifest_urls.duplicate() if not custom_manifest_urls.is_empty() else DEFAULT_MANIFEST_URLS.duplicate()
	current_version_code_override = custom_ver_code
	current_version_name_override = custom_ver_name
	_ensure_storage_dirs()
	state = _load_state()
	last_check_result = {}
	last_update_info = {}
	last_manifest = {}
	last_downloaded_path = ""
	last_downloaded_kind = ""
	last_error = ""
	rollback_notice = ""
	mounted_patch_code = 0
	mounted_patch_version = ""
	pending_reload_patch = false


func get_patches_dir() -> String:
	return storage_root + "/patches"


func get_apk_dir() -> String:
	return storage_root + "/apk"


func get_state_path() -> String:
	return storage_root + "/state.json"


func get_pending_flag_path() -> String:
	return storage_root + "/pending_boot.flag"


func get_current_version_code() -> int:
	if current_version_code_override > 0:
		return current_version_code_override
	return APP_VERSION_CODE


func get_current_version_name() -> String:
	if current_version_name_override != "":
		return current_version_name_override
	return APP_VERSION_NAME


func get_installed_patch_code() -> int:
	return int(state.get("installed_patch_code", 0))


func get_installed_patch_version() -> String:
	return str(state.get("installed_patch_version", ""))


func get_version_display() -> String:
	var ver: String = "v%s" % get_current_version_name()
	var pc: int = mounted_patch_code if mounted_patch_code > 0 else get_installed_patch_code()
	if pc > 0:
		return "%s · p%d" % [ver, pc]
	return ver


func get_source_label(url: String) -> String:
	var low: String = url.to_lower()
	if low.contains("tityneko.cn"):
		return "阿里云主源"
	if low.contains("github.com") or low.contains("githubusercontent.com"):
		return "GitHub 备源"
	if low.contains("127.0.0.1") or low.contains("localhost"):
		return "本地测试源"
	return "备用源"


func is_checking() -> bool:
	return _is_checking


func is_downloading() -> bool:
	return _is_downloading


func has_update_available() -> bool:
	var st: String = str(last_update_info.get("status", "up_to_date"))
	return st == "pck_patch" or st == "apk_update"


func get_rollback_notice() -> String:
	return rollback_notice if rollback_notice != "" else str(state.get("last_rollback_msg", ""))


func clear_rollback_notice() -> void:
	rollback_notice = ""
	state["last_rollback_msg"] = ""
	_save_state(state)
	state_changed.emit()


func _ensure_storage_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(storage_root))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(get_patches_dir()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(get_apk_dir()))


func _default_state() -> Dictionary:
	return {
		"base_version_code": get_current_version_code(),
		"installed_patch_code": 0,
		"installed_patch_version": "",
		"installed_patch_file": "",
		"installed_patch_sha256": "",
		"blacklisted_patch_codes": [],
		"last_check_ts": 0,
		"last_rollback_msg": "",
	}


func _load_state() -> Dictionary:
	var out: Dictionary = _default_state()
	var path: String = get_state_path()
	if not FileAccess.file_exists(path):
		return out
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var raw: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		for k in out.keys():
			if (parsed as Dictionary).has(k):
				out[k] = (parsed as Dictionary)[k]
	if not (out.get("blacklisted_patch_codes") is Array):
		out["blacklisted_patch_codes"] = []
	return out


func _save_state(d: Dictionary) -> bool:
	_ensure_storage_dirs()
	var tmp_p: String = get_state_path() + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "  "))
	f.flush()
	f.close()
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_p)
	var abs_dst: String = ProjectSettings.globalize_path(get_state_path())
	if FileAccess.file_exists(get_state_path()):
		DirAccess.remove_absolute(abs_dst)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Fallback write if rename fails across platforms
		var f2: FileAccess = FileAccess.open(get_state_path(), FileAccess.WRITE)
		if f2 == null:
			return false
		f2.store_string(JSON.stringify(d, "  "))
		f2.flush()
		f2.close()
		DirAccess.remove_absolute(abs_tmp)
	return true


# ---------------------------------------------------------------------------
# Streaming SHA-256 verification (safe for large APK & PCK files)
# ---------------------------------------------------------------------------

static func compute_file_sha256(path: String) -> String:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		f.close()
		return ""
	while f.get_position() < f.get_length():
		var buf: PackedByteArray = f.get_buffer(HASH_CHUNK_BYTES)
		if buf.is_empty():
			break
		ctx.update(buf)
	f.close()
	var digest: PackedByteArray = ctx.finish()
	return digest.hex_encode().to_lower()


# ---------------------------------------------------------------------------
# Pure manifest parser & decision engine
# ---------------------------------------------------------------------------

static func parse_manifest_json(raw_text: String) -> Dictionary:
	var txt: String = raw_text.strip_edges()
	if txt == "":
		return {"ok": false, "error": "empty_manifest", "manifest": {}}
	var parser := JSON.new()
	if parser.parse(txt) != OK or not (parser.data is Dictionary):
		return {"ok": false, "error": "invalid_json", "manifest": {}}
	var m: Dictionary = parser.data as Dictionary
	var schema: int = int(m.get("schema_version", 0))
	if schema != MANIFEST_SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_%d" % schema, "manifest": {}}
	var app_id: String = str(m.get("app_id", ""))
	if app_id != "" and app_id != APP_ID:
		return {"ok": false, "error": "mismatched_app_id", "manifest": {}}
	return {"ok": true, "error": "", "manifest": m}


static func _normalize_urls(raw_urls) -> Array[String]:
	var out: Array[String] = []
	if raw_urls is Array:
		for u in raw_urls:
			var s: String = str(u).strip_edges()
			if s.begins_with("https://") or s.begins_with("http://"):
				out.append(s)
	return out


static func evaluate_manifest(manifest: Dictionary, cur_version_code: int, installed_patch_code: int, blacklisted_codes: Array = []) -> Dictionary:
	var result: Dictionary = {
		"status": "up_to_date",
		"force": false,
		"target_version": "",
		"target_code": cur_version_code,
		"size_bytes": 0,
		"sha256": "",
		"notes": "",
		"urls": [] as Array[String],
		"reason": "already_latest",
	}
	if manifest.is_empty():
		return result

	var min_supported: int = int(manifest.get("min_supported_version_code", 0))
	var apk_info: Dictionary = manifest.get("apk", {}) if manifest.get("apk") is Dictionary else {}
	var apk_ver_code: int = int(apk_info.get("version_code", 0))
	var apk_urls: Array[String] = _normalize_urls(apk_info.get("urls", []))
	var below_min: bool = min_supported > 0 and cur_version_code < min_supported

	# 1. Whole APK update takes precedence
	if apk_ver_code > cur_version_code or below_min:
		result["status"] = "apk_update"
		result["force"] = bool(apk_info.get("force", false)) or below_min
		result["target_version"] = str(apk_info.get("version", manifest.get("latest_app_version", "")))
		result["target_code"] = maxi(apk_ver_code, int(manifest.get("latest_version_code", cur_version_code)))
		result["size_bytes"] = maxi(0, int(apk_info.get("size_bytes", 0)))
		result["sha256"] = str(apk_info.get("sha256", "")).strip_edges().to_lower()
		result["notes"] = str(apk_info.get("notes", ""))
		result["urls"] = apk_urls
		result["reason"] = "below_min_supported" if below_min else "newer_apk_available"
		return result

	# 2. Incremental PCK patch (only for exact base_version_code match)
	var patch_info: Dictionary = manifest.get("patch", {}) if manifest.get("patch") is Dictionary else {}
	var p_code: int = int(patch_info.get("patch_code", 0))
	var p_base_code: int = int(patch_info.get("base_version_code", -1))
	var p_sha: String = str(patch_info.get("sha256", "")).strip_edges().to_lower()
	var p_urls: Array[String] = _normalize_urls(patch_info.get("urls", []))

	if p_code > installed_patch_code and p_base_code == cur_version_code and p_sha != "" and not p_urls.is_empty():
		var is_blacklisted: bool = false
		for bc in blacklisted_codes:
			if int(bc) == p_code:
				is_blacklisted = true
				break
		if is_blacklisted:
			result["reason"] = "patch_blacklisted"
			return result
		result["status"] = "pck_patch"
		result["force"] = false
		result["target_version"] = str(patch_info.get("version", "p%d" % p_code))
		result["target_code"] = p_code
		result["size_bytes"] = maxi(0, int(patch_info.get("size_bytes", 0)))
		result["sha256"] = p_sha
		result["notes"] = str(patch_info.get("notes", ""))
		result["urls"] = p_urls
		result["reason"] = "newer_patch_available"
		return result

	return result


# ---------------------------------------------------------------------------
# 3-layer anti-brick boot verification & safe PCK mounting
# ---------------------------------------------------------------------------

func boot_verify_and_mount() -> Dictionary:
	_ensure_storage_dirs()
	state = _load_state()
	var cur_code: int = get_current_version_code()
	var summary: Dictionary = {
		"mounted": false,
		"cleaned_stale_base": false,
		"rolled_back": false,
		"patch_code": 0,
		"reason": "no_patch",
	}

	# Guard 2: Base version binding — purge patches belonging to any previous APK
	var stored_base: int = int(state.get("base_version_code", cur_code))
	var installed_code: int = int(state.get("installed_patch_code", 0))
	if stored_base != cur_code:
		_purge_all_patches()
		_clear_pending_flag()
		state["base_version_code"] = cur_code
		state["installed_patch_code"] = 0
		state["installed_patch_version"] = ""
		state["installed_patch_file"] = ""
		state["installed_patch_sha256"] = ""
		state["blacklisted_patch_codes"] = []
		_save_state(state)
		summary["cleaned_stale_base"] = true
		summary["reason"] = "stale_base_cleaned"
		return summary

	# Guard 3: Crash-loop guard — if previous boot did not reach healthy state, rollback & blacklist
	var flag: Dictionary = _read_pending_flag()
	if not flag.is_empty() and int(flag.get("attempts", 0)) >= 1:
		var bad_code: int = int(flag.get("patch_code", installed_code))
		var bad_ver: String = str(flag.get("patch_version", "p%d" % bad_code))
		_rollback_bad_patch(bad_code, "检测到补丁 %s 上次启动异常，已自动回滚至内置版本。" % bad_ver)
		summary["rolled_back"] = true
		summary["patch_code"] = bad_code
		summary["reason"] = "crash_loop_rollback"
		return summary

	if installed_code <= 0:
		return summary

	if _is_patch_blacklisted(installed_code):
		_purge_all_patches()
		state["installed_patch_code"] = 0
		state["installed_patch_version"] = ""
		state["installed_patch_file"] = ""
		state["installed_patch_sha256"] = ""
		_save_state(state)
		summary["reason"] = "blacklisted_skipped"
		return summary

	var rel_file: String = str(state.get("installed_patch_file", ""))
	var pck_path: String = get_patches_dir() + "/" + rel_file
	if rel_file == "" or not FileAccess.file_exists(pck_path):
		state["installed_patch_code"] = 0
		state["installed_patch_version"] = ""
		state["installed_patch_file"] = ""
		state["installed_patch_sha256"] = ""
		_save_state(state)
		summary["reason"] = "missing_patch_file"
		return summary

	# Guard 1: Verify streaming SHA-256 before mounting
	var expected_sha: String = str(state.get("installed_patch_sha256", "")).strip_edges().to_lower()
	var actual_sha: String = compute_file_sha256(pck_path)
	if expected_sha == "" or actual_sha != expected_sha:
		_rollback_bad_patch(installed_code, "检测到本地补丁校验失败，已自动恢复内置版本。")
		summary["rolled_back"] = true
		summary["patch_code"] = installed_code
		summary["reason"] = "sha256_mismatch_rollback"
		return summary

	# Write pending boot flag BEFORE mounting so any crash is caught next launch
	var p_ver: String = str(state.get("installed_patch_version", "p%d" % installed_code))
	_write_pending_flag(installed_code, p_ver, 1)

	var abs_pck: String = ProjectSettings.globalize_path(pck_path)
	var ok: bool = ProjectSettings.load_resource_pack(abs_pck, true)
	if not ok:
		_rollback_bad_patch(installed_code, "补丁 %s 挂载失败，已自动回滚至内置版本。" % p_ver)
		summary["rolled_back"] = true
		summary["patch_code"] = installed_code
		summary["reason"] = "mount_failed_rollback"
		return summary

	mounted_patch_code = installed_code
	mounted_patch_version = p_ver
	summary["mounted"] = true
	summary["patch_code"] = installed_code
	summary["reason"] = "mounted_ok"
	return summary


func mark_boot_healthy() -> void:
	if FileAccess.file_exists(get_pending_flag_path()):
		_clear_pending_flag()


func schedule_boot_healthy_mark(delay_sec: float = DEFAULT_BOOT_HEALTH_DELAY_SEC) -> void:
	if _health_timer_started:
		return
	_health_timer_started = true
	var tree: SceneTree = get_tree()
	if tree == null:
		mark_boot_healthy()
		return
	if delay_sec <= 0.0:
		mark_boot_healthy()
		return
	tree.create_timer(delay_sec).timeout.connect(func() -> void:
		mark_boot_healthy()
	)


func _write_pending_flag(patch_code: int, patch_version: String, attempts: int) -> void:
	_ensure_storage_dirs()
	var payload: Dictionary = {
		"patch_code": patch_code,
		"patch_version": patch_version,
		"attempts": attempts,
		"ts": int(Time.get_unix_time_from_system()),
	}
	var f: FileAccess = FileAccess.open(get_pending_flag_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.flush()
		f.close()


func _read_pending_flag() -> Dictionary:
	var p: String = get_pending_flag_path()
	if not FileAccess.file_exists(p):
		return {}
	var f: FileAccess = FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {"patch_code": int(state.get("installed_patch_code", 0)), "patch_version": "unknown", "attempts": 1}


func _clear_pending_flag() -> void:
	var p: String = ProjectSettings.globalize_path(get_pending_flag_path())
	if FileAccess.file_exists(get_pending_flag_path()):
		DirAccess.remove_absolute(p)


func _is_patch_blacklisted(patch_code: int) -> bool:
	var bl: Array = state.get("blacklisted_patch_codes", [])
	for v in bl:
		if int(v) == patch_code:
			return true
	return false


func _rollback_bad_patch(bad_code: int, notice: String) -> void:
	var bl: Array = state.get("blacklisted_patch_codes", [])
	var exists: bool = false
	for v in bl:
		if int(v) == bad_code:
			exists = true
			break
	if bad_code > 0 and not exists:
		bl.append(bad_code)
		while bl.size() > MAX_BLACKLIST_ENTRIES:
			bl.remove_at(0)
	state["blacklisted_patch_codes"] = bl
	state["installed_patch_code"] = 0
	state["installed_patch_version"] = ""
	state["installed_patch_file"] = ""
	state["installed_patch_sha256"] = ""
	state["last_rollback_msg"] = notice
	rollback_notice = notice
	mounted_patch_code = 0
	mounted_patch_version = ""
	pending_reload_patch = false
	_purge_all_patches()
	_clear_pending_flag()
	_save_state(state)
	state_changed.emit()


func _purge_all_patches() -> void:
	var dir_abs: String = ProjectSettings.globalize_path(get_patches_dir())
	var da: DirAccess = DirAccess.open(dir_abs)
	if da == null:
		return
	da.list_dir_begin()
	var fn: String = da.get_next()
	while fn != "":
		if not da.current_is_dir():
			DirAccess.remove_absolute(dir_abs.path_join(fn))
		fn = da.get_next()
	da.list_dir_end()


# ---------------------------------------------------------------------------
# Dual-source manifest check (non-blocking, silent when offline)
# ---------------------------------------------------------------------------

func check_for_updates(silent: bool = true) -> void:
	if _is_checking or _is_downloading:
		return
	_is_checking = true
	_check_silent = silent
	_check_idx = 0
	last_error = ""
	_active_check_urls = manifest_urls.duplicate() if not manifest_urls.is_empty() else DEFAULT_MANIFEST_URLS.duplicate()
	check_started.emit()
	_attempt_next_manifest_source()


func _ensure_http_check() -> HTTPRequest:
	if _http_check == null or not is_instance_valid(_http_check):
		_http_check = HTTPRequest.new()
		_http_check.name = "_HotUpdateCheckHTTP"
		_http_check.accept_gzip = true
		_http_check.use_threads = true
		add_child(_http_check)
		_http_check.request_completed.connect(_on_manifest_request_completed)
	return _http_check


func _attempt_next_manifest_source() -> void:
	if _check_idx >= _active_check_urls.size():
		_is_checking = false
		last_error = "offline_or_unreachable"
		var fail_res: Dictionary = {
			"ok": false,
			"status": "offline",
			"silent": _check_silent,
			"error": last_error,
			"source_label": "",
			"update_info": {},
		}
		last_check_result = fail_res
		check_finished.emit(fail_res)
		return

	var url: String = _active_check_urls[_check_idx]
	active_source_label = get_source_label(url)
	var req: HTTPRequest = _ensure_http_check()
	req.timeout = manifest_timeout_sec
	var sep: String = "&" if url.contains("?") else "?"
	var req_url: String = "%s%st=%d" % [url, sep, int(Time.get_unix_time_from_system())]
	var err: Error = req.request(req_url, ["Cache-Control: no-cache"])
	if err != OK:
		_check_idx += 1
		call_deferred("_attempt_next_manifest_source")


func _on_manifest_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_check_idx += 1
		_attempt_next_manifest_source()
		return
	var text: String = body.get_string_from_utf8()
	var parsed: Dictionary = parse_manifest_json(text)
	if not bool(parsed.get("ok", false)):
		_check_idx += 1
		_attempt_next_manifest_source()
		return

	var manifest: Dictionary = parsed["manifest"] as Dictionary
	var info: Dictionary = evaluate_manifest(
		manifest,
		get_current_version_code(),
		get_installed_patch_code(),
		state.get("blacklisted_patch_codes", [])
	)
	last_manifest = manifest
	last_update_info = info
	state["last_check_ts"] = int(Time.get_unix_time_from_system())
	_save_state(state)
	_is_checking = false
	var ok_res: Dictionary = {
		"ok": true,
		"status": str(info.get("status", "up_to_date")),
		"silent": _check_silent,
		"error": "",
		"source_label": active_source_label,
		"source_url": _active_check_urls[_check_idx] if _check_idx < _active_check_urls.size() else "",
		"update_info": info,
	}
	last_check_result = ok_res
	check_finished.emit(ok_res)
	state_changed.emit()


# ---------------------------------------------------------------------------
# Dual-source download with real-time progress & streaming SHA-256
# ---------------------------------------------------------------------------

func start_download(override_info: Dictionary = {}) -> bool:
	if _is_downloading:
		return false
	var info: Dictionary = override_info if not override_info.is_empty() else last_update_info
	var kind: String = str(info.get("status", ""))
	if kind != "pck_patch" and kind != "apk_update":
		return false
	var raw_urls: Array = info.get("urls", [])
	_dl_urls.clear()
	for u in raw_urls:
		var s: String = str(u).strip_edges()
		if s != "":
			_dl_urls.append(s)
	if _dl_urls.is_empty():
		return false

	_ensure_storage_dirs()
	_is_downloading = true
	_dl_idx = 0
	_dl_kind = kind
	_dl_expected_sha256 = str(info.get("sha256", "")).strip_edges().to_lower()
	_dl_expected_size = maxi(0, int(info.get("size_bytes", 0)))
	_last_reported_bytes = -1
	set_process(true)

	var safe_ver: String = str(info.get("target_version", "latest")).replace("/", "_").replace("\\", "_").replace(" ", "_")
	if kind == "pck_patch":
		var fname: String = "sentower-%s.pck" % safe_ver
		_dl_final_path = get_patches_dir() + "/" + fname
		_dl_tmp_path = _dl_final_path + ".tmp"
	else:
		var fname_apk: String = "SenTower-%s.apk" % safe_ver
		_dl_final_path = get_apk_dir() + "/" + fname_apk
		_dl_tmp_path = _dl_final_path + ".tmp"

	_attempt_next_download_source()
	return true


func cancel_download() -> void:
	if _http_dl != null and is_instance_valid(_http_dl):
		_http_dl.cancel_request()
	if _dl_tmp_path != "" and FileAccess.file_exists(_dl_tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_dl_tmp_path))
	_is_downloading = false
	_last_reported_bytes = -1
	set_process(false)


func _ensure_http_dl() -> HTTPRequest:
	if _http_dl == null or not is_instance_valid(_http_dl):
		_http_dl = HTTPRequest.new()
		_http_dl.name = "_HotUpdateDownloadHTTP"
		_http_dl.accept_gzip = false
		_http_dl.use_threads = true
		add_child(_http_dl)
		_http_dl.request_completed.connect(_on_download_request_completed)
	return _http_dl


func _attempt_next_download_source() -> void:
	if _dl_idx >= _dl_urls.size():
		_is_downloading = false
		set_process(false)
		if _dl_tmp_path != "" and FileAccess.file_exists(_dl_tmp_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_dl_tmp_path))
		var err_code: String = last_error if last_error != "" else "download_failed"
		download_finished.emit({
			"ok": false,
			"kind": _dl_kind,
			"error": err_code,
			"message": "校验失败，请重试。" if err_code == "sha256_mismatch" else "所有下载源均不可用，请检查网络后重试。",
			"path": "",
			"source_label": active_source_label,
		})
		return

	if _dl_tmp_path != "" and FileAccess.file_exists(_dl_tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_dl_tmp_path))
	var url: String = _dl_urls[_dl_idx]
	active_source_label = get_source_label(url)
	var req: HTTPRequest = _ensure_http_dl()
	req.timeout = download_timeout_sec
	req.download_file = _dl_tmp_path
	_last_reported_bytes = 0
	download_progress.emit(0.0, 0, _dl_expected_size, active_source_label)
	var err: Error = req.request(url)
	if err != OK:
		last_error = "request_start_failed"
		_dl_idx += 1
		call_deferred("_attempt_next_download_source")


func _on_download_request_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not FileAccess.file_exists(_dl_tmp_path):
		last_error = "http_%d" % response_code if result == HTTPRequest.RESULT_SUCCESS else "network_error_%d" % result
		if FileAccess.file_exists(_dl_tmp_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_dl_tmp_path))
		_dl_idx += 1
		_attempt_next_download_source()
		return

	var tmp_f: FileAccess = FileAccess.open(_dl_tmp_path, FileAccess.READ)
	var actual_size: int = tmp_f.get_length() if tmp_f != null else 0
	if tmp_f != null:
		tmp_f.close()
	if actual_size <= 0:
		last_error = "empty_file"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_dl_tmp_path))
		_dl_idx += 1
		_attempt_next_download_source()
		return

	# Guard 1: Streaming SHA-256 verification before promoting .tmp -> final file
	var actual_sha: String = compute_file_sha256(_dl_tmp_path)
	if _dl_expected_sha256 != "" and actual_sha != _dl_expected_sha256:
		last_error = "sha256_mismatch"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_dl_tmp_path))
		_dl_idx += 1
		_attempt_next_download_source()
		return

	var abs_tmp: String = ProjectSettings.globalize_path(_dl_tmp_path)
	var abs_final: String = ProjectSettings.globalize_path(_dl_final_path)
	if FileAccess.file_exists(_dl_final_path):
		DirAccess.remove_absolute(abs_final)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_final)
	if rename_err != OK:
		last_error = "rename_failed"
		DirAccess.remove_absolute(abs_tmp)
		_is_downloading = false
		set_process(false)
		download_finished.emit({
			"ok": false,
			"kind": _dl_kind,
			"error": last_error,
			"message": "写入本地更新文件失败，请确认存储空间充足。",
			"path": "",
			"source_label": active_source_label,
		})
		return

	_is_downloading = false
	set_process(false)
	last_error = ""
	last_downloaded_path = _dl_final_path
	last_downloaded_kind = _dl_kind
	download_progress.emit(100.0, actual_size, actual_size, active_source_label)

	if _dl_kind == "pck_patch":
		state["base_version_code"] = get_current_version_code()
		state["installed_patch_code"] = int(last_update_info.get("target_code", 0))
		state["installed_patch_version"] = str(last_update_info.get("target_version", ""))
		state["installed_patch_file"] = _dl_final_path.get_file()
		state["installed_patch_sha256"] = actual_sha
		_save_state(state)
		pending_reload_patch = true

	download_finished.emit({
		"ok": true,
		"kind": _dl_kind,
		"error": "",
		"message": "补丁校验完成，点击「立即生效」完成热更新。" if _dl_kind == "pck_patch" else "安装包校验完成，准备调起安装器。",
		"path": _dl_final_path,
		"abs_path": abs_final,
		"sha256": actual_sha,
		"size_bytes": actual_size,
		"source_label": active_source_label,
	})
	state_changed.emit()


# ---------------------------------------------------------------------------
# Apply PCK patch & reload / Android native APK installer bridge
# ---------------------------------------------------------------------------

func apply_pending_patch_and_reload(reload_scene: bool = true) -> Dictionary:
	var rel_file: String = str(state.get("installed_patch_file", ""))
	if rel_file == "":
		return {"ok": false, "error": "no_patch_ready"}
	var pck_path: String = get_patches_dir() + "/" + rel_file
	if not FileAccess.file_exists(pck_path):
		return {"ok": false, "error": "missing_patch_file"}
	var expected_sha: String = str(state.get("installed_patch_sha256", "")).strip_edges().to_lower()
	var actual_sha: String = compute_file_sha256(pck_path)
	var p_code: int = int(state.get("installed_patch_code", 0))
	var p_ver: String = str(state.get("installed_patch_version", "p%d" % p_code))
	if expected_sha != "" and actual_sha != expected_sha:
		_rollback_bad_patch(p_code, "补丁 %s 校验异常，已自动取消挂载。" % p_ver)
		return {"ok": false, "error": "sha256_mismatch"}

	_write_pending_flag(p_code, p_ver, 1)
	var abs_pck: String = ProjectSettings.globalize_path(pck_path)
	var ok: bool = ProjectSettings.load_resource_pack(abs_pck, true)
	if not ok:
		_rollback_bad_patch(p_code, "补丁 %s 挂载失败，已自动回滚至内置版本。" % p_ver)
		return {"ok": false, "error": "mount_failed"}

	mounted_patch_code = p_code
	mounted_patch_version = p_ver
	pending_reload_patch = false
	_health_timer_started = false
	state_changed.emit()

	if reload_scene and get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/TitleScene.tscn")
		schedule_boot_healthy_mark(DEFAULT_BOOT_HEALTH_DELAY_SEC)
	return {"ok": true, "patch_code": p_code, "patch_version": p_ver, "abs_path": abs_pck}


func is_android_installer_available() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton(ANDROID_INSTALLER_SINGLETON)


func can_request_package_installs() -> bool:
	if not is_android_installer_available():
		return false
	var s: Object = Engine.get_singleton(ANDROID_INSTALLER_SINGLETON)
	if s == null:
		return false
	return bool(s.call("canRequestPackageInstalls"))


func open_unknown_sources_settings() -> bool:
	if not is_android_installer_available():
		return false
	var s: Object = Engine.get_singleton(ANDROID_INSTALLER_SINGLETON)
	if s == null:
		return false
	return bool(s.call("openUnknownSourcesSettings"))


func install_downloaded_apk(apk_path: String = "", fallback_url: String = "") -> Dictionary:
	var target_path: String = apk_path if apk_path != "" else last_downloaded_path
	var abs_path: String = ProjectSettings.globalize_path(target_path) if target_path.begins_with("user://") else target_path
	var f_url: String = fallback_url
	if f_url == "":
		var urls: Array = last_update_info.get("urls", [])
		if not urls.is_empty():
			f_url = str(urls[0])

	if is_android_installer_available():
		var s: Object = Engine.get_singleton(ANDROID_INSTALLER_SINGLETON)
		if s != null:
			if not bool(s.call("canRequestPackageInstalls")):
				return {
					"ok": false,
					"code": "permission_required",
					"abs_path": abs_path,
					"fallback_url": f_url,
					"message": "请先在系统设置中允许「千言塔」安装未知来源应用，授权后返回点击安装。",
				}
			var raw_resp = s.call("installApk", abs_path)
			if raw_resp is Dictionary:
				return raw_resp as Dictionary
			var parsed = JSON.parse_string(str(raw_resp))
			if parsed is Dictionary:
				return parsed as Dictionary
			return {
				"ok": false,
				"code": "installer_invalid_response",
				"abs_path": abs_path,
				"fallback_url": f_url,
				"message": "调起系统安装器返回异常，可改用浏览器下载。",
			}

	# Non-Android or missing native singleton: NEVER invoke raw OS.shell_open("file://...")
	return {
		"ok": false,
		"code": "fallback_browser",
		"abs_path": abs_path,
		"fallback_url": f_url,
		"message": "当前环境不支持应用内安装，已准备浏览器下载链接。",
	}


func open_external_download_url(url: String = "") -> bool:
	var target: String = url
	if target == "":
		var urls: Array = last_update_info.get("urls", [])
		if not urls.is_empty():
			target = str(urls[0])
	if not (target.begins_with("https://") or target.begins_with("http://")):
		return false
	return OS.shell_open(target) == OK


static func format_bytes(bytes_val: int) -> String:
	if bytes_val <= 0:
		return "0 MB"
	if bytes_val < 1024 * 1024:
		return "%.1f KB" % (float(bytes_val) / 1024.0)
	return "%.2f MB" % (float(bytes_val) / (1024.0 * 1024.0))
