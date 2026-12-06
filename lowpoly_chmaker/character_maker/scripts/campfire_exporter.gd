extends RefCounted
class_name CampfireExporter

const SETTINGS_PATH := "user://chmaker_settings.cfg"
const DEFAULT_MAC_BLENDER := "/Applications/Blender.app/Contents/MacOS/Blender"
const BONEMAP_SHARED_REL := "assets/models/chmaker_humanoid_bonemap.tres"
const BONEMAP_FALLBACK_REL := "assets/models/test_female/female_bonemap.tres"
const ANIM_LIBRARY_RES := "res://assets/animations/ual1_humanoid_library.res"
const NPC_ACTOR_SCRIPT_RES := "res://scripts/characters/camp_npc_actor.gd"


const NPC_MAKER_SCRIPT := preload("res://character_maker/scripts/npc_maker.gd")


static func load_settings() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return {"blender_bin": "", "export_root": ""}
	return {
		"blender_bin": str(cfg.get_value("paths", "blender_bin", "")).strip_edges(),
		"export_root": str(cfg.get_value("paths", "export_root", "")).strip_edges(),
	}


static func save_settings(blender_bin: String, export_root: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("paths", "blender_bin", blender_bin.strip_edges())
	cfg.set_value("paths", "export_root", export_root.strip_edges())
	return cfg.save(SETTINGS_PATH) == OK


static func resolve_blender_bin(explicit_bin: String = "") -> String:
	if explicit_bin.strip_edges() != "":
		return explicit_bin.strip_edges()
	var saved_bin: String = str(load_settings().get("blender_bin", ""))
	if saved_bin != "":
		return saved_bin
	var env_bin := OS.get_environment("CHMAKER_BLENDER_BIN").strip_edges()
	if env_bin != "":
		return env_bin
	if OS.get_name() == "macOS" and FileAccess.file_exists(DEFAULT_MAC_BLENDER):
		return DEFAULT_MAC_BLENDER
	return "blender"


static func resolve_campfire_root(explicit_root: String = "") -> String:
	if explicit_root.strip_edges() != "":
		return explicit_root.strip_edges().rstrip("/")
	var saved_root: String = str(load_settings().get("export_root", ""))
	if saved_root != "":
		return saved_root.rstrip("/")
	var env_root := OS.get_environment("CHMAKER_EXPORT_ROOT").strip_edges()
	if env_root != "":
		return env_root.rstrip("/")
	var repo_parent := ProjectSettings.globalize_path("res://").rstrip("/").get_base_dir().get_base_dir()
	var sibling := repo_parent.path_join("3D-Pixel-Campfire")
	if FileAccess.file_exists(sibling.path_join("project.godot")):
		return sibling
	return ProjectSettings.globalize_path("res://character_maker/exports/campfire_out").rstrip("/")


static func delete_preset(fname: String) -> bool:
	var clean := fname.strip_edges().trim_suffix(".npc")
	if clean == "" or clean.contains("/") or clean.contains("\\") or clean.contains(".."):
		return false
	var path := "res://character_maker/data/" + clean + ".npc"
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


static func list_preset_names() -> PackedStringArray:
	var names := PackedStringArray()
	var dir := DirAccess.open("res://character_maker/data")
	if not dir:
		return names
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".npc"):
			names.append(fname.trim_suffix(".npc"))
		fname = dir.get_next()
	dir.list_dir_end()
	names.sort()
	return names


static func _decode_color_val(v: Variant) -> Variant:
	if v is Color:
		return v
	if v is String:
		return Color(v)
	if v is Array and v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3]) if v.size() >= 4 else 1.0)
	return v


static func decode_npc_payload(raw: Dictionary) -> Dictionary:
	var src: Dictionary = raw.get("parts", raw) if (raw.has("parts") and raw["parts"] is Dictionary) else raw
	if not src.has("base"):
		return {}
	var out := {}
	for slot in src.keys():
		var entry = src[slot]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var copy: Dictionary = (entry as Dictionary).duplicate(true)
		if copy.has("albedo"):
			copy["albedo"] = _decode_color_val(copy["albedo"])
		if copy.has("accent") and copy["accent"] != null:
			copy["accent"] = _decode_color_val(copy["accent"])
		out[slot] = copy
	return out


