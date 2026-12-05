extends Node3D

@onready var skeleton_node = find_child("Skeleton3D", true, false)

var npc_type: String
var animation_group: String
var _campfire_preview: bool = false
var _campfire_shader: Shader = null
var _active_hair_spec: Dictionary = {}
var _active_helmet_key: String = ""
var _default_accent_colors: Dictionary = {}


static func _find_accent_surface_idx(mesh: Mesh) -> int:
	if not mesh:
		return -1
	for s_idx in range(1, mesh.get_surface_count()):
		var mat := mesh.surface_get_material(s_idx)
		if mat == null:
			continue
		var mname := mat.resource_name
		if mname.begins_with("cm_accent_") and mname != "cm_accent_mouth_dark":
			return s_idx
	return -1


func part_has_accent(part: String) -> bool:
	if not skeleton_node or part == "":
		return false
	var inode = skeleton_node.find_child(part, true, false)
	if inode and inode is MeshInstance3D and inode.mesh:
		return _find_accent_surface_idx(inode.mesh) >= 1
	return false


func get_part_accent_color(part: String) -> Color:
	if not skeleton_node or part == "":
		return Color.WHITE
	var inode = skeleton_node.find_child(part, true, false)
	if inode and inode is MeshInstance3D and inode.mesh:
		var msh: Mesh = (inode as MeshInstance3D).mesh
		var a_idx := _find_accent_surface_idx(msh)
		if a_idx >= 1:
			var mat: Material = msh.surface_get_material(a_idx)
			if mat is BaseMaterial3D:
				return (mat as BaseMaterial3D).albedo_color
	return Color.WHITE


func _prepare_surface_material(mesh: Mesh, surface_idx: int) -> BaseMaterial3D:
	var material = mesh.surface_get_material(surface_idx)
	if material:
		material = material.duplicate()
		if material is BaseMaterial3D:
			material.vertex_color_use_as_albedo = false
			material.cull_mode = BaseMaterial3D.CULL_BACK
			if material.albedo_texture:
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mesh.surface_set_material(surface_idx, material)
		return material as BaseMaterial3D
	return null


func _apply_campfire_preview_to_mesh(mesh_inst: MeshInstance3D) -> void:
	if not mesh_inst or not mesh_inst.mesh:
		return
	for s_idx in range(mesh_inst.mesh.get_surface_count()):
		if not _campfire_preview or not _campfire_shader:
			mesh_inst.set_surface_override_material(s_idx, null)
			continue
		var base_mat = mesh_inst.mesh.surface_get_material(s_idx)
		if base_mat is BaseMaterial3D:
			var sh_mat := ShaderMaterial.new()
			sh_mat.shader = _campfire_shader
			sh_mat.set_shader_parameter("albedo_color", base_mat.albedo_color)
			if base_mat.albedo_texture:
				sh_mat.set_shader_parameter("albedo_texture", base_mat.albedo_texture)
			sh_mat.set_shader_parameter("ambient_energy", 0.38)
			sh_mat.set_shader_parameter("light_wrap", 0.15)
			sh_mat.set_shader_parameter("light_steepness", 1.10)
			sh_mat.set_shader_parameter("enable_dither", true)
			sh_mat.set_shader_parameter("dither_strength", 0.30)
			mesh_inst.set_surface_override_material(s_idx, sh_mat)


func set_campfire_preview(enabled: bool, shader: Shader) -> void:
	_campfire_preview = enabled
	_campfire_shader = shader
	if not skeleton_node:
		return
	for child in skeleton_node.get_children():
		if child is MeshInstance3D:
			_apply_campfire_preview_to_mesh(child)


func _ready():
	if skeleton_node:
		for i in skeleton_node.get_children():
			if i is MeshInstance3D and i.mesh:
				var mesh = i.mesh.duplicate()
				i.mesh = mesh
				var a_idx := _find_accent_surface_idx(mesh)
				for s_idx in range(mesh.get_surface_count()):
					var mat := _prepare_surface_material(mesh, s_idx)
					if s_idx == a_idx and mat:
						_default_accent_colors[i.name] = mat.albedo_color
			if i.name == "male" or i.name == "female":
				pass
			else:
				i.hide()
	$AnimationPlayer.connect("animation_finished", Callable(self, "animation_loop"))


func init_npc():
	pass


func set_npc():
	pass


func _under_hat_key() -> String:
	if not skeleton_node:
		return "male_hair_under_hat"
	if skeleton_node.find_child("female_hair_under_hat", true, false) or skeleton_node.find_child("female", true, false):
		return "female_hair_under_hat"
	return "male_hair_under_hat"


