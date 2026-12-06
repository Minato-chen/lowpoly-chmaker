extends Node


signal set_color
signal set_accent_color
signal set_roughness
signal set_metalness
signal next_item
signal select_item
signal remove_item

signal direct_add_item
signal direct_remove_item

signal npc_save
signal npc_load
signal npc_updated

signal npc_area_entered
signal npc_area_exited


const BODY_PARTS = {"male":{"belt":["male_belt_5_leather","male_belt_6_canvas","male_belt_role_workshop_toolbelt","male_belt_utility_1","male_belt_7_fannypack","male_belt_8_canteen","male_belt_9_carabiner","male_belt_role_ranger_radio"],
"browns":["male_browns_1","male_browns_2","male_browns_3","male_browns_4","male_browns_5_thick","male_browns_6_gentle","male_browns_7_arch","male_browns_8_sharp","male_browns_9_worried","male_browns_10_furrowed"],
"eyes":["male_eyes_1","male_eyes_2","male_eyes_3","male_eyes_4","male_eyes_5_smile","male_eyes_6_relaxed","male_eyes_7_almond","male_eyes_8_bright","male_eyes_9_focused","male_eyes_10_wink","male_eyes_11_sleepy"],
"facial": ["male_beard_1", "male_beard_2", "male_beard_3", "male_beard_4", "male_beard_5", "male_beard_role_blacksmith_1", "male_beard_6_boxed", "male_beard_7_goatee", "male_beard_8_chinstrap", "male_beard_9_handlebar", "male_beard_10_stubble", "male_beard_11_mustache_neat", "male_beard_12_full_trim"],
"glasses":["male_glasses_role_workshop_goggles", "male_glasses_4_sunglasses", "male_glasses_role_grocer_round", "male_glasses_role_reporter_browline", "male_glasses_5_everyday", "male_glasses_6_round", "male_glasses_7_aviator", "male_glasses_8_halfrim", "male_glasses_role_angler_polarized"],
"hair":["male_hair_1","male_hair_2","male_hair_3","male_hair_4","male_hair_5_crop","male_hair_6_curtain","male_hair_7_sidepart","male_hair_8_manbun","male_hair_9_layered","male_hair_10_buzz","male_hair_11_quiff","male_hair_12_comma","male_hair_13_curly","male_hair_14_mullet","male_hair_15_receding","male_hair_16_balding_ring","male_hair_17_swept_senior"],
"helmet":["male_hat_1_boonie", "male_hat_role_workshop_cap", "male_hat_2_beanie", "male_hat_role_grocer_newsboy", "male_hat_role_outfitter_trail", "male_hat_role_blacksmith_bandana", "male_hat_role_reporter_beret", "male_hat_3_baseball", "male_hat_4_straw", "male_hat_5_ushanka", "male_hat_6_pom_beanie", "male_hat_7_headband", "male_hat_role_ranger_campaign", "male_hat_role_chef_toque", "male_hat_role_angler_sun", "male_hat_8_bucket_knit", "male_hat_role_musician_fedora", "male_hat_role_forager_conical", "male_hat_role_photographer_cap", "male_hat_role_courier_cap"],
"jacket": ["male_jacket_3_plaid", "male_jacket_4_anorak", "male_jacket_role_workshop_apron", "male_jacket_5_fleece_vest", "male_jacket_role_grocer_vest_apron", "male_jacket_role_outfitter_vest", "male_jacket_role_blacksmith_apron", "male_jacket_role_reporter_trench", "male_jacket_6_hoodie", "male_jacket_7_chore", "male_jacket_8_cardigan", "male_jacket_9_denim", "male_jacket_10_puffer_vest", "male_jacket_11_puffer", "male_jacket_12_poncho", "male_jacket_13_parka", "male_jacket_14_bomber", "male_jacket_role_ranger_vest", "male_jacket_role_chef_apron", "male_jacket_role_angler_vest", "male_jacket_15_sweater_vest", "male_jacket_16_coach", "male_jacket_17_overcoat", "male_jacket_role_musician_fringe", "male_jacket_role_forager_smock", "male_jacket_role_photographer_vest", "male_jacket_role_courier_hi_vis"],
"mouth":["male_mouth_1","male_mouth_2","male_mouth_3","male_mouth_4_grin","male_mouth_5_smirk","male_mouth_6_calm","male_mouth_7_soft_smile","male_mouth_8_open_laugh","male_mouth_9_pout","male_mouth_10_surprise"],
"pants":["male_pants_3_cargo","male_pants_role_workshop_doubleknee","male_pants_4_hiking_shorts","male_pants_role_grocer_slacks","male_pants_role_blacksmith_trousers","male_pants_5_jeans","male_pants_6_chino","male_pants_7_sweatpants","male_pants_8_wide","male_pants_9_cargo_shorts","male_pants_10_carpenter","male_pants_11_corduroy","male_pants_12_cropped_chino","male_pants_role_ranger_patrol","male_pants_role_chef_check","male_pants_role_angler_waders","male_pants_13_jogger_cargo","male_pants_14_athletic_shorts"],
"shirt":["male_shirt_4_plaid_inner","male_shirt_5_henley","male_shirt_role_workshop_chambray","male_shirt_role_grocer_standcollar","male_shirt_role_outfitter_field","male_shirt_role_blacksmith_tunic","male_shirt_role_reporter_necktie","male_shirt_6_crewtee","male_shirt_7_knit","male_shirt_8_polo","male_shirt_9_turtleneck","male_shirt_10_oxford","male_shirt_11_striped","male_shirt_12_pocket_tee","male_shirt_role_ranger_uniform","male_shirt_role_chef_coat","male_shirt_13_aloha","male_shirt_14_raglan","male_shirt_15_tank","male_shirt_16_camp_tee","male_shirt_17_stripe_tee","male_shirt_18_safari_short","male_shirt_19_tiedye_tee","male_shirt_role_courier_polo"],
"shoes":["male_shoes_3_hiking","male_shoes_role_workshop_mocboot","male_shoes_4_camp_clog","male_shoes_role_grocer_oxford","male_shoes_role_blacksmith_boots","male_shoes_5_sneakers","male_shoes_6_loafers","male_shoes_7_hightop","male_shoes_8_chelsea","male_shoes_9_rain_boots","male_shoes_10_camp_sandals","male_shoes_role_ranger_boots","male_shoes_role_chef_clogs","male_shoes_role_angler_boots"],
"back":["male_back_1_hiking_pack","male_back_2_daypack","male_back_3_bedroll","male_back_4_messenger","male_back_role_musician_guitar","male_back_role_forager_basket"],
"neck":["male_neck_1_scarf","male_neck_2_bandana","male_neck_3_towel","male_neck_4_camera","male_neck_role_photographer_camera","male_neck_role_courier_badge"],
"animation": {
"standing": ["male_idle_1", "male_idle_2", "male_idle_3", "male_idle_4"],
"walking": ["male_walk"],
"seated": ["male_seat_1", "male_seat_2", "male_seat_3"],
"working": ["male_working_1", "male_working_2", "male_working_3", "male_working_4"],
"sleeping": ["male_sleep"]}},
"female":{"belt":["female_belt_5_leather","female_belt_6_canvas","female_belt_role_workshop_toolbelt","female_belt_utility_1","female_belt_7_fannypack","female_belt_8_canteen","female_belt_9_carabiner","female_belt_role_ranger_radio"],
"browns":["female_browns_1","female_browns_2","female_browns_3","female_browns_4","female_browns_5_thick","female_browns_6_gentle","female_browns_7_arch","female_browns_8_sharp","female_browns_9_worried","female_browns_10_furrowed"],
"eyes":["female_eye_1","female_eye_2","female_eye_3","female_eye_4_smile","female_eye_5_relaxed","female_eye_6_almond","female_eye_7_bright","female_eye_8_focused","female_eye_9_wink","female_eye_10_sleepy"],
"glasses":["female_glasses_role_workshop_goggles", "female_glasses_4_sunglasses", "female_glasses_role_grocer_round", "female_glasses_role_reporter_browline", "female_glasses_5_everyday", "female_glasses_6_round", "female_glasses_7_aviator", "female_glasses_8_halfrim", "female_glasses_role_angler_polarized"],
"hair":["female_hair_1","female_hair_2","female_hair_3","female_hair_4","female_hair_5","female_hair_6", "female_hair_7", "female_hair_8", "female_hair_9_frenchbob", "female_hair_10_ponytail", "female_hair_11_lowbun", "female_hair_12_braids", "female_hair_13_waves", "female_hair_14_pixie", "female_hair_15_clavicle", "female_hair_16_halfup", "female_hair_17_buns", "female_hair_18_wolf", "female_hair_19_grandma_bun", "female_hair_20_short_perm", "female_hair_21_bob_mature"],
"helmet":["female_hat_1_boonie", "female_hat_role_workshop_cap", "female_hat_2_beanie", "female_hat_role_grocer_newsboy", "female_hat_role_outfitter_trail", "female_hat_role_blacksmith_bandana", "female_hat_role_reporter_beret", "female_hat_3_baseball", "female_hat_4_straw", "female_hat_5_ushanka", "female_hat_6_pom_beanie", "female_hat_7_headband", "female_hat_role_ranger_campaign", "female_hat_role_chef_toque", "female_hat_role_angler_sun", "female_hat_8_bucket_knit", "female_hat_role_musician_fedora", "female_hat_role_forager_conical", "female_hat_role_photographer_cap", "female_hat_role_courier_cap"],
"jacket": ["female_jacket_3_plaid", "female_jacket_4_anorak", "female_jacket_role_workshop_apron", "female_jacket_5_fleece_vest", "female_jacket_role_grocer_vest_apron", "female_jacket_role_outfitter_vest", "female_jacket_role_blacksmith_apron", "female_jacket_role_reporter_trench", "female_jacket_6_hoodie", "female_jacket_7_chore", "female_jacket_8_cardigan", "female_jacket_9_denim", "female_jacket_10_puffer_vest", "female_jacket_11_puffer", "female_jacket_12_poncho", "female_jacket_13_parka", "female_jacket_14_bomber", "female_jacket_role_ranger_vest", "female_jacket_role_chef_apron", "female_jacket_role_angler_vest", "female_jacket_15_sweater_vest", "female_jacket_16_coach", "female_jacket_17_overcoat", "female_jacket_role_musician_fringe", "female_jacket_role_forager_smock", "female_jacket_role_photographer_vest", "female_jacket_role_courier_hi_vis"],
"mouth":["female_mouth_1","female_mouth_2","female_mouth_3","female_mouth_4","female_mouth_5_grin","female_mouth_6_smirk","female_mouth_7_calm","female_mouth_8_soft_smile","female_mouth_9_open_laugh","female_mouth_10_pout","female_mouth_11_surprise"],
"pants":["female_pants_4_cargo","female_pants_role_workshop_doubleknee","female_pants_5_hiking_shorts","female_pants_role_grocer_slacks","female_pants_role_blacksmith_trousers","female_pants_6_jeans","female_pants_7_chino","female_pants_8_sweatpants","female_pants_9_midi_skirt","female_pants_10_wide","female_pants_11_cargo_shorts","female_pants_12_pleated_skirt","female_pants_13_cropped_wide","female_pants_role_ranger_patrol","female_pants_role_chef_check","female_pants_role_angler_waders","female_pants_14_jogger_cargo","female_pants_15_denim_skirt"],
"shirt":["female_shirt_6_plaid_inner","female_shirt_7_henley","female_shirt_role_workshop_chambray","female_shirt_role_grocer_standcollar","female_shirt_role_outfitter_field","female_shirt_role_blacksmith_tunic","female_shirt_role_reporter_necktie","female_shirt_8_crewtee","female_shirt_9_knit","female_shirt_10_polo","female_shirt_11_turtleneck","female_shirt_12_oxford","female_shirt_13_striped","female_shirt_14_tank","female_shirt_role_ranger_uniform","female_shirt_role_chef_coat","female_shirt_15_aloha","female_shirt_16_raglan","female_shirt_17_camp_tee","female_shirt_18_stripe_tee","female_shirt_19_safari_short","female_shirt_20_tiedye_tee","female_shirt_21_ringer_tee","female_shirt_role_courier_polo"],
"shoes":["female_shoes_4_hiking","female_shoes_role_workshop_mocboot","female_shoes_5_camp_clog","female_shoes_role_grocer_oxford","female_shoes_role_blacksmith_boots","female_shoes_6_sneakers","female_shoes_7_loafers","female_shoes_8_hightop","female_shoes_9_chelsea","female_shoes_10_rain_boots","female_shoes_11_camp_sandals","female_shoes_role_ranger_boots","female_shoes_role_chef_clogs","female_shoes_role_angler_boots"],
"back":["female_back_1_hiking_pack","female_back_2_daypack","female_back_3_bedroll","female_back_4_messenger","female_back_role_musician_guitar","female_back_role_forager_basket"],
"neck":["female_neck_1_scarf","female_neck_2_bandana","female_neck_3_towel","female_neck_4_camera","female_neck_role_photographer_camera","female_neck_role_courier_badge"],
"animation":{
"standing": ["female_idle_1", "female_idle_2", "female_idle_3", "female_idle_4"],
"walking": ["female_walk"],
"seated": ["female_seat_1", "female_seat_2", "female_seat_3"],
"working": ["female_working_1", "female_working_2", "female_working_3", "female_working_4"],
"sleeping": ["female_sleep"]}}}