static func encode_npc_json_text(npc_desc: Dictionary, meta: Dictionary = {}) -> String:
	var parts := {}
	for slot in npc_desc.keys():
		var entry = npc_desc[slot]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var copy := {}
		for k in entry.keys():
			var v = entry[k]
			if k == "key":
				copy[k] = NPC_MAKER_SCRIPT.resolve_part_key(str(v))
			elif v is Color:
				copy[k] = "#" + v.to_html(false)
			elif v != null:
				copy[k] = v
		parts[slot] = copy
	var payload := {
		"schema_version": 2,
		"meta": meta,
		"parts": parts,
	}
	return JSON.stringify(payload, "  ", true)


static func _bytes_look_like_json(raw_bytes: PackedByteArray) -> bool:
	for b in raw_bytes:
		if b == 32 or b == 9 or b == 10 or b == 13:
			continue
		return b == 123  # '{'
	return false


static func load_npc_spec(npc_name_or_path: String) -> Dictionary:
	var path := npc_name_or_path
	if not path.ends_with(".npc") and not path.contains("/"):
		path = "res://character_maker/data/" + npc_name_or_path + ".npc"
	if not FileAccess.file_exists(path):
		return {}
	var ff := FileAccess.open(path, FileAccess.READ)
	if not ff:
		return {}
	var raw_bytes := ff.get_buffer(ff.get_length())
	ff.close()
	if raw_bytes.is_empty():
		return {}
	if _bytes_look_like_json(raw_bytes):
		var parsed = JSON.parse_string(raw_bytes.get_string_from_utf8())
		if typeof(parsed) == TYPE_DICTIONARY:
			return decode_npc_payload(parsed)
		return {}
	var ff2 := FileAccess.open(path, FileAccess.READ)
	if not ff2:
		return {}
	var data = ff2.get_var()
	ff2.close()
	return decode_npc_payload(data) if typeof(data) == TYPE_DICTIONARY else {}


static func serialize_spec(npc_desc: Dictionary) -> Dictionary:
	var out := {}
	for slot in npc_desc.keys():
		if slot == "bodysuit":
			continue
		var entry = npc_desc[slot]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var copy := {}
		for k in entry.keys():
			var v = entry[k]
			if k == "key":
				copy[k] = NPC_MAKER_SCRIPT.resolve_part_key(str(v))
			elif v is Color:
				copy[k] = [v.r, v.g, v.b, v.a]
			elif (k == "albedo" or k == "accent") and v is String and v != "":
				var cc := Color(v)
				copy[k] = [cc.r, cc.g, cc.b, cc.a]
			elif v != null:
				copy[k] = v
		out[slot] = copy
	if npc_desc.has("bodysuit") and typeof(npc_desc["bodysuit"]) == TYPE_DICTIONARY:
		var bs: Dictionary = npc_desc["bodysuit"]
		if not out.has("shirt"):
			var c = bs.get("albedo", Color("c8c0b4"))
			out["shirt"] = {
				"key": "female_shirt_8_crewtee",
				"albedo": [c.r, c.g, c.b, c.a] if c is Color else c,
				"roughness": bs.get("roughness", 0.88),
				"metalness": bs.get("metalness", 0.0),
			}
		if not out.has("pants"):
			out["pants"] = {
				"key": "female_pants_6_jeans",
				"albedo": [0.1843, 0.2314, 0.2784, 1.0],
				"roughness": 0.90,
				"metalness": 0.0,
			}
	return out


