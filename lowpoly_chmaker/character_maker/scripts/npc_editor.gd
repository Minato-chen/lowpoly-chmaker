extends Node3D

const CAMPFIRE_SHADER := preload("res://character_maker/shaders/campfire_pixel_preview.gdshader")

const POSE_KEYS: Array[String] = ["standing", "seated", "working", "sleeping", "walking", "rest"]
const POSE_LABELS: Array[String] = ["站姿", "坐姿", "劳作", "睡眠", "走路", "绑定态"]

const LIGHT_KEYS: Array[String] = ["studio", "daylight", "sunset", "night"]
const LIGHT_LABELS: Array[String] = ["棚拍光", "日光", "黄昏", "夜光"]

const BG_KEYS: Array[String] = ["dark", "meadow", "snow", "night"]
const BG_LABELS: Array[String] = ["深灰底", "草地底", "雪地底", "夜空底"]

const SEASON_ZH: Dictionary = {
	"all": "全部",
	"spring": "春季",
	"summer": "夏季",
	"autumn": "秋季",
	"winter": "冬季",
}

const SECTION_TITLE_ZH: Dictionary = {
	"Skin": "肤色",
	"Eyes": "眼睛",
	"Lips": "嘴型",
	"Browns": "眉毛",
	"Hair": "发型",
	"Facial hair": "胡须",
	"Glasses": "眼镜",
	"Shirt": "上衣",
	"Pants": "下装",
	"Body suit": "连体服",
	"Belt": "腰带",
	"Shoes": "鞋子",
	"Mask": "面罩",
	"Coat/Jacket": "外套",
	"Hat / Helmet": "帽子",
	"Back / Gear": "背负",
	"Neck / Scarf": "颈饰",
}

const DEFAULT_YAW := 0.0
const DEFAULT_PITCH := -0.117
const DEFAULT_DIST := 1.88
const DEFAULT_TARGET_Y := 0.96
const CAMPFIRE_VIRTUAL_HEIGHT := 270.0

const ACCENT_SLOTS: Array[String] = [
	"jacket", "shirt", "pants", "shoes", "helmet", "back", "neck", "belt", "glasses", "hair"
]
const REMOVABLE_SLOTS: Array[String] = [
	"hair", "facial", "glasses", "belt", "jacket", "helmet", "back", "neck"
]

@onready var _viewport_container: SubViewportContainer = $PixelStageLayer/PixelViewportContainer
@onready var _preview_viewport: SubViewport = $PixelStageLayer/PixelViewportContainer/PreviewViewport
@onready var _npc_edit = $PixelStageLayer/PixelViewportContainer/PreviewViewport/Character/NPCEdit
@onready var _stage: Node3D = $PixelStageLayer/PixelViewportContainer/PreviewViewport/Stage

var _cam_yaw: float = DEFAULT_YAW
var _cam_pitch: float = DEFAULT_PITCH
var _cam_dist: float = DEFAULT_DIST
var _cam_target_y: float = DEFAULT_TARGET_Y

var _active_pose: String = "standing"
var _active_season: String = "all"
var _active_light: String = "studio"
var _active_bg: String = "dark"
var _slow_mo_enabled: bool = false
var _campfire_preview_enabled: bool = false
var _pixel_res_enabled: bool = false

var _color_pickers: Dictionary = {}
var _accent_pickers: Dictionary = {}
var _rough_sliders: Dictionary = {}
var _metal_sliders: Dictionary = {}
var _part_labels: Dictionary = {}
var _part_pickers: Dictionary = {}
var _lock_buttons: Dictionary = {}
var _season_picker: OptionButton = null
var _light_picker: OptionButton = null
var _bg_picker: OptionButton = null
var _slow_mo_btn: Button = null
var _undo_btn: Button = null
var _redo_btn: Button = null
var _role_filter_btn: CheckButton = null
var _ui_scale_btn: Button = null
var _pool_dialog: AcceptDialog = null
var _pool_season_opt: OptionButton = null
var _pool_count_spin: SpinBox = null
var _pool_senior_spin: SpinBox = null
var _pool_append_cb: CheckBox = null
var _delete_dialog: ConfirmationDialog = null
var _pending_delete_name: String = ""
var _paths_dialog: AcceptDialog = null
var _blender_path_edit: LineEdit = null
var _export_root_edit: LineEdit = null
var _stage_env: Environment = null
var _ui_scale_mode_idx: int = 0
const UI_SCALE_MODES: Array = [
	{"label": "缩放 自动", "scale": 0.0},
	{"label": "缩放 125%", "scale": 1.25},
	{"label": "缩放 150%", "scale": 1.50},
	{"label": "缩放 175%", "scale": 1.75},
	{"label": "缩放 100%", "scale": 1.00},
]
var _indexed_gender: String = ""
var _indexed_show_roles: bool = true


func _ready():
	_fit_initial_window_for_screen()
	var win := get_window()
	if win:
		win.title = "低模角色捏人编辑器"
	_init_stage_environment()
	_build_extra_slot_sections()
	_localize_scene_ui()
	_build_season_toolbar()
	_build_preview_bar_extras()
	_build_pool_dialog()
	_build_manage_dialogs()
	_apply_editor_theme()
	_attach_skin_lock()
	_index_ui_controls($CanvasLayer/C/HB)
	_populate_pose_options()
	_refresh_presets()
	_apply_ui_scale()
	_apply_lighting_and_bg()
	_reset_camera()
	if win and not win.size_changed.is_connected(_on_window_resized):
		win.size_changed.connect(_on_window_resized)
	_viewport_container.resized.connect(_apply_pixel_resolution)
	_apply_pixel_resolution()
	NpcMaker.connect("npc_updated", Callable(self, "_on_npc_updated"))
	_npc_edit.create_npc("male")
	_sync_gender_ui()


func _init_stage_environment():
	var we := _preview_viewport.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		_stage_env = we.environment.duplicate() as Environment
		we.environment = _stage_env


func _fit_initial_window_for_screen():
	var win := get_window()
	if not win:
		return
	var scr := DisplayServer.window_get_current_screen()
	var scale := DisplayServer.screen_get_scale(scr)
	var usable := DisplayServer.screen_get_usable_rect(scr)
	# On HiDPI displays (e.g. MacBook Air Retina 2560x1600, scale=2.0), the default 1600x960
	# physical window is only 800x480 logical points — expand cleanly to ~92% of usable desktop.
	if scale >= 1.5 and usable.size.x >= 2200 and win.size.x <= 1650 and win.size.y <= 1000:
		var target_w := int(usable.size.x * 0.94)
		var target_h := int(usable.size.y * 0.90)
		win.size = Vector2i(target_w, target_h)
		win.position = usable.position + (usable.size - win.size) / 2


func _compute_auto_ui_scale() -> float:
	var win := get_window()
	if not win:
		return 1.0
	var scr := DisplayServer.window_get_current_screen()
	var scr_scale := DisplayServer.screen_get_scale(scr)
	if scr_scale <= 1.1:
		return 1.0
	var phys_w := float(win.size.x)
	var phys_h := float(win.size.y)
	# Fit 2x 420px sidebars + ~720px center stage cleanly (~1560 logical px wide)
	var fit_w := phys_w / 1560.0
	var fit_h := phys_h / 780.0
	var preferred := scr_scale * 0.78  # ~1.56x on 2.0x MacBook Air Retina
	return snappedf(clampf(minf(preferred, minf(fit_w, fit_h)), 1.0, 2.0), 0.05)


func _apply_ui_scale():
	var win := get_window()
	if not win:
		return
	var mode: Dictionary = UI_SCALE_MODES[_ui_scale_mode_idx]
	var target: float = float(mode["scale"])
	if target <= 0.0:
		target = _compute_auto_ui_scale()
	if absf(win.content_scale_factor - target) > 0.01:
		win.content_scale_factor = target
	if _ui_scale_btn:
		if float(mode["scale"]) <= 0.0:
			_ui_scale_btn.text = "缩放 %d%%" % roundi(target * 100.0)
		else:
			_ui_scale_btn.text = str(mode["label"])


func _on_window_resized():
	if float(UI_SCALE_MODES[_ui_scale_mode_idx]["scale"]) <= 0.0:
		_apply_ui_scale()
	_apply_pixel_resolution()


func _on_ui_scale_pressed():
	_ui_scale_mode_idx = (_ui_scale_mode_idx + 1) % UI_SCALE_MODES.size()
	_apply_ui_scale()
	_apply_pixel_resolution()


func _unhandled_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		var key_ev := event as InputEventKey
		var accel: bool = key_ev.meta_pressed or key_ev.ctrl_pressed
		if accel and key_ev.keycode == KEY_Z:
			if key_ev.shift_pressed:
				_on_redo_pressed()
			else:
				_on_undo_pressed()
			get_viewport().set_input_as_handled()
		elif accel and key_ev.keycode == KEY_Y:
			_on_redo_pressed()
			get_viewport().set_input_as_handled()


