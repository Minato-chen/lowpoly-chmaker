extends Node3D

const MAX_UNDO_HISTORY := 32

var npc_type: String
var npc_description = {}
var npc_id

var locked_slots: Dictionary = {}
var show_role_parts: bool = true

var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _last_undo_tag: String = ""
var _last_undo_ms: int = 0
var _suppress_undo: bool = false

var male_instance = preload("res://character_maker/nodes/chmaker_male.tscn")
var female_instance = preload("res://character_maker/nodes/chmaker_female.tscn")


func _ready():
	NpcMaker.connect("set_color", Callable(self, "set_color"))
	NpcMaker.connect("set_accent_color", Callable(self, "set_accent_color"))
	NpcMaker.connect("set_roughness", Callable(self, "set_roughness"))
	NpcMaker.connect("set_metalness", Callable(self, "set_metalness"))
	NpcMaker.connect("next_item", Callable(self, "next_item"))
	NpcMaker.connect("select_item", Callable(self, "select_item"))
	NpcMaker.connect("remove_item", Callable(self, "remove_item"))

	NpcMaker.connect("direct_add_item", Callable(self, "direct_add_item"))
	NpcMaker.connect("direct_remove_item", Callable(self, "direct_remove_item"))

	NpcMaker.connect("npc_load", Callable(self, "npc_load"))
	NpcMaker.connect("npc_save", Callable(self, "npc_save"))


func _snapshot_state() -> Dictionary:
	return {
		"gender": npc_type,
		"desc": npc_description.duplicate(true),
	}


func _record_undo(tag: String = "", coalesce_ms: int = 0) -> void:
	if _suppress_undo or npc_description.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	if coalesce_ms > 0 and tag != "" and tag == _last_undo_tag and (now_ms - _last_undo_ms) < coalesce_ms:
		_last_undo_ms = now_ms
		return
	_undo_stack.append(_snapshot_state())
	if _undo_stack.size() > MAX_UNDO_HISTORY:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_last_undo_tag = tag
	_last_undo_ms = now_ms


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


func _restore_snapshot(snap: Dictionary) -> void:
	var target_gender: String = str(snap.get("gender", npc_type))
	var target_desc: Dictionary = snap.get("desc", {}).duplicate(true)
	_suppress_undo = true
	if target_gender != npc_type or npc_id == null:
		clear_npc()
		npc_type = target_gender
		_create_npc()
	apply_npc_description(target_desc)
	_suppress_undo = false


func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	_redo_stack.append(_snapshot_state())
	var prev: Dictionary = _undo_stack.pop_back()
	_last_undo_tag = ""
	_restore_snapshot(prev)
	return true


func redo() -> bool:
	if _redo_stack.is_empty():
		return false
	_undo_stack.append(_snapshot_state())
	var nxt: Dictionary = _redo_stack.pop_back()
	_last_undo_tag = ""
	_restore_snapshot(nxt)
	return true


func is_slot_locked(slot: String) -> bool:
	return bool(locked_slots.get(slot, false))


func set_slot_locked(slot: String, locked: bool) -> void:
	if locked:
		locked_slots[slot] = true
	else:
		locked_slots.erase(slot)


func unlock_all_slots() -> void:
	locked_slots.clear()


func clear_npc():
	npc_description.clear()
	for i in self.get_children():
		i.queue_free()


func create_npc(tt: String):
	if not npc_description.is_empty():
		_record_undo("gender")
	clear_npc()
	npc_type = tt
	locked_slots.clear()
	_create_npc()
	_suppress_undo = true
	randomize_npc()
	_suppress_undo = false


func _create_npc():
	if npc_type == "male":
		npc_id = male_instance.instantiate()
	elif npc_type == "female":
		npc_id = female_instance.instantiate()
	self.add_child(npc_id)


