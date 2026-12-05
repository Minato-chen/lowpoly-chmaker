extends Node3D

var npc_type: String
var npc_description = {}
var npc_id

var male_instance = preload("res://character_maker/nodes/chmaker_male.tscn")
var female_instance = preload("res://character_maker/nodes/chmaker_female.tscn")



func _ready():
	NpcMaker.connect("set_color", Callable(self, "set_color"))
	NpcMaker.connect("set_roughness", Callable(self, "set_roughness"))
	NpcMaker.connect("set_metalness", Callable(self, "set_metalness"))
	NpcMaker.connect("next_item", Callable(self, "next_item"))
	NpcMaker.connect("remove_item", Callable(self, "remove_item"))

	NpcMaker.connect("direct_add_item", Callable(self, "direct_add_item"))
	NpcMaker.connect("direct_remove_item", Callable(self, "direct_remove_item"))

	NpcMaker.connect("npc_load", Callable(self, "npc_load"))
	NpcMaker.connect("npc_save", Callable(self, "npc_save"))



func clear_npc():
	npc_description.clear()
	for i in self.get_children():
		i.queue_free()


func create_npc(tt: String):
	clear_npc()
	npc_type = tt
	_create_npc()
	randomize_npc()


func _create_npc():
	if npc_type == "male":
		npc_id = male_instance.instantiate()
	elif npc_type == "female":
		npc_id = female_instance.instantiate()
	self.add_child(npc_id)


func randomize_npc(season: String = "all"):
	var desc: Dictionary = build_random_npc_description(npc_type, season)
	apply_npc_description(desc)


func build_random_npc_description(gender: String, season: String = "all") -> Dictionary:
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
	var has_hair: bool = (randf() > 0.2) if gender == "male" else (randf() > 0.08)
	var t5: String = NpcMaker.pick_random_part(gender, "hair") if has_hair else ""
	var c4: String = NpcMaker.get_hair_color_for_hair(t5) if t5 != "" else NpcMaker.get_hair_color()
	var r4: float = 0.72 + (0.15 * randf())

	var t4: String = NpcMaker.pick_random_part(gender, "browns")
	desc["browns"] = {"key": t4, "albedo": c4, "roughness": r4, "metalness": 0.0}
	if has_hair and t5 != "":
		desc["hair"] = {"key": t5, "albedo": c4, "roughness": r4, "metalness": 0.0}

	if gender == "male" and NpcMaker.BODY_PARTS[gender].has("facial"):
		if randf() > 0.4:
			var tf: String = NpcMaker.pick_random_part(gender, "facial")
			desc["facial"] = {"key": tf, "albedo": c4, "roughness": 0.72 + (0.15 * randf()), "metalness": 0.0}

	var glasses_chance: float = float(rule.get("glasses_chance", 0.30)) if has_season_rule else 0.30
	if randf() < glasses_chance and NpcMaker.get_randomizable_parts(gender, "glasses").size() > 0:
		var t6: String = NpcMaker.pick_random_part_for_season(gender, "glasses", sk)
		var c6 := Color(0.18 + 0.35 * randf(), 0.16 + 0.30 * randf(), 0.16 + 0.30 * randf())
		desc["glasses"] = {"key": t6, "albedo": c6, "roughness": 0.35 + (0.25 * randf()), "metalness": 0.15 * randf()}

	var helmet_chance: float = float(rule.get("helmet_chance", 0.28)) if has_season_rule else 0.28
	if randf() < helmet_chance and NpcMaker.get_randomizable_parts_for_season(gender, "helmet", sk).size() > 0:
		var th: String = NpcMaker.pick_random_part_for_season(gender, "helmet", sk)
		var ch: Color = NpcMaker.get_season_color(sk, style)
		desc["helmet"] = {"key": th, "albedo": ch, "roughness": 0.85 + (0.10 * randf()), "metalness": 0.0}

	var t7: String = NpcMaker.pick_random_part_for_season(gender, "shoes", sk)
	var c7 := Color(NpcMaker.SHOES_COLOR[randi() % NpcMaker.SHOES_COLOR.size()])
	desc["shoes"] = {"key": t7, "albedo": c7, "roughness": 0.68 + (0.14 * randf()), "metalness": 0.0}

	var selected_jacket: String = ""
	var default_j_chance: float = 0.7 if gender == "male" else 0.5
	var jacket_chance: float = float(rule.get("jacket_chance", default_j_chance)) if has_season_rule else default_j_chance
	if randf() < jacket_chance:
		var t15: String = NpcMaker.pick_random_part_for_season(gender, "jacket", sk)
		selected_jacket = t15
		desc["jacket"] = {"key": t15, "albedo": NpcMaker.get_season_color(sk, style), "roughness": 0.85 + (0.10 * randf()), "metalness": 0.0}

	var belt_chance: float = float(rule.get("belt_chance", 0.60)) if has_season_rule else 0.60
	var belt_allowed: bool = selected_jacket == "" or not NpcMaker.is_belt_covered_jacket(selected_jacket)
	if belt_allowed and randf() < belt_chance:
		var t8: String = NpcMaker.pick_random_part_for_season(gender, "belt", sk)
		var c8 := Color(NpcMaker.SHOES_COLOR[randi() % NpcMaker.SHOES_COLOR.size()])
		desc["belt"] = {"key": t8, "albedo": c8, "roughness": 0.68 + (0.14 * randf()), "metalness": 0.0}

	var t11: String = NpcMaker.pick_random_shirt_for_season_and_jacket(gender, selected_jacket, sk)
	var t12: String = NpcMaker.pick_random_part_for_season(gender, "pants", sk)
	desc["shirt"] = {"key": t11, "albedo": NpcMaker.get_season_color(sk, style), "roughness": 0.85 + (0.10 * randf()), "metalness": 0.0}
	desc["pants"] = {"key": t12, "albedo": NpcMaker.get_season_color(sk, style), "roughness": 0.85 + (0.10 * randf()), "metalness": 0.0}

	# Back accessory (hiking pack / daypack / bedroll / messenger)
	var back_chance: float = float(rule.get("back_chance", 0.36)) if has_season_rule else 0.36
	if randf() < back_chance and NpcMaker.get_randomizable_parts_for_season(gender, "back", sk).size() > 0:
		var tb: String = NpcMaker.pick_random_part_for_season(gender, "back", sk)
		desc["back"] = {"key": tb, "albedo": NpcMaker.get_season_color(sk, style), "roughness": 0.84 + (0.10 * randf()), "metalness": 0.0}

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
		desc["neck"] = {"key": tn, "albedo": NpcMaker.get_season_color(sk, style), "roughness": 0.82 + (0.10 * randf()), "metalness": 0.0}

	return desc