# "standing", "seated", "working", "sleeping"

const PERSONA = {
"SKIN_COLOR" : ["dfd2c8", "ffe4d1", "ffc399", "ebc2a6", "e2c1aa", "ffcba7","ffba8a", "e19d66","bf7942","935d34","6d4425"],
"EYES_COLOR" : ["0b0908","21140a","4e2e18","5d5737","1c4522","144954","2d393f"],
"MOUTH_COLOR" : ["a44c2e", "994220", "e26060", "de4d4d", "ca3636", "881919"],
"HAIR_COLOR" : ["adadad", "c6c4be", "8e8a84", "e1dd78", "d45d2e", "92562b", "6a4830", "2a221f", "531103", "353535","141414"]}

const SENIOR_HAIR_COLORS := ["d4d2cc", "b5b2aa", "8f8c86", "6b6863", "c8c2b6"]
const SENIOR_HAIR_SUFFIXES := ["_receding", "_balding_ring", "_swept_senior", "_grandma_bun", "_short_perm", "_bob_mature"]

const SEASON_KEYS: Array[String] = ["all", "spring", "summer", "autumn", "winter"]
const SEASON_LABELS: Array[String] = ["季节：全部", "季节：春", "季节：夏", "季节：秋", "季节：冬"]

const SEASON_PALETTES := {
	"spring": ["7ea681", "b5c99a", "e8dfca", "89a8b2", "d6a99d", "607d8b", "c9b79c", "5c7c66"],
	"summer": ["e6ccb2", "7fb3b8", "d9a05b", "8fb996", "e07a5f", "f2e8cf", "5c8ab5", "d4b483"],
	"autumn": ["9c6644", "b07d4f", "7f5539", "6b705c", "a47148", "bc6c25", "5c6b57", "8d5b4c"],
	"winter": ["3d4c5c", "5b6b7c", "7a3b3b", "3c5446", "6b5b4e", "4a4e57", "8b6e54", "d9d4cc"],
}