func randomize_npc(season: String = "all"):
	_record_undo("randomize")
	var fresh: Dictionary = build_random_npc_description(npc_type, season)
	if not locked_slots.is_empty():
		for slot in locked_slots.keys():
			if not bool(locked_slots[slot]):
				continue
			if npc_description.has(slot):
				fresh[slot] = npc_description[slot].duplicate(true)
			elif slot != "base":
				fresh.erase(slot)
		# Keep belt/jacket invariant clean when jacket is locked or newly rolled
		if fresh.has("jacket") and fresh.has("belt") and not is_slot_locked("belt"):
			if NpcMaker.is_belt_covered_jacket(str(fresh["jacket"].get("key", ""))):
				fresh.erase("belt")
	apply_npc_description(fresh)


func randomize_colors_only(season: String = "all"):
	if npc_description.is_empty():
		return
	_record_undo("recolor")
	var desc: Dictionary = npc_description.duplicate(true)
	var sk := season.to_lower()
	var style: String = NpcMaker.STYLES[randi() % NpcMaker.STYLES.size()]

	var avoid_bottom: Array = []
	var c_pants: Color = Color("2f3b47")
	if desc.has("pants"):
		if is_slot_locked("pants"):
			c_pants = Color(desc["pants"]["albedo"]) if desc["pants"]["albedo"] is String else desc["pants"]["albedo"]
		else:
			c_pants = NpcMaker.get_season_bottom_color(sk, avoid_bottom)
			desc["pants"]["albedo"] = c_pants
			desc["pants"]["accent"] = c_pants.darkened(0.28) if (0.299 * c_pants.r + 0.587 * c_pants.g + 0.114 * c_pants.b) > 0.35 else c_pants.lerp(Color(0.55, 0.50, 0.44), 0.28)

	var c_shirt: Color = Color("c8c0b4")
	if desc.has("shirt"):
		if is_slot_locked("shirt"):
			c_shirt = Color(desc["shirt"]["albedo"]) if desc["shirt"]["albedo"] is String else desc["shirt"]["albedo"]
		else:
			c_shirt = NpcMaker.get_season_main_color(sk, style, [c_pants])
			desc["shirt"]["albedo"] = c_shirt
			desc["shirt"]["accent"] = NpcMaker.derive_accent_color(c_shirt, sk)

	var c_jacket: Color = c_shirt
	if desc.has("jacket"):
		if is_slot_locked("jacket"):
			c_jacket = Color(desc["jacket"]["albedo"]) if desc["jacket"]["albedo"] is String else desc["jacket"]["albedo"]
		else:
			c_jacket = NpcMaker.get_season_main_color(sk, style, [c_pants, c_shirt])
			desc["jacket"]["albedo"] = c_jacket
			desc["jacket"]["accent"] = NpcMaker.derive_accent_color(c_jacket, sk)

	var top_ref: Array = [c_jacket, c_shirt] if desc.has("jacket") else [c_shirt, c_pants]
	for acc_slot in ["helmet", "back", "neck"]:
		if desc.has(acc_slot) and not is_slot_locked(acc_slot):
			var ca: Color = NpcMaker.get_season_accent_color(sk, top_ref)
			desc[acc_slot]["albedo"] = ca
			desc[acc_slot]["accent"] = NpcMaker.derive_accent_color(ca, sk)
			top_ref.append(ca)

	if desc.has("shoes") and not is_slot_locked("shoes"):
		var cs := Color(NpcMaker.SHOES_COLOR[randi() % NpcMaker.SHOES_COLOR.size()])
		desc["shoes"]["albedo"] = cs
		desc["shoes"]["accent"] = cs.lerp(Color(0.88, 0.85, 0.78), 0.55)

	if desc.has("belt") and not is_slot_locked("belt"):
		desc["belt"]["albedo"] = Color(NpcMaker.SHOES_COLOR[randi() % NpcMaker.SHOES_COLOR.size()])

	apply_npc_description(desc)


