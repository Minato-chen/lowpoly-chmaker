"""Blender pipeline for splitting, auditing, and exporting lowpoly-chmaker assets."""

import argparse
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree


SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
DEFAULT_SOURCE_BLEND = os.path.join(SCRIPT_DIR, "character_maker.blend")
DEFAULT_MESHES_DIR = os.path.normpath(os.path.join(SCRIPT_DIR, "..", "meshes"))

GENDER_CONFIGS = {
    "female": {
        "armature": "Armature_female",
        "base_mesh": "female",
        "action_prefixes": ("female_",),
        "action_exact": (),
        "out_split": "chmaker_female.blend",
        "out_overview": "overview_female.blend",
        "out_glb": "chmaker_female.glb",
        "collections": [
            ("00_Rig_Body", ["Armature_female", "female"]),
            (
                "01_Face",
                [
                    "female_eye_1",
                    "female_eye_2",
                    "female_eye_3",
                    "female_eye_4_smile",
                    "female_eye_5_relaxed",
                    "female_eye_6_almond",
                    "female_eye_7_bright",
                    "female_eye_8_focused",
                    "female_eye_9_wink",
                    "female_eye_10_sleepy",
                    "female_browns_1",
                    "female_browns_2",
                    "female_browns_3",
                    "female_browns_4",
                    "female_browns_5_thick",
                    "female_browns_6_gentle",
                    "female_browns_7_arch",
                    "female_browns_8_sharp",
                    "female_browns_9_worried",
                    "female_browns_10_furrowed",
                    "female_mouth_1",
                    "female_mouth_2",
                    "female_mouth_3",
                    "female_mouth_4",
                    "female_mouth_5_grin",
                    "female_mouth_6_smirk",
                    "female_mouth_7_calm",
                    "female_mouth_8_soft_smile",
                    "female_mouth_9_open_laugh",
                    "female_mouth_10_pout",
                    "female_mouth_11_surprise",
                ],
            ),
            (
                "02_Hair",
                [f"female_hair_{i}" for i in range(1, 9)]
                + [
                    "female_hair_9_frenchbob",
                    "female_hair_10_ponytail",
                    "female_hair_11_lowbun",
                    "female_hair_12_braids",
                    "female_hair_13_waves",
                    "female_hair_14_pixie",
                    "female_hair_15_clavicle",
                    "female_hair_16_halfup",
                    "female_hair_17_buns",
                    "female_hair_18_wolf",
                    "female_hair_19_grandma_bun",
                    "female_hair_20_short_perm",
                    "female_hair_21_bob_mature",
                    "female_hair_under_hat",
                ],
            ),
            ("02_Helmet", ["female_hat_1_boonie", "female_hat_role_workshop_cap", "female_hat_2_beanie", "female_hat_role_grocer_newsboy", "female_hat_role_outfitter_trail", "female_hat_role_blacksmith_bandana", "female_hat_role_reporter_beret", "female_hat_3_baseball", "female_hat_4_straw", "female_hat_5_ushanka", "female_hat_6_pom_beanie", "female_hat_7_headband", "female_hat_role_ranger_campaign", "female_hat_role_chef_toque", "female_hat_role_angler_sun", "female_hat_8_bucket_knit", "female_hat_role_musician_fedora", "female_hat_role_forager_conical", "female_hat_role_photographer_cap", "female_hat_role_courier_cap"]),
            ("03_Glasses", ["female_glasses_role_workshop_goggles", "female_glasses_4_sunglasses", "female_glasses_role_grocer_round", "female_glasses_role_reporter_browline", "female_glasses_5_everyday", "female_glasses_6_round", "female_glasses_7_aviator", "female_glasses_8_halfrim", "female_glasses_role_angler_polarized"]),
            (
                "04_Tops",
                [
                    "female_shirt_6_plaid_inner",
                    "female_shirt_7_henley",
                    "female_shirt_role_workshop_chambray",
                    "female_shirt_role_grocer_standcollar",
                    "female_shirt_role_outfitter_field",
                    "female_shirt_role_blacksmith_tunic",
                    "female_shirt_role_reporter_necktie",
                    "female_shirt_8_crewtee",
                    "female_shirt_9_knit",
                    "female_shirt_10_polo",
                    "female_shirt_11_turtleneck",
                    "female_shirt_12_oxford",
                    "female_shirt_13_striped",
                    "female_shirt_14_tank",
                    "female_shirt_role_ranger_uniform",
                    "female_shirt_role_chef_coat",
                    "female_shirt_15_aloha",
                    "female_shirt_16_raglan",
                    "female_shirt_17_camp_tee",
                    "female_shirt_18_stripe_tee",
                    "female_shirt_19_safari_short",
                    "female_shirt_20_tiedye_tee",
                    "female_shirt_21_ringer_tee",
                    "female_shirt_role_courier_polo",
                    "female_jacket_3_plaid",
                    "female_jacket_4_anorak",
                    "female_jacket_role_workshop_apron",
                    "female_jacket_5_fleece_vest",
                    "female_jacket_role_grocer_vest_apron",
                    "female_jacket_role_outfitter_vest",
                    "female_jacket_role_blacksmith_apron",
                    "female_jacket_role_reporter_trench",
                    "female_jacket_6_hoodie",
                    "female_jacket_7_chore",
                    "female_jacket_8_cardigan",
                    "female_jacket_9_denim",
                    "female_jacket_10_puffer_vest",
                    "female_jacket_11_puffer",
                    "female_jacket_12_poncho",
                    "female_jacket_13_parka",
                    "female_jacket_14_bomber",
                    "female_jacket_role_ranger_vest",
                    "female_jacket_role_chef_apron",
                    "female_jacket_role_angler_vest",
                    "female_jacket_15_sweater_vest",
                    "female_jacket_16_coach",
                    "female_jacket_17_overcoat",
                    "female_jacket_role_musician_fringe",
                    "female_jacket_role_forager_smock",
                    "female_jacket_role_photographer_vest",
                    "female_jacket_role_courier_hi_vis",
                ],
            ),
            ("05_Bottoms", ["female_pants_4_cargo", "female_pants_role_workshop_doubleknee", "female_pants_5_hiking_shorts", "female_pants_role_grocer_slacks", "female_pants_role_blacksmith_trousers", "female_pants_6_jeans", "female_pants_7_chino", "female_pants_8_sweatpants", "female_pants_9_midi_skirt", "female_pants_10_wide", "female_pants_11_cargo_shorts", "female_pants_12_pleated_skirt", "female_pants_13_cropped_wide", "female_pants_role_ranger_patrol", "female_pants_role_chef_check", "female_pants_role_angler_waders", "female_pants_14_jogger_cargo", "female_pants_15_denim_skirt"]),
            (
                "06_Belt_Shoes",
                [
                    "female_belt_role_workshop_toolbelt",
                    "female_belt_utility_1",
                    "female_belt_5_leather",
                    "female_belt_6_canvas",
                    "female_belt_7_fannypack",
                    "female_belt_8_canteen",
                    "female_belt_9_carabiner",
                    "female_belt_role_ranger_radio",
                    "female_shoes_4_hiking",
                    "female_shoes_role_workshop_mocboot",
                    "female_shoes_5_camp_clog",
                    "female_shoes_role_grocer_oxford",
                    "female_shoes_role_blacksmith_boots",
                    "female_shoes_6_sneakers",
                    "female_shoes_7_loafers",
                    "female_shoes_8_hightop",
                    "female_shoes_9_chelsea",
                    "female_shoes_10_rain_boots",
                    "female_shoes_11_camp_sandals",
                    "female_shoes_role_ranger_boots",
                    "female_shoes_role_chef_clogs",
                    "female_shoes_role_angler_boots",
                ],
            ),
            (
                "07_Back",
                [
                    "female_back_1_hiking_pack",
                    "female_back_2_daypack",
                    "female_back_3_bedroll",
                    "female_back_4_messenger",
                    "female_back_role_musician_guitar",
                    "female_back_role_forager_basket",
                ],
            ),
            (
                "08_Neck",
                [
                    "female_neck_1_scarf",
                    "female_neck_2_bandana",
                    "female_neck_3_towel",
                    "female_neck_4_camera",
                    "female_neck_role_photographer_camera",
                    "female_neck_role_courier_badge",
                ],
            ),
        ],
        "overview_rows": [
            ("00 Base", ["female"]),
            ("01 Eyes", ["female_eye_1", "female_eye_2", "female_eye_3", "female_eye_4_smile", "female_eye_5_relaxed", "female_eye_6_almond", "female_eye_7_bright", "female_eye_8_focused", "female_eye_9_wink", "female_eye_10_sleepy"]),
            ("01 Brows", [f"female_browns_{i}" for i in range(1, 5)] + ["female_browns_5_thick", "female_browns_6_gentle", "female_browns_7_arch", "female_browns_8_sharp", "female_browns_9_worried", "female_browns_10_furrowed"]),
            ("01 Mouth", [f"female_mouth_{i}" for i in range(1, 5)] + ["female_mouth_5_grin", "female_mouth_6_smirk", "female_mouth_7_calm", "female_mouth_8_soft_smile", "female_mouth_9_open_laugh", "female_mouth_10_pout", "female_mouth_11_surprise"]),
            (
                "02 Hair",
                [f"female_hair_{i}" for i in range(1, 9)]
                + [
                    "female_hair_9_frenchbob",
                    "female_hair_10_ponytail",
                    "female_hair_11_lowbun",
                    "female_hair_12_braids",
                    "female_hair_13_waves",
                    "female_hair_14_pixie",
                    "female_hair_15_clavicle",
                    "female_hair_16_halfup",
                    "female_hair_17_buns",
                    "female_hair_18_wolf",
                    "female_hair_19_grandma_bun",
                    "female_hair_20_short_perm",
                    "female_hair_21_bob_mature",
                    "female_hair_under_hat",
                ],
            ),
            ("02 Helmet", ["female_hat_1_boonie", "female_hat_role_workshop_cap", "female_hat_2_beanie", "female_hat_role_grocer_newsboy", "female_hat_role_outfitter_trail", "female_hat_role_blacksmith_bandana", "female_hat_role_reporter_beret", "female_hat_3_baseball", "female_hat_4_straw", "female_hat_5_ushanka", "female_hat_6_pom_beanie", "female_hat_7_headband", "female_hat_role_ranger_campaign", "female_hat_role_chef_toque", "female_hat_role_angler_sun", "female_hat_8_bucket_knit", "female_hat_role_musician_fedora", "female_hat_role_forager_conical", "female_hat_role_photographer_cap", "female_hat_role_courier_cap"]),
            ("03 Glasses", ["female_glasses_role_workshop_goggles", "female_glasses_4_sunglasses", "female_glasses_role_grocer_round", "female_glasses_role_reporter_browline", "female_glasses_5_everyday", "female_glasses_6_round", "female_glasses_7_aviator", "female_glasses_8_halfrim", "female_glasses_role_angler_polarized"]),
            ("04 Shirts", ["female_shirt_6_plaid_inner", "female_shirt_7_henley", "female_shirt_role_workshop_chambray", "female_shirt_role_grocer_standcollar", "female_shirt_role_outfitter_field", "female_shirt_role_blacksmith_tunic", "female_shirt_role_reporter_necktie", "female_shirt_8_crewtee", "female_shirt_9_knit", "female_shirt_10_polo", "female_shirt_11_turtleneck", "female_shirt_12_oxford", "female_shirt_13_striped", "female_shirt_14_tank", "female_shirt_role_ranger_uniform", "female_shirt_role_chef_coat", "female_shirt_15_aloha", "female_shirt_16_raglan", "female_shirt_17_camp_tee", "female_shirt_18_stripe_tee", "female_shirt_19_safari_short", "female_shirt_20_tiedye_tee", "female_shirt_21_ringer_tee", "female_shirt_role_courier_polo"]),
            ("04 Jackets", ["female_jacket_3_plaid", "female_jacket_4_anorak", "female_jacket_role_workshop_apron", "female_jacket_5_fleece_vest", "female_jacket_role_grocer_vest_apron", "female_jacket_role_outfitter_vest", "female_jacket_role_blacksmith_apron", "female_jacket_role_reporter_trench", "female_jacket_6_hoodie", "female_jacket_7_chore", "female_jacket_8_cardigan", "female_jacket_9_denim", "female_jacket_10_puffer_vest", "female_jacket_11_puffer", "female_jacket_12_poncho", "female_jacket_13_parka", "female_jacket_14_bomber", "female_jacket_role_ranger_vest", "female_jacket_role_chef_apron", "female_jacket_role_angler_vest", "female_jacket_15_sweater_vest", "female_jacket_16_coach", "female_jacket_17_overcoat", "female_jacket_role_musician_fringe", "female_jacket_role_forager_smock", "female_jacket_role_photographer_vest", "female_jacket_role_courier_hi_vis"]),
            ("05 Bottoms", ["female_pants_4_cargo", "female_pants_role_workshop_doubleknee", "female_pants_5_hiking_shorts", "female_pants_role_grocer_slacks", "female_pants_role_blacksmith_trousers", "female_pants_6_jeans", "female_pants_7_chino", "female_pants_8_sweatpants", "female_pants_9_midi_skirt", "female_pants_10_wide", "female_pants_11_cargo_shorts", "female_pants_12_pleated_skirt", "female_pants_13_cropped_wide", "female_pants_role_ranger_patrol", "female_pants_role_chef_check", "female_pants_role_angler_waders", "female_pants_14_jogger_cargo", "female_pants_15_denim_skirt"]),
            ("06 Belts", ["female_belt_role_workshop_toolbelt", "female_belt_utility_1", "female_belt_5_leather", "female_belt_6_canvas", "female_belt_7_fannypack", "female_belt_8_canteen", "female_belt_9_carabiner", "female_belt_role_ranger_radio"]),
            ("07 Shoes", ["female_shoes_4_hiking", "female_shoes_role_workshop_mocboot", "female_shoes_5_camp_clog", "female_shoes_role_grocer_oxford", "female_shoes_role_blacksmith_boots", "female_shoes_6_sneakers", "female_shoes_7_loafers", "female_shoes_8_hightop", "female_shoes_9_chelsea", "female_shoes_10_rain_boots", "female_shoes_11_camp_sandals", "female_shoes_role_ranger_boots", "female_shoes_role_chef_clogs", "female_shoes_role_angler_boots"]),
            ("08 Back", ["female_back_1_hiking_pack", "female_back_2_daypack", "female_back_3_bedroll", "female_back_4_messenger", "female_back_role_musician_guitar", "female_back_role_forager_basket"]),
            ("09 Neck", ["female_neck_1_scarf", "female_neck_2_bandana", "female_neck_3_towel", "female_neck_4_camera", "female_neck_role_photographer_camera", "female_neck_role_courier_badge"]),
        ],
        "default_visible": {
            "Armature_female",
            "female",
            "female_eye_1",
            "female_browns_1",
            "female_mouth_1",
            "female_hair_1",
            "female_shirt_8_crewtee",
            "female_pants_6_jeans",
            "female_shoes_6_sneakers",
        },
        "drop_objects": {
            "female_glasses_1",
            "female_glasses_2",
            "female_glasses_3",
            "female_glasses_4",
            "female_glasses_5",
            "female_glasses_6",
            "female_body_1",
            "female_body_2",
            "female_body_3",
            "female_body_4",
            "female_shirt_1",
            "female_shirt_2",
            "female_shirt_3",
            "female_shirt_4",
            "female_shirt_5",
            "female_jacket_1",
            "female_jacket_2",
            "female_pants_1",
            "female_pants_2",
            "female_pants_3",
            "female_pants_4",
            "female_belt_1",
            "female_belt_2",
            "female_belt_3",
            "female_belt_4",
            "female_shoes_1",
            "female_shoes_2",
            "female_shoes_3",
            "female_eye_base",
            "female_browns_base",
            "female_mouth_base",
            "female_hair_base",
            "female_hair_base_2",
            "female_belt_base",
            "female_glasses_base",
            "female_hair_9",
        },
    },
    "male": {
        "armature": "Armature_male.",
        "base_mesh": "male",
        "action_prefixes": ("male_",),
        "action_exact": ("male",),
        "out_split": "chmaker_male.blend",
        "out_overview": "overview_male.blend",
        "out_glb": "chmaker_male.glb",
        "collections": [
            ("00_Rig_Body", ["Armature_male.", "male"]),
            (
                "01_Face",
                [
                    "male_eyes_1",
                    "male_eyes_2",
                    "male_eyes_3",
                    "male_eyes_4",
                    "male_eyes_5_smile",
                    "male_eyes_6_relaxed",
                    "male_eyes_7_almond",
                    "male_eyes_8_bright",
                    "male_eyes_9_focused",
                    "male_eyes_10_wink",
                    "male_eyes_11_sleepy",
                    "male_browns_1",
                    "male_browns_2",
                    "male_browns_3",
                    "male_browns_4",
                    "male_browns_5_thick",
                    "male_browns_6_gentle",
                    "male_browns_7_arch",
                    "male_browns_8_sharp",
                    "male_browns_9_worried",
                    "male_browns_10_furrowed",
                    "male_mouth_1",
                    "male_mouth_2",
                    "male_mouth_3",
                    "male_mouth_4_grin",
                    "male_mouth_5_smirk",
                    "male_mouth_6_calm",
                    "male_mouth_7_soft_smile",
                    "male_mouth_8_open_laugh",
                    "male_mouth_9_pout",
                    "male_mouth_10_surprise",
                    "male_beard_1",
                    "male_beard_2",
                    "male_beard_3",
                    "male_beard_4",
                    "male_beard_5",
                    "male_beard_role_blacksmith_1",
                    "male_beard_6_boxed",
                    "male_beard_7_goatee",
                    "male_beard_8_chinstrap",
                    "male_beard_9_handlebar",
                    "male_beard_10_stubble",
                    "male_beard_11_mustache_neat",
                    "male_beard_12_full_trim",
                ],
            ),
            (
                "02_Hair",
                [
                    "male_hair_1",
                    "male_hair_2",
                    "male_hair_3",
                    "male_hair_4",
                    "male_hair_6",
                    "male_hair_5_crop",
                    "male_hair_6_curtain",
                    "male_hair_7_sidepart",
                    "male_hair_8_manbun",
                    "male_hair_9_layered",
                    "male_hair_10_buzz",
                    "male_hair_11_quiff",
                    "male_hair_12_comma",
                    "male_hair_13_curly",
                    "male_hair_14_mullet",
                    "male_hair_15_receding",
                    "male_hair_16_balding_ring",
                    "male_hair_17_swept_senior",
                    "male_hair_under_hat",
                ],
            ),
            ("02_Helmet", ["male_hat_1_boonie", "male_hat_role_workshop_cap", "male_hat_2_beanie", "male_hat_role_grocer_newsboy", "male_hat_role_outfitter_trail", "male_hat_role_blacksmith_bandana", "male_hat_role_reporter_beret", "male_hat_3_baseball", "male_hat_4_straw", "male_hat_5_ushanka", "male_hat_6_pom_beanie", "male_hat_7_headband", "male_hat_role_ranger_campaign", "male_hat_role_chef_toque", "male_hat_role_angler_sun", "male_hat_8_bucket_knit", "male_hat_role_musician_fedora", "male_hat_role_forager_conical", "male_hat_role_photographer_cap", "male_hat_role_courier_cap"]),
            ("03_Glasses", ["male_glasses_role_workshop_goggles", "male_glasses_4_sunglasses", "male_glasses_role_grocer_round", "male_glasses_role_reporter_browline", "male_glasses_5_everyday", "male_glasses_6_round", "male_glasses_7_aviator", "male_glasses_8_halfrim", "male_glasses_role_angler_polarized"]),
            (
                "04_Tops",
                [
                    "male_shirt_4_plaid_inner",
                    "male_shirt_5_henley",
                    "male_shirt_role_workshop_chambray",
                    "male_shirt_role_grocer_standcollar",
                    "male_shirt_role_outfitter_field",
                    "male_shirt_role_blacksmith_tunic",
                    "male_shirt_role_reporter_necktie",
                    "male_shirt_6_crewtee",
                    "male_shirt_7_knit",
                    "male_shirt_8_polo",
                    "male_shirt_9_turtleneck",
                    "male_shirt_10_oxford",
                    "male_shirt_11_striped",
                    "male_shirt_12_pocket_tee",
                    "male_shirt_role_ranger_uniform",
                    "male_shirt_role_chef_coat",
                    "male_shirt_13_aloha",
                    "male_shirt_14_raglan",
                    "male_shirt_15_tank",
                    "male_shirt_16_camp_tee",
                    "male_shirt_17_stripe_tee",
                    "male_shirt_18_safari_short",
                    "male_shirt_19_tiedye_tee",
                    "male_shirt_role_courier_polo",
                    "male_jacket_3_plaid",
                    "male_jacket_4_anorak",
                    "male_jacket_role_workshop_apron",
                    "male_jacket_5_fleece_vest",
                    "male_jacket_role_grocer_vest_apron",
                    "male_jacket_role_outfitter_vest",
                    "male_jacket_role_blacksmith_apron",
                    "male_jacket_role_reporter_trench",
                    "male_jacket_6_hoodie",
                    "male_jacket_7_chore",
                    "male_jacket_8_cardigan",
                    "male_jacket_9_denim",
                    "male_jacket_10_puffer_vest",
                    "male_jacket_11_puffer",
                    "male_jacket_12_poncho",
                    "male_jacket_13_parka",
                    "male_jacket_14_bomber",
                    "male_jacket_role_ranger_vest",
                    "male_jacket_role_chef_apron",
                    "male_jacket_role_angler_vest",
                    "male_jacket_15_sweater_vest",
                    "male_jacket_16_coach",
                    "male_jacket_17_overcoat",
                    "male_jacket_role_musician_fringe",
                    "male_jacket_role_forager_smock",
                    "male_jacket_role_photographer_vest",
                    "male_jacket_role_courier_hi_vis",
                ],
            ),
            ("05_Bottoms", ["male_pants_3_cargo", "male_pants_role_workshop_doubleknee", "male_pants_4_hiking_shorts", "male_pants_role_grocer_slacks", "male_pants_role_blacksmith_trousers", "male_pants_5_jeans", "male_pants_6_chino", "male_pants_7_sweatpants", "male_pants_8_wide", "male_pants_9_cargo_shorts", "male_pants_10_carpenter", "male_pants_11_corduroy", "male_pants_12_cropped_chino", "male_pants_role_ranger_patrol", "male_pants_role_chef_check", "male_pants_role_angler_waders", "male_pants_13_jogger_cargo", "male_pants_14_athletic_shorts"]),
            (
                "06_Belt_Shoes",
                [
                    "male_belt_role_workshop_toolbelt",
                    "male_belt_utility_1",
                    "male_belt_5_leather",
                    "male_belt_6_canvas",
                    "male_belt_7_fannypack",
                    "male_belt_8_canteen",
                    "male_belt_9_carabiner",
                    "male_belt_role_ranger_radio",
                    "male_shoes_3_hiking",
                    "male_shoes_role_workshop_mocboot",
                    "male_shoes_4_camp_clog",
                    "male_shoes_role_grocer_oxford",
                    "male_shoes_role_blacksmith_boots",
                    "male_shoes_5_sneakers",
                    "male_shoes_6_loafers",
                    "male_shoes_7_hightop",
                    "male_shoes_8_chelsea",
                    "male_shoes_9_rain_boots",
                    "male_shoes_10_camp_sandals",
                    "male_shoes_role_ranger_boots",
                    "male_shoes_role_chef_clogs",
                    "male_shoes_role_angler_boots",
                ],
            ),
            (
                "07_Back",
                [
                    "male_back_1_hiking_pack",
                    "male_back_2_daypack",
                    "male_back_3_bedroll",
                    "male_back_4_messenger",
                    "male_back_role_musician_guitar",
                    "male_back_role_forager_basket",
                ],
            ),
            (
                "08_Neck",
                [
                    "male_neck_1_scarf",
                    "male_neck_2_bandana",
                    "male_neck_3_towel",
                    "male_neck_4_camera",
                    "male_neck_role_photographer_camera",
                    "male_neck_role_courier_badge",
                ],
            ),
        ],
        "overview_rows": [
            ("00 Base", ["male"]),
            ("01 Eyes", [f"male_eyes_{i}" for i in range(1, 5)] + ["male_eyes_5_smile", "male_eyes_6_relaxed", "male_eyes_7_almond", "male_eyes_8_bright", "male_eyes_9_focused", "male_eyes_10_wink", "male_eyes_11_sleepy"]),
            ("01 Brows", [f"male_browns_{i}" for i in range(1, 5)] + ["male_browns_5_thick", "male_browns_6_gentle", "male_browns_7_arch", "male_browns_8_sharp", "male_browns_9_worried", "male_browns_10_furrowed"]),
            ("01 Mouth", [f"male_mouth_{i}" for i in range(1, 4)] + ["male_mouth_4_grin", "male_mouth_5_smirk", "male_mouth_6_calm", "male_mouth_7_soft_smile", "male_mouth_8_open_laugh", "male_mouth_9_pout", "male_mouth_10_surprise"]),
            ("01 Beard", [f"male_beard_{i}" for i in range(1, 6)] + ["male_beard_role_blacksmith_1", "male_beard_6_boxed", "male_beard_7_goatee", "male_beard_8_chinstrap", "male_beard_9_handlebar", "male_beard_10_stubble", "male_beard_11_mustache_neat", "male_beard_12_full_trim"]),
            (
                "02 Hair",
                [
                    "male_hair_1",
                    "male_hair_2",
                    "male_hair_3",
                    "male_hair_4",
                    "male_hair_6",
                    "male_hair_5_crop",
                    "male_hair_6_curtain",
                    "male_hair_7_sidepart",
                    "male_hair_8_manbun",
                    "male_hair_9_layered",
                    "male_hair_10_buzz",
                    "male_hair_11_quiff",
                    "male_hair_12_comma",
                    "male_hair_13_curly",
                    "male_hair_14_mullet",
                    "male_hair_15_receding",
                    "male_hair_16_balding_ring",
                    "male_hair_17_swept_senior",
                    "male_hair_under_hat",
                ],
            ),
            ("02 Helmet", ["male_hat_1_boonie", "male_hat_role_workshop_cap", "male_hat_2_beanie", "male_hat_role_grocer_newsboy", "male_hat_role_outfitter_trail", "male_hat_role_blacksmith_bandana", "male_hat_role_reporter_beret", "male_hat_3_baseball", "male_hat_4_straw", "male_hat_5_ushanka", "male_hat_6_pom_beanie", "male_hat_7_headband", "male_hat_role_ranger_campaign", "male_hat_role_chef_toque", "male_hat_role_angler_sun", "male_hat_8_bucket_knit", "male_hat_role_musician_fedora", "male_hat_role_forager_conical", "male_hat_role_photographer_cap", "male_hat_role_courier_cap"]),
            ("03 Glasses", ["male_glasses_role_workshop_goggles", "male_glasses_4_sunglasses", "male_glasses_role_grocer_round", "male_glasses_role_reporter_browline", "male_glasses_5_everyday", "male_glasses_6_round", "male_glasses_7_aviator", "male_glasses_8_halfrim", "male_glasses_role_angler_polarized"]),
            ("04 Shirts", ["male_shirt_4_plaid_inner", "male_shirt_5_henley", "male_shirt_role_workshop_chambray", "male_shirt_role_grocer_standcollar", "male_shirt_role_outfitter_field", "male_shirt_role_blacksmith_tunic", "male_shirt_role_reporter_necktie", "male_shirt_6_crewtee", "male_shirt_7_knit", "male_shirt_8_polo", "male_shirt_9_turtleneck", "male_shirt_10_oxford", "male_shirt_11_striped", "male_shirt_12_pocket_tee", "male_shirt_role_ranger_uniform", "male_shirt_role_chef_coat", "male_shirt_13_aloha", "male_shirt_14_raglan", "male_shirt_15_tank", "male_shirt_16_camp_tee", "male_shirt_17_stripe_tee", "male_shirt_18_safari_short", "male_shirt_19_tiedye_tee", "male_shirt_role_courier_polo"]),
            ("04 Jackets", ["male_jacket_3_plaid", "male_jacket_4_anorak", "male_jacket_role_workshop_apron", "male_jacket_5_fleece_vest", "male_jacket_role_grocer_vest_apron", "male_jacket_role_outfitter_vest", "male_jacket_role_blacksmith_apron", "male_jacket_role_reporter_trench", "male_jacket_6_hoodie", "male_jacket_7_chore", "male_jacket_8_cardigan", "male_jacket_9_denim", "male_jacket_10_puffer_vest", "male_jacket_11_puffer", "male_jacket_12_poncho", "male_jacket_13_parka", "male_jacket_14_bomber", "male_jacket_role_ranger_vest", "male_jacket_role_chef_apron", "male_jacket_role_angler_vest", "male_jacket_15_sweater_vest", "male_jacket_16_coach", "male_jacket_17_overcoat", "male_jacket_role_musician_fringe", "male_jacket_role_forager_smock", "male_jacket_role_photographer_vest", "male_jacket_role_courier_hi_vis"]),
            ("05 Bottoms", ["male_pants_3_cargo", "male_pants_role_workshop_doubleknee", "male_pants_4_hiking_shorts", "male_pants_role_grocer_slacks", "male_pants_role_blacksmith_trousers", "male_pants_5_jeans", "male_pants_6_chino", "male_pants_7_sweatpants", "male_pants_8_wide", "male_pants_9_cargo_shorts", "male_pants_10_carpenter", "male_pants_11_corduroy", "male_pants_12_cropped_chino", "male_pants_role_ranger_patrol", "male_pants_role_chef_check", "male_pants_role_angler_waders", "male_pants_13_jogger_cargo", "male_pants_14_athletic_shorts"]),
            ("06 Belts", ["male_belt_role_workshop_toolbelt", "male_belt_utility_1", "male_belt_5_leather", "male_belt_6_canvas", "male_belt_7_fannypack", "male_belt_8_canteen", "male_belt_9_carabiner", "male_belt_role_ranger_radio"]),
            ("07 Shoes", ["male_shoes_3_hiking", "male_shoes_role_workshop_mocboot", "male_shoes_4_camp_clog", "male_shoes_role_grocer_oxford", "male_shoes_role_blacksmith_boots", "male_shoes_5_sneakers", "male_shoes_6_loafers", "male_shoes_7_hightop", "male_shoes_8_chelsea", "male_shoes_9_rain_boots", "male_shoes_10_camp_sandals", "male_shoes_role_ranger_boots", "male_shoes_role_chef_clogs", "male_shoes_role_angler_boots"]),
            ("08 Back", ["male_back_1_hiking_pack", "male_back_2_daypack", "male_back_3_bedroll", "male_back_4_messenger", "male_back_role_musician_guitar", "male_back_role_forager_basket"]),
            ("09 Neck", ["male_neck_1_scarf", "male_neck_2_bandana", "male_neck_3_towel", "male_neck_4_camera", "male_neck_role_photographer_camera", "male_neck_role_courier_badge"]),
        ],
        "default_visible": {
            "Armature_male.",
            "male",
            "male_eyes_1",
            "male_browns_1",
            "male_mouth_1",
            "male_hair_1",
            "male_shirt_6_crewtee",
            "male_pants_5_jeans",
            "male_shoes_5_sneakers",
        },
        "drop_objects": {
            "male_glasses_1",
            "male_glasses_2",
            "male_glasses_3",
            "male_glasses_4",
            "male_glasses_5",
            "male_shirt_1",
            "male_shirt_2",
            "male_shirt_3",
            "male_jacket_1",
            "male_jacket_2",
            "male_pants_1",
            "male_pants_2",
            "male_pants_3",
            "male_belt_1",
            "male_belt_2",
            "male_belt_3",
            "male_belt_4",
            "male_shoes_1",
            "male_shoes_2",
            "male_eyes_base",
            "male_browns_base",
            "male_mouth_base",
            "male_hair_base",
            "male_hair_base.2",
            "male_belt_base",
            "male_glasses_base",
            "male_beard_base",
            "male_hair_5",
            "male_hair_7",
            "male_hair_8",
        },
    },
}