func apply_npc_description(desc: Dictionary):
	if npc_id and npc_id.has_method("reset_parts"):
		npc_id.reset_parts()
	npc_description = desc.duplicate(true)
	if npc_description.has("base"):
		npc_id.set_part(npc_type, npc_description["base"]["albedo"], npc_description["base"]["roughness"], npc_description["base"]["metalness"])
	for slot in npc_description.keys():
		if slot == "base":
			continue
		var entry = npc_description[slot]
		if typeof(entry) == TYPE_DICTIONARY and entry.has("key"):
			entry["key"] = NpcMaker.resolve_part_key(str(entry["key"]))
			npc_id.set_part(entry["key"], entry["albedo"], entry["roughness"], entry["metalness"])
	if randf() > 0.3:
		npc_id.set_animation(npc_type, "standing")
	else:
		npc_id.set_animation(npc_type, "working")
	_emit_updated()


func generate_seasonal_presets(season: String, count_per_gender: int = 4) -> PackedStringArray:
	var sk := season.to_lower()
	var seasons_to_gen: Array = ["spring", "summer", "autumn", "winter"] if (sk == "" or sk == "all") else [sk]
	var saved := PackedStringArray()
	var seen_sig := {}
	for sname in seasons_to_gen:
		for g in ["male", "female"]:
			var g_short := "m" if g == "male" else "f"
			for idx in range(1, count_per_gender + 1):
				var chosen: Dictionary = {}
				for _attempt in range(24):
					var cand: Dictionary = build_random_npc_description(g, sname)
					var sig := "%s|%s|%s|%s|%s|%s" % [
						cand.get("hair", {}).get("key", ""),
						cand.get("shirt", {}).get("key", ""),
						cand.get("jacket", {}).get("key", ""),
						cand.get("pants", {}).get("key", ""),
						cand.get("back", {}).get("key", ""),
						cand.get("neck", {}).get("key", ""),
					]
					chosen = cand
					if not seen_sig.has(sig):
						seen_sig[sig] = true
						break
				var pname := "guest_%s_%s_%02d" % [sname, g_short, idx]
				var fpath := "res://character_maker/data/" + pname + ".npc"
				var ff := FileAccess.open(fpath, FileAccess.WRITE)
				if ff:
					ff.store_var(chosen)
					ff.close()
					saved.append(pname)
	return saved