func build_random_npc_description(gender: String, season: String = "all", force_senior: bool = false) -> Dictionary:
	var desc := {}
	var sk := season.to_lower()
	var has_season_rule: bool = NpcMaker.SEASON_RULES.has(sk)
	var rule: Dictionary = NpcMaker.SEASON_RULES[sk] if has_season_rule else {}
	var style: String = NpcMaker.STYLES[randi() % NpcMaker.STYLES.size()]

	var cc: String = NpcMaker.get_skin_color()
	desc["base"] = {"key": gender, "albedo": cc, "roughness": 0.85, "metalness": 0.0}

	var t2: String = NpcMaker.pick_random_part(gender, "eyes")
	desc["eyes"] = {"key": t2, "albedo": NpcMaker.get_eyes_color(), "roughness": 0.45, "metalness": 0.0}

	var t3: String = NpcMaker.pick_random_part(gender, "mouth")
	desc["mouth"] = {"key": t3, "albedo": NpcMaker.get_mouth_color(), "roughness": 0.65 + (0.15 * randf()), "metalness": 0.0}

	# Choose hair first so mature/senior hairs naturally coordinate with silver/gray brow & beard color
	var has_hair: bool = true if force_senior else ((randf() > 0.2) if gender == "male" else (randf() > 0.08))
	var t5: String = ""
	if has_hair:
		if force_senior:
			var s_hairs: Array = NpcMaker.get_senior_hair_parts(gender)
			t5 = str(s_hairs[randi() % s_hairs.size()]) if not s_hairs.is_empty() else NpcMaker.pick_random_part(gender, "hair")
		else:
			t5 = NpcMaker.pick_random_part(gender, "hair")
	var c4: String = ""
	if force_senior and randf() < 0.90:
		c4 = str(NpcMaker.SENIOR_HAIR_COLORS[randi() % NpcMaker.SENIOR_HAIR_COLORS.size()])
	else:
		c4 = NpcMaker.get_hair_color_for_hair(t5) if t5 != "" else NpcMaker.get_hair_color()
	var r4: float = 0.72 + (0.15 * randf())

	var t4: String = NpcMaker.pick_random_part(gender, "browns")
	desc["browns"] = {"key": t4, "albedo": c4, "roughness": r4, "metalness": 0.0}
	if has_hair and t5 != "":
		desc["hair"] = {"key": t5, "albedo": c4, "roughness": r4, "metalness": 0.0}

	if gender == "male" and NpcMaker.BODY_PARTS[gender].has("facial"):
		if randf() > (0.28 if force_senior else 0.4):
			var tf: String = NpcMaker.pick_random_part(gender, "facial")
			desc["facial"] = {"key": tf, "albedo": c4, "roughness": 0.72 + (0.15 * randf()), "metalness": 0.0}

	var glasses_chance: float = float(rule.get("glasses_chance", 0.30)) if has_season_rule else 0.30
	if force_senior:
		glasses_chance = maxf(glasses_chance, 0.55)
	if randf() < glasses_chance and NpcMaker.get_randomizable_parts(gender, "glasses").size() > 0:
		var t6: String = NpcMaker.pick_random_part_for_season(gender, "glasses", sk)
		var c6 := Color(0.18 + 0.35 * randf(), 0.16 + 0.30 * randf(), 0.16 + 0.30 * randf())
		desc["glasses"] = {"key": t6, "albedo": c6, "roughness": 0.35 + (0.25 * randf()), "metalness": 0.15 * randf()}

	# 60-30-10 color harmony: grounded neutral pants -> contrasting shirt -> contrasting jacket -> accent gear
	var t12: String = NpcMaker.pick_random_part_for_season(gender, "pants", sk)
	var c_pants: Color = NpcMaker.get_season_bottom_color(sk)
	var pants_luma: float = 0.299 * c_pants.r + 0.587 * c_pants.g + 0.114 * c_pants.b
	desc["pants"] = {
		"key": t12,
		"albedo": c_pants,
		"accent": c_pants.darkened(0.28) if pants_luma > 0.35 else c_pants.lerp(Color(0.55, 0.50, 0.44), 0.28),
		"roughness": 0.85 + (0.10 * randf()),
		"metalness": 0.0,
	}

	var t7: String = NpcMaker.pick_random_part_for_season(gender, "shoes", sk)
	var c7 := Color(NpcMaker.SHOES_COLOR[randi() % NpcMaker.SHOES_COLOR.size()])
	desc["shoes"] = {
		"key": t7,
		"albedo": c7,
		"accent": c7.lerp(Color(0.88, 0.85, 0.78), 0.50),
		"roughness": 0.68 + (0.14 * randf()),
		"metalness": 0.0,
	}

	var selected_jacket: String = ""
	var c_jacket: Color = c_pants
	var default_j_chance: float = 0.7 if gender == "male" else 0.5
	var jacket_chance: float = float(rule.get("jacket_chance", default_j_chance)) if has_season_rule else default_j_chance
	var has_jacket: bool = randf() < jacket_chance

	var t11: String = NpcMaker.pick_random_shirt_for_season_and_jacket(gender, "", sk)
	if has_jacket:
		selected_jacket = NpcMaker.pick_random_part_for_season(gender, "jacket", sk)
		t11 = NpcMaker.pick_random_shirt_for_season_and_jacket(gender, selected_jacket, sk)

	var c_shirt: Color = NpcMaker.get_season_main_color(sk, style, [c_pants])
	desc["shirt"] = {
		"key": t11,
		"albedo": c_shirt,
		"accent": NpcMaker.derive_accent_color(c_shirt, sk),
		"roughness": 0.85 + (0.10 * randf()),
		"metalness": 0.0,
	}

	if has_jacket and selected_jacket != "":
		c_jacket = NpcMaker.get_season_main_color(sk, style, [c_pants, c_shirt])
		desc["jacket"] = {
			"key": selected_jacket,
			"albedo": c_jacket,
			"accent": NpcMaker.derive_accent_color(c_jacket, sk),
			"roughness": 0.85 + (0.10 * randf()),
			"metalness": 0.0,
		}

	var belt_chance: float = float(rule.get("belt_chance", 0.60)) if has_season_rule else 0.60
	var belt_allowed: bool = selected_jacket == "" or not NpcMaker.is_belt_covered_jacket(selected_jacket)
	if belt_allowed and randf() < belt_chance:
		var t8: String = NpcMaker.pick_random_part_for_season(gender, "belt", sk)
		var c8 := Color(NpcMaker.SHOES_COLOR[randi() % NpcMaker.SHOES_COLOR.size()])
		desc["belt"] = {"key": t8, "albedo": c8, "roughness": 0.68 + (0.14 * randf()), "metalness": 0.0}

	var top_avoid: Array = [c_jacket, c_shirt] if has_jacket else [c_shirt, c_pants]

	var helmet_chance: float = float(rule.get("helmet_chance", 0.28)) if has_season_rule else 0.28
	if randf() < helmet_chance and NpcMaker.get_randomizable_parts_for_season(gender, "helmet", sk).size() > 0:
		var th: String = NpcMaker.pick_random_part_for_season(gender, "helmet", sk)
		var ch: Color = NpcMaker.get_season_accent_color(sk, top_avoid)
		desc["helmet"] = {
			"key": th,
			"albedo": ch,
			"accent": NpcMaker.derive_accent_color(ch, sk),
			"roughness": 0.85 + (0.10 * randf()),
			"metalness": 0.0,
		}

	# Back accessory (hiking pack / daypack / bedroll / messenger)
	var back_chance: float = float(rule.get("back_chance", 0.36)) if has_season_rule else 0.36
	if randf() < back_chance and NpcMaker.get_randomizable_parts_for_season(gender, "back", sk).size() > 0:
		var tb: String = NpcMaker.pick_random_part_for_season(gender, "back", sk)
		var cb: Color = NpcMaker.get_season_accent_color(sk, top_avoid)
		desc["back"] = {
			"key": tb,
			"albedo": cb,
			"accent": NpcMaker.derive_accent_color(cb, sk),
			"roughness": 0.84 + (0.10 * randf()),
			"metalness": 0.0,
		}
		top_avoid.append(cb)

	# Neck accessory: when a back strap is already worn, restrict random neck picks to high-collar bandana so hanging chest accessories never intersect backpack/crossbody straps.
	var neck_chance: float = float(rule.get("neck_chance", 0.30)) if has_season_rule else 0.30
	var neck_pool: Array = NpcMaker.get_randomizable_parts_for_season(gender, "neck", sk)
	if desc.has("back"):
		var safe_necks: Array = []
		for nk in neck_pool:
			if str(nk).contains("_neck_2_bandana"):
				safe_necks.append(nk)
		neck_pool = safe_necks
	if randf() < neck_chance and neck_pool.size() > 0:
		var tn: String = str(neck_pool[randi() % neck_pool.size()])
		var cn: Color = NpcMaker.get_season_accent_color(sk, top_avoid)
		desc["neck"] = {
			"key": tn,
			"albedo": cn,
			"accent": NpcMaker.derive_accent_color(cn, sk),
			"roughness": 0.82 + (0.10 * randf()),
			"metalness": 0.0,
		}

	return desc