DEFAULT_MAT_SPECS = {
    "npcmaker_buckle": ((0.82, 0.66, 0.28, 1.0), 0.45, 0.35),
    "npcmaker_cloth": ((0.82, 0.82, 0.82, 1.0), 0.90, 0.0),
    "npcmaker_eyes": ((0.18, 0.30, 0.42, 1.0), 0.35, 0.0),
    "npcmaker_hair": ((0.58, 0.28, 0.15, 1.0), 0.78, 0.0),
    "npcmaker_mouth": ((0.75, 0.25, 0.25, 1.0), 0.55, 0.0),
    "npcmaker_sclera": ((0.94, 0.93, 0.90, 1.0), 0.65, 0.0),
    "npcmaker_shoes": ((0.45, 0.35, 0.25, 1.0), 0.78, 0.0),
    "npcmaker_skin": ((1.00, 0.80, 0.65, 1.0), 0.85, 0.0),
}

SKIP_STRIP_VERTEX_GROUPS = {
    "Head",
    "Neck",
    "Fingers.L",
    "Fingers.R",
    "Thumb.L",
    "Thumb.R",
}


def srgb_channel_to_linear(c):
    """Convert one normalized sRGB channel value to linear RGB."""
    c = max(0.0, min(1.0, float(c)))
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def parse_godot_color(value):
    """Convert a hex color, Godot Color string, or RGBA sequence to linear RGBA."""
    if isinstance(value, (list, tuple)) and len(value) >= 3:
        r, g, b = float(value[0]), float(value[1]), float(value[2])
        a = float(value[3]) if len(value) >= 4 else 1.0
    elif isinstance(value, str):
        s = value.strip()
        if s.startswith("(") and s.endswith(")"):
            parts = [float(x.strip()) for x in s[1:-1].split(",")]
            r, g, b = parts[0], parts[1], parts[2]
            a = parts[3] if len(parts) >= 4 else 1.0
        else:
            s = s.lstrip("#")
            if len(s) not in (6, 8):
                raise ValueError(f"Unsupported color string: {value!r}")
            r = int(s[0:2], 16) / 255.0
            g = int(s[2:4], 16) / 255.0
            b = int(s[4:6], 16) / 255.0
            a = int(s[6:8], 16) / 255.0 if len(s) == 8 else 1.0
    else:
        raise ValueError(f"Unsupported color value: {value!r}")

    return (
        srgb_channel_to_linear(r),
        srgb_channel_to_linear(g),
        srgb_channel_to_linear(b),
        max(0.0, min(1.0, a)),
    )