const NEUTRAL_BOTTOM_PALETTES := {
	"all": ["2f3b47", "3a4654", "4a4e57", "5c5346", "7a6a53", "4d5645", "2b3038", "8c7b62"],
	"spring": ["3b4c5e", "6e6556", "8d826e", "4b594b", "3d4652", "a89b84"],
	"summer": ["4d647a", "b8a484", "9c8b6e", "586358", "3e4d5e", "cfc2a8"],
	"autumn": ["3a434d", "5c4a3a", "4a5244", "6e5b46", "2e333a", "7a6852"],
	"winter": ["2a323b", "3d3b38", "36404a", "4a3d33", "2f3a36", "524c44"],
}

const SEASON_ACCENT_PALETTES := {
	"all": ["c85a46", "d99b38", "4c8c78", "5b7fa6", "a64b4b", "c9b48a", "6f8c56"],
	"spring": ["d97a66", "6fa88e", "e0b85c", "739bb8", "c98d7c", "f0e6d2"],
	"summer": ["e06a4f", "4fa3a8", "e8b948", "5d8ec2", "f2e8cf", "74ab78"],
	"autumn": ["c45b33", "d1943b", "8c3b3b", "587556", "d4b88c", "9e5438"],
	"winter": ["a83b3b", "c98c3e", "4b7368", "d6cec2", "6b8096", "8c4d3e"],
}