func _apply_slot_to_body(entry: Dictionary) -> void:
	npc_id.set_part(
		entry["key"],
		entry["albedo"],
		float(entry.get("roughness", 0.85)),
		float(entry.get("metalness", 0.0)),
		entry.get("accent", null)
	)


func apply_npc_description(desc: Dictionary):
	if npc_id and npc_id.has_method("reset_parts"):
		npc_id.reset_parts()
	npc_description = desc.duplicate(true)
	if npc_description.has("base"):
		var base_e: Dictionary = npc_description["base"]
		npc_id.set_part(npc_type, base_e["albedo"], float(base_e.get("roughness", 0.85)), float(base_e.get("metalness", 0.0)))
	for slot in npc_description.keys():
		if slot == "base":
			continue
		var entry = npc_description[slot]
		if typeof(entry) == TYPE_DICTIONARY and entry.has("key"):
			entry["key"] = NpcMaker.resolve_part_key(str(entry["key"]))
			_apply_slot_to_body(entry)
	if randf() > 0.3:
		npc_id.set_animation(npc_type, "standing")
	else:
		npc_id.set_animation(npc_type, "working")
	_emit_updated()


static func _appearance_sig(cand: Dictionary) -> String:
	return "%s|%s|%s|%s|%s|%s" % [
		cand.get("hair", {}).get("key", ""),
		cand.get("shirt", {}).get("key", ""),
		cand.get("jacket", {}).get("key", ""),
		cand.get("pants", {}).get("key", ""),
		cand.get("back", {}).get("key", ""),
		cand.get("neck", {}).get("key", ""),
	]