func _is_hair_part(part: String) -> bool:
	if part.ends_with("_hair_under_hat"):
		return false
	for gender in ["male", "female"]:
		if NpcMaker.BODY_PARTS.has(gender) and NpcMaker.BODY_PARTS[gender].has("hair"):
			if NpcMaker.BODY_PARTS[gender]["hair"].has(part):
				return true
	return false


func _is_helmet_part(part: String) -> bool:
	for gender in ["male", "female"]:
		if NpcMaker.BODY_PARTS.has(gender) and NpcMaker.BODY_PARTS[gender].has("helmet"):
			if NpcMaker.BODY_PARTS[gender]["helmet"].has(part):
				return true
	return false


func _apply_part_visual(part: String, p_color, p_rgh: float, p_met: float, p_accent = null):
	if not skeleton_node:
		return
	var inode = skeleton_node.find_child(part, true, false)
	if inode and inode is MeshInstance3D and inode.mesh:
		if inode.mesh.get_surface_count() > 0:
			var material = _prepare_surface_material(inode.mesh, 0)
			if material:
				material.albedo_color = Color(p_color) if p_color is String else p_color
				material.roughness = p_rgh
				material.metallic = p_met
		var a_idx := _find_accent_surface_idx(inode.mesh)
		if a_idx >= 1:
			var am = _prepare_surface_material(inode.mesh, a_idx)
			if am:
				if p_accent != null:
					am.albedo_color = Color(p_accent) if p_accent is String else p_accent
				elif _default_accent_colors.has(part):
					am.albedo_color = _default_accent_colors[part]
		_apply_campfire_preview_to_mesh(inode)
		inode.show()


func _hide_part_node(part: String):
	if not skeleton_node or part == "":
		return
	var inode = skeleton_node.find_child(part, true, false)
	if inode:
		inode.hide()


func _sync_hat_hair():
	var under_key := _under_hat_key()
	if _active_helmet_key != "" and not _active_hair_spec.is_empty():
		_hide_part_node(String(_active_hair_spec["key"]))
		_apply_part_visual(
			under_key,
			_active_hair_spec["albedo"],
			float(_active_hair_spec["roughness"]),
			float(_active_hair_spec["metalness"])
		)
	elif not _active_hair_spec.is_empty():
		_hide_part_node(under_key)
		_apply_part_visual(
			String(_active_hair_spec["key"]),
			_active_hair_spec["albedo"],
			float(_active_hair_spec["roughness"]),
			float(_active_hair_spec["metalness"]),
			_active_hair_spec.get("accent", null)
		)
	else:
		_hide_part_node(under_key)


func set_part(part: String, p_color, p_rgh: float, p_met: float, p_accent = null):
	if not skeleton_node:
		return
	if _is_hair_part(part):
		_active_hair_spec = {
			"key": part,
			"albedo": p_color,
			"roughness": p_rgh,
			"metalness": p_met,
			"accent": p_accent,
		}
		_sync_hat_hair()
		return
	if _is_helmet_part(part):
		_active_helmet_key = part
		_apply_part_visual(part, p_color, p_rgh, p_met, p_accent)
		_sync_hat_hair()
		return
	_apply_part_visual(part, p_color, p_rgh, p_met, p_accent)


func hide_part(part: String):
	if not skeleton_node:
		return
	_hide_part_node(part)
	if _is_helmet_part(part):
		if _active_helmet_key == part:
			_active_helmet_key = ""
		_sync_hat_hair()
	elif _is_hair_part(part):
		if _active_hair_spec.get("key", "") == part:
			_active_hair_spec.clear()
		_sync_hat_hair()


func reset_parts():
	_active_hair_spec.clear()
	_active_helmet_key = ""
	if not skeleton_node:
		return
	for child in skeleton_node.get_children():
		if child is MeshInstance3D and child.name != "male" and child.name != "female":
			child.hide()


func set_animation(tt:String, aa: String):
	npc_type = tt
	animation_group = aa
	var animation = NpcMaker.get_animation(npc_type, animation_group)
	if has_node("AnimationPlayer") and $AnimationPlayer.has_animation(animation):
		$AnimationPlayer.play(animation)


func set_animation_speed(spd: float):
	if has_node("AnimationPlayer"):
		$AnimationPlayer.speed_scale = clampf(spd, 0.1, 3.0)


func set_rest_pose():
	if has_node("AnimationPlayer"):
		$AnimationPlayer.stop(true)
	if skeleton_node:
		skeleton_node.reset_bone_poses()


func animation_loop(_anim: String):
	if animation_group == "sleeping" or animation_group == "sleep":
		return
	var animation = NpcMaker.get_animation(npc_type, animation_group)
	$AnimationPlayer.play(animation)
	