const SEASON_RULES := {
	"spring": {
		"jacket_chance": 0.55,
		"helmet_chance": 0.30,
		"glasses_chance": 0.28,
		"back_chance": 0.45,
		"neck_chance": 0.30,
		"belt_chance": 0.48,
		"shirt": ["_crewtee", "_polo", "_henley", "_oxford", "_striped", "_raglan", "_pocket_tee", "_camp_tee", "_stripe_tee", "_safari_short", "_ringer_tee", "_plaid_inner"],
		"jacket": ["_plaid", "_anorak", "_hoodie", "_chore", "_cardigan", "_denim", "_poncho", "_bomber", "_sweater_vest", "_coach"],
		"pants": ["_jeans", "_chino", "_cargo", "_wide", "_carpenter", "_cropped_chino", "_cropped_wide", "_jogger_cargo", "_midi_skirt", "_pleated_skirt", "_denim_skirt"],
		"shoes": ["_sneakers", "_loafers", "_hightop", "_hiking", "_camp_clog", "_rain_boots"],
		"helmet": ["_boonie", "_baseball", "_headband", "_bucket_knit"],
		"back": ["_daypack", "_messenger", "_hiking_pack", "_bedroll"],
		"neck": ["_bandana", "_camera", "_towel"],
	},
	"summer": {
		"jacket_chance": 0.10,
		"helmet_chance": 0.42,
		"glasses_chance": 0.45,
		"back_chance": 0.48,
		"neck_chance": 0.36,
		"belt_chance": 0.52,
		"shirt": ["_crewtee", "_polo", "_pocket_tee", "_aloha", "_tank", "_camp_tee", "_stripe_tee", "_safari_short", "_tiedye_tee", "_ringer_tee"],
		"jacket": ["_poncho", "_denim", "_cardigan"],
		"pants": ["_hiking_shorts", "_cargo_shorts", "_athletic_shorts", "_cropped_chino", "_cropped_wide", "_pleated_skirt", "_denim_skirt", "_chino"],
		"shoes": ["_camp_sandals", "_sneakers", "_camp_clog", "_loafers", "_rain_boots"],
		"helmet": ["_straw", "_boonie", "_baseball", "_headband"],
		"back": ["_daypack", "_bedroll", "_messenger", "_hiking_pack"],
		"neck": ["_towel", "_bandana", "_camera"],
	},
	"autumn": {
		"jacket_chance": 0.78,
		"helmet_chance": 0.36,
		"glasses_chance": 0.30,
		"back_chance": 0.44,
		"neck_chance": 0.45,
		"belt_chance": 0.45,
		"shirt": ["_plaid_inner", "_henley", "_knit", "_turtleneck", "_oxford", "_striped", "_raglan", "_crewtee", "_camp_tee"],
		"jacket": ["_plaid", "_anorak", "_fleece_vest", "_hoodie", "_chore", "_cardigan", "_denim", "_puffer_vest", "_bomber", "_sweater_vest", "_coach", "_overcoat"],
		"pants": ["_jeans", "_chino", "_cargo", "_sweatpants", "_wide", "_carpenter", "_corduroy", "_jogger_cargo", "_midi_skirt"],
		"shoes": ["_hiking", "_chelsea", "_hightop", "_loafers", "_sneakers", "_rain_boots"],
		"helmet": ["_beanie", "_bucket_knit", "_boonie", "_baseball", "_pom_beanie"],
		"back": ["_hiking_pack", "_daypack", "_messenger", "_bedroll"],
		"neck": ["_scarf", "_bandana", "_camera"],
	},
	"winter": {
		"jacket_chance": 0.94,
		"helmet_chance": 0.58,
		"glasses_chance": 0.25,
		"back_chance": 0.40,
		"neck_chance": 0.68,
		"belt_chance": 0.35,
		"shirt": ["_turtleneck", "_knit", "_oxford", "_striped", "_henley", "_plaid_inner"],
		"jacket": ["_parka", "_puffer", "_overcoat", "_puffer_vest", "_fleece_vest", "_hoodie", "_chore", "_bomber", "_cardigan"],
		"pants": ["_corduroy", "_jeans", "_cargo", "_sweatpants", "_carpenter", "_wide", "_jogger_cargo"],
		"shoes": ["_hiking", "_chelsea", "_hightop", "_rain_boots"],
		"helmet": ["_ushanka", "_pom_beanie", "_beanie", "_bucket_knit"],
		"back": ["_hiking_pack", "_daypack", "_bedroll"],
		"neck": ["_scarf", "_bandana"],
	},
}

const SHOES_COLOR = ["181818", "424242", "210505", "2f1a08", "062524", "39270d", "989898"]

const CLOTHES_BASE_COLOR = ["d2d2d2", "3c3c3c", "a82020", "5d8f1b", "1b4c07", "142835", "204760", "3b7d7f", "b6b01a", "68820b", "aa1a02", "8a103b"]

const STYLE = {
	"DARK": ["2C3333", "395B64", "A5C9CA", "21353B"],
	"EVIL": ["040303", "461111", "A13333", "B3541E"],
	"PEACE": ["F0EBE3", "E4DCCF", "7D9D9C", "576F72"],
	"EARTH": ["87805E", "B09B71", "D8CCA3", "EDDFB3"],
	"FIRE": ["630606", "890F0D", "E83A14", "D9CE3F"],
	"NAVAL": ["009DAE", "71DFE7", "C2FFF9", "FFE652"],
	"LIGHT": ["F4F9F9", "CCF2F4", "A4EBF3", "AAAAAA"],
	"NONE": ["", "", "", ""],
}