func _rebind_slot_recursive(node: Node, slot_name: String):
	var cur = node.get("item_type")
	if cur is String and cur != "":
		node.set("item_type", slot_name)
	for child in node.get_children():
		_rebind_slot_recursive(child, slot_name)


func _season_zh(season_key: String) -> String:
	return str(SEASON_ZH.get(season_key.to_lower(), season_key))


func _localize_section_controls(node: Node):
	if node is Label:
		var lbl := node as Label
		if SECTION_TITLE_ZH.has(lbl.text):
			lbl.text = str(SECTION_TITLE_ZH[lbl.text])
		else:
			match lbl.text:
				"Type":
					lbl.text = "款式"
				"Color":
					lbl.text = "主色"
				"Rough.:":
					lbl.text = "粗糙:"
				"Metal.:":
					lbl.text = "金属:"
	elif node is Button:
		var btn := node as Button
		if btn.text == "Remove":
			btn.text = "移除"
	for child in node.get_children():
		_localize_section_controls(child)


func _localize_scene_ui():
	var btn_map := {
		"CanvasLayer/C/HB/LeftControl/M/V/File/Randomize": ["随机", "按当前季节随机生成整套角色外观（保留已锁定部位）"],
		"CanvasLayer/C/HB/LeftControl/M/V/File/Load": ["载入", "载入输入框中指定的 .npc 预设"],
		"CanvasLayer/C/HB/LeftControl/M/V/File/Save": ["保存", "将当前角色保存为 JSON v2 格式的 .npc 预设"],
		"CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/ToCampfire": ["导出单个", "导出当前角色到 3D-Pixel-Campfire（含 128×128 透明头像与清单）"],
		"CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/BatchAll": ["批量导出", "增量导出所有已变更的 .npc 预设（含头像与清单）；按住 Shift 点击可强制全量重建"],
		"CanvasLayer/C/HB/LeftControl/M/V/Sex/Male": ["男性", "切换为男性基础体型"],
		"CanvasLayer/C/HB/LeftControl/M/V/Sex/Female": ["女性", "切换为女性基础体型"],
		"CanvasLayer/C/HB/Transparent/PreviewBar/Panel/HBox/CampfireShaderToggle": ["篝火着色", "启用 3D-Pixel-Campfire 五阶光照与 Bayer 抖动着色器预览"],
		"CanvasLayer/C/HB/Transparent/PreviewBar/Panel/HBox/PixelResToggle": ["270p像素", "模拟 3D-Pixel-Campfire 270p 整数倍邻近缩放与硬阴影效果"],
		"CanvasLayer/C/HB/Transparent/PreviewBar/Panel/HBox/ResetViewBtn": ["重置视角", "重置相机到默认正面视角（也可双击视口重置）"],
	}
	for path in btn_map.keys():
		var b := get_node_or_null(path) as BaseButton
		if b:
			var cfg: Array = btn_map[path]
			if b is Button:
				(b as Button).text = str(cfg[0])
			b.tooltip_text = str(cfg[1])

	var fname_edit := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/File/FileName") as LineEdit
	if fname_edit:
		fname_edit.placeholder_text = "输入预设名"

	var pose_opt := get_node_or_null("CanvasLayer/C/HB/Transparent/PreviewBar/Panel/HBox/PoseOption") as OptionButton
	if pose_opt:
		pose_opt.tooltip_text = "切换角色预览动作姿态"

	for side_root_path in ["CanvasLayer/C/HB/LeftControl/M/V", "CanvasLayer/C/HB/RightControl/M/S/V"]:
		var side_root := get_node_or_null(side_root_path)
		if side_root:
			_localize_section_controls(side_root)


func _build_extra_slot_sections():
	var right_v := get_node_or_null("CanvasLayer/C/HB/RightControl/M/S/V") as VBoxContainer
	if not right_v:
		return
	var helmet_sec := right_v.get_node_or_null("Helmet") as Control
	if not helmet_sec:
		return
	for pair in [["Back", "背负", "back"], ["Neck", "颈饰", "neck"]]:
		var node_name: String = pair[0]
		var title: String = pair[1]
		var slot: String = pair[2]
		if right_v.has_node(node_name):
			continue
		var cloned := helmet_sec.duplicate() as Control
		cloned.name = node_name
		var lbl := cloned.get_node_or_null("Label") as Label
		if lbl:
			lbl.text = title
		_rebind_slot_recursive(cloned, slot)
		right_v.add_child(cloned)


func _build_season_toolbar():
	var left_v := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V") as VBoxContainer
	if not left_v:
		return
	if not left_v.has_node("SeasonRow"):
		var row := HBoxContainer.new()
		row.name = "SeasonRow"
		row.add_theme_constant_override("separation", 6)

		var opt := OptionButton.new()
		opt.name = "SeasonPicker"
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.fit_to_longest_item = false
		opt.clip_text = true
		opt.custom_minimum_size = Vector2(120.0, 32.0)
		for lbl in NpcMaker.SEASON_LABELS:
			opt.add_item(lbl)
		opt.select(0)
		opt.item_selected.connect(_on_season_selected)
		row.add_child(opt)
		_season_picker = opt

		var gen_btn := Button.new()
		gen_btn.name = "GenPool"
		gen_btn.text = "批量生成"
		gen_btn.tooltip_text = "打开季节 NPC 批量生成与角色总览图（Contact Sheet）配置"
		gen_btn.custom_minimum_size.y = 32.0
		gen_btn.pressed.connect(_on_gen_pool_pressed)
		row.add_child(gen_btn)

		var del_btn := Button.new()
		del_btn.name = "DeletePresetBtn"
		del_btn.text = "删除"
		del_btn.tooltip_text = "删除当前预设名对应的 .npc 文件（需二次确认）"
		del_btn.modulate = Color(1.0, 0.72, 0.72, 1.0)
		del_btn.custom_minimum_size.y = 32.0
		del_btn.pressed.connect(_on_delete_preset_pressed)
		row.add_child(del_btn)

		var paths_btn := Button.new()
		paths_btn.name = "PathsBtn"
		paths_btn.text = "路径"
		paths_btn.tooltip_text = "配置 Blender 可执行程序与导出目标目录"
		paths_btn.custom_minimum_size.y = 32.0
		paths_btn.pressed.connect(_on_paths_pressed)
		row.add_child(paths_btn)

		left_v.add_child(row)
		var cf_row := left_v.get_node_or_null("CampfireRow")
		if cf_row:
			left_v.move_child(row, cf_row.get_index() + 1)

	if not left_v.has_node("ToolRow"):
		var trow := HBoxContainer.new()
		trow.name = "ToolRow"
		trow.add_theme_constant_override("separation", 6)

		var recolor_btn := Button.new()
		recolor_btn.name = "RecolorBtn"
		recolor_btn.text = "换配色"
		recolor_btn.tooltip_text = "保持当前穿搭部件不变，按季节 60-30-10 色板重新配色"
		recolor_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recolor_btn.custom_minimum_size.y = 30.0
		recolor_btn.pressed.connect(_on_recolor_pressed)
		trow.add_child(recolor_btn)

		var unlock_btn := Button.new()
		unlock_btn.name = "UnlockAllBtn"
		unlock_btn.text = "全解锁"
		unlock_btn.tooltip_text = "解锁所有已锁定的部位"
		unlock_btn.custom_minimum_size.y = 30.0
		unlock_btn.pressed.connect(_on_unlock_all_pressed)
		trow.add_child(unlock_btn)

		var role_cb := CheckButton.new()
		role_cb.name = "RoleFilter"
		role_cb.text = "职业件"
		role_cb.tooltip_text = "在部件下拉列表与 < / > 切换中显示或隐藏职业专属部件"
		role_cb.button_pressed = true
		role_cb.custom_minimum_size.y = 32.0
		role_cb.toggled.connect(_on_role_filter_toggled)
		trow.add_child(role_cb)
		_role_filter_btn = role_cb

		var scale_btn := Button.new()
		scale_btn.name = "UIScaleBtn"
		scale_btn.text = "缩放 自动"
		scale_btn.tooltip_text = "切换界面缩放比例（自动 / 125% / 150% / 175% / 100%）"
		scale_btn.custom_minimum_size.y = 32.0
		scale_btn.pressed.connect(_on_ui_scale_pressed)
		trow.add_child(scale_btn)
		_ui_scale_btn = scale_btn

		left_v.add_child(trow)
		var s_row := left_v.get_node_or_null("SeasonRow")
		if s_row:
			left_v.move_child(trow, s_row.get_index() + 1)