func generate_seasonal_presets(season: String, count_per_gender: int = 4, senior_ratio: float = 0.20, append_mode: bool = false) -> PackedStringArray:
	var sk := season.to_lower()
	var seasons_to_gen: Array = ["spring", "summer", "autumn", "winter"] if (sk == "" or sk == "all") else [sk]
	var saved := PackedStringArray()
	var seen_sig := {}

	# Cross-file deduplication against existing guest presets when appending
	if append_mode:
		for existing_name in CampfireExporter.list_preset_names():
			if existing_name.begins_with("guest_"):
				var ex_spec: Dictionary = CampfireExporter.load_npc_spec(existing_name)
				if not ex_spec.is_empty():
					seen_sig[_appearance_sig(ex_spec)] = true

	for sname in seasons_to_gen:
		for g in ["male", "female"]:
			var g_short := "m" if g == "male" else "f"
			var prefix := "guest_%s_%s_" % [sname, g_short]
			var start_idx := 1
			if append_mode:
				for existing_name in CampfireExporter.list_preset_names():
					if existing_name.begins_with(prefix):
						var tail := existing_name.trim_prefix(prefix)
						if tail.is_valid_int():
							start_idx = maxi(start_idx, int(tail) + 1)

			var senior_quota := int(round(float(count_per_gender) * clampf(senior_ratio, 0.0, 1.0)))
			for offset in range(count_per_gender):
				var idx := start_idx + offset
				var want_senior: bool = (offset < senior_quota)
				var chosen: Dictionary = {}
				for _attempt in range(28):
					var cand: Dictionary = build_random_npc_description(g, sname, want_senior)
					var sig := _appearance_sig(cand)
					chosen = cand
					if not seen_sig.has(sig):
						seen_sig[sig] = true
						break
				var pname := "%s%02d" % [prefix, idx]
				var fpath := "res://character_maker/data/" + pname + ".npc"
				var meta := {
					"season": sname,
					"generated": true,
					"age_group": "senior" if want_senior else "adult",
				}
				var json_txt := CampfireExporter.encode_npc_json_text(chosen, meta)
				var ff := FileAccess.open(fpath, FileAccess.WRITE)
				if ff:
					ff.store_string(json_txt)
					ff.close()
					saved.append(pname)
	return saved