def reset_armature_pose(arm_obj):
    """Clear NLA tracks, active action, and pose-bone offsets on an armature."""
    if arm_obj.animation_data:
        for track in list(arm_obj.animation_data.nla_tracks):
            arm_obj.animation_data.nla_tracks.remove(track)
        arm_obj.animation_data.action = None
    arm_obj.data.pose_position = "POSE"
    for pb in arm_obj.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def filter_actions_for_gender(gender_cfg):
    """Remove all actions outside this gender's allowed prefixes and exact names."""
    prefixes = gender_cfg["action_prefixes"]
    exact = set(gender_cfg["action_exact"])
    for action in list(bpy.data.actions):
        keep = action.name in exact or any(action.name.startswith(p) for p in prefixes)
        if not keep:
            bpy.data.actions.remove(action, do_unlink=True)
        else:
            action.use_fake_user = True


def strip_vertex_colors(mesh_obj):
    """Remove baked vertex color attributes from a mesh object."""
    mesh = mesh_obj.data
    for name in ("Col", "Color", "Attribute"):
        if name in mesh.color_attributes:
            mesh.color_attributes.remove(mesh.color_attributes[name])
    for attr in list(mesh.color_attributes):
        mesh.color_attributes.remove(attr)


def clean_neutral_materials():
    """Remove vertex-color attribute mixing from npcmaker_* materials."""
    for mat in list(bpy.data.materials):
        if mat.name not in DEFAULT_MAT_SPECS:
            continue
        fallback_col, fallback_rough, fallback_metal = DEFAULT_MAT_SPECS[mat.name]
        mat.use_nodes = True
        tree = mat.node_tree
        bsdf = next((n for n in tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        out_node = next((n for n in tree.nodes if n.type == "OUTPUT_MATERIAL"), None)
        if not bsdf or not out_node:
            continue

        mix_node = next((n for n in tree.nodes if n.type == "MIX"), None)
        base_col = fallback_col
        if mix_node:
            rgba_a = next(
                (i for i in mix_node.inputs if i.name == "A" and i.type == "RGBA"),
                None,
            )
            if rgba_a is not None:
                base_col = tuple(rgba_a.default_value)

        for n in list(tree.nodes):
            if n not in (bsdf, out_node):
                tree.nodes.remove(n)

        for link in list(tree.links):
            tree.links.remove(link)
        tree.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])

        bsdf.inputs["Base Color"].default_value = base_col
        bsdf.inputs["Roughness"].default_value = fallback_rough
        bsdf.inputs["Metallic"].default_value = fallback_metal
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.15