func _build_preview_bar_extras():
	var panel := get_node_or_null("CanvasLayer/C/HB/Transparent/PreviewBar/Panel") as PanelContainer
	var hbox := get_node_or_null("CanvasLayer/C/HB/Transparent/PreviewBar/Panel/HBox") as HBoxContainer
	if not panel or not hbox or panel.has_node("BarRows"):
		return

	# Keep existing HBox intact as Row 1 (preserves all test node paths under PreviewBar/Panel/HBox!),
	# and place camera presets + Undo/Redo cleanly in Row 2 inside a VBoxContainer wrapper?
	# Wait: keep HBox at Panel/HBox? Even cleaner: add a second compact floating Panel2 right below PreviewBar/Panel!
	var prev_bar := panel.get_parent() as Control
	if not prev_bar:
		return
	var row2_panel := PanelContainer.new()
	row2_panel.name = "Row2Panel"
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0.05, 0.08, 0.13, 0.88)
	bar_sb.border_color = Color(0.24, 0.32, 0.44, 0.9)
	bar_sb.set_border_width_all(1)
	bar_sb.set_corner_radius_all(8)
	bar_sb.content_margin_left = 10
	bar_sb.content_margin_right = 10
	bar_sb.content_margin_top = 4
	bar_sb.content_margin_bottom = 4
	row2_panel.add_theme_stylebox_override("panel", bar_sb)

	var row2 := HBoxContainer.new()
	row2.name = "HBox2"
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 6)
	row2_panel.add_child(row2)

	for cam_def in [
		["CamFull", "full", "全身", "全身正面视角"],
		["CamFace", "face", "面部", "面部与发型特写视角"],
		["CamBack", "back", "背面", "背面斜视角（检查背包与后发）"],
		["CamSide", "side", "侧面", "侧面轮廓视角"],
	]:
		var btn := Button.new()
		btn.name = cam_def[0]
		btn.text = cam_def[2]
		btn.tooltip_text = cam_def[3]
		btn.custom_minimum_size.y = 28.0
		btn.pressed.connect(_on_cam_preset_pressed.bind(cam_def[1]))
		row2.add_child(btn)

	var sep_s := VSeparator.new()
	sep_s.name = "SlowSep"
	row2.add_child(sep_s)

	var sm_btn := Button.new()
	sm_btn.name = "SlowMoBtn"
	sm_btn.toggle_mode = true
	sm_btn.text = "0.5x慢放"
	sm_btn.tooltip_text = "切换 0.5 倍慢动作播放，便于检查走路等动作是否穿模"
	sm_btn.custom_minimum_size.y = 28.0
	sm_btn.toggled.connect(_on_slow_mo_toggled)
	row2.add_child(sm_btn)
	_slow_mo_btn = sm_btn

	var l_opt := OptionButton.new()
	l_opt.name = "LightPicker"
	l_opt.tooltip_text = "切换预览灯光预设"
	l_opt.fit_to_longest_item = false
	l_opt.clip_text = true
	l_opt.custom_minimum_size = Vector2(92.0, 28.0)
	for ll in LIGHT_LABELS:
		l_opt.add_item(ll)
	l_opt.select(0)
	l_opt.item_selected.connect(_on_light_selected)
	row2.add_child(l_opt)
	_light_picker = l_opt

	var bg_opt := OptionButton.new()
	bg_opt.name = "BgPicker"
	bg_opt.tooltip_text = "切换预览背景颜色预设"
	bg_opt.fit_to_longest_item = false
	bg_opt.clip_text = true
	bg_opt.custom_minimum_size = Vector2(96.0, 28.0)
	for bl in BG_LABELS:
		bg_opt.add_item(bl)
	bg_opt.select(0)
	bg_opt.item_selected.connect(_on_bg_selected)
	row2.add_child(bg_opt)
	_bg_picker = bg_opt

	var sep2 := VSeparator.new()
	sep2.name = "UndoSep"
	row2.add_child(sep2)

	var u_btn := Button.new()
	u_btn.name = "UndoBtn"
	u_btn.text = "撤销"
	u_btn.tooltip_text = "撤销上一步操作（Cmd/Ctrl+Z）"
	u_btn.custom_minimum_size.y = 28.0
	u_btn.disabled = true
	u_btn.pressed.connect(_on_undo_pressed)
	row2.add_child(u_btn)
	_undo_btn = u_btn

	var r_btn := Button.new()
	r_btn.name = "RedoBtn"
	r_btn.text = "重做"
	r_btn.tooltip_text = "重做已撤销的操作（Cmd/Ctrl+Shift+Z）"
	r_btn.custom_minimum_size.y = 28.0
	r_btn.disabled = true
	r_btn.pressed.connect(_on_redo_pressed)
	row2.add_child(r_btn)
	_redo_btn = r_btn

	# Anchor Row2Panel centered neatly just below PreviewBar
	var transparent := prev_bar.get_parent() as Control
	if transparent and not transparent.has_node("PreviewBar2"):
		var wrap := CenterContainer.new()
		wrap.name = "PreviewBar2"
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
		wrap.offset_top = 56.0
		wrap.offset_bottom = 96.0
		wrap.add_child(row2_panel)
		transparent.add_child(wrap)


func _build_pool_dialog():
	var ui_root := get_node_or_null("CanvasLayer/C") as Control
	if not ui_root or ui_root.has_node("PoolDialog"):
		return
	var dlg := AcceptDialog.new()
	dlg.name = "PoolDialog"
	dlg.title = "季节批量生成与角色总览图"
	dlg.ok_button_text = "开始生成"
	dlg.add_cancel_button("关闭")
	var sheet_btn := dlg.add_button("生成总览图", false, "contact_sheet")
	sheet_btn.tooltip_text = "将匹配所选季节的所有预设渲染为网格总览图 PNG"

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(380.0, 0.0)
	dlg.add_child(vb)

	var r1 := HBoxContainer.new()
	var l1 := Label.new()
	l1.text = "目标季节："
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s_opt := OptionButton.new()
	s_opt.custom_minimum_size = Vector2(160.0, 30.0)
	for sl in NpcMaker.SEASON_LABELS:
		s_opt.add_item(sl)
	r1.add_child(l1)
	r1.add_child(s_opt)
	vb.add_child(r1)
	_pool_season_opt = s_opt

	var r2 := HBoxContainer.new()
	var l2 := Label.new()
	l2.text = "每性别生成数量（男 + 女）："
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c_spin := SpinBox.new()
	c_spin.min_value = 1
	c_spin.max_value = 30
	c_spin.value = 6
	c_spin.custom_minimum_size = Vector2(100.0, 30.0)
	r2.add_child(l2)
	r2.add_child(c_spin)
	vb.add_child(r2)
	_pool_count_spin = c_spin

	var r3 := HBoxContainer.new()
	var l3 := Label.new()
	l3.text = "老年角色占比（%）："
	l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sr_spin := SpinBox.new()
	sr_spin.min_value = 0
	sr_spin.max_value = 60
	sr_spin.step = 5
	sr_spin.value = 20
	sr_spin.custom_minimum_size = Vector2(100.0, 30.0)
	r3.add_child(l3)
	r3.add_child(sr_spin)
	vb.add_child(r3)
	_pool_senior_spin = sr_spin

	var app_cb := CheckBox.new()
	app_cb.text = "追加编号（保留现有 guest_* 预设并自动去重）"
	app_cb.button_pressed = true
	vb.add_child(app_cb)
	_pool_append_cb = app_cb

	dlg.confirmed.connect(_on_pool_dialog_confirmed)
	dlg.custom_action.connect(_on_pool_dialog_custom_action)
	ui_root.add_child(dlg)
	_pool_dialog = dlg


func _build_manage_dialogs():
	var ui_root := get_node_or_null("CanvasLayer/C") as Control
	if not ui_root:
		return

	if not ui_root.has_node("DeletePresetDialog"):
		var cdlg := ConfirmationDialog.new()
		cdlg.name = "DeletePresetDialog"
		cdlg.title = "删除预设"
		cdlg.ok_button_text = "确认删除"
		cdlg.cancel_button_text = "取消"
		cdlg.confirmed.connect(_on_delete_preset_confirmed)
		ui_root.add_child(cdlg)
		_delete_dialog = cdlg

	if not ui_root.has_node("PathsDialog"):
		var pdlg := AcceptDialog.new()
		pdlg.name = "PathsDialog"
		pdlg.title = "Blender 与导出路径配置"
		pdlg.ok_button_text = "保存"
		pdlg.add_cancel_button("取消")
		pdlg.add_button("恢复自动检测", false, "reset_defaults")

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		vb.custom_minimum_size = Vector2(540.0, 0.0)
		pdlg.add_child(vb)

		var l1 := Label.new()
		l1.text = "Blender 可执行文件路径（留空则自动检测）："
		vb.add_child(l1)
		var b_edit := LineEdit.new()
		b_edit.placeholder_text = CampfireExporter.resolve_blender_bin()
		b_edit.custom_minimum_size.y = 32.0
		vb.add_child(b_edit)
		_blender_path_edit = b_edit

		var l2 := Label.new()
		l2.text = "导出目标项目 / 输出根目录（留空则自动检测）："
		vb.add_child(l2)
		var e_edit := LineEdit.new()
		e_edit.placeholder_text = CampfireExporter.resolve_campfire_root()
		e_edit.custom_minimum_size.y = 32.0
		vb.add_child(e_edit)
		_export_root_edit = e_edit

		pdlg.confirmed.connect(_on_paths_dialog_confirmed)
		pdlg.custom_action.connect(_on_paths_dialog_custom_action)
		ui_root.add_child(pdlg)
		_paths_dialog = pdlg