func npc_load(fname: String):
	var ss = "res://character_maker/data/" + fname + ".npc"
	if FileAccess.file_exists(ss):
		var ff = FileAccess.open(ss, FileAccess.READ)
		if ff:
			clear_npc()
			npc_description = ff.get_var()
			npc_type = npc_description.base.key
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
			npc_id.set_part(npc_type, npc_description.base.albedo, npc_description.base.roughness, npc_description.base.metalness)
			for i in npc_description:
				if i != "base":
					npc_description[i].key = NpcMaker.resolve_part_key(str(npc_description[i].key))
					npc_id.set_part(npc_description[i].key, npc_description[i].albedo, npc_description[i].roughness, npc_description[i].metalness)
			ff.close()

			if randf()>0.3:
				npc_id.set_animation(npc_type, "standing")
			else:
				npc_id.set_animation(npc_type, "working")
			_emit_updated()

#		npc_id.set_animation(npc_type, animation_set)

#	npc_id.set_animation(NpcMaker.BODY_PARTS[npc_type].animation_standing[randi()%NpcMaker.BODY_PARTS[npc_type].animation_standing.size()] )


func npc_save(fname: String):
	var ss = "res://character_maker/data/" + fname + ".npc"
	var ff = FileAccess.open(ss, FileAccess.WRITE)
	if ff:
		ff.store_var(npc_description)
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
		npc_description[item_type].albedo = new_color
		npc_id.set_part(npc_description[item_type].key, npc_description[item_type].albedo, npc_description[item_type].roughness, npc_description[item_type].metalness)
		_emit_updated()


func set_roughness(item_type: String, new_roughness: float):
	if npc_description.has(item_type):
		npc_description[item_type].roughness = new_roughness
		npc_id.set_part(npc_description[item_type].key, npc_description[item_type].albedo, npc_description[item_type].roughness, npc_description[item_type].metalness)
		_emit_updated()


func set_metalness(item_type: String, new_metalness: float):
	if npc_description.has(item_type):
		npc_description[item_type].metalness = new_metalness
		npc_id.set_part(npc_description[item_type].key, npc_description[item_type].albedo, npc_description[item_type].roughness, npc_description[item_type].metalness)
		_emit_updated()


func next_item(item_type: String, displacement: int):
	if not NpcMaker.BODY_PARTS.has(npc_type) or not NpcMaker.BODY_PARTS[npc_type].has(item_type):
		return
	var parts: Array = NpcMaker.BODY_PARTS[npc_type][item_type]
	if parts.is_empty():
		return
	if item_type == "belt" and npc_description.has("jacket"):
		if NpcMaker.is_belt_covered_jacket(String(npc_description["jacket"].key)):
			_erase_slot_quiet("jacket")

	if npc_description.has(item_type):
		var item_to_delete: String = npc_description[item_type].key
		var actual_pos: int = parts.find(item_to_delete)
		var new_position: int = 0 if actual_pos < 0 else actual_pos + displacement
		if new_position < 0:
			new_position = parts.size() - 1
		if new_position >= parts.size():
			new_position = 0
		var item_to_add: String = parts[new_position]

		if item_type == "jacket" and NpcMaker.is_belt_covered_jacket(item_to_add):
			_erase_slot_quiet("belt")

		npc_id.hide_part(item_to_delete)

		npc_description[item_type].key = item_to_add
		npc_id.set_part(item_to_add, npc_description[item_type].albedo, npc_description[item_type].roughness, npc_description[item_type].metalness)
	else:
		var first_item: String = String(parts[0])
		if item_type == "jacket" and NpcMaker.is_belt_covered_jacket(first_item):
			_erase_slot_quiet("belt")
		npc_description[item_type] = _default_slot_spec(item_type, first_item)
		npc_id.set_part(npc_description[item_type].key, npc_description[item_type].albedo, npc_description[item_type].roughness, npc_description[item_type].metalness)
	_emit_updated()


func remove_item(item_type):
	if npc_description.has(item_type):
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

