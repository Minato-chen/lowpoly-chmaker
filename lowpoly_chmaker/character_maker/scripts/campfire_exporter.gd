extends RefCounted
class_name CampfireExporter

const BLENDER_BIN := "/Applications/Blender.app/Contents/MacOS/Blender"
const BONEMAP_SHARED_REL := "assets/models/chmaker_humanoid_bonemap.tres"
const BONEMAP_FALLBACK_REL := "assets/models/test_female/female_bonemap.tres"
const ANIM_LIBRARY_RES := "res://assets/animations/ual1_humanoid_library.res"
const NPC_ACTOR_SCRIPT_RES := "res://scripts/characters/camp_npc_actor.gd"


const NPC_MAKER_SCRIPT := preload("res://character_maker/scripts/npc_maker.gd")


static func resolve_campfire_root(explicit_root: String = "") -> String:
	if explicit_root.strip_edges() != "":
		return explicit_root.strip_edges().rstrip("/")
	var repo_parent := ProjectSettings.globalize_path("res://").rstrip("/").get_base_dir().get_base_dir()
	var sibling := repo_parent.path_join("3D-Pixel-Campfire")
	if FileAccess.file_exists(sibling.path_join("project.godot")):
		return sibling
	return "/Users/minato/Desktop/3D-Pixel-Campfire"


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
	var as_text := raw_bytes.get_string_from_utf8().strip_edges()
	if as_text.begins_with("{"):
		var parsed = JSON.parse_string(as_text)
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


static func export_batch(
	items: Array,
	campfire_root: String = "",
	keep_inner_body: bool = false,
	write_import_and_scene: bool = true,
	write_scene: bool = true,
	force_scene: bool = false,
	run_reimport: bool = false
) -> Dictionary:
	var resolved_root := resolve_campfire_root(campfire_root)
	if items.is_empty():
		return {"ok": false, "error": "No export items supplied.", "exported": [], "output": []}

	var jobs := []
	var job_meta := []
	for item in items:
		var npc_name: String = str(item.get("name", "character")).strip_edges()
		var desc: Dictionary = item.get("desc", {})
		if desc.is_empty():
			desc = load_npc_spec(str(item.get("npc", npc_name)))
		if desc.is_empty() or not desc.has("base"):
			return {"ok": false, "error": "Invalid or missing NPC spec: " + npc_name, "exported": [], "output": []}

		var gender: String = str(desc["base"].get("key", ""))
		var out_glb: String = str(item.get("out", ""))
		if out_glb == "":
			out_glb = resolved_root.path_join("assets/models/npcs").path_join(npc_name).path_join(npc_name + ".glb")
		var keep_flag: bool = bool(item.get("keep_inner_body", keep_inner_body))

		jobs.append({
			"spec": serialize_spec(desc),
			"out": out_glb,
			"keep_inner_body": keep_flag,
		})
		job_meta.append({"name": npc_name, "gender": gender, "out": out_glb})

	var manifest_path := ProjectSettings.globalize_path("res://character_maker/blender/_export_batch_tmp.json")
	var mf := FileAccess.open(manifest_path, FileAccess.WRITE)
	if not mf:
		return {"ok": false, "error": "Failed to write temporary batch manifest.", "exported": [], "output": []}
	mf.store_string(JSON.stringify(jobs, "\t"))
	mf.close()

	var pipe_path := ProjectSettings.globalize_path("res://character_maker/blender/chmaker_pipeline.py")
	var blender_out := []
	var exit_code := OS.execute(
		BLENDER_BIN,
		["-b", "--python", pipe_path, "--", "export-campfire-batch", "--manifest", manifest_path],
		blender_out,
		true
	)
	DirAccess.remove_absolute(manifest_path)

	if exit_code != 0:
		return {"ok": false, "error": "Blender export failed (code %d)" % exit_code, "exported": [], "output": blender_out}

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
		exported.append({
			"name": m["name"],
			"gender": m["gender"],
			"glb": m["out"],
			"import_written": meta_res["import_written"],
			"scene_path": meta_res["scene_path"],
		})

	var reimport_res := {"ok": true, "code": 0, "output": []}
	if run_reimport:
		reimport_res = reimport_campfire_project(resolved_root)

	return {
		"ok": reimport_res["ok"],
		"error": "" if reimport_res["ok"] else "Campfire --import failed (code %d)" % reimport_res["code"],
		"campfire_root": resolved_root,
		"exported": exported,
		"output": blender_out + reimport_res["output"],
	}