func _on_delete_preset_pressed():
	var fname: String = $CanvasLayer/C/HB/LeftControl/M/V/File/FileName.text.strip_edges().trim_suffix(".npc")
	if fname == "":
		var picker := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/PresetPicker") as OptionButton
		if picker and picker.selected > 0:
			fname = picker.get_item_text(picker.selected)
	if fname == "":
		_set_file_status("请先选择或输入要删除的预设名。", true)
		return
	var path := "res://character_maker/data/" + fname + ".npc"
	if not FileAccess.file_exists(path):
		_set_file_status("未找到预设：" + fname, true)
		return
	_pending_delete_name = fname
	if _delete_dialog:
		_delete_dialog.dialog_text = "确定删除预设“%s.npc”吗？\n此操作将永久移除 character_maker/data/ 中的该文件。" % fname
		_delete_dialog.popup_centered()


func _on_delete_preset_confirmed():
	if _pending_delete_name == "":
		return
	var target := _pending_delete_name
	_pending_delete_name = ""
	if CampfireExporter.delete_preset(target):
		var fn_edit := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/File/FileName") as LineEdit
		if fn_edit and fn_edit.text.strip_edges().trim_suffix(".npc") == target:
			fn_edit.text = ""
		_refresh_presets()
		_set_file_status("已删除预设：" + target + ".npc")
	else:
		_set_file_status("删除失败：" + target, true)


func _on_paths_pressed():
	if not _paths_dialog:
		return
	var cur := CampfireExporter.load_settings()
	if _blender_path_edit:
		_blender_path_edit.text = str(cur.get("blender_bin", ""))
		_blender_path_edit.placeholder_text = CampfireExporter.resolve_blender_bin()
	if _export_root_edit:
		_export_root_edit.text = str(cur.get("export_root", ""))
		_export_root_edit.placeholder_text = CampfireExporter.resolve_campfire_root()
	_paths_dialog.popup_centered()


func _on_paths_dialog_confirmed():
	var b_val := _blender_path_edit.text.strip_edges() if _blender_path_edit else ""
	var e_val := _export_root_edit.text.strip_edges() if _export_root_edit else ""
	if CampfireExporter.save_settings(b_val, e_val):
		_set_file_status("已保存路径配置 -> 目标目录：" + CampfireExporter.resolve_campfire_root().get_file())
	else:
		_set_file_status("保存路径配置失败。", true)


func _on_paths_dialog_custom_action(action: StringName):
	if action != &"reset_defaults":
		return
	CampfireExporter.save_settings("", "")
	if _blender_path_edit:
		_blender_path_edit.text = ""
		_blender_path_edit.placeholder_text = CampfireExporter.resolve_blender_bin()
	if _export_root_edit:
		_export_root_edit.text = ""
		_export_root_edit.placeholder_text = CampfireExporter.resolve_campfire_root()
	_set_file_status("已恢复自动路径检测。")


func _apply_editor_theme():
	var ui_root := get_node_or_null("CanvasLayer/C") as Control
	if not ui_root:
		return
	for side_path in ["CanvasLayer/C/HB/LeftControl", "CanvasLayer/C/HB/RightControl"]:
		var panel := get_node_or_null(side_path) as Control
		if panel:
			panel.custom_minimum_size.x = 420.0
	var cjk_font := SystemFont.new()
	cjk_font.font_names = PackedStringArray([
		"PingFang SC",
		"Hiragino Sans GB",
		"Microsoft YaHei",
		"Noto Sans CJK SC",
		"Source Han Sans SC",
		"Helvetica Neue",
		"Arial",
	])
	cjk_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	var theme := Theme.new()
	theme.default_font = cjk_font
	theme.default_font_size = 17
	for cls in ["Label", "Button", "OptionButton", "CheckButton", "CheckBox", "LineEdit", "SpinBox", "PopupMenu", "ColorPickerButton", "TooltipLabel"]:
		theme.set_font_size("font_size", cls, 17)
	theme.set_font("title_font", "Window", cjk_font)
	theme.set_font_size("title_font_size", "Window", 17)
	theme.set_constant("v_separation", "PopupMenu", 7)

	var line_sb := StyleBoxFlat.new()
	line_sb.bg_color = Color(0.08, 0.11, 0.16, 1.0)
	line_sb.border_color = Color(0.24, 0.30, 0.40, 1.0)
	line_sb.set_border_width_all(1)
	line_sb.set_corner_radius_all(4)
	line_sb.content_margin_left = 8
	line_sb.content_margin_right = 8
	line_sb.content_margin_top = 4
	line_sb.content_margin_bottom = 4
	theme.set_stylebox("normal", "LineEdit", line_sb)

	var sep_sb := StyleBoxLine.new()
	sep_sb.color = Color(0.16, 0.22, 0.31, 1.0)
	sep_sb.thickness = 1
	theme.set_stylebox("separator", "HSeparator", sep_sb)
	ui_root.theme = theme
	for dlg in [_pool_dialog, _delete_dialog, _paths_dialog]:
		if dlg:
			dlg.theme = theme

	var preview_panel := get_node_or_null("CanvasLayer/C/HB/Transparent/PreviewBar/Panel") as PanelContainer
	if preview_panel:
		var bar_sb := StyleBoxFlat.new()
		bar_sb.bg_color = Color(0.05, 0.08, 0.13, 0.88)
		bar_sb.border_color = Color(0.24, 0.32, 0.44, 0.9)
		bar_sb.set_border_width_all(1)
		bar_sb.set_corner_radius_all(8)
		bar_sb.content_margin_left = 12
		bar_sb.content_margin_right = 12
		bar_sb.content_margin_top = 5
		bar_sb.content_margin_bottom = 5
		preview_panel.add_theme_stylebox_override("panel", bar_sb)

	var skin_lbl := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/Skin/Label") as Label
	if skin_lbl:
		_style_section_header(skin_lbl)
		var skin_box := skin_lbl.get_parent()
		if skin_box and not skin_box.has_node("Divider"):
			var sep := HSeparator.new()
			sep.name = "Divider"
			skin_box.add_child(sep)
			skin_box.move_child(sep, 0)

	for btn_path in [
		"CanvasLayer/C/HB/LeftControl/M/V/File/Randomize",
		"CanvasLayer/C/HB/LeftControl/M/V/File/FileName",
		"CanvasLayer/C/HB/LeftControl/M/V/File/Load",
		"CanvasLayer/C/HB/LeftControl/M/V/File/Save",
		"CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/PresetPicker",
		"CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/ToCampfire",
		"CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/BatchAll",
		"CanvasLayer/C/HB/LeftControl/M/V/Sex/Male",
		"CanvasLayer/C/HB/LeftControl/M/V/Sex/Female",
	]:
		var ctrl := get_node_or_null(btn_path) as Control
		if ctrl:
			ctrl.custom_minimum_size.y = maxf(ctrl.custom_minimum_size.y, 32.0)


func _style_section_header(lbl: Label):
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.modulate = Color(0.88, 0.93, 1.0)


func _ensure_header_lock(section: Control, slot: String) -> int:
	if not section:
		return 0
	if _lock_buttons.has(slot):
		var existing_row := section.get_node_or_null("HeaderRow")
		return existing_row.get_index() if existing_row else 0
	var header := section.get_node_or_null("Label") as Label
	if not header:
		return 0
	_style_section_header(header)
	var h_idx := header.get_index()
	var hrow := HBoxContainer.new()
	hrow.name = "HeaderRow"
	hrow.add_theme_constant_override("separation", 6)
	section.add_child(hrow)
	section.move_child(hrow, h_idx)
	section.remove_child(header)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(header)

	var lbtn := Button.new()
	lbtn.name = "LockBtn"
	lbtn.toggle_mode = true
	lbtn.text = "锁定"
	lbtn.tooltip_text = "随机生成或重新配色时锁定此部位"
	lbtn.add_theme_font_size_override("font_size", 13)
	lbtn.custom_minimum_size = Vector2(54.0, 24.0)
	lbtn.modulate = Color(0.75, 0.80, 0.88, 0.80)
	lbtn.toggled.connect(_on_slot_lock_toggled.bind(slot, lbtn))
	hrow.add_child(lbtn)
	_lock_buttons[slot] = lbtn
	return hrow.get_index()


