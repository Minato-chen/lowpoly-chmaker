extends Node3D

var male_instance = preload("res://character_maker/nodes/chmaker_male.tscn")
var female_instance = preload("res://character_maker/nodes/chmaker_female.tscn")

@export var npc_file: String
@export var randomize_npc: bool = false
@export var animation_set: String # (String, "standing", "seated", "working", "sleeping")
@export var probability = 1 # (float, 0, 1, 0.05)

var animation_group: String
var npc_type: String
var npc_description = {}
var npc_id

func _ready():
	if npc_file == "":
		self.queue_free()
	else:
		$Mark.hide()
		npc_load(npc_file)
		var area = get_node_or_null("NPCArea")
		if not area:
			area = get_node_or_null("Area3D")
		if area:
			area.connect("body_entered", Callable(self, "npc_area_entered"))
			area.connect("body_exited", Callable(self, "npc_area_exited"))

func npc_load(fname: String):
	var ss = "res://character_maker/data/" + fname + ".npc"
	if FileAccess.file_exists(ss):
		var ff = FileAccess.open(ss, FileAccess.READ)
		if ff:
			npc_description = ff.get_var()
			npc_type = npc_description.base.key
			_create_npc()
			
			if randomize_npc:
				generate_random_parts()


			else:
				npc_id.set_part(npc_type, npc_description.base.albedo, npc_description.base.roughness, npc_description.base.metalness)

			for i in npc_description:
				if i != "base":
					if randomize_npc and (i == "hair" or i == "eyes" or i == "mouth" or i == "browns" or i == "glasses"):
						pass
					else:
						npc_id.set_part(npc_description[i].key, npc_description[i].albedo, npc_description[i].roughness, npc_description[i].metalness)
			ff.close()
			if npc_id != null:
				npc_id.set_animation(npc_type, "standing")
		else:
			self.queue_free()
	else:
		self.queue_free()


func _create_npc():
	if npc_type == "male":
		npc_id = male_instance.instantiate()
	elif npc_type == "female":
		npc_id = female_instance.instantiate()
	self.add_child(npc_id)


func generate_random_parts():
	var cc = NpcMaker.get_skin_color()
	print("NPCEdit randomize " + npc_type)
	npc_id.set_part(npc_type, cc, 0.85, 0.0)

	var t2 = NpcMaker.pick_random_part(npc_type, "eyes")
	var c2: String = NpcMaker.get_eyes_color()
	npc_id.set_part(t2, c2, 0.45, 0.0)

	var t3 = NpcMaker.pick_random_part(npc_type, "mouth")
	var c3: String = NpcMaker.get_mouth_color()
	var r3 = 0.65 + (0.15 * randf())
	npc_id.set_part(t3, c3, r3, 0.0)

	var t4 = NpcMaker.pick_random_part(npc_type, "browns")
	var c4: String = NpcMaker.get_hair_color()
	var r4 = 0.72 + (0.15 * randf())
	npc_id.set_part(t4, c4, r4, 0.0)

	var b5: bool = false
	if npc_type == "male":
		if randf() > .2:
			b5 = true
	elif npc_type == "female":
		if randf() > .08:
			b5 = true
	if b5:
		var t5 = NpcMaker.pick_random_part(npc_type, "hair")
		if not t5.is_empty():
			npc_id.set_part(t5, c4, r4, 0.0)
			npc_description["hair"] = {"key": t5, "albedo": c4, "roughness": r4, "metalness": 0.0}

	var b6: bool = false
	if randf() > .7:
		b6 = true
	if b6:
		var t6: String = NpcMaker.pick_random_part(npc_type, "glasses")
		if not t6.is_empty():
			var c6: Color = Color(0.18 + 0.35 * randf(), 0.16 + 0.30 * randf(), 0.16 + 0.30 * randf())
			var r6: float = 0.35 + (0.25 * randf())
			var m6: float = 0.15 * randf()
			npc_id.set_part(t6, c6, r6, m6)
			npc_description["glasses"] = {"key": t6, "albedo": c6, "roughness": r6, "metalness": m6}



#
# Use these signals to start/end interactions with player
# Remember to configure Collision Mast in NPCArea
#
func npc_area_entered(body):
	NpcMaker.emit_signal("npc_area_entered", self, body)

func npc_area_exited(body):
	NpcMaker.emit_signal("npc_area_exited", self, body)

func npc_area_enter(body):
	npc_area_entered(body)

func npc_area_exit(body):
	npc_area_exited(body)
