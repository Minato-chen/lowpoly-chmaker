extends Node3D

var male_instance = preload("res://character_maker/nodes/chmaker_male.tscn")
var female_instance = preload("res://character_maker/nodes/chmaker_female.tscn")

@export var probability = 0.7 # (float, 0, 1, 0.05)
@export var npc_sex = 0.5 # (float, 0, 1, 0.05)

@export var style_DARK: bool = true
@export var style_EVIL: bool = true
@export var style_PEACE: bool = true
@export var style_EARTH: bool = true
@export var style_FIRE: bool = true
@export var style_NAVAL: bool = true
@export var style_LIGHT: bool = true

@export var animation_set: String = "standing" # (String, "standing", "seated", "working", "sleeping")


var npc_type: String
var animation_group: String
var npc_id
var npc_styles = []

func _ready():
	var count_styles: int = 0

	$Mark.hide()
	if randf() > probability:
		self.queue_free()
		return

	var area = get_node_or_null("NPCArea")
	if not area:
		area = get_node_or_null("Area3D")
	if area:
		area.connect("body_entered", Callable(self, "npc_area_entered"))
		area.connect("body_exited", Callable(self, "npc_area_exited"))

	if style_DARK:
		npc_styles.append("DARK")
		count_styles += 1
	if style_EVIL:
		npc_styles.append("EVIL")
		count_styles += 1
	if style_PEACE:
		npc_styles.append("PEACE")
		count_styles += 1
	if style_EARTH:
		npc_styles.append("EARTH")
		count_styles += 1
	if style_FIRE:
		npc_styles.append("FIRE")
		count_styles += 1
	if style_NAVAL:
		npc_styles.append("NAVAL")
		count_styles += 1
	if style_LIGHT:
		npc_styles.append("LIGHT")
		count_styles += 1

	if count_styles < 1:
		self.queue_free()

	create_npc()
	generate_random_parts()


func create_npc():
	if npc_sex > randf():
		npc_type = "male"
		npc_id = male_instance.instantiate()
	else:
		npc_type = "female"
		npc_id = female_instance.instantiate()
	self.add_child(npc_id)


func generate_random_parts():
	var style = NpcMaker.STYLES[randi()%NpcMaker.STYLES.size()]
	
	var cc = NpcMaker.get_skin_color()
	npc_id.set_part(npc_type, cc, 0.85, 0.0)

# Eyes
	var t2 = NpcMaker.pick_random_part(npc_type, "eyes")
	var c2: String = NpcMaker.get_eyes_color()
	npc_id.set_part(t2, c2, 0.45, 0.0)

# Mouth
	var t3 = NpcMaker.pick_random_part(npc_type, "mouth")
	var c3: String = NpcMaker.get_mouth_color()
	var r3 = 0.65 + (0.15 * randf())
	npc_id.set_part(t3, c3, r3, 0.0)


# browns
	var t4 = NpcMaker.pick_random_part(npc_type, "browns")
	var c4: String = NpcMaker.get_hair_color()
	var r4 = 0.72 + (0.15 * randf())
	npc_id.set_part(t4, c4, r4, 0.0)

	# hair
	var b5: bool = false
	if npc_type == "male":
		if randf() > .2:
			b5 = true
	elif npc_type == "female":
		if randf() > .08:
			b5 = true
	if b5:
		var t5 = NpcMaker.pick_random_part(npc_type, "hair")
		npc_id.set_part(t5, c4, r4, 0.0)

	# facial hair (male only)
	if npc_type == "male" and NpcMaker.BODY_PARTS[npc_type].has("facial"):
		if randf() > 0.4:
			var tf: String = NpcMaker.pick_random_part(npc_type, "facial")
			var rf = 0.72 + (0.15 * randf())
			npc_id.set_part(tf, c4, rf, 0.0)

	# glasses
	var b6: bool = false
	if randf() > .7:
		b6 = true
	if b6 and NpcMaker.get_randomizable_parts(npc_type, "glasses").size() > 0:
		var t6: String = NpcMaker.pick_random_part(npc_type, "glasses")
		var c6: Color = Color(0.18 + 0.35 * randf(), 0.16 + 0.30 * randf(), 0.16 + 0.30 * randf())
		var r6: float = 0.35 + (0.25 * randf())
		var m6: float = 0.15 * randf()
		npc_id.set_part(t6, c6, r6, m6)

	# helmet (outdoor hats only; non-destructive hair proxy handled by npc_body.gd)
	if randf() > 0.72 and NpcMaker.get_randomizable_parts(npc_type, "helmet").size() > 0:
		var th: String = NpcMaker.pick_random_part(npc_type, "helmet")
		var ch: Color = NpcMaker.get_color_by_style(style)
		var rh: float = 0.85 + (0.10 * randf())
		npc_id.set_part(th, ch, rh, 0.0)

	# shoes
	var t7: String = NpcMaker.pick_random_part(npc_type, "shoes")
	var c7: Color = Color(NpcMaker.SHOES_COLOR[randi()%NpcMaker.SHOES_COLOR.size()])

	var r7: float = 0.68 + (0.14 * randf())
	var m7: float = 0.0
	npc_id.set_part(t7, c7, r7, m7)

	# jacket or belt
	var selected_jacket: String = ""
	var jacket_chance: float = 0.7 if npc_type == "male" else 0.5
	if randf() < jacket_chance:
		var t15: String = NpcMaker.pick_random_part(npc_type, "jacket")
		selected_jacket = t15
		var c15: Color = NpcMaker.get_color_by_style(style)
		var r15: float = 0.85 + (0.10 * randf())
		var m15: float = 0.0
		npc_id.set_part(t15, c15, r15, m15)
	else:
		if randf() > 0.4:
			var t8: String = NpcMaker.pick_random_part(npc_type, "belt")
			var c8: Color = Color(NpcMaker.SHOES_COLOR[randi()%NpcMaker.SHOES_COLOR.size()])
			var r8: float = 0.68 + (0.14 * randf())
			npc_id.set_part(t8, c8, r8, 0.0)

	var t11: String = NpcMaker.pick_random_shirt_for_jacket(npc_type, selected_jacket)
	var t12: String = NpcMaker.pick_random_part(npc_type, "pants")

	var r11: float = 0.85 + (0.10 * randf())
	var r12: float = 0.85 + (0.10 * randf())
	var m11: float = 0.0
	var m12: float = 0.0
	var c11: Color = NpcMaker.get_color_by_style(style)
	var c12: Color = NpcMaker.get_color_by_style(style)
	npc_id.set_part(t11, c11, r11, m11)
	npc_id.set_part(t12, c12, r12, m12)

	if randf() < 0.36 and NpcMaker.get_randomizable_parts(npc_type, "back").size() > 0:
		var tb: String = NpcMaker.pick_random_part(npc_type, "back")
		npc_id.set_part(tb, NpcMaker.get_color_by_style(style), 0.85, 0.0)
	if randf() < 0.28 and NpcMaker.get_randomizable_parts(npc_type, "neck").size() > 0:
		var tn: String = NpcMaker.pick_random_part(npc_type, "neck")
		npc_id.set_part(tn, NpcMaker.get_color_by_style(style), 0.84, 0.0)

# amination
	npc_id.set_animation(npc_type, animation_set)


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
