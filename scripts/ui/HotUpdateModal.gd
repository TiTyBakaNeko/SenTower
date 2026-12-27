class_name HotUpdateModal
extends Control

## V9.0 清新现代手绘 / 矢量纸片风 — 检查更新与热更新弹窗
## 复用 ThemeFactory 统一象牙纸卡、珊瑚/鼠尾草语义色与深靛墨印刷体。

var _badge_lb: Label = null
var _title_lb: Label = null
var _ver_lb: Label = null
var _notes_lb: Label = null
var _notice_box: PanelContainer = null
var _notice_lb: Label = null
var _progress_wrap: VBoxContainer = null
var _progress_bar: ProgressBar = null
var _progress_txt: Label = null
var _source_txt: Label = null
var _status_lb: Label = null
var _btn_row: HBoxContainer = null
var _btn_primary: Button = null
var _btn_secondary: Button = null

var _mode: String = "available" # checking | up_to_date | available | downloading | ready_patch | ready_apk | error | offline
var _force: bool = false
var _fallback_url: String = ""
var _downloaded_abs_path: String = ""


static func open(parent: Control, initial_mode: String = "") -> HotUpdateModal:
	if parent == null:
		return null
	var old: Node = parent.get_node_or_null("_HotUpdateModal")
	if old != null:
		old.queue_free()
	var m := HotUpdateModal.new()
	m.name = "_HotUpdateModal"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.z_index = 120
	parent.add_child(m)
	m._build_ui()
	m._connect_signals()
	if initial_mode != "":
		m._set_mode(initial_mode)
	else:
		m.refresh_from_manager()
	return m


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.14, 0.19, 0.34)
	add_child(dim)

	var bg_btn := Button.new()
	bg_btn.flat = true
	bg_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_btn.pressed.connect(func() -> void:
		if not _force and _mode != "downloading":
			SynthAudio.play_tap()
			queue_free()
	)
	add_child(bg_btn)

	var card := ThemeFactory.make_paper_card(34, 30, 36, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 28)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -450
	card.offset_right = 450
	card.offset_top = -348
	card.offset_bottom = 348
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)

	# 顶栏标题 + 右上角语义徽章
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_title_lb = ThemeFactory.make_label("版本更新", 34, ThemeFactory.INK_PRIMARY, true)
	_title_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title_lb)

	var badge_p := PanelContainer.new()
	badge_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_p.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.SAGE_SOFT, Color(0, 0, 0, 0), 999, 16, 6, 0, 0, 0.0))
	_badge_lb = ThemeFactory.make_label("热更新", 18, ThemeFactory.SAGE, true)
	badge_p.add_child(_badge_lb)
	head.add_child(badge_p)
	v.add_child(head)

	# 珊瑚细分隔线
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(ThemeFactory.CARD_BORDER.r, ThemeFactory.CARD_BORDER.g, ThemeFactory.CARD_BORDER.b, 0.9)
	v.add_child(rule)

	# 当前版本 -> 目标版本摘要条
	var ver_bar := PanelContainer.new()
	ver_bar.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 16, 20, 14, 1, 0, 0.0))
	_ver_lb = ThemeFactory.make_label("当前版本：%s" % HotUpdateManager.get_version_display(), 22, ThemeFactory.INK_PRIMARY, true)
	_ver_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ver_bar.add_child(_ver_lb)
	v.add_child(ver_bar)

	# 回滚/温和提醒条（默认隐藏）
	_notice_box = PanelContainer.new()
	_notice_box.visible = false
	_notice_box.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.AMBER_SOFT, Color(ThemeFactory.AMBER.r, ThemeFactory.AMBER.g, ThemeFactory.AMBER.b, 0.55), 14, 18, 12, 1, 0, 0.0))
	_notice_lb = ThemeFactory.make_label("", 19, ThemeFactory.INK_PRIMARY, false)
	_notice_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice_box.add_child(_notice_lb)
	v.add_child(_notice_box)

	# 更新说明框
	var notes_scroll := ScrollContainer.new()
	notes_scroll.custom_minimum_size = Vector2(0, 182)
	notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(notes_scroll)
	var notes_bg := PanelContainer.new()
	notes_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_bg.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color("#F6F1E7"), Color(0, 0, 0, 0), 16, 20, 16, 0, 0, 0.0))
	_notes_lb = ThemeFactory.make_label("正在获取最新更新说明…", 21, ThemeFactory.INK_SECONDARY, false)
	_notes_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_bg.add_child(_notes_lb)
	notes_scroll.add_child(notes_bg)
	v.add_child(notes_scroll)

	# 实时下载进度区
	_progress_wrap = VBoxContainer.new()
	_progress_wrap.visible = false
	_progress_wrap.add_theme_constant_override("separation", 10)
	var p_top := HBoxContainer.new()
	_progress_txt = ThemeFactory.make_label("准备下载…", 20, ThemeFactory.INK_PRIMARY, true)
	_progress_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_top.add_child(_progress_txt)
	_source_txt = ThemeFactory.make_label("阿里云主源", 19, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	p_top.add_child(_source_txt)
	_progress_wrap.add_child(p_top)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 22)
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("#EAE3D7")
	pb_bg.set_corner_radius_all(11)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = ThemeFactory.SAGE
	pb_fill.set_corner_radius_all(11)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	_progress_wrap.add_child(_progress_bar)
	v.add_child(_progress_wrap)

	_status_lb = ThemeFactory.make_label("", 19, ThemeFactory.INK_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_status_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lb.visible = false
	v.add_child(_status_lb)

	# 底部双操作按钮
	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 16)
	v.add_child(_btn_row)

	_btn_secondary = Button.new()
	_btn_secondary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_secondary.custom_minimum_size = Vector2(0, 74)
	_btn_secondary.text = "稍后再说"
	ThemeFactory.style_tactical_btn(_btn_secondary, "secondary", 23, 22.0, 0.0, 14, 8)
	_btn_secondary.pressed.connect(_on_secondary_pressed)
	_btn_row.add_child(_btn_secondary)

	_btn_primary = Button.new()
	_btn_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_primary.custom_minimum_size = Vector2(0, 74)
	_btn_primary.text = "立即更新"
	ThemeFactory.style_tactical_btn(_btn_primary, "primary", 24, 22.0, 0.0, 14, 8)
	_btn_primary.pressed.connect(_on_primary_pressed)
	_btn_row.add_child(_btn_primary)