const STYLES = ["DARK", "EVIL", "PEACE", "EARTH", "FIRE", "NAVAL", "LIGHT"]

#enum npc_type { FEMALE_STANDARD = 1, MALE_STANDARD = 2}



#func _ready():
#	load_body_dictionary()
#	get_color_by_style("DARK")


func get_skin_color():
	return PERSONA.SKIN_COLOR[randi() % PERSONA.SKIN_COLOR.size()]

func get_eyes_color():
	return PERSONA.EYES_COLOR[randi() % PERSONA.EYES_COLOR.size()]

func get_mouth_color():
	return PERSONA.MOUTH_COLOR[randi() % PERSONA.MOUTH_COLOR.size()]

func get_hair_color():
	return PERSONA.HAIR_COLOR[randi() % PERSONA.HAIR_COLOR.size()]


func get_color_by_style(style: String):
	var cc: Color = Color(STYLE[style][randi()%STYLE[style].size()])
	
	var v1: float = clamp(cc.r + 0.05 - (0.1*randf()), 0.0, 1.0)
	var v2: float = clamp(cc.g + 0.05 - (0.1*randf()), 0.0, 1.0)
	var v3: float = clamp(cc.b + 0.05 - (0.1*randf()), 0.0, 1.0)

	return Color(v1, v2, v3)


func get_animation(npc_type: String, animation_group: String):
	var animation_selected = BODY_PARTS[npc_type].animation[animation_group][randi()%BODY_PARTS[npc_type].animation[animation_group].size()]
	return animation_selected


func get_randomizable_parts(npc_type: String, slot: String) -> Array:
	if not BODY_PARTS.has(npc_type) or not BODY_PARTS[npc_type].has(slot):
		return []
	var pool: Array = []
	for part_name in BODY_PARTS[npc_type][slot]:
		if typeof(part_name) == TYPE_STRING and String(part_name).find("role_") == -1:
			pool.append(part_name)
	return pool


func pick_random_part(npc_type: String, slot: String) -> String:
	var pool: Array = get_randomizable_parts(npc_type, slot)
	if pool.is_empty():
		return ""
	return String(pool[randi() % pool.size()])


func is_overshirt_jacket(part_key: String) -> bool:
	return part_key.ends_with("_jacket_3_plaid")


func is_belt_covered_jacket(part_key: String) -> bool:
	return (
		part_key.ends_with("_jacket_3_plaid")
		or part_key.ends_with("_jacket_4_anorak")
		or part_key.ends_with("_jacket_5_fleece_vest")
		or part_key.ends_with("_jacket_6_hoodie")
		or part_key.ends_with("_jacket_7_chore")
		or part_key.ends_with("_jacket_8_cardigan")
		or part_key.ends_with("_jacket_10_puffer_vest")
		or part_key.ends_with("_jacket_11_puffer")
		or part_key.ends_with("_jacket_12_poncho")
		or part_key.ends_with("_jacket_13_parka")
		or part_key.ends_with("_jacket_15_sweater_vest")
		or part_key.ends_with("_jacket_16_coach")
		or part_key.ends_with("_jacket_17_overcoat")
		or part_key.ends_with("_jacket_role_workshop_apron")
		or part_key.ends_with("_jacket_role_grocer_vest_apron")
		or part_key.ends_with("_jacket_role_blacksmith_apron")
		or part_key.ends_with("_jacket_role_reporter_trench")
		or part_key.ends_with("_jacket_role_chef_apron")
		or part_key.ends_with("_jacket_role_angler_vest")
		or part_key.ends_with("_jacket_role_forager_smock")
		or part_key.ends_with("_jacket_role_courier_hi_vis")
	)


const LEGACY_PART_FALLBACK := {
	"male_hair_5": "male_hair_5_crop",
	"male_hair_7": "male_hair_6_curtain",
	"male_hair_8": "male_hair_7_sidepart",
	"female_hair_9": "female_hair_9_frenchbob",
	"male_shirt_1": "male_shirt_6_crewtee",
	"male_shirt_2": "male_shirt_7_knit",
	"male_shirt_3": "male_shirt_8_polo",
	"male_jacket_1": "male_jacket_7_chore",
	"male_jacket_2": "male_jacket_6_hoodie",
	"male_pants_1": "male_pants_5_jeans",
	"male_pants_2": "male_pants_6_chino",
	"male_shoes_1": "male_shoes_5_sneakers",
	"male_shoes_2": "male_shoes_6_loafers",
	"male_belt_1": "male_belt_5_leather",
	"male_belt_2": "male_belt_5_leather",
	"male_belt_3": "male_belt_6_canvas",
	"male_belt_4": "male_belt_6_canvas",
	"male_glasses_1": "male_glasses_5_everyday",
	"male_glasses_3": "male_glasses_5_everyday",
	"female_body_1": "female_shirt_8_crewtee",
	"female_body_2": "female_shirt_8_crewtee",
	"female_shirt_1": "female_shirt_8_crewtee",
	"female_shirt_2": "female_shirt_9_knit",
	"female_shirt_3": "female_shirt_10_polo",
	"female_shirt_4": "female_shirt_9_knit",
	"female_shirt_5": "female_shirt_8_crewtee",
	"female_jacket_1": "female_jacket_7_chore",
	"female_jacket_2": "female_jacket_6_hoodie",
	"female_pants_1": "female_pants_6_jeans",
	"female_pants_2": "female_pants_7_chino",
	"female_pants_3": "female_pants_6_jeans",
	"female_shoes_1": "female_shoes_6_sneakers",
	"female_shoes_2": "female_shoes_6_sneakers",
	"female_shoes_3": "female_shoes_7_loafers",
	"female_belt_1": "female_belt_5_leather",
	"female_belt_2": "female_belt_5_leather",
	"female_belt_3": "female_belt_6_canvas",
	"female_belt_4": "female_belt_6_canvas",
	"female_glasses_2": "female_glasses_5_everyday",
	"female_glasses_3": "female_glasses_5_everyday",
}