def rebuild_gender_collections(gender_name, gender_cfg):
    """Organize kept objects into sub-collections under a gender root collection."""
    scene = bpy.context.scene
    root_col = bpy.data.collections.new(gender_name.capitalize())
    scene.collection.children.link(root_col)

    for sub_name, obj_names in gender_cfg["collections"]:
        sub_col = bpy.data.collections.new(sub_name)
        root_col.children.link(sub_col)
        for obj_name in obj_names:
            obj = bpy.data.objects.get(obj_name)
            if not obj:
                raise RuntimeError(f"Missing expected object: {obj_name}")
            for col in list(obj.users_collection):
                col.objects.unlink(obj)
            sub_col.objects.link(obj)

    for col in list(bpy.data.collections):
        if col != root_col and col not in root_col.children[:]:
            bpy.data.collections.remove(col)


def set_all_objects_visible(objs, visible=True):
    """Set viewport eye and render visibility consistently on objects."""
    for obj in objs:
        obj.hide_viewport = False
        obj.hide_render = not visible
        obj.hide_set(not visible)


def split_gender(source_blend, gender_name, output_blend):
    """Produce a clean, standalone .blend file for one character gender."""
    cfg = GENDER_CONFIGS[gender_name]
    bpy.ops.wm.open_mainfile(filepath=source_blend)

    keep_names = {obj_name for _, names in cfg["collections"] for obj_name in names}
    src_col_name = "Female_1" if gender_name == "female" else "Male_1"
    src_col = bpy.data.collections.get(src_col_name)
    if src_col is None:
        raise RuntimeError(f"Source collection {src_col_name} missing in {source_blend}")

    src_objs = {obj.name for obj in src_col.objects}
    expected_src = keep_names | cfg["drop_objects"]
    missing = expected_src - src_objs
    extra = src_objs - expected_src
    if missing or extra:
        raise RuntimeError(
            f"Source inventory mismatch for {gender_name}: missing={sorted(missing)} extra={sorted(extra)}"
        )

    for obj in list(bpy.data.objects):
        if obj.name not in keep_names:
            bpy.data.objects.remove(obj, do_unlink=True)

    arm_obj = bpy.data.objects[cfg["armature"]]
    reset_armature_pose(arm_obj)
    filter_actions_for_gender(cfg)
    clean_neutral_materials()

    for obj in bpy.data.objects:
        if obj.type == "MESH":
            strip_vertex_colors(obj)

    rebuild_gender_collections(gender_name, cfg)

    default_vis = cfg["default_visible"]
    for obj in bpy.data.objects:
        vis = obj.name in default_vis
        obj.hide_viewport = False
        obj.hide_render = not vis
        obj.hide_set(not vis)

    for _ in range(3):
        bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)

    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=output_blend)
    mesh_count = sum(1 for o in bpy.data.objects if o.type == "MESH")
    print(
        f"[split:{gender_name}] saved={output_blend} meshes={mesh_count} actions={len(bpy.data.actions)}"
    )