func _connect_signals() -> void:
	if not HotUpdateManager.check_finished.is_connected(_on_check_finished):
		HotUpdateManager.check_finished.connect(_on_check_finished)
	if not HotUpdateManager.download_progress.is_connected(_on_download_progress):
		HotUpdateManager.download_progress.connect(_on_download_progress)
	if not HotUpdateManager.download_finished.is_connected(_on_download_finished):
		HotUpdateManager.download_finished.connect(_on_download_finished)


func _exit_tree() -> void:
	if HotUpdateManager.check_finished.is_connected(_on_check_finished):
		HotUpdateManager.check_finished.disconnect(_on_check_finished)
	if HotUpdateManager.download_progress.is_connected(_on_download_progress):
		HotUpdateManager.download_progress.disconnect(_on_download_progress)
	if HotUpdateManager.download_finished.is_connected(_on_download_finished):
		HotUpdateManager.download_finished.disconnect(_on_download_finished)


func refresh_from_manager() -> void:
	var rb: String = HotUpdateManager.get_rollback_notice()
	if rb != "":
		_notice_box.visible = true
		_notice_lb.text = rb
	else:
		_notice_box.visible = false

	if HotUpdateManager.is_downloading():
		_set_mode("downloading")
	elif HotUpdateManager.pending_reload_patch:
		_set_mode("ready_patch")
	elif HotUpdateManager.is_checking():
		_set_mode("checking")
	elif HotUpdateManager.has_update_available():
		_set_mode("available")
	else:
		var lr: Dictionary = HotUpdateManager.last_check_result
		if not lr.is_empty() and not bool(lr.get("ok", false)):
			_set_mode("offline")
		else:
			_set_mode("up_to_date")


func show_preview_progress_state(target_ver: String, pct: float, dl_bytes: int, total_bytes: int, source_label: String, notes: String) -> void:
	## 供视觉 QA 与自动化测试直接渲染带实时进度条的纸片风更新弹窗态
	_force = false
	_title_lb.text = "正在下载增量补丁"
	_badge_lb.text = "PCK 热更新"
	_ver_lb.text = "当前版本：%s  →  目标补丁：%s（%s）" % [
		HotUpdateManager.get_version_display(),
		target_ver,
		HotUpdateManager.format_bytes(total_bytes),
	]
	_notes_lb.text = notes
	_progress_wrap.visible = true
	_progress_bar.value = clampf(pct, 0.0, 100.0)
	_progress_txt.text = "已下载 %s / %s  ·  %.0f%%" % [
		HotUpdateManager.format_bytes(dl_bytes),
		HotUpdateManager.format_bytes(total_bytes),
		pct,
	]
	_source_txt.text = source_label
	_status_lb.visible = true
	_status_lb.text = "下载完成后将自动执行流式 SHA-256 校验，校验通过方可挂载。"
	_btn_secondary.visible = true
	_btn_secondary.text = "取消下载"
	_btn_primary.visible = false
	_mode = "downloading"