static func _make_glb_import_text(armature_node: String, bonemap_res: String) -> String:
	return """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

nodes/root_type=""
nodes/root_name=""
nodes/root_script=null
mesh_library/use_node_names_as_mesh_names=false
array_mesh/deduplicate_surfaces=true
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_name_suffixes=true
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=1
meshes/lightmap_texel_size=0.2
meshes/force_disable_compression=false
skins/use_named_skins=true
animation/import=false
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
materials/extract=0
materials/extract_format=0
materials/extract_path=""
_subresources={
"nodes": {
"PATH:%s/Skeleton3D": {
"retarget/bone_map": Resource("%s"),
"retarget/bone_renamer/rename_bones": true,
"retarget/bone_renamer/unique_node/make_unique": true,
"retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
"retarget/remove_tracks/unimportant_positions": true,
"retarget/remove_tracks/unmapped_bones": true,
"retarget/rest_fixer/apply_node_transforms": true,
"retarget/rest_fixer/fix_silhouette/enable": true,
"retarget/rest_fixer/normalize_position_tracks": true
}
}
}
gltf/naming_version=2
gltf/embedded_image_handling=1
gltf/texture_map_mode=1
""" % [armature_node, bonemap_res]


static func _make_playable_tscn_text(node_name: String, res_glb: String, include_actor_script: bool) -> String:
	if include_actor_script:
		return """[gd_scene load_steps=4 format=3]

[ext_resource type="PackedScene" path="%s" id="1_glb"]
[ext_resource type="AnimationLibrary" path="%s" id="2_anims"]
[ext_resource type="Script" path="%s" id="3_actor"]

[node name="%s" instance=ExtResource("1_glb")]
script = ExtResource("3_actor")

[node name="AnimationPlayer" type="AnimationPlayer" parent="." index="1"]
root_node = NodePath("..")
libraries/ = ExtResource("2_anims")
""" % [res_glb, ANIM_LIBRARY_RES, NPC_ACTOR_SCRIPT_RES, node_name]
	return """[gd_scene load_steps=3 format=3]

[ext_resource type="PackedScene" path="%s" id="1_glb"]
[ext_resource type="AnimationLibrary" path="%s" id="2_anims"]

[node name="%s" instance=ExtResource("1_glb")]

[node name="AnimationPlayer" type="AnimationPlayer" parent="." index="1"]
root_node = NodePath("..")
libraries/ = ExtResource("2_anims")
""" % [res_glb, ANIM_LIBRARY_RES, node_name]


static func _write_campfire_metadata(
	glb_path: String,
	npc_name: String,
	gender: String,
	campfire_root: String,
	write_scene: bool,
	force_scene: bool
) -> Dictionary:
	var result := {"import_written": false, "scene_path": ""}
	if not FileAccess.file_exists(campfire_root.path_join("project.godot")):
		return result
	var norm_root := campfire_root.rstrip("/") + "/"
	if not glb_path.begins_with(norm_root):
		return result

	var rel_glb := glb_path.trim_prefix(norm_root)
	var res_glb := "res://" + rel_glb
	var armature_node := "Armature_male_" if gender == "male" else "Armature_female"
	var bonemap_res := "res://" + (
		BONEMAP_SHARED_REL if FileAccess.file_exists(campfire_root.path_join(BONEMAP_SHARED_REL))
		else BONEMAP_FALLBACK_REL
	)

	var import_path := glb_path + ".import"
	if not FileAccess.file_exists(import_path):
		var imp_f := FileAccess.open(import_path, FileAccess.WRITE)
		if imp_f:
			imp_f.store_string(_make_glb_import_text(armature_node, bonemap_res))
			imp_f.close()
			result["import_written"] = true

	if write_scene:
		var stem := glb_path.get_file().trim_suffix(".glb")
		var tscn_path := glb_path.get_base_dir().path_join(stem + "_playable.tscn")
		if force_scene or not FileAccess.file_exists(tscn_path):
			var has_actor := FileAccess.file_exists(
				campfire_root.path_join("scripts/characters/camp_npc_actor.gd")
			)
			var tf := FileAccess.open(tscn_path, FileAccess.WRITE)
			if tf:
				tf.store_string(_make_playable_tscn_text(npc_name, res_glb, has_actor))
				tf.close()
				result["scene_path"] = tscn_path

	return result