static func resolve_part_key(part_key: String) -> String:
	return String(LEGACY_PART_FALLBACK.get(part_key, part_key))


func pick_random_shirt_for_jacket(npc_type: String, jacket_key: String) -> String:
	var is_plaid := is_overshirt_jacket(jacket_key)
	var is_anorak := jacket_key.ends_with("_jacket_4_anorak")
	if not is_plaid and not is_anorak:
		return pick_random_part(npc_type, "shirt")
	var pool: Array = []
	for part_name in get_randomizable_parts(npc_type, "shirt"):
		var s := String(part_name)
		if s.ends_with("_plaid_inner"):
			continue
		pool.append(s)
	if pool.is_empty():
		return pick_random_part(npc_type, "shirt")
	return String(pool[randi() % pool.size()])


func is_senior_hair(hair_key: String) -> bool:
	for suf in SENIOR_HAIR_SUFFIXES:
		if hair_key.ends_with(suf):
			return true
	return false


func get_senior_hair_parts(gender: String) -> Array:
	var out: Array = []
	for h in get_randomizable_parts(gender, "hair"):
		if is_senior_hair(str(h)):
			out.append(h)
	return out


func get_hair_color_for_hair(hair_key: String) -> String:
	if is_senior_hair(hair_key) and randf() < 0.72:
		return String(SENIOR_HAIR_COLORS[randi() % SENIOR_HAIR_COLORS.size()])
	return get_hair_color()


func get_season_color(season: String, fallback_style: String = "EARTH") -> Color:
	var sk := season.to_lower()
	if not SEASON_PALETTES.has(sk):
		return get_color_by_style(fallback_style)
	var pal: Array = SEASON_PALETTES[sk]
	var cc := Color(String(pal[randi() % pal.size()]))
	var v1: float = clamp(cc.r + 0.04 - (0.08 * randf()), 0.0, 1.0)
	var v2: float = clamp(cc.g + 0.04 - (0.08 * randf()), 0.0, 1.0)
	var v3: float = clamp(cc.b + 0.04 - (0.08 * randf()), 0.0, 1.0)
	return Color(v1, v2, v3)