func npc_load(fname: String):
	var ss = "res://character_maker/data/" + fname + ".npc"
	var loaded: Dictionary = CampfireExporter.load_npc_spec(ss)
	if loaded.is_empty():
		return
	if not npc_description.is_empty():
		_record_undo("load")
	clear_npc()
	npc_description = loaded
	npc_type = str(npc_description["base"]["key"])
	if npc_description.has("bodysuit"):
		var bs_spec: Dictionary = npc_description["bodysuit"]
		npc_description.erase("bodysuit")
		if not npc_description.has("shirt"):
			npc_description["shirt"] = {
				"key": "female_shirt_8_crewtee",
				"albedo": bs_spec.get("albedo", Color("c8c0b4")),
				"roughness": bs_spec.get("roughness", 0.88),
				"metalness": bs_spec.get("metalness", 0.0),
			}
		if not npc_description.has("pants"):
			npc_description["pants"] = {
				"key": "female_pants_6_jeans",
				"albedo": Color("2f3b47"),
				"roughness": 0.90,
				"metalness": 0.0,
			}
	_create_npc()
	_suppress_undo = true
	apply_npc_description(npc_description)
	_suppress_undo = false


func npc_save(fname: String, meta: Dictionary = {}):
	var ss = "res://character_maker/data/" + fname + ".npc"
	var json_txt := CampfireExporter.encode_npc_json_text(npc_description, meta)
	var ff = FileAccess.open(ss, FileAccess.WRITE)
	if ff:
		ff.store_string(json_txt)
		ff.close()


func _emit_updated():
	NpcMaker.emit_signal("npc_updated", npc_description, npc_type)


func _default_slot_spec(item_type: String, part_key: String) -> Dictionary:
	match item_type:
		"hair", "browns", "facial":
			var hair_col = npc_description.get("hair", {}).get("albedo", NpcMaker.get_hair_color())
			return {"key": part_key, "albedo": hair_col, "roughness": 0.78, "metalness": 0.0}
		"helmet":
			return {"key": part_key, "albedo": Color("8a7b5d"), "roughness": 0.88, "metalness": 0.0}
		"glasses":
			return {"key": part_key, "albedo": Color(0.24, 0.26, 0.30), "roughness": 0.35, "metalness": 0.2}
		"shoes":
			return {"key": part_key, "albedo": Color("423124"), "roughness": 0.78, "metalness": 0.0}
		"belt":
			return {"key": part_key, "albedo": Color("4a3520"), "roughness": 0.50, "metalness": 0.0}
		"jacket":
			return {"key": part_key, "albedo": Color("4f6457"), "roughness": 0.88, "metalness": 0.0}
		"pants":
			return {"key": part_key, "albedo": Color("2f3b47"), "roughness": 0.90, "metalness": 0.0}
		"shirt":
			return {"key": part_key, "albedo": Color("c8c0b4"), "roughness": 0.88, "metalness": 0.0}
		"back":
			return {"key": part_key, "albedo": Color("5f6d52"), "roughness": 0.85, "metalness": 0.0}
		"neck":
			return {"key": part_key, "albedo": Color("a64236"), "roughness": 0.84, "metalness": 0.0}
		_:
			return {"key": part_key, "albedo": Color("888888"), "roughness": 0.85, "metalness": 0.0}


func _erase_slot_quiet(item_type: String):
	if npc_description.has(item_type):
		npc_id.hide_part(npc_description[item_type].key)
		npc_description.erase(item_type)


func set_color(item_type: String, new_color: Color):
	if npc_description.has(item_type):
		_record_undo("color:" + item_type, 450)
		npc_description[item_type].albedo = new_color
		_apply_slot_to_body(npc_description[item_type])
		_emit_updated()


func set_accent_color(item_type: String, new_color: Color):
	if npc_description.has(item_type):
		_record_undo("accent:" + item_type, 450)
		npc_description[item_type]["accent"] = new_color
		_apply_slot_to_body(npc_description[item_type])
		_emit_updated()