func _attach_skin_lock():
	var skin_sec := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/Skin") as Control
	if skin_sec:
		_ensure_header_lock(skin_sec, "base")


func _ensure_part_label(section: Control, slot: String):
	if not section or _part_labels.has(slot):
		return
	if section.name != "Glasses" and not section.has_node("Divider"):
		var sep := HSeparator.new()
		sep.name = "Divider"
		section.add_child(sep)
		section.move_child(sep, 0)
	var header_idx := _ensure_header_lock(section, slot)
	var part_lbl := Label.new()
	part_lbl.name = "PartName"
	part_lbl.text = "▸ (无)"
	part_lbl.add_theme_font_size_override("font_size", 14)
	part_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	part_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.add_child(part_lbl)
	section.move_child(part_lbl, header_idx + 1)
	_part_labels[slot] = part_lbl

	# Direct part selector dropdown right below PartName
	var picker := OptionButton.new()
	picker.name = "PartPicker"
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.custom_minimum_size = Vector2(120.0, 28.0)
	picker.add_theme_font_size_override("font_size", 14)
	picker.item_selected.connect(_on_part_picker_selected.bind(slot, picker))
	section.add_child(picker)
	section.move_child(picker, header_idx + 2)
	_part_pickers[slot] = picker


func _ensure_accent_picker(color_btn: Control, slot: String):
	if not ACCENT_SLOTS.has(slot) or _accent_pickers.has(slot):
		return
	var row := color_btn.get_parent() as HBoxContainer
	if not row or row.has_node("AccentPicker"):
		return
	var albl := Label.new()
	albl.name = "AccentLabel"
	albl.text = "辅色"
	albl.add_theme_font_size_override("font_size", 14)

	var apick := ColorPickerButton.new()
	apick.name = "AccentPicker"
	apick.tooltip_text = "辅助配色（用于双材质/多材质部件）"
	apick.custom_minimum_size = Vector2(40.0, 26.0)
	apick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apick.color_changed.connect(_on_accent_color_changed.bind(slot))

	var idx := color_btn.get_index()
	row.add_child(albl)
	row.move_child(albl, idx + 1)
	row.add_child(apick)
	row.move_child(apick, idx + 2)
	_accent_pickers[slot] = {"label": albl, "picker": apick}


func _index_ui_controls(root: Node):
	for child in root.get_children().duplicate():
		var scr: Variant = child.get_script()
		if scr is Script:
			var sfile: String = (scr as Script).resource_path.get_file()
			var slot: Variant = child.get("item_type")
			if slot is String and slot != "":
				match sfile:
					"button_set_color.gd":
						(child as Control).custom_minimum_size.y = maxf((child as Control).custom_minimum_size.y, 26.0)
					"button_set_custom_color.gd":
						(child as Control).custom_minimum_size = Vector2(maxf((child as Control).custom_minimum_size.x, 44.0), maxf((child as Control).custom_minimum_size.y, 26.0))
						if not _color_pickers.has(slot):
							_color_pickers[slot] = []
						_color_pickers[slot].append(child)
						_ensure_accent_picker(child as Control, slot)
					"button_set_roughness.gd":
						(child as Control).custom_minimum_size = Vector2(maxf((child as Control).custom_minimum_size.x, 46.0), maxf((child as Control).custom_minimum_size.y, 24.0))
						if not _rough_sliders.has(slot):
							_rough_sliders[slot] = []
						_rough_sliders[slot].append(child)
					"button_set_metalness.gd":
						(child as Control).custom_minimum_size = Vector2(maxf((child as Control).custom_minimum_size.x, 46.0), maxf((child as Control).custom_minimum_size.y, 24.0))
						if not _metal_sliders.has(slot):
							_metal_sliders[slot] = []
						_metal_sliders[slot].append(child)
					"button_prev_next.gd", "button_remove_item.gd":
						(child as Control).custom_minimum_size.y = maxf((child as Control).custom_minimum_size.y, 30.0)
						if sfile == "button_prev_next.gd":
							var type_row: Node = (child as Node).get_parent()
							var section: Control = type_row.get_parent() as Control if type_row else null
							if section:
								_ensure_part_label(section, slot)
		_index_ui_controls(child)


func _refresh_part_pickers(force: bool = false):
	var cur_gender: String = _npc_edit.npc_type
	var cur_roles: bool = _npc_edit.show_role_parts
	if not force and cur_gender == _indexed_gender and cur_roles == _indexed_show_roles:
		return
	_indexed_gender = cur_gender
	_indexed_show_roles = cur_roles
	for slot in _part_pickers.keys():
		var picker := _part_pickers[slot] as OptionButton
		if not picker:
			continue
		picker.clear()
		var idx := 0
		if REMOVABLE_SLOTS.has(slot):
			picker.add_item("(无)")
			picker.set_item_metadata(idx, "")
			idx += 1
		var parts: Array = _npc_edit.get_filtered_parts(slot)
		for p in parts:
			var pkey := str(p)
			picker.add_item(NpcMaker.get_human_part_name(pkey, slot))
			picker.set_item_metadata(idx, pkey)
			idx += 1


func _populate_pose_options():
	var opt := get_node_or_null("CanvasLayer/C/HB/Transparent/PreviewBar/Panel/HBox/PoseOption") as OptionButton
	if not opt:
		return
	opt.clear()
	for label in POSE_LABELS:
		opt.add_item(label)
	opt.select(0)


func _refresh_presets(select_name: String = ""):
	var picker := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/PresetPicker") as OptionButton
	if not picker:
		return
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.custom_minimum_size.x = 120.0
	picker.clear()
	picker.add_item("-- 预设列表 --")
	picker.set_item_disabled(0, true)
	var presets: PackedStringArray = CampfireExporter.list_preset_names()
	var select_idx: int = 0
	for i in range(presets.size()):
		var pname: String = presets[i]
		picker.add_item(pname)
		if select_name != "" and pname == select_name:
			select_idx = i + 1
	picker.select(select_idx)


func _sync_gender_ui():
	var is_female: bool = (_npc_edit.npc_type == "female")
	var bodysuits_panel := get_node_or_null("CanvasLayer/C/HB/RightControl/M/S/V/Bodysuits") as Control
	if bodysuits_panel:
		bodysuits_panel.visible = false
	var facial_panel := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/FacialHair") as Control
	if facial_panel:
		facial_panel.visible = not is_female
	_refresh_part_pickers(false)


func _sync_lock_buttons():
	for slot in _lock_buttons.keys():
		var lbtn := _lock_buttons[slot] as Button
		if not lbtn:
			continue
		var locked: bool = _npc_edit.is_slot_locked(slot)
		lbtn.set_pressed_no_signal(locked)
		lbtn.text = "已锁" if locked else "锁定"
		lbtn.modulate = Color(1.0, 0.80, 0.35, 1.0) if locked else Color(0.75, 0.80, 0.88, 0.80)


func _sync_undo_buttons():
	if _undo_btn:
		_undo_btn.disabled = not _npc_edit.can_undo()
	if _redo_btn:
		_redo_btn.disabled = not _npc_edit.can_redo()