static func reimport_campfire_project(campfire_root: String) -> Dictionary:
	if not FileAccess.file_exists(campfire_root.path_join("project.godot")):
		return {"ok": false, "code": 1, "output": ["Campfire project.godot not found: " + campfire_root]}
	var out := []
	var godot_bin := OS.get_executable_path()
	var code := OS.execute(godot_bin, ["--headless", "--path", campfire_root, "--import", "--quit"], out, true)
	return {"ok": code == 0, "code": code, "output": out}


static func load_npc_meta(npc_name_or_path: String) -> Dictionary:
	var path := npc_name_or_path
	if not path.ends_with(".npc") and not path.contains("/"):
		path = "res://character_maker/data/" + npc_name_or_path + ".npc"
	if not FileAccess.file_exists(path):
		return {}
	var ff := FileAccess.open(path, FileAccess.READ)
	if not ff:
		return {}
	var raw_bytes := ff.get_buffer(ff.get_length())
	ff.close()
	if _bytes_look_like_json(raw_bytes):
		var parsed = JSON.parse_string(raw_bytes.get_string_from_utf8())
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("meta") and parsed["meta"] is Dictionary:
			return parsed["meta"]
	return {}


static func _blend_mtime(gender: String) -> int:
	var bpath := ProjectSettings.globalize_path("res://character_maker/blender/chmaker_%s.blend" % gender)
	return int(FileAccess.get_modified_time(bpath)) if FileAccess.file_exists(bpath) else 0


static func compute_spec_hash(serialized_spec: Dictionary, keep_inner_body: bool) -> String:
	var canonical := JSON.stringify({"spec": serialized_spec, "keep_inner_body": keep_inner_body}, "", true)
	return canonical.sha256_text()


static func _load_json_dict(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {}
	var txt := FileAccess.get_file_as_string(abs_path)
	var parsed = JSON.parse_string(txt)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _save_json_dict(abs_path: String, data: Dictionary) -> bool:
	var dir_path := abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data, "  ", true))
	f.close()
	return true


static func derive_npc_tags(npc_name: String, spec: Dictionary, meta: Dictionary = {}) -> Dictionary:
	var gender := str(spec.get("base", {}).get("key", ""))
	var season := str(meta.get("season", ""))
	if season == "":
		for sn in ["spring", "summer", "autumn", "winter"]:
			if npc_name.find("_" + sn + "_") != -1 or npc_name.begins_with("guest_" + sn):
				season = sn
				break
	var is_role := npc_name.begins_with("role_")
	var role_id := ""
	if is_role:
		var toks := npc_name.split("_")
		if toks.size() >= 2:
			role_id = toks[1]

	var parts_map := {}
	for slot in ["hair", "shirt", "pants", "jacket", "shoes", "helmet", "back", "neck", "glasses", "belt"]:
		if spec.has(slot) and spec[slot] is Dictionary and spec[slot].has("key"):
			parts_map[slot] = str(spec[slot]["key"])

	var hair_k := str(parts_map.get("hair", ""))
	var jacket_k := str(parts_map.get("jacket", ""))
	var shoes_k := str(parts_map.get("shoes", ""))
	var back_k := str(parts_map.get("back", ""))
	var neck_k := str(parts_map.get("neck", ""))

	var is_senior := str(meta.get("age_group", "")) == "senior"
	if not is_senior:
		for suf in NPC_MAKER_SCRIPT.SENIOR_HAIR_SUFFIXES:
			if hair_k.ends_with(suf):
				is_senior = true
				break

	return {
		"gender": gender,
		"season": season if season != "" else "all",
		"is_role": is_role,
		"role_id": role_id,
		"is_senior": is_senior,
		"has_rain_gear": jacket_k.contains("poncho") or jacket_k.contains("anorak") or shoes_k.contains("rain_boots"),
		"has_winter_coat": jacket_k.contains("parka") or jacket_k.contains("puffer") or jacket_k.contains("overcoat"),
		"has_backpack": back_k != "",
		"has_guitar": back_k.contains("guitar"),
		"has_camera": neck_k.contains("camera"),
		"has_scarf": neck_k.contains("scarf"),
		"parts": parts_map,
	}