func set_roughness(item_type: String, new_roughness: float):
	if npc_description.has(item_type):
		_record_undo("rough:" + item_type, 450)
		npc_description[item_type].roughness = new_roughness
		_apply_slot_to_body(npc_description[item_type])
		_emit_updated()


func set_metalness(item_type: String, new_metalness: float):
	if npc_description.has(item_type):
		_record_undo("metal:" + item_type, 450)
		npc_description[item_type].metalness = new_metalness
		_apply_slot_to_body(npc_description[item_type])
		_emit_updated()


func get_filtered_parts(item_type: String) -> Array:
	if not NpcMaker.BODY_PARTS.has(npc_type) or not NpcMaker.BODY_PARTS[npc_type].has(item_type):
		return []
	var all_parts: Array = NpcMaker.BODY_PARTS[npc_type][item_type]
	if show_role_parts:
		return all_parts
	var filtered: Array = []
	for p in all_parts:
		if str(p).find("role_") == -1:
			filtered.append(p)
	return filtered if not filtered.is_empty() else all_parts


func select_item(item_type: String, part_key: String):
	if part_key == "":
		remove_item(item_type)
		return
	if not NpcMaker.BODY_PARTS.has(npc_type) or not NpcMaker.BODY_PARTS[npc_type].has(item_type):
		return
	var all_parts: Array = NpcMaker.BODY_PARTS[npc_type][item_type]
	if not all_parts.has(part_key):
		return
	_record_undo("part:" + item_type)
	if item_type == "belt" and npc_description.has("jacket"):
		if NpcMaker.is_belt_covered_jacket(String(npc_description["jacket"].key)):
			_erase_slot_quiet("jacket")
	if item_type == "jacket" and NpcMaker.is_belt_covered_jacket(part_key):
		_erase_slot_quiet("belt")
	if npc_description.has(item_type):
		var old_key: String = str(npc_description[item_type].key)
		if old_key != part_key:
			npc_id.hide_part(old_key)
		npc_description[item_type].key = part_key
	else:
		npc_description[item_type] = _default_slot_spec(item_type, part_key)
	_apply_slot_to_body(npc_description[item_type])
	_emit_updated()


func next_item(item_type: String, displacement: int):
	var parts: Array = get_filtered_parts(item_type)
	if parts.is_empty():
		return
	if npc_description.has(item_type):
		var cur_key: String = str(npc_description[item_type].key)
		var actual_pos: int = parts.find(cur_key)
		var new_position: int = 0 if actual_pos < 0 else actual_pos + displacement
		if new_position < 0:
			new_position = parts.size() - 1
		if new_position >= parts.size():
			new_position = 0
		select_item(item_type, str(parts[new_position]))
	else:
		select_item(item_type, str(parts[0]))


func remove_item(item_type):
	if npc_description.has(item_type):
		_record_undo("remove:" + str(item_type))
		_erase_slot_quiet(item_type)
		_emit_updated()


func direct_add_item(item_type: String, item_number: int, cc, rr: float, mm: float):
	if not NpcMaker.BODY_PARTS.has(npc_type) or not NpcMaker.BODY_PARTS[npc_type].has(item_type):
		return
	var parts: Array = NpcMaker.BODY_PARTS[npc_type][item_type]
	if item_number < 0 or item_number >= parts.size():
		return
	var col: Color = Color(cc) if cc is String else cc
	var part_key: String = parts[item_number]
	if not npc_description.has(part_key):
		npc_description[part_key] = {"key": part_key, "albedo": col, "roughness": rr, "metalness": mm}
		npc_id.set_part(part_key, col, rr, mm)


func direct_remove_item(item_type: String, item_number: int):
	if not NpcMaker.BODY_PARTS.has(npc_type) or not NpcMaker.BODY_PARTS[npc_type].has(item_type):
		return
	var parts: Array = NpcMaker.BODY_PARTS[npc_type][item_type]
	if item_number < 0 or item_number >= parts.size():
		return
	var part_key: String = parts[item_number]
	if npc_description.has(part_key):
		npc_id.hide_part(part_key)
		npc_description.erase(part_key)