func _sync_ui_from_description(desc: Dictionary):
	_refresh_part_pickers(false)
	for slot in _part_labels.keys():
		var part_lbl := _part_labels[slot] as Label
		if not part_lbl:
			continue
		var has_part: bool = desc.has(slot) and desc[slot] is Dictionary and str(desc[slot].get("key", "")) != ""
		var pkey: String = str(desc[slot].get("key", "")) if has_part else ""
		if has_part:
			part_lbl.text = "▸ " + pkey
			part_lbl.tooltip_text = "部件 ID: " + pkey
			part_lbl.modulate = Color(0.55, 0.87, 1.0)
		else:
			part_lbl.text = "▸ (无)"
			part_lbl.tooltip_text = "未装备部件"
			part_lbl.modulate = Color(0.52, 0.57, 0.65)

		if _part_pickers.has(slot):
			var picker := _part_pickers[slot] as OptionButton
			if picker:
				var found_idx := -1
				for i in range(picker.item_count):
					if str(picker.get_item_metadata(i)) == pkey:
						found_idx = i
						break
				if found_idx == -1 and pkey != "":
					# Equipped part might be a role part while filter is off — append temporarily so display stays truthful
					picker.add_item(NpcMaker.get_human_part_name(pkey, slot))
					found_idx = picker.item_count - 1
					picker.set_item_metadata(found_idx, pkey)
				if found_idx >= 0:
					picker.select(found_idx)

	for slot in _color_pickers.keys():
		var active: bool = desc.has(slot) and desc[slot] is Dictionary
		var entry: Dictionary = desc[slot] if active else {}
		for ctrl in _color_pickers[slot]:
			var picker := ctrl as ColorPickerButton
			if picker:
				picker.modulate.a = 1.0 if active else 0.45
				if active:
					var raw_col: Variant = entry.get("albedo", Color.WHITE)
					picker.color = Color(raw_col) if raw_col is String else raw_col

	for slot in _accent_pickers.keys():
		var info: Dictionary = _accent_pickers[slot]
		var albl := info["label"] as Label
		var apick := info["picker"] as ColorPickerButton
		var active: bool = desc.has(slot) and desc[slot] is Dictionary
		var pkey: String = str(desc[slot].get("key", "")) if active else ""
		var has_acc: bool = active and _npc_edit.npc_id != null and _npc_edit.npc_id.part_has_accent(pkey)
		if apick:
			apick.disabled = not has_acc
			apick.modulate.a = 1.0 if has_acc else 0.30
			if has_acc:
				var raw_acc: Variant = desc[slot].get("accent", null)
				if raw_acc != null:
					apick.color = Color(raw_acc) if raw_acc is String else raw_acc
				else:
					apick.color = _npc_edit.npc_id.get_part_accent_color(pkey)
		if albl:
			albl.modulate.a = 0.90 if has_acc else 0.35

	for slot in _rough_sliders.keys():
		var active: bool = desc.has(slot) and desc[slot] is Dictionary
		var rval: float = float(desc[slot].get("roughness", 0.5)) if active else 0.5
		for ctrl in _rough_sliders[slot]:
			var slider := ctrl as Range
			if slider:
				slider.modulate.a = 1.0 if active else 0.45
				if active:
					slider.set_value_no_signal(rval)
	for slot in _metal_sliders.keys():
		var active: bool = desc.has(slot) and desc[slot] is Dictionary
		var mval: float = float(desc[slot].get("metalness", 0.0)) if active else 0.0
		for ctrl in _metal_sliders[slot]:
			var slider := ctrl as Range
			if slider:
				slider.modulate.a = 1.0 if active else 0.45
				if active:
					slider.set_value_no_signal(mval)
	_sync_lock_buttons()
	_sync_undo_buttons()


func _set_file_status(msg: String, is_error: bool = false):
	var lbl := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/FileStatus") as Label
	if lbl:
		lbl.text = msg
		lbl.modulate = Color(1.0, 0.45, 0.45) if is_error else Color(0.65, 0.95, 0.7)
		lbl.visible = msg != ""


func _apply_pose(pose_key: String):
	if not _npc_edit.npc_id:
		return
	if pose_key == "rest":
		_npc_edit.npc_id.set_rest_pose()
	else:
		_npc_edit.npc_id.set_animation(_npc_edit.npc_type, pose_key)
		_npc_edit.npc_id.set_animation_speed(0.5 if _slow_mo_enabled else 1.0)


func _apply_campfire_preview():
	if _npc_edit.npc_id:
		_npc_edit.npc_id.set_campfire_preview(_campfire_preview_enabled, CAMPFIRE_SHADER)
	_apply_lighting_and_bg()


func _apply_lighting_and_bg():
	var key_light := _stage.get_node_or_null("CampfireKeyLight") as DirectionalLight3D
	var o1 := _stage.get_node_or_null("OmniLight3D") as OmniLight3D
	var o2 := _stage.get_node_or_null("OmniLight2") as OmniLight3D
	var o3 := _stage.get_node_or_null("OmniLight3") as OmniLight3D

	var eff_light: String = _active_light
	if _campfire_preview_enabled and eff_light == "studio":
		eff_light = "campfire"

	match eff_light:
		"daylight":
			if key_light:
				key_light.visible = true
				key_light.light_color = Color(1.0, 0.98, 0.92)
				key_light.light_energy = 1.55
			for o in [o1, o2, o3]:
				if o:
					o.visible = true
					o.light_color = Color(0.84, 0.92, 1.0)
					o.light_energy = 0.45
		"sunset":
			if key_light:
				key_light.visible = true
				key_light.light_color = Color(1.0, 0.68, 0.42)
				key_light.light_energy = 1.65
			if o1:
				o1.visible = true
				o1.light_color = Color(1.0, 0.72, 0.48)
				o1.light_energy = 0.65
			for o in [o2, o3]:
				if o:
					o.visible = true
					o.light_color = Color(0.58, 0.56, 0.85)
					o.light_energy = 0.45
		"night", "campfire":
			if key_light:
				key_light.visible = true
				key_light.light_color = Color(1.0, 0.62, 0.30) if eff_light == "campfire" else Color(0.56, 0.68, 0.95)
				key_light.light_energy = 1.35 if eff_light == "campfire" else 0.75
			if o1:
				o1.visible = (eff_light == "night")
				o1.light_color = Color(1.0, 0.58, 0.28)
				o1.light_energy = 1.35
			for o in [o2, o3]:
				if o:
					o.visible = (eff_light == "night")
					o.light_color = Color(0.32, 0.44, 0.72)
					o.light_energy = 0.50
		_: # studio
			if key_light:
				key_light.visible = false
			for o in [o1, o2, o3]:
				if o:
					o.visible = true
					o.light_color = Color(1.0, 1.0, 1.0)
					o.light_energy = 1.0

	if _stage_env:
		var bg_col := Color(0.11, 0.16, 0.21)
		var amb_col := Color(0.75, 0.80, 0.88)
		var amb_en := 0.35
		match _active_bg:
			"meadow":
				bg_col = Color(0.35, 0.48, 0.38)
				amb_col = Color(0.82, 0.92, 0.84)
				amb_en = 0.48
			"snow":
				bg_col = Color(0.78, 0.83, 0.88)
				amb_col = Color(0.90, 0.94, 1.0)
				amb_en = 0.58
			"night":
				bg_col = Color(0.04, 0.07, 0.13)
				amb_col = Color(0.38, 0.46, 0.68)
				amb_en = 0.25
		_stage_env.background_mode = Environment.BG_COLOR
		_stage_env.background_color = bg_col
		_stage_env.ambient_light_color = amb_col
		_stage_env.ambient_light_energy = amb_en


func _on_slow_mo_toggled(toggled_on: bool):
	_slow_mo_enabled = toggled_on
	if _npc_edit.npc_id:
		_npc_edit.npc_id.set_animation_speed(0.5 if _slow_mo_enabled else 1.0)


func _on_light_selected(idx: int):
	if idx < 0 or idx >= LIGHT_KEYS.size():
		return
	_active_light = LIGHT_KEYS[idx]
	_apply_lighting_and_bg()


func _on_bg_selected(idx: int):
	if idx < 0 or idx >= BG_KEYS.size():
		return
	_active_bg = BG_KEYS[idx]
	_apply_lighting_and_bg()


func _apply_pixel_resolution():
	if not _viewport_container or not _preview_viewport:
		return
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	if _pixel_res_enabled:
		var panel_h: float = _viewport_container.size.y
		if panel_h <= 1.0:
			panel_h = get_viewport().get_visible_rect().size.y
		_viewport_container.stretch_shrink = maxi(2, roundi(panel_h / CAMPFIRE_VIRTUAL_HEIGHT))
		_viewport_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_preview_viewport.msaa_3d = Viewport.MSAA_DISABLED
		_preview_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_preview_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	else:
		_viewport_container.stretch_shrink = 1
		_viewport_container.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_preview_viewport.msaa_3d = Viewport.MSAA_4X
		_preview_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_preview_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)


func _on_npc_updated(desc: Dictionary, _gender: String):
	_sync_gender_ui()
	_sync_ui_from_description(desc)
	_apply_campfire_preview()
	_apply_pose(_active_pose)


func _update_camera():
	var cam := _stage.get_node_or_null("Camera3D") as Camera3D
	if not cam:
		return
	var target := Vector3(0.0, _cam_target_y, 0.0)
	var offset: Vector3 = Basis.from_euler(Vector3(_cam_pitch, _cam_yaw, 0.0)) * Vector3(0.0, 0.0, _cam_dist)
	var pos := target + offset
	pos.y = maxf(pos.y, 0.12)
	cam.position = pos
	cam.look_at(target, Vector3.UP)


func _reset_camera():
	_cam_yaw = DEFAULT_YAW
	_cam_pitch = DEFAULT_PITCH
	_cam_dist = DEFAULT_DIST
	_cam_target_y = DEFAULT_TARGET_Y
	_update_camera()