func _set_mode(new_mode: String) -> void:
	_mode = new_mode
	var info: Dictionary = HotUpdateManager.last_update_info
	var st: String = str(info.get("status", "up_to_date"))
	var target_ver: String = str(info.get("target_version", ""))
	var sz: int = int(info.get("size_bytes", 0))
	var notes: String = str(info.get("notes", "")).strip_edges()
	_force = bool(info.get("force", false)) and (st == "apk_update")

	_progress_wrap.visible = false
	_status_lb.visible = false
	_btn_secondary.visible = true
	_btn_primary.visible = true

	match new_mode:
		"checking":
			_title_lb.text = "检查更新"
			_badge_lb.text = "双源检测"
			_ver_lb.text = "当前版本：%s" % HotUpdateManager.get_version_display()
			_notes_lb.text = "正在连接更新清单，主源失败时将自动切换备用源…"
			_btn_secondary.text = "关闭"
			_btn_primary.visible = false

		"up_to_date":
			_title_lb.text = "已是最新版本"
			_badge_lb.text = "已同步"
			_ver_lb.text = "当前版本：%s" % HotUpdateManager.get_version_display()
			_notes_lb.text = "当前已是最新的词库与玩法版本，祝学习顺利。\n您也可以随时点击下方按钮重新检测。"
			_btn_secondary.text = "关闭"
			_btn_primary.text = "重新检查"
			ThemeFactory.style_tactical_btn(_btn_primary, "sage", 23, 22.0, 0.0, 14, 8)

		"offline":
			_title_lb.text = "离线模式"
			_badge_lb.text = "未连接"
			_ver_lb.text = "当前版本：%s" % HotUpdateManager.get_version_display()
			_notes_lb.text = "当前暂时无法连接更新源，不影响离线单机刷塔与复习。\n网络恢复后可再次检查更新。"
			_btn_secondary.text = "稍后"
			_btn_primary.text = "重试检查"
			ThemeFactory.style_tactical_btn(_btn_primary, "primary", 23, 22.0, 0.0, 14, 8)

		"available":
			var is_apk: bool = (st == "apk_update")
			_title_lb.text = "发现新版本" if is_apk else "发现热更新补丁"
			_badge_lb.text = ("必须更新" if _force else "整包 APK") if is_apk else "PCK 热更新"
			var sz_txt: String = ("（%s）" % HotUpdateManager.format_bytes(sz)) if sz > 0 else ""
			_ver_lb.text = "当前：%s  →  最新：%s%s" % [HotUpdateManager.get_version_display(), target_ver, sz_txt]
			_notes_lb.text = notes if notes != "" else ("包含最新功能优化与修复，推荐尽快更新。" if is_apk else "轻量资源补丁，下载校验后重载即可生效，不影响存档。")
			_status_lb.visible = true
			var src_lbl: String = str(HotUpdateManager.last_check_result.get("source_label", ""))
			_status_lb.text = ("清单来源：%s" % src_lbl) if src_lbl != "" else "支持阿里云主源与 GitHub 备源自动切换。"
			_btn_secondary.visible = not _force
			_btn_secondary.text = "稍后再说"
			_btn_primary.text = "下载并安装" if is_apk else "立即更新"
			ThemeFactory.style_tactical_btn(_btn_primary, "primary", 24, 22.0, 0.0, 14, 8)

		"downloading":
			_title_lb.text = "正在下载更新"
			_badge_lb.text = "校验保护"
			_progress_wrap.visible = true
			_progress_bar.value = 0.0
			_progress_txt.text = "正在连接下载源…"
			_source_txt.text = HotUpdateManager.active_source_label
			_status_lb.visible = true
			_status_lb.text = "下载完成后将自动执行流式 SHA-256 校验。"
			_btn_secondary.text = "取消下载"
			_btn_primary.visible = false

		"ready_patch":
			_title_lb.text = "补丁已就绪"
			_badge_lb.text = "已校验"
			_ver_lb.text = "准备应用补丁：%s" % HotUpdateManager.get_installed_patch_version()
			_notes_lb.text = "增量补丁已通过 SHA-256 完整性校验。\n点击「立即生效」挂载新资源并平滑重载界面；若启动异常下次会自动回滚。"
			_btn_secondary.text = "稍后生效"
			_btn_primary.text = "立即生效"
			ThemeFactory.style_tactical_btn(_btn_primary, "sage", 24, 22.0, 0.0, 14, 8)

		"ready_apk":
			_title_lb.text = "安装包已就绪"
			_badge_lb.text = "已校验"
			_ver_lb.text = "目标版本：%s" % target_ver
			var inst_res: Dictionary = HotUpdateManager.install_downloaded_apk()
			var code: String = str(inst_res.get("code", ""))
			_fallback_url = str(inst_res.get("fallback_url", ""))
			_downloaded_abs_path = str(inst_res.get("abs_path", ""))
			if bool(inst_res.get("ok", false)):
				_notes_lb.text = "已调起系统安装器，请按系统提示完成覆盖安装，存档会自动保留。"
				_btn_secondary.visible = not _force
				_btn_secondary.text = "关闭"
				_btn_primary.text = "重新调起安装"
			elif code == "permission_required":
				_notes_lb.text = str(inst_res.get("message", "请先允许安装未知来源应用。"))
				_btn_secondary.visible = not _force
				_btn_secondary.text = "取消"
				_btn_primary.text = "去授权安装"
			else:
				_notes_lb.text = "%s\n本地文件：%s" % [str(inst_res.get("message", "当前环境不支持应用内安装。")), _downloaded_abs_path]
				_btn_secondary.text = "知道了"
				_btn_primary.text = "浏览器下载"
			ThemeFactory.style_tactical_btn(_btn_primary, "primary", 23, 22.0, 0.0, 14, 8)

		"error":
			_title_lb.text = "更新失败"
			_badge_lb.text = "已拦截"
			_status_lb.visible = true
			_btn_secondary.visible = not _force
			_btn_secondary.text = "关闭"
			_btn_primary.text = "重试"
			ThemeFactory.style_tactical_btn(_btn_primary, "primary", 23, 22.0, 0.0, 14, 8)