static func update_export_manifest(campfire_root: String, entries: Array) -> String:
	var npcs_dir := campfire_root.path_join("assets/models/npcs")
	var manifest_path := npcs_dir.path_join("export_manifest.json")
	var existing: Dictionary = _load_json_dict(manifest_path)
	var roster: Dictionary = existing.get("characters", {}) if existing.get("characters") is Dictionary else {}
	var norm_root := campfire_root.rstrip("/") + "/"
	for e in entries:
		var cname := str(e.get("name", ""))
		if cname == "":
			continue
		var glb_abs := str(e.get("glb", ""))
		var glb_rel := ("res://" + glb_abs.trim_prefix(norm_root)) if glb_abs.begins_with(norm_root) else glb_abs
		var stem := glb_abs.get_file().trim_suffix(".glb")
		var dir_abs := glb_abs.get_base_dir()
		var scene_abs := dir_abs.path_join(stem + "_playable.tscn")
		var scene_rel := ("res://" + scene_abs.trim_prefix(norm_root)) if (FileAccess.file_exists(scene_abs) and scene_abs.begins_with(norm_root)) else ""
		var portrait_abs := dir_abs.path_join(stem + "_portrait.png")
		var portrait_rel := ("res://" + portrait_abs.trim_prefix(norm_root)) if (FileAccess.file_exists(portrait_abs) and portrait_abs.begins_with(norm_root)) else ""
		var rec: Dictionary = {
			"name": cname,
			"gender": str(e.get("gender", "")),
			"glb": glb_rel,
			"scene": scene_rel,
			"portrait": portrait_rel,
			"tags": e.get("tags", {}),
		}
		roster[cname] = rec
	var out_doc := {
		"schema_version": 1,
		"count": roster.size(),
		"characters": roster,
	}
	_save_json_dict(manifest_path, out_doc)
	return manifest_path