func set_camera_preset(preset_name: String):
	var is_m: bool = (_npc_edit.npc_type != "female")
	match preset_name:
		"face":
			_cam_yaw = 0.08
			_cam_pitch = -0.04
			_cam_dist = 0.72
			_cam_target_y = 1.56 if is_m else 1.44
		"back":
			_cam_yaw = PI - 0.35
			_cam_pitch = -0.10
			_cam_dist = 1.75
			_cam_target_y = 1.08 if is_m else 1.00
		"side":
			_cam_yaw = -PI * 0.5
			_cam_pitch = -0.06
			_cam_dist = 1.72
			_cam_target_y = 1.05 if is_m else 0.98
		_:
			_reset_camera()
			return
	_update_camera()


func _on_cam_preset_pressed(preset_name: String):
	set_camera_preset(preset_name)


func _on_slot_lock_toggled(toggled_on: bool, slot: String, _btn: Button):
	_npc_edit.set_slot_locked(slot, toggled_on)
	_sync_lock_buttons()


func _on_unlock_all_pressed():
	_npc_edit.unlock_all_slots()
	_sync_lock_buttons()
	_set_file_status("已解锁全部部位。")


func _on_recolor_pressed():
	_npc_edit.randomize_colors_only(_active_season)
	_set_file_status("已重新配色（%s色板）" % _season_zh(_active_season))


func _on_role_filter_toggled(toggled_on: bool):
	_npc_edit.show_role_parts = toggled_on
	_refresh_part_pickers(true)
	_sync_ui_from_description(_npc_edit.npc_description)


func _on_part_picker_selected(idx: int, slot: String, picker: OptionButton):
	if idx < 0 or idx >= picker.item_count:
		return
	var pkey := str(picker.get_item_metadata(idx))
	NpcMaker.emit_signal("select_item", slot, pkey)


func _on_accent_color_changed(col: Color, slot: String):
	NpcMaker.emit_signal("set_accent_color", slot, col)


func _on_undo_pressed():
	if _npc_edit.undo():
		_set_file_status("已撤销")


func _on_redo_pressed():
	if _npc_edit.redo():
		_set_file_status("已重做")