func _on_check_finished(res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		_set_mode("offline")
		return
	var st: String = str(res.get("status", "up_to_date"))
	if st == "pck_patch" or st == "apk_update":
		_set_mode("available")
	else:
		_set_mode("up_to_date")


func _on_download_progress(pct: float, dl_bytes: int, total_bytes: int, source_label: String) -> void:
	if _mode != "downloading":
		_set_mode("downloading")
	_progress_bar.value = clampf(pct, 0.0, 100.0)
	if total_bytes > 0:
		_progress_txt.text = "已下载 %s / %s  ·  %.0f%%" % [
			HotUpdateManager.format_bytes(dl_bytes),
			HotUpdateManager.format_bytes(total_bytes),
			pct,
		]
	else:
		_progress_txt.text = "已下载 %s" % HotUpdateManager.format_bytes(dl_bytes)
	_source_txt.text = source_label


func _on_download_finished(res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		_set_mode("error")
		_notes_lb.text = str(res.get("message", "下载或校验失败，请重试。"))
		_status_lb.text = "错误标识：%s" % str(res.get("error", "unknown"))
		return
	if str(res.get("kind", "")) == "pck_patch":
		_set_mode("ready_patch")
	else:
		_set_mode("ready_apk")


func _on_secondary_pressed() -> void:
	SynthAudio.play_tap()
	if _mode == "downloading":
		HotUpdateManager.cancel_download()
		_set_mode("available")
	else:
		queue_free()


func _on_primary_pressed() -> void:
	SynthAudio.play_ok()
	match _mode:
		"up_to_date", "offline":
			_set_mode("checking")
			HotUpdateManager.check_for_updates(false)
		"available", "error":
			if HotUpdateManager.start_download():
				_set_mode("downloading")
			else:
				_set_mode("checking")
				HotUpdateManager.check_for_updates(false)
		"ready_patch":
			var r: Dictionary = HotUpdateManager.apply_pending_patch_and_reload(true)
			if not bool(r.get("ok", false)):
				_set_mode("error")
				_notes_lb.text = "补丁挂载失败，已自动回滚至内置版本。"
		"ready_apk":
			if HotUpdateManager.is_android_installer_available():
				if not HotUpdateManager.can_request_package_installs():
					HotUpdateManager.open_unknown_sources_settings()
				else:
					HotUpdateManager.install_downloaded_apk()
			else:
				HotUpdateManager.open_external_download_url(_fallback_url)