static func color_distance(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return sqrt(0.30 * dr * dr + 0.59 * dg * dg + 0.11 * db * db)


func pick_contrasting_color(hex_pool: Array, avoid: Array = [], min_dist: float = 0.22, jitter: float = 0.04) -> Color:
	if hex_pool.is_empty():
		return Color("7f8c8d")
	var best_col := Color(String(hex_pool[randi() % hex_pool.size()]))
	var best_score: float = -1.0
	var attempts := mini(hex_pool.size() * 2, 16)
	for _i in range(attempts):
		var raw := Color(String(hex_pool[randi() % hex_pool.size()]))
		var cand := Color(
			clampf(raw.r + jitter - (2.0 * jitter * randf()), 0.0, 1.0),
			clampf(raw.g + jitter - (2.0 * jitter * randf()), 0.0, 1.0),
			clampf(raw.b + jitter - (2.0 * jitter * randf()), 0.0, 1.0)
		)
		var min_d := 9.9
		for av in avoid:
			var av_c: Color = Color(av) if av is String else av
			min_d = minf(min_d, color_distance(cand, av_c))
		if avoid.is_empty() or min_d >= min_dist:
			return cand
		if min_d > best_score:
			best_score = min_d
			best_col = cand
	return best_col


func get_season_bottom_color(season: String, avoid: Array = []) -> Color:
	var sk := season.to_lower()
	var pool: Array = NEUTRAL_BOTTOM_PALETTES[sk] if NEUTRAL_BOTTOM_PALETTES.has(sk) else NEUTRAL_BOTTOM_PALETTES["all"]
	return pick_contrasting_color(pool, avoid, 0.18, 0.03)


func get_season_main_color(season: String, fallback_style: String = "EARTH", avoid: Array = []) -> Color:
	var sk := season.to_lower()
	var pool: Array = SEASON_PALETTES[sk] if SEASON_PALETTES.has(sk) else STYLE.get(fallback_style, SEASON_PALETTES["autumn"])
	return pick_contrasting_color(pool, avoid, 0.24, 0.04)


func get_season_accent_color(season: String, avoid: Array = []) -> Color:
	var sk := season.to_lower()
	var pool: Array = SEASON_ACCENT_PALETTES[sk] if SEASON_ACCENT_PALETTES.has(sk) else SEASON_ACCENT_PALETTES["all"]
	return pick_contrasting_color(pool, avoid, 0.26, 0.04)


func derive_accent_color(primary: Color, season: String = "all") -> Color:
	if randf() < 0.55:
		# Harmonious seasonal pop accent contrasting against primary
		return get_season_accent_color(season, [primary])
	# Tasteful lighter cream/trim or deeper tone-on-tone contrast
	var luma := 0.299 * primary.r + 0.587 * primary.g + 0.114 * primary.b
	if luma < 0.42:
		return primary.lerp(Color(0.92, 0.89, 0.82), 0.55)
	return primary.darkened(0.42)


const PART_ZH_DICT := {
	# Back & Neck
	"hiking_pack": "大型登山包",
	"daypack": "日用双肩包",
	"bedroll": "斜挎睡袋卷",
	"messenger": "斜挎邮差包",
	"musician_guitar": "民谣吉他",
	"forager_basket": "采摘背篓",
	"scarf": "针织围巾",
	"bandana": "三角领巾",
	"towel": "搭肩毛巾",
	"camera": "复古相机",
	"photographer_camera": "长焦单反",
	"courier_badge": "快递工牌",
	# Jackets
	"plaid": "格子衬衫外套",
	"anorak": "套头冲锋衣",
	"fleece_vest": "抓绒马甲",
	"hoodie": "连帽卫衣",
	"chore": "工装夹克",
	"cardigan": "针织开衫",
	"denim": "牛仔外套",
	"puffer_vest": "羽绒马甲",
	"puffer": "羽绒服",
	"poncho": "雨衣斗篷",
	"parka": "派克棉服",
	"bomber": "飞行员夹克",
	"sweater_vest": "毛衣背心",
	"coach": "教练夹克",
	"overcoat": "长款大衣",
	"workshop_apron": "木工围裙",
	"grocer_vest_apron": "杂货马甲围裙",
	"outfitter_vest": "装备商马甲",
	"blacksmith_apron": "铁匠皮围裙",
	"reporter_trench": "记者风衣",
	"ranger_vest": "护林员马甲",
	"chef_apron": "厨师围裙",
	"angler_vest": "钓鱼马甲",
	"musician_fringe": "流苏演出服",
	"forager_smock": "采摘罩衫",
	"photographer_vest": "摄影师马甲",
	"courier_hi_vis": "反光工作服",
	# Shirts
	"plaid_inner": "格子内搭",
	"henley": "亨利衫",
	"crewtee": "圆领T恤",
	"knit": "针织毛衣",
	"polo": "Polo衫",
	"turtleneck": "高领毛衣",
	"oxford": "牛津衬衫",
	"striped": "海魂条纹衫",
	"pocket_tee": "口袋T恤",
	"aloha": "夏威夷花衬衫",
	"raglan": "插肩七分袖",
	"tank": "无袖背心",
	"camp_tee": "露营印花T恤",
	"stripe_tee": "夏日条纹T恤",
	"safari_short": "短袖猎装衫",
	"tiedye_tee": "扎染T恤",
	"ringer_tee": "撞色滚边T恤",
	"workshop_chambray": "工装青年布衫",
	"grocer_standcollar": "立领商贩衫",
	"outfitter_field": "户外野战衫",
	"blacksmith_tunic": "铁匠粗布衫",
	"reporter_necktie": "领带衬衫",
	"ranger_uniform": "护林员制服",
	"chef_coat": "厨师白褂",
	"courier_polo": "快递Polo衫",
	# Pants & Skirts
	"cargo": "工装长裤",
	"hiking_shorts": "徒步短裤",
	"jeans": "牛仔裤",
	"chino": "休闲卡其裤",
	"sweatpants": "运动卫裤",
	"wide": "阔腿裤",
	"cargo_shorts": "工装短裤",
	"carpenter": "护膝木工裤",
	"corduroy": "灯芯绒裤",
	"cropped_chino": "九分卡其裤",
	"cropped_wide": "九分阔腿裤",
	"jogger_cargo": "束脚工装裤",
	"athletic_shorts": "运动短裤",
	"midi_skirt": "中长半身裙",
	"pleated_skirt": "百褶短裙",
	"denim_skirt": "牛仔半裙",
	"workshop_doubleknee": "双膝工装裤",
	"grocer_slacks": "商贩西裤",
	"blacksmith_trousers": "铁匠护膝裤",
	"ranger_patrol": "护林巡逻裤",
	"chef_check": "厨师格子裤",
	"angler_waders": "涉水背带裤",
	# Shoes
	"hiking": "登山鞋",
	"camp_clog": "营地洞洞鞋",
	"sneakers": "运动鞋",
	"loafers": "乐福鞋",
	"hightop": "高帮帆布鞋",
	"chelsea": "切尔西靴",
	"rain_boots": "防雨胶靴",
	"camp_sandals": "户外凉鞋",
	"workshop_mocboot": "工装靴",
	"grocer_oxford": "牛津皮鞋",
	"blacksmith_boots": "铁匠重靴",
	"ranger_boots": "护林军靴",
	"chef_clogs": "厨师防滑鞋",
	"angler_boots": "涉水胶靴",
	# Hats
	"boonie": "奔尼渔夫帽",
	"beanie": "针织冷帽",
	"baseball": "棒球帽",
	"straw": "草帽",
	"ushanka": "雷锋毛帽",
	"pom_beanie": "毛球冷帽",
	"headband": "运动发带",
	"bucket_knit": "针织盆帽",
	"workshop_cap": "工装鸭舌帽",
	"grocer_newsboy": "报童帽",
	"outfitter_trail": "户外宽檐帽",
	"blacksmith_bandana": "铁匠头巾",
	"reporter_beret": "贝雷帽",
	"ranger_campaign": "护林阔檐帽",
	"chef_toque": "厨师高帽",
	"angler_sun": "垂钓遮阳帽",
	"musician_fedora": "礼帽",
	"forager_conical": "竹编斗笠",
	"photographer_cap": "反戴鸭舌帽",
	"courier_cap": "快递帽",
	# Belts & Glasses
	"leather": "皮带",
	"canvas": "帆布腰带",
	"utility_1": "多功能腰带",
	"fannypack": "腰包",
	"canteen": "水壶腰带",
	"carabiner": "登山扣腰带",
	"workshop_toolbelt": "工具腰带",
	"ranger_radio": "对讲机腰带",
	"sunglasses": "墨镜",
	"everyday": "日常方框镜",
	"round": "圆框眼镜",
	"aviator": "飞行员墨镜",
	"halfrim": "半框眼镜",
	"workshop_goggles": "护目镜",
	"grocer_round": "圆框老花镜",
	"reporter_browline": "眉框眼镜",
	"angler_polarized": "偏光太阳镜",
	# Hair & Facial & Expressions
	"crop": "利落短发",
	"curtain": "中分碎发",
	"sidepart": "三七偏分",
	"manbun": "丸子头",
	"layered": "层次中短发",
	"buzz": "寸头",
	"quiff": "飞机头",
	"comma": "逗号刘海",
	"curly": "自然卷发",
	"mullet": "狼尾短发",
	"receding": "后移发际线(老年)",
	"balding_ring": "地中海(老年)",
	"swept_senior": "大背头(老年)",
	"frenchbob": "法式波波头",
	"ponytail": "高马尾",
	"lowbun": "低发髻",
	"braids": "双麻花辫",
	"waves": "波浪长发",
	"pixie": "精灵短发",
	"clavicle": "锁骨发",
	"halfup": "半扎发",
	"buns": "双丸子头",
	"wolf": "狼尾中长发",
	"grandma_bun": "盘发发髻(老年)",
	"short_perm": "短卷烫发(老年)",
	"bob_mature": "熟龄波波头(老年)",
	"boxed": "方络腮胡",
	"goatee": "山羊胡",
	"chinstrap": "下巴环胡",
	"handlebar": "八字翘胡",
	"stubble": "络腮胡茬",
	"mustache_neat": "修整小胡子",
	"full_trim": "修剪大胡子",
	"blacksmith_1": "铁匠浓胡",
	"smile": "微笑",
	"relaxed": "放松",
	"almond": "杏仁眼",
	"bright": "明亮",
	"focused": "专注",
	"wink": "眨眼",
	"sleepy": "困倦",
	"grin": "露齿笑",
	"smirk": "坏笑",
	"calm": "平静",
	"soft_smile": "浅笑",
	"open_laugh": "大笑",
	"pout": "嘟嘴",
	"surprise": "惊讶",
	"thick": "浓眉",
	"gentle": "温柔眉",
	"arch": "挑眉",
	"sharp": "剑眉",
	"worried": "八字忧愁眉",
	"furrowed": "紧锁眉头",
}


static func get_human_part_name(part_key: String, slot: String = "") -> String:
	if part_key == "":
		return "(无)"
	var s := part_key
	for pref in ["male_", "female_"]:
		if s.begins_with(pref):
			s = s.substr(pref.length())
			break
	var slot_prefixes := [slot + "_", "hat_", "beard_", "eye_"]
	for sp in slot_prefixes:
		if sp != "_" and s.begins_with(sp):
			s = s.substr(sp.length())
			break
	var is_role := s.begins_with("role_")
	if is_role:
		s = s.substr(5)
	var toks := s.split("_", false)
	var clean_toks: PackedStringArray = PackedStringArray()
	for i in range(toks.size()):
		if i == 0 and toks[i].is_valid_int() and toks.size() > 1:
			continue
		clean_toks.append(toks[i])
	var stem := "_".join(clean_toks)
	var zh := ""
	if PART_ZH_DICT.has(stem):
		zh = str(PART_ZH_DICT[stem])
	elif stem.is_valid_int():
		zh = "款式 " + stem
	else:
		var cap := PackedStringArray()
		for t in clean_toks:
			cap.append(t.capitalize())
		zh = " ".join(cap) if not cap.is_empty() else part_key
	return ("[职业] " + zh) if is_role else zh


func get_randomizable_parts_for_season(npc_type: String, slot: String, season: String = "all") -> Array:
	var base_pool: Array = get_randomizable_parts(npc_type, slot)
	var sk := season.to_lower()
	if sk == "" or sk == "all" or not SEASON_RULES.has(sk):
		return base_pool
	var rule: Dictionary = SEASON_RULES[sk]
	if not rule.has(slot):
		return base_pool
	var suffixes: Array = rule[slot]
	var filtered: Array = []
	for part_name in base_pool:
		var pn := String(part_name)
		for suf in suffixes:
			if pn.ends_with(String(suf)):
				filtered.append(pn)
				break
	return filtered if not filtered.is_empty() else base_pool


func pick_random_part_for_season(npc_type: String, slot: String, season: String = "all") -> String:
	var pool: Array = get_randomizable_parts_for_season(npc_type, slot, season)
	if pool.is_empty():
		return ""
	return String(pool[randi() % pool.size()])


func pick_random_shirt_for_season_and_jacket(npc_type: String, jacket_key: String, season: String = "all") -> String:
	var pool: Array = get_randomizable_parts_for_season(npc_type, "shirt", season)
	var is_plaid := is_overshirt_jacket(jacket_key)
	var is_anorak := jacket_key.ends_with("_jacket_4_anorak")
	if is_plaid or is_anorak:
		var clean: Array = []
		for p in pool:
			if not String(p).ends_with("_plaid_inner"):
				clean.append(p)
		if not clean.is_empty():
			pool = clean
	if pool.is_empty():
		return pick_random_shirt_for_jacket(npc_type, jacket_key)
	return String(pool[randi() % pool.size()])