func _on_viewport_gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click and mb.pressed:
			_reset_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 0.12, 0.55, 3.2)
			_update_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 0.12, 0.55, 3.2)
			_update_camera()
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		_cam_dist = clampf(_cam_dist / maxf(mg.factor, 0.5), 0.55, 3.2)
		_update_camera()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var is_pan: bool = (
			(mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
			or (mm.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0
			or ((mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and mm.shift_pressed)
		)
		if is_pan:
			_cam_target_y = clampf(_cam_target_y + mm.relative.y * 0.003, 0.20, 1.75)
			_update_camera()
		elif (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_cam_yaw = wrapf(_cam_yaw - mm.relative.x * 0.009, -PI, PI)
			_cam_pitch = clampf(_cam_pitch - mm.relative.y * 0.009, -1.10, 0.42)
			_update_camera()


func _load_preset_by_name(fname: String):
	if fname == "":
		_set_file_status("载入前请先输入预设名。", true)
		return
	var path := "res://character_maker/data/" + fname + ".npc"
	if not FileAccess.file_exists(path):
		_set_file_status("未找到预设文件：" + fname + ".npc", true)
		return
	NpcMaker.emit_signal("npc_load", fname)
	_set_file_status("已载入预设：" + fname + ".npc")


func _on_male_pressed():
	_on_new_npc_pressed(1)


func _on_female_pressed():
	_on_new_npc_pressed(2)


func _on_new_npc_pressed(type_npc):
	if type_npc == 1:
		_npc_edit.create_npc("male")
	elif type_npc == 2:
		_npc_edit.create_npc("female")
	_sync_gender_ui()


func _on_Randomize_pressed():
	_npc_edit.randomize_npc(_active_season)


func _on_season_selected(idx: int):
	if idx < 0 or idx >= NpcMaker.SEASON_KEYS.size():
		return
	_active_season = NpcMaker.SEASON_KEYS[idx]
	_npc_edit.randomize_npc(_active_season)
	_set_file_status("已切换季节筛选：" + _season_zh(_active_season))


func _collect_stage_visuals(node: Node, out: Array[Node3D]) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			out.append(child as Node3D)
		_collect_stage_visuals(child, out)


func capture_portrait_png(out_path: String, size_px: int = 128, transparent_bg: bool = true) -> bool:
	if not _preview_viewport or not _npc_edit.npc_id:
		return false
	var saved_yaw := _cam_yaw
	var saved_pitch := _cam_pitch
	var saved_dist := _cam_dist
	var saved_ty := _cam_target_y
	var saved_trans := _preview_viewport.transparent_bg
	var stage_vis: Array[Node3D] = []
	_collect_stage_visuals(_stage, stage_vis)
	var saved_vis: Array[bool] = []
	for sv in stage_vis:
		saved_vis.append(sv.visible)

	var is_m: bool = (_npc_edit.npc_type != "female")
	_cam_yaw = 0.12
	_cam_pitch = -0.04
	_cam_dist = 0.66
	_cam_target_y = 1.54 if is_m else 1.43
	_update_camera()
	if transparent_bg:
		for sv in stage_vis:
			sv.visible = false
	_preview_viewport.transparent_bg = transparent_bg
	await get_tree().process_frame
	await get_tree().process_frame

	var img: Image = _preview_viewport.get_texture().get_image()
	_preview_viewport.transparent_bg = saved_trans
	for i in range(stage_vis.size()):
		stage_vis[i].visible = saved_vis[i]
	_cam_yaw = saved_yaw
	_cam_pitch = saved_pitch
	_cam_dist = saved_dist
	_cam_target_y = saved_ty
	_update_camera()

	if img == null or img.is_empty():
		return false
	var w := img.get_width()
	var h := img.get_height()
	var side := mini(w, h)
	var cx := (w - side) / 2
	var cy := (h - side) / 2
	var sq := img.get_region(Rect2i(cx, cy, side, side))
	sq.convert(Image.FORMAT_RGBA8)
	var interp := Image.INTERPOLATE_NEAREST if _pixel_res_enabled else Image.INTERPOLATE_BILINEAR
	sq.resize(size_px, size_px, interp)
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	return sq.save_png(out_path) == OK


func render_contact_sheet(preset_names: PackedStringArray, out_path: String, cols: int = 4) -> String:
	if preset_names.is_empty():
		return ""
	var saved_gender: String = _npc_edit.npc_type
	var saved_desc: Dictionary = _npc_edit.npc_description.duplicate(true)
	var saved_yaw := _cam_yaw
	var saved_pitch := _cam_pitch
	var saved_dist := _cam_dist
	var saved_ty := _cam_target_y
	var saved_pose := _active_pose

	var tw := 240
	var th := 320
	var imgs: Array[Image] = []
	for pname in preset_names:
		var spec := CampfireExporter.load_npc_spec(pname)
		if spec.is_empty():
			continue
		var g := str(spec["base"].get("key", "male"))
		if _npc_edit.npc_type != g:
			_npc_edit.clear_npc()
			_npc_edit.npc_type = g
			_npc_edit._create_npc()
		_npc_edit._suppress_undo = true
		_npc_edit.apply_npc_description(spec)
		_npc_edit._suppress_undo = false
		_npc_edit.npc_id.set_animation(g, "standing")
		_cam_yaw = 0.18
		_cam_pitch = -0.07
		_cam_dist = 1.78
		_cam_target_y = 0.96 if g == "male" else 0.90
		_update_camera()
		await get_tree().process_frame
		await get_tree().process_frame
		var img: Image = _preview_viewport.get_texture().get_image()
		if img and not img.is_empty():
			var w := img.get_width()
			var h := img.get_height()
			var cw := mini(w, int(h * 0.75))
			var crop := img.get_region(Rect2i((w - cw) / 2, 0, cw, h))
			crop.convert(Image.FORMAT_RGBA8)
			crop.resize(tw, th, Image.INTERPOLATE_BILINEAR)
			imgs.append(crop)

	# Restore active character & camera
	if not saved_desc.is_empty():
		if _npc_edit.npc_type != saved_gender:
			_npc_edit.clear_npc()
			_npc_edit.npc_type = saved_gender
			_npc_edit._create_npc()
		_npc_edit._suppress_undo = true
		_npc_edit.apply_npc_description(saved_desc)
		_npc_edit._suppress_undo = false
	_active_pose = saved_pose
	_apply_pose(_active_pose)
	_cam_yaw = saved_yaw
	_cam_pitch = saved_pitch
	_cam_dist = saved_dist
	_cam_target_y = saved_ty
	_update_camera()

	if imgs.is_empty():
		return ""
	var use_cols := mini(cols, imgs.size())
	var rows := int(ceil(float(imgs.size()) / float(use_cols)))
	var sheet := Image.create(use_cols * tw, rows * th, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.11, 0.14, 0.18, 1.0))
	for i in range(imgs.size()):
		sheet.blit_rect(imgs[i], Rect2i(0, 0, tw, th), Vector2i((i % use_cols) * tw, (i / use_cols) * th))
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	if sheet.save_png(out_path) == OK:
		return out_path
	return ""


func _on_gen_pool_pressed():
	if _pool_dialog:
		var s_idx := NpcMaker.SEASON_KEYS.find(_active_season)
		if _pool_season_opt and s_idx >= 0:
			_pool_season_opt.select(s_idx)
		_pool_dialog.popup_centered()
		return
	var saved: PackedStringArray = _npc_edit.generate_seasonal_presets(_active_season, 4)
	if saved.is_empty():
		_set_file_status("批量生成预设失败。", true)
		return
	_refresh_presets(saved[0])
	_set_file_status("已生成 %d 个%s预设（guest_%s_*）" % [saved.size(), _season_zh(_active_season), _active_season])


func _on_pool_dialog_confirmed():
	var sk := _active_season
	if _pool_season_opt and _pool_season_opt.selected >= 0 and _pool_season_opt.selected < NpcMaker.SEASON_KEYS.size():
		sk = NpcMaker.SEASON_KEYS[_pool_season_opt.selected]
	var cnt := int(_pool_count_spin.value) if _pool_count_spin else 6
	var sr := float(_pool_senior_spin.value) / 100.0 if _pool_senior_spin else 0.20
	var app := bool(_pool_append_cb.button_pressed) if _pool_append_cb else true
	var saved: PackedStringArray = _npc_edit.generate_seasonal_presets(sk, cnt, sr, app)
	if saved.is_empty():
		_set_file_status("批量生成预设失败。", true)
		return
	_refresh_presets(saved[0])
	_set_file_status("已生成 %d 个%s预设（%s，老年占比 %d%%）" % [saved.size(), _season_zh(sk), "追加" if app else "覆盖", roundi(sr * 100.0)])


func _on_pool_dialog_custom_action(action: StringName):
	if action != &"contact_sheet":
		return
	if _pool_dialog:
		_pool_dialog.hide()
	var sk := _active_season
	if _pool_season_opt and _pool_season_opt.selected >= 0 and _pool_season_opt.selected < NpcMaker.SEASON_KEYS.size():
		sk = NpcMaker.SEASON_KEYS[_pool_season_opt.selected]
	var all_presets := CampfireExporter.list_preset_names()
	var chosen := PackedStringArray()
	for pn in all_presets:
		if sk == "all" or pn.find("_" + sk + "_") != -1 or pn.begins_with("guest_" + sk):
			chosen.append(pn)
	if chosen.is_empty():
		chosen = all_presets
	var out_abs := ProjectSettings.globalize_path("res://character_maker/exports/contact_sheet_%s.png" % sk)
	_set_file_status("正在渲染角色总览图（共 %d 个预设）..." % chosen.size())
	var saved_path := await render_contact_sheet(chosen, out_abs, 4)
	if saved_path != "":
		_set_file_status("总览图完成（%d 个）：exports/%s" % [chosen.size(), saved_path.get_file()])
	else:
		_set_file_status("渲染角色总览图失败。", true)


func _on_Save_pressed():
	var fname: String = $CanvasLayer/C/HB/LeftControl/M/V/File/FileName.text.strip_edges()
	if fname == "":
		_set_file_status("保存前请先输入预设名。", true)
		return
	_npc_edit.npc_save(fname, {"season": _active_season})
	var path := "res://character_maker/data/" + fname + ".npc"
	if FileAccess.file_exists(path):
		_refresh_presets(fname)
		_set_file_status("已保存预设（JSON v2）：" + fname + ".npc")
	else:
		_set_file_status("保存失败：" + fname + ".npc", true)


func _on_Load_pressed():
	var fname: String = $CanvasLayer/C/HB/LeftControl/M/V/File/FileName.text.strip_edges()
	_load_preset_by_name(fname)


func _on_preset_selected(idx: int):
	var picker := get_node_or_null("CanvasLayer/C/HB/LeftControl/M/V/CampfireRow/PresetPicker") as OptionButton
	if not picker or idx <= 0:
		return
	var pname: String = picker.get_item_text(idx)
	$CanvasLayer/C/HB/LeftControl/M/V/File/FileName.text = pname
	_load_preset_by_name(pname)


func _on_pose_selected(idx: int):
	if idx < 0 or idx >= POSE_KEYS.size():
		return
	_active_pose = POSE_KEYS[idx]
	_apply_pose(_active_pose)


func _on_campfire_shader_toggled(toggled_on: bool):
	_campfire_preview_enabled = toggled_on
	_apply_campfire_preview()


func _on_pixel_res_toggled(toggled_on: bool):
	_pixel_res_enabled = toggled_on
	_apply_pixel_resolution()


func _on_reset_view_pressed():
	_reset_camera()


func _on_to_campfire_pressed():
	if _npc_edit.npc_description.is_empty():
		_set_file_status("当前没有可导出的角色。", true)
		return
	var raw_name: String = $CanvasLayer/C/HB/LeftControl/M/V/File/FileName.text.strip_edges()
	var export_name: String = raw_name if raw_name != "" else (_npc_edit.npc_type + "_custom")
	var items := [{"name": export_name, "desc": _npc_edit.npc_description, "meta": {"season": _active_season}}]
	var res: Dictionary = CampfireExporter.export_batch(items, "", false, true, true, false, true, false)
	if res.get("ok", false):
		var entry: Dictionary = res["exported"][0]
		var glb_abs := str(entry.get("glb", ""))
		var portrait_abs := glb_abs.get_base_dir().path_join(export_name + "_portrait.png")
		var local_portrait := ProjectSettings.globalize_path("res://character_maker/exports/portraits/" + export_name + "_portrait.png")
		_set_file_status("Campfire OK: 已导出 " + export_name + " -> " + glb_abs.get_file())
		if DisplayServer.get_name() != "headless":
			call_deferred("_deferred_capture_single_portrait", portrait_abs, local_portrait, str(res.get("campfire_root", "")), entry)
	else:
		_set_file_status("导出失败：" + str(res.get("error", "")), true)


func _deferred_capture_single_portrait(portrait_abs: String, local_portrait: String, campfire_root: String, entry: Dictionary):
	var ok := await capture_portrait_png(portrait_abs, 128, true)
	if ok:
		DirAccess.make_dir_recursive_absolute(local_portrait.get_base_dir())
		DirAccess.copy_absolute(portrait_abs, local_portrait)
		CampfireExporter.update_export_manifest(campfire_root, [entry])


func _on_batch_all_pressed():
	var presets: PackedStringArray = CampfireExporter.list_preset_names()
	if presets.is_empty():
		_set_file_status("未找到可导出的 .npc 预设文件。", true)
		return
	var force_rebuild: bool = Input.is_key_pressed(KEY_SHIFT)
	var items := []
	for pname in presets:
		items.append({"name": pname, "npc": pname})
	var res: Dictionary = CampfireExporter.export_batch(items, "", false, true, true, false, true, not force_rebuild)
	if res.get("ok", false):
		var exp_arr: Array = res.get("exported", [])
		var skip_arr: Array = res.get("skipped", [])
		if not exp_arr.is_empty() and DisplayServer.get_name() != "headless":
			await _capture_portraits_for_batch(exp_arr, str(res.get("campfire_root", "")))
		_set_file_status("批量导出完成：新导出 %d 个，跳过缓存 %d 个（已更新清单）" % [exp_arr.size(), skip_arr.size()])
	else:
		_set_file_status("批量导出失败：" + str(res.get("error", "")), true)


func _capture_portraits_for_batch(exp_arr: Array, campfire_root: String):
	var saved_gender: String = _npc_edit.npc_type
	var saved_desc: Dictionary = _npc_edit.npc_description.duplicate(true)
	for entry in exp_arr:
		var cname := str(entry.get("name", ""))
		var glb_abs := str(entry.get("glb", ""))
		if cname == "" or glb_abs == "":
			continue
		var spec := CampfireExporter.load_npc_spec(cname)
		if spec.is_empty():
			continue
		var g := str(spec["base"].get("key", "male"))
		if _npc_edit.npc_type != g:
			_npc_edit.clear_npc()
			_npc_edit.npc_type = g
			_npc_edit._create_npc()
		_npc_edit._suppress_undo = true
		_npc_edit.apply_npc_description(spec)
		_npc_edit._suppress_undo = false
		var p_abs := glb_abs.get_base_dir().path_join(cname + "_portrait.png")
		await capture_portrait_png(p_abs, 128, true)
	if not saved_desc.is_empty():
		if _npc_edit.npc_type != saved_gender:
			_npc_edit.clear_npc()
			_npc_edit.npc_type = saved_gender
			_npc_edit._create_npc()
		_npc_edit._suppress_undo = true
		_npc_edit.apply_npc_description(saved_desc)
		_npc_edit._suppress_undo = false
	CampfireExporter.update_export_manifest(campfire_root, exp_arr)