def create_label_object(text_str, loc, size=0.14, color=(0.95, 0.95, 0.95, 1.0), rot_x=0.35):
    """Create a readable 3D text label in Blender viewport and renders."""
    curve = bpy.data.curves.new(name=f"Label_{text_str}", type="FONT")
    curve.body = text_str
    curve.size = size
    curve.align_x = "CENTER"
    obj = bpy.data.objects.new(name=f"Label_{text_str}", object_data=curve)
    obj.location = loc
    obj.rotation_euler = (rot_x, 0.0, 0.0)

    mat = bpy.data.materials.get("overview_label_mat")
    if mat is None:
        mat = bpy.data.materials.new("overview_label_mat")
        mat.use_nodes = True
        bsdf = next(
            (n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"),
            None,
        )
        if bsdf:
            bsdf.inputs["Base Color"].default_value = color
            bsdf.inputs["Roughness"].default_value = 0.9
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (0.35, 0.35, 0.35, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 0.25
    obj.data.materials.append(mat)
    return obj


def build_overview_blend(split_blend, gender_name, output_blend):
    """Build a labeled side-by-side grid overview .blend for visual inspection."""
    cfg = GENDER_CONFIGS[gender_name]
    bpy.ops.wm.open_mainfile(filepath=split_blend)

    for obj in list(bpy.data.objects):
        if obj.type == "ARMATURE":
            bpy.data.objects.remove(obj, do_unlink=True)
        elif obj.type == "MESH":
            for mod in list(obj.modifiers):
                if mod.type == "ARMATURE":
                    obj.modifiers.remove(mod)
            obj.parent = None
            obj.matrix_world = Matrix.Identity(4)

    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action, do_unlink=True)

    scene = bpy.context.scene
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)

    labels_col = bpy.data.collections.new("00_Labels_Lights")
    scene.collection.children.link(labels_col)

    col_step = 1.08
    max_x = 0.0
    rows = cfg["overview_rows"]

    row_scales = {
        "01 Eyes": 3.0,
        "01 Brows": 3.0,
        "01 Mouth": 3.2,
        "03 Glasses": 1.8,
        "01 Beard": 1.6,
        "02 Hair": 1.6,
        "06 Belts": 1.4,
    }

    row_metrics = []
    for row_label, names in rows:
        scale_fac = row_scales.get(row_label, 1.0)
        max_h = 0.3
        for obj_name in names:
            obj = bpy.data.objects.get(obj_name)
            if obj and obj.data.vertices:
                zs = [v.co.z for v in obj.data.vertices]
                max_h = max(max_h, (max(zs) - min(zs)) * scale_fac)
        row_metrics.append((row_label, names, scale_fac, max_h))

    row_y = 0.0
    row_ys = []
    for r_idx, (row_label, names, scale_fac, cur_h) in enumerate(row_metrics):
        if r_idx > 0:
            row_y -= max(1.15, cur_h * 0.92 + 0.65)
        row_ys.append(row_y)

        row_col = bpy.data.collections.new(row_label.replace(" ", "_"))
        scene.collection.children.link(row_col)

        hdr_text = f"{row_label} ({scale_fac:.1f}x)" if scale_fac != 1.0 else row_label
        hdr = create_label_object(hdr_text, (-1.28, row_y + 0.05, 0.04), size=0.17, rot_x=0.75)
        labels_col.objects.link(hdr)

        for c_idx, obj_name in enumerate(names):
            obj = bpy.data.objects.get(obj_name)
            if obj is None:
                continue
            pos_x = c_idx * col_step
            max_x = max(max_x, pos_x)
            for c in list(obj.users_collection):
                c.objects.unlink(obj)
            row_col.objects.link(obj)

            verts = obj.data.vertices
            if verts:
                xs = [v.co.x for v in verts]
                ys = [v.co.y for v in verts]
                zs = [v.co.z for v in verts]
                cx = 0.5 * (min(xs) + max(xs))
                cy = 0.5 * (min(ys) + max(ys))
                min_z = min(zs)
            else:
                cx = cy = min_z = 0.0

            obj.scale = (scale_fac, scale_fac, scale_fac)
            obj.location = (
                pos_x - cx * scale_fac,
                row_y - cy * scale_fac,
                0.08 - min_z * scale_fac,
            )
            obj.hide_viewport = False
            obj.hide_render = False
            obj.hide_set(False)

            short_name = obj_name.replace(f"{gender_name}_", "")
            lbl = create_label_object(
                short_name, (pos_x, row_y - 0.36, 0.02), size=0.12, rot_x=0.75
            )
            labels_col.objects.link(lbl)

    min_y = row_ys[-1] if row_ys else 0.0
    center_x = max_x * 0.5 - 0.45
    center_y = min_y * 0.5 + 0.25

    cam_data = bpy.data.cameras.new("OverviewCam")
    cam_data.type = "ORTHO"
    width_span = max_x + 2.8
    height_span = abs(min_y) + 2.9
    cam_data.ortho_scale = max(width_span, height_span * (1920.0 / 1440.0) * 0.92)
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("OverviewCam", cam_data)
    cam_obj.location = (center_x, center_y - 10.5, 11.5)
    direction = Vector((center_x, center_y, 0.35)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    labels_col.objects.link(cam_obj)
    scene.camera = cam_obj

    for sun_name, rot, energy in [
        ("KeySun", (math.radians(40), math.radians(-20), math.radians(25)), 2.2),
        ("FillSun", (math.radians(60), math.radians(20), math.radians(-140)), 0.9),
    ]:
        light_data = bpy.data.lights.new(sun_name, type="SUN")
        light_data.energy = energy
        light_obj = bpy.data.objects.new(sun_name, light_data)
        light_obj.rotation_euler = Euler(rot, "XYZ")
        labels_col.objects.link(light_obj)

    if scene.world is None:
        scene.world = bpy.data.worlds.new("OverviewWorld")
    scene.world.use_nodes = True
    bg = next((n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg:
        bg.inputs["Color"].default_value = (0.16, 0.17, 0.20, 1.0)
        bg.inputs["Strength"].default_value = 1.0

    for _ in range(3):
        bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=output_blend)
    print(f"[overview:{gender_name}] saved={output_blend} rows={len(rows)}")


def export_editor_glb(split_blend, gender_name, out_glb):
    """Export clean multi-part GLB from a split .blend for the Godot editor."""
    bpy.ops.wm.open_mainfile(filepath=split_blend)
    cfg = GENDER_CONFIGS[gender_name]
    arm_obj = bpy.data.objects[cfg["armature"]]
    reset_armature_pose(arm_obj)
    filter_actions_for_gender(cfg)

    for obj in bpy.data.objects:
        if obj.type == "MESH":
            strip_vertex_colors(obj)
    set_all_objects_visible(bpy.data.objects, visible=True)
    bpy.context.view_layer.update()

    os.makedirs(os.path.dirname(os.path.abspath(out_glb)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_glb,
        export_format="GLB",
        export_materials="EXPORT",
        export_vertex_color="NONE",
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_rest_position_armature=True,
    )
    print(f"[export-editor:{gender_name}] exported={out_glb}")


def strip_covered_body_faces(body_obj, garment_objs):
    """Remove inner body faces covered by fitted garments while preserving exposed skin and seam rings."""
    if not garment_objs:
        return 0

    bvhs = [
        BVHTree.FromPolygons(
            [v.co.copy() for v in g.data.vertices],
            [list(p.vertices) for p in g.data.polygons],
        )
        for g in garment_objs
    ]
    vg_idx_to_name = {vg.index: vg.name for vg in body_obj.vertex_groups}

    covered = set()
    for poly in body_obj.data.polygons:
        dom_vgs = set()
        for vi in poly.vertices:
            v = body_obj.data.vertices[vi]
            if v.groups:
                best = max(v.groups, key=lambda g: g.weight)
                if best.weight > 0.2:
                    dom_vgs.add(vg_idx_to_name[best.group])
        if dom_vgs & SKIP_STRIP_VERTEX_GROUPS:
            continue

        c = poly.center
        n = poly.normal.normalized()
        for bvh in bvhs:
            loc, norm, _, _ = bvh.ray_cast(c + 0.022 * n, -n, 0.038)
            if loc is not None and norm.dot(n) > 0.25:
                covered.add(poly.index)
                break

    # Protect a 1-ring border around exposed skin so clothing edges never leak gaps.
    bm = bmesh.new()
    bm.from_mesh(body_obj.data)
    bm.faces.ensure_lookup_table()
    protected_verts = set()
    for f in bm.faces:
        if f.index not in covered:
            for v in f.verts:
                protected_verts.add(v.index)

    to_delete = [
        f
        for f in bm.faces
        if f.index in covered and not any(v.index in protected_verts for v in f.verts)
    ]
    removed = len(to_delete)
    if removed > 0:
        bmesh.ops.delete(bm, geom=to_delete, context="FACES")
        bm.to_mesh(body_obj.data)
        body_obj.data.update()
    bm.free()
    return removed


def build_part_material(slot_name, albedo_val, roughness, metalness, tex_image=None):
    """Create one clean unbaked Principled BSDF material for an exported character part."""
    mat = bpy.data.materials.new(name=f"cm_{slot_name}")
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = next((n for n in tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        tint = parse_godot_color(albedo_val)
        if tex_image is not None:
            tex = tree.nodes.new("ShaderNodeTexImage")
            tex.image = tex_image
            tex.interpolation = "Closest"
            mix = tree.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            mix.inputs[7].default_value = tint
            tree.links.new(tex.outputs["Color"], mix.inputs[6])
            tree.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        else:
            bsdf.inputs["Base Color"].default_value = tint
        bsdf.inputs["Roughness"].default_value = float(roughness)
        bsdf.inputs["Metallic"].default_value = float(metalness)
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.15
    return mat


def _extract_primary_texture(obj):
    """Return the first nearest/albedo ShaderNodeTexImage image on surface 0 if present."""
    if not obj.data.materials:
        return None
    mat0 = obj.data.materials[0]
    if not mat0 or not mat0.use_nodes or not mat0.node_tree:
        return None
    for node in mat0.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image is not None:
            return node.image
    return None


def apply_spec_material(obj, slot_name, part_entry):
    """Assign baked material parameters to surface 0 while preserving texture, gear, and accent slots,
    and optionally tinting the primary cm_accent_* surface when 'accent' is supplied."""
    src_tex = _extract_primary_texture(obj)
    mat_new = build_part_material(
        slot_name,
        part_entry.get("albedo", "d2d2d2"),
        part_entry.get("roughness", 0.85),
        part_entry.get("metalness", 0.0),
        tex_image=src_tex,
    )
    if not obj.data.materials:
        obj.data.materials.append(mat_new)
        return
    accent_val = part_entry.get("accent")
    accent_applied = False
    for idx, cur in enumerate(obj.data.materials):
        if cur and (
            cur.name == "npcmaker_sclera"
            or cur.name == "npcmaker_buckle"
            or cur.name.startswith("cm_gear_")
            or cur.name.startswith("cm_accent_")
        ):
            if (
                accent_val is not None
                and not accent_applied
                and idx >= 1
                and cur.name.startswith("cm_accent_")
                and cur.name != "cm_accent_mouth_dark"
            ):
                accent_mat = build_part_material(
                    f"{slot_name}_accent",
                    accent_val,
                    part_entry.get("roughness", 0.85),
                    part_entry.get("metalness", 0.0),
                    tex_image=None,
                )
                obj.data.materials[idx] = accent_mat
                accent_applied = True
            continue
        obj.data.materials[idx] = mat_new


def _export_campfire_spec_dict(spec, out_glb, keep_inner_body=False):
    """Assemble and export one character .glb from an in-memory spec dictionary."""
    base_entry = spec.get("base", {})
    gender = base_entry.get("key")
    if gender not in GENDER_CONFIGS:
        raise RuntimeError(f"Spec base.key must be 'female' or 'male', got {gender!r}")
    cfg = GENDER_CONFIGS[gender]

    split_blend = os.path.join(SCRIPT_DIR, cfg["out_split"])
    bpy.ops.wm.open_mainfile(filepath=split_blend)

    slot_to_key = {}
    for slot_name, entry in spec.items():
        if isinstance(entry, dict) and entry.get("key"):
            slot_to_key[slot_name] = entry["key"]
    if "helmet" in slot_to_key and "hair" in slot_to_key:
        slot_to_key["hair"] = f"{gender}_hair_under_hat"

    keep_names = {cfg["armature"], cfg["base_mesh"]} | set(slot_to_key.values())
    for obj in list(bpy.data.objects):
        if obj.name not in keep_names:
            bpy.data.objects.remove(obj, do_unlink=True)

    arm_obj = bpy.data.objects[cfg["armature"]]
    reset_armature_pose(arm_obj)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action, do_unlink=True)

    for obj in bpy.data.objects:
        if obj.type == "MESH":
            strip_vertex_colors(obj)

    for slot_name, obj_name in slot_to_key.items():
        obj = bpy.data.objects.get(obj_name)
        if obj is None:
            raise RuntimeError(f"Equipped object not found in {split_blend}: {obj_name}")
        apply_spec_material(obj, slot_name, spec[slot_name])

    removed_faces = 0
    if not keep_inner_body:
        cover_slots = ("pants", "shirt", "shoes")
        cover_objs = [
            bpy.data.objects[slot_to_key[s]]
            for s in cover_slots
            if s in slot_to_key and slot_to_key[s] in bpy.data.objects
        ]
        removed_faces = strip_covered_body_faces(
            bpy.data.objects[cfg["base_mesh"]], cover_objs
        )

    set_all_objects_visible(bpy.data.objects, visible=True)
    for _ in range(3):
        bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
    bpy.context.view_layer.update()

    os.makedirs(os.path.dirname(os.path.abspath(out_glb)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_glb,
        export_format="GLB",
        export_materials="EXPORT",
        export_vertex_color="NONE",
        export_animations=False,
        export_rest_position_armature=True,
    )
    godot_armature = "Armature_male_" if gender == "male" else "Armature_female"
    summary = {
        "gender": gender,
        "out": out_glb,
        "parts": len(slot_to_key),
        "culled_body_faces": removed_faces,
        "armature_node": godot_armature,
    }
    print(f"[export-campfire:{gender}] {json.dumps(summary)}")
    return summary


def export_campfire_glb(spec_path, out_glb, keep_inner_body=False):
    """Assemble and export a single lightweight character .glb for 3D-Pixel-Campfire."""
    with open(spec_path, "r", encoding="utf-8") as fh:
        spec = json.load(fh)
    return _export_campfire_spec_dict(spec, out_glb, keep_inner_body=keep_inner_body)


def export_campfire_batch(manifest_path):
    """Export multiple Campfire character GLBs in one Blender process."""
    with open(manifest_path, "r", encoding="utf-8") as fh:
        jobs = json.load(fh)
    if not isinstance(jobs, list):
        raise RuntimeError(f"Batch manifest must be a JSON array: {manifest_path}")

    results = []
    for job in jobs:
        spec = job.get("spec")
        if isinstance(spec, str):
            with open(spec, "r", encoding="utf-8") as sfh:
                spec = json.load(sfh)
        if not isinstance(spec, dict):
            raise RuntimeError(f"Invalid job spec in {manifest_path}: {job!r}")
        results.append(
            _export_campfire_spec_dict(
                spec,
                job["out"],
                keep_inner_body=bool(job.get("keep_inner_body", False)),
            )
        )
    print(f"[export-campfire-batch] count={len(results)}")
    return results


def parse_args(argv):
    """Parse CLI arguments after Blender's `--` separator."""
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []

    parser = argparse.ArgumentParser(description="lowpoly-chmaker asset pipeline")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_split = sub.add_parser("split")
    p_split.add_argument("--source", default=DEFAULT_SOURCE_BLEND)
    p_split.add_argument("--gender", choices=("all", "female", "male"), default="all")

    p_over = sub.add_parser("overview")
    p_over.add_argument("--gender", choices=("all", "female", "male"), default="all")

    p_ed = sub.add_parser("export-editor")
    p_ed.add_argument("--gender", choices=("all", "female", "male"), default="all")
    p_ed.add_argument("--meshes-dir", default=DEFAULT_MESHES_DIR)

    p_cf = sub.add_parser("export-campfire")
    p_cf.add_argument("--spec", required=True)
    p_cf.add_argument("--out", required=True)
    p_cf.add_argument("--keep-inner-body", action="store_true")

    p_cfb = sub.add_parser("export-campfire-batch")
    p_cfb.add_argument("--manifest", required=True)

    return parser.parse_args(argv)


def main():
    args = parse_args(sys.argv)
    if args.cmd == "split":
        genders = ("female", "male") if args.gender == "all" else (args.gender,)
        for g in genders:
            out_path = os.path.join(SCRIPT_DIR, GENDER_CONFIGS[g]["out_split"])
            split_gender(args.source, g, out_path)
    elif args.cmd == "overview":
        genders = ("female", "male") if args.gender == "all" else (args.gender,)
        for g in genders:
            in_path = os.path.join(SCRIPT_DIR, GENDER_CONFIGS[g]["out_split"])
            out_path = os.path.join(SCRIPT_DIR, GENDER_CONFIGS[g]["out_overview"])
            build_overview_blend(in_path, g, out_path)
    elif args.cmd == "export-editor":
        genders = ("female", "male") if args.gender == "all" else (args.gender,)
        for g in genders:
            in_path = os.path.join(SCRIPT_DIR, GENDER_CONFIGS[g]["out_split"])
            out_path = os.path.join(args.meshes_dir, GENDER_CONFIGS[g]["out_glb"])
            export_editor_glb(in_path, g, out_path)
    elif args.cmd == "export-campfire":
        export_campfire_glb(args.spec, args.out, keep_inner_body=args.keep_inner_body)
    elif args.cmd == "export-campfire-batch":
        export_campfire_batch(args.manifest)


if __name__ == "__main__":
    main()