static func export_batch(
	items: Array,
	campfire_root: String = "",
	keep_inner_body: bool = false,
	write_import_and_scene: bool = true,
	write_scene: bool = true,
	force_scene: bool = false,
	run_reimport: bool = false,
	incremental: bool = false
) -> Dictionary:
	var resolved_root := resolve_campfire_root(campfire_root)
	if items.is_empty():
		return {"ok": false, "error": "No export items supplied.", "exported": [], "skipped": [], "output": []}

	var cache_path := resolved_root.path_join("assets/models/npcs/.chmaker_export_cache.json")
	var cache: Dictionary = _load_json_dict(cache_path) if incremental else {}
	var cache_entries: Dictionary = cache.get("entries", {}) if cache.get("entries") is Dictionary else {}
	if not incremental:
		cache_entries = _load_json_dict(cache_path).get("entries", {})

	var jobs := []
	var job_meta := []
	var skipped := []
	var manifest_entries := []
	for item in items:
		var npc_name: String = str(item.get("name", "character")).strip_edges()
		var desc: Dictionary = item.get("desc", {})
		var npc_meta: Dictionary = item.get("meta", {})
		if desc.is_empty():
			var npc_ref := str(item.get("npc", npc_name))
			desc = load_npc_spec(npc_ref)
			if npc_meta.is_empty():
				npc_meta = load_npc_meta(npc_ref)
		if desc.is_empty() or not desc.has("base"):
			return {"ok": false, "error": "Invalid or missing NPC spec: " + npc_name, "exported": [], "skipped": [], "output": []}

		var gender: String = str(desc["base"].get("key", ""))
		var out_glb: String = str(item.get("out", ""))
		if out_glb == "":
			out_glb = resolved_root.path_join("assets/models/npcs").path_join(npc_name).path_join(npc_name + ".glb")
		var keep_flag: bool = bool(item.get("keep_inner_body", keep_inner_body))
		var ser_spec: Dictionary = serialize_spec(desc)
		var spec_hash: String = compute_spec_hash(ser_spec, keep_flag)
		var b_mtime: int = _blend_mtime(gender)
		var tags: Dictionary = derive_npc_tags(npc_name, ser_spec, npc_meta)

		var cached: Variant = cache_entries.get(npc_name, null)
		var is_up_to_date: bool = (
			incremental
			and typeof(cached) == TYPE_DICTIONARY
			and str(cached.get("spec_hash", "")) == spec_hash
			and int(cached.get("blend_mtime", -1)) == b_mtime
			and str(cached.get("out", "")) == out_glb
			and FileAccess.file_exists(out_glb)
		)
		if is_up_to_date:
			var skip_rec := {
				"name": npc_name,
				"gender": gender,
				"glb": out_glb,
				"tags": tags,
			}
			skipped.append(skip_rec)
			manifest_entries.append(skip_rec)
			continue

		jobs.append({
			"spec": ser_spec,
			"out": out_glb,
			"keep_inner_body": keep_flag,
		})
		job_meta.append({
			"name": npc_name,
			"gender": gender,
			"out": out_glb,
			"spec_hash": spec_hash,
			"blend_mtime": b_mtime,
			"tags": tags,
		})

	var blender_out := []
	if not jobs.is_empty():
		var manifest_path := ProjectSettings.globalize_path("res://character_maker/blender/_export_batch_tmp.json")
		var mf := FileAccess.open(manifest_path, FileAccess.WRITE)
		if not mf:
			return {"ok": false, "error": "Failed to write temporary batch manifest.", "exported": [], "skipped": skipped, "output": []}
		mf.store_string(JSON.stringify(jobs, "\t"))
		mf.close()

		var pipe_path := ProjectSettings.globalize_path("res://character_maker/blender/chmaker_pipeline.py")
		var blender_bin := resolve_blender_bin()
		var exit_code := OS.execute(
			blender_bin,
			["-b", "--python", pipe_path, "--", "export-campfire-batch", "--manifest", manifest_path],
			blender_out,
			true
		)
		DirAccess.remove_absolute(manifest_path)

		if exit_code != 0:
			return {"ok": false, "error": "Blender export failed (code %d)" % exit_code, "exported": [], "skipped": skipped, "output": blender_out}

	var exported := []
	for m in job_meta:
		var meta_res := {"import_written": false, "scene_path": ""}
		if write_import_and_scene:
			meta_res = _write_campfire_metadata(
				m["out"],
				m["name"],
				m["gender"],
				resolved_root,
				write_scene,
				force_scene
			)
		var exp_rec := {
			"name": m["name"],
			"gender": m["gender"],
			"glb": m["out"],
			"import_written": meta_res["import_written"],
			"scene_path": meta_res["scene_path"],
			"tags": m["tags"],
		}
		exported.append(exp_rec)
		manifest_entries.append(exp_rec)
		cache_entries[m["name"]] = {
			"spec_hash": m["spec_hash"],
			"blend_mtime": m["blend_mtime"],
			"out": m["out"],
		}

	if FileAccess.file_exists(resolved_root.path_join("project.godot")):
		_save_json_dict(cache_path, {"schema_version": 1, "entries": cache_entries})
	var manifest_file := update_export_manifest(resolved_root, manifest_entries)

	var reimport_res := {"ok": true, "code": 0, "output": []}
	if run_reimport and not exported.is_empty():
		reimport_res = reimport_campfire_project(resolved_root)

	return {
		"ok": reimport_res["ok"],
		"error": "" if reimport_res["ok"] else "Campfire --import failed (code %d)" % reimport_res["code"],
		"campfire_root": resolved_root,
		"exported": exported,
		"skipped": skipped,
		"manifest": manifest_file,
		"output": blender_out + reimport_res["output"],
	}
