class_name SoundBank
## Written by tools/import_sounds.js. Do not edit by hand.

## Each sound and its variations: the stream and its volume in dB.
const EFFECTS: Dictionary[StringName, Array] = {
	&"swing": [
		[preload("res://assets/audio/sfx/swing_1.wav"), -2.3],
		[preload("res://assets/audio/sfx/swing_2.wav"), -1.5],
		[preload("res://assets/audio/sfx/swing_3.wav"), -0.8],
		[preload("res://assets/audio/sfx/swing_4.wav"), -1.8],
	],
	&"swing_heavy": [
		[preload("res://assets/audio/sfx/swing_heavy_1.wav"), -0.2],
		[preload("res://assets/audio/sfx/swing_heavy_2.wav"), 0.0],
		[preload("res://assets/audio/sfx/swing_heavy_3.wav"), -0.7],
	],
	&"spin": [
		[preload("res://assets/audio/sfx/spin_1.wav"), -0.7],
		[preload("res://assets/audio/sfx/spin_2.wav"), -1.0],
	],
	&"dodge": [
		[preload("res://assets/audio/sfx/dodge_1.wav"), -3.9],
		[preload("res://assets/audio/sfx/dodge_2.wav"), -0.2],
		[preload("res://assets/audio/sfx/dodge_3.wav"), -2.0],
	],
	&"sword_draw": [
		[preload("res://assets/audio/sfx/sword_draw.wav"), -3.0],
	],
	&"sword_sheathe": [
		[preload("res://assets/audio/sfx/sword_sheathe.wav"), -4.2],
	],
	&"footstep_stone": [
		[preload("res://assets/audio/sfx/footstep_stone_1.wav"), -8.8],
		[preload("res://assets/audio/sfx/footstep_stone_2.wav"), -9.4],
		[preload("res://assets/audio/sfx/footstep_stone_3.wav"), -10.4],
		[preload("res://assets/audio/sfx/footstep_stone_4.wav"), -11.0],
	],
	&"footstep_dirt": [
		[preload("res://assets/audio/sfx/footstep_dirt_1.wav"), -7.1],
		[preload("res://assets/audio/sfx/footstep_dirt_2.wav"), -7.5],
		[preload("res://assets/audio/sfx/footstep_dirt_3.wav"), -10.3],
		[preload("res://assets/audio/sfx/footstep_dirt_4.wav"), -9.8],
	],
	&"footstep_grass": [
		[preload("res://assets/audio/sfx/footstep_grass_1.wav"), -10.3],
		[preload("res://assets/audio/sfx/footstep_grass_2.wav"), -9.8],
		[preload("res://assets/audio/sfx/footstep_grass_3.wav"), -11.9],
		[preload("res://assets/audio/sfx/footstep_grass_4.wav"), -12.0],
	],
	&"footstep_water": [
		[preload("res://assets/audio/sfx/footstep_water_1.wav"), -13.0],
		[preload("res://assets/audio/sfx/footstep_water_2.wav"), -13.0],
		[preload("res://assets/audio/sfx/footstep_water_3.wav"), -13.0],
	],
	&"potion": [
		[preload("res://assets/audio/sfx/potion.wav"), -5.9],
	],
	&"player_hurt": [
		[preload("res://assets/audio/sfx/player_hurt_1.wav"), -3.6],
		[preload("res://assets/audio/sfx/player_hurt_2.wav"), -4.3],
		[preload("res://assets/audio/sfx/player_hurt_3.wav"), -3.5],
		[preload("res://assets/audio/sfx/player_hurt_4.wav"), -4.2],
	],
	&"player_death": [
		[preload("res://assets/audio/sfx/player_death.wav"), -1.2],
	],
	&"low_health_loop": [
		[preload("res://assets/audio/sfx/low_health_loop.wav"), -10.7],
	],
	&"lock_on": [
		[preload("res://assets/audio/sfx/lock_on.wav"), -9.6],
	],
	&"lock_off": [
		[preload("res://assets/audio/sfx/lock_off.wav"), -7.6],
	],
	&"hit": [
		[preload("res://assets/audio/sfx/hit_1.wav"), -1.4],
		[preload("res://assets/audio/sfx/hit_2.wav"), -0.3],
		[preload("res://assets/audio/sfx/hit_3.wav"), 0.2],
		[preload("res://assets/audio/sfx/hit_4.wav"), 0.6],
	],
	&"hit_armor": [
		[preload("res://assets/audio/sfx/hit_armor_1.wav"), 0.6],
		[preload("res://assets/audio/sfx/hit_armor_2.wav"), -1.1],
		[preload("res://assets/audio/sfx/hit_armor_3.wav"), -0.4],
		[preload("res://assets/audio/sfx/hit_armor_4.wav"), -0.5],
	],
	&"hit_heavy": [
		[preload("res://assets/audio/sfx/hit_heavy_1.wav"), 0.5],
		[preload("res://assets/audio/sfx/hit_heavy_2.wav"), -0.6],
		[preload("res://assets/audio/sfx/hit_heavy_3.wav"), -0.1],
	],
	&"hit_wall": [
		[preload("res://assets/audio/sfx/hit_wall_1.wav"), -2.1],
		[preload("res://assets/audio/sfx/hit_wall_2.wav"), 0.9],
		[preload("res://assets/audio/sfx/hit_wall_3.wav"), -1.0],
	],
	&"skeleton_windup": [
		[preload("res://assets/audio/sfx/skeleton_windup_1.wav"), -4.9],
		[preload("res://assets/audio/sfx/skeleton_windup_2.wav"), -5.9],
	],
	&"enemy_swing": [
		[preload("res://assets/audio/sfx/enemy_swing_1.wav"), -1.3],
		[preload("res://assets/audio/sfx/enemy_swing_2.wav"), -2.2],
		[preload("res://assets/audio/sfx/enemy_swing_3.wav"), -1.0],
		[preload("res://assets/audio/sfx/enemy_swing_4.wav"), -3.0],
	],
	&"skeleton_hurt": [
		[preload("res://assets/audio/sfx/skeleton_hurt_1.wav"), -3.8],
		[preload("res://assets/audio/sfx/skeleton_hurt_2.wav"), -5.2],
		[preload("res://assets/audio/sfx/skeleton_hurt_3.wav"), -3.7],
	],
	&"enemy_death": [
		[preload("res://assets/audio/sfx/enemy_death_1.wav"), -1.7],
		[preload("res://assets/audio/sfx/enemy_death_2.wav"), 0.3],
		[preload("res://assets/audio/sfx/enemy_death_3.wav"), 0.3],
	],
	&"ember_charge": [
		[preload("res://assets/audio/sfx/ember_charge.wav"), -1.9],
	],
	&"ember_throw": [
		[preload("res://assets/audio/sfx/ember_throw_1.wav"), -4.2],
		[preload("res://assets/audio/sfx/ember_throw_2.wav"), -3.3],
		[preload("res://assets/audio/sfx/ember_throw_3.wav"), -2.9],
	],
	&"ember_fly_loop": [
		[preload("res://assets/audio/sfx/ember_fly_loop.wav"), -7.4],
	],
	&"ember_burst": [
		[preload("res://assets/audio/sfx/ember_burst_1.wav"), -0.8],
		[preload("res://assets/audio/sfx/ember_burst_2.wav"), -1.1],
		[preload("res://assets/audio/sfx/ember_burst_3.wav"), -1.0],
	],
	&"ember_death": [
		[preload("res://assets/audio/sfx/ember_death.wav"), 0.4],
	],
	&"brute_windup": [
		[preload("res://assets/audio/sfx/brute_windup_1.wav"), -3.8],
		[preload("res://assets/audio/sfx/brute_windup_2.wav"), -6.5],
	],
	&"brute_swing": [
		[preload("res://assets/audio/sfx/brute_swing_1.wav"), -2.0],
		[preload("res://assets/audio/sfx/brute_swing_2.wav"), -2.9],
	],
	&"brute_slam": [
		[preload("res://assets/audio/sfx/brute_slam_1.wav"), 0.2],
		[preload("res://assets/audio/sfx/brute_slam_2.wav"), -0.6],
		[preload("res://assets/audio/sfx/brute_slam_3.wav"), -1.3],
	],
	&"brute_step": [
		[preload("res://assets/audio/sfx/brute_step_1.wav"), -9.0],
		[preload("res://assets/audio/sfx/brute_step_2.wav"), -8.2],
		[preload("res://assets/audio/sfx/brute_step_3.wav"), -8.7],
	],
	&"brute_hurt": [
		[preload("res://assets/audio/sfx/brute_hurt_1.wav"), -7.6],
		[preload("res://assets/audio/sfx/brute_hurt_2.wav"), -4.3],
	],
	&"doll_stir": [
		[preload("res://assets/audio/circus/doll_stir.wav"), -3.0],
	],
	&"doll_thud": [
		[preload("res://assets/audio/circus/doll_thud.wav"), -4.0],
	],
	&"doll_fall": [
		[preload("res://assets/audio/circus/doll_fall.wav"), -3.0],
	],
	&"brute_death": [
		[preload("res://assets/audio/sfx/brute_death.wav"), -2.9],
	],
	&"king_roar": [
		[preload("res://assets/audio/sfx/king_roar.wav"), -0.8],
	],
	&"king_windup": [
		[preload("res://assets/audio/sfx/king_windup_1.wav"), -3.0],
		[preload("res://assets/audio/sfx/king_windup_2.wav"), -4.4],
	],
	&"king_swing": [
		[preload("res://assets/audio/sfx/king_swing_1.wav"), -0.6],
		[preload("res://assets/audio/sfx/king_swing_2.wav"), 0.0],
	],
	&"king_slam": [
		[preload("res://assets/audio/sfx/king_slam_1.wav"), 1.6],
		[preload("res://assets/audio/sfx/king_slam_2.wav"), 1.5],
	],
	&"king_enrage": [
		[preload("res://assets/audio/sfx/king_enrage.wav"), -0.8],
	],
	&"king_hurt": [
		[preload("res://assets/audio/sfx/king_hurt_1.wav"), -6.5],
		[preload("res://assets/audio/sfx/king_hurt_2.wav"), -6.7],
	],
	&"king_death": [
		[preload("res://assets/audio/sfx/king_death.wav"), -0.9],
	],
	&"enemy_spawn": [
		[preload("res://assets/audio/sfx/enemy_spawn_1.wav"), -8.7],
		[preload("res://assets/audio/sfx/enemy_spawn_2.wav"), -6.8],
	],
	&"drop_common": [
		[preload("res://assets/audio/sfx/drop_common.wav"), -7.0],
	],
	&"drop_rare": [
		[preload("res://assets/audio/sfx/drop_rare.wav"), -5.4],
	],
	&"drop_epic": [
		[preload("res://assets/audio/sfx/drop_epic.wav"), -2.6],
	],
	&"drop_legendary": [
		[preload("res://assets/audio/sfx/drop_legendary.wav"), 1.1],
	],
	&"coin": [
		[preload("res://assets/audio/sfx/coin_1.wav"), -6.1],
		[preload("res://assets/audio/sfx/coin_2.wav"), -7.7],
		[preload("res://assets/audio/sfx/coin_3.wav"), -6.5],
		[preload("res://assets/audio/sfx/coin_4.wav"), -6.0],
	],
	&"coin_pile": [
		[preload("res://assets/audio/sfx/coin_pile_1.wav"), 1.2],
		[preload("res://assets/audio/sfx/coin_pile_2.wav"), 1.1],
	],
	&"item_pickup": [
		[preload("res://assets/audio/sfx/item_pickup_1.wav"), -1.4],
		[preload("res://assets/audio/sfx/item_pickup_2.wav"), -5.0],
	],
	&"inventory_open": [
		[preload("res://assets/audio/sfx/inventory_open.wav"), -7.5],
	],
	&"inventory_close": [
		[preload("res://assets/audio/sfx/inventory_close.wav"), -7.0],
	],
	&"ui_move": [
		[preload("res://assets/audio/sfx/ui_move_1.wav"), -10.0],
		[preload("res://assets/audio/sfx/ui_move_2.wav"), -10.1],
	],
	&"ui_confirm": [
		[preload("res://assets/audio/sfx/ui_confirm.wav"), -3.8],
	],
	&"ui_back": [
		[preload("res://assets/audio/sfx/ui_back.wav"), -3.7],
	],
	&"ui_denied": [
		[preload("res://assets/audio/sfx/ui_denied.wav"), -9.7],
	],
	&"equip": [
		[preload("res://assets/audio/sfx/equip.wav"), -3.4],
	],
	&"equip_armor": [
		[preload("res://assets/audio/sfx/equip_armor.wav"), -6.9],
	],
	&"gate_open": [
		[preload("res://assets/audio/sfx/gate_open.wav"), -5.3],
	],
	&"level_up": [
		[preload("res://assets/audio/sfx/level_up.wav"), -0.5],
	],
	&"wave": [
		[preload("res://assets/audio/sfx/wave.wav"), -5.6],
	],
	&"wave_clear": [
		[preload("res://assets/audio/sfx/wave_clear.wav"), -6.5],
	],
}

## Second of the loudest moment, to match it with the blow.
const PEAKS: Dictionary[StringName, float] = {
	&"swing": 0.13,
	&"swing_heavy": 0.20,
	&"spin": 0.28,
	&"dodge": 0.08,
	&"sword_draw": 0.23,
	&"sword_sheathe": 0.20,
	&"potion": 0.38,
	&"player_death": 1.41,
	&"low_health_loop": 0.07,
	&"lock_on": 0.14,
	&"hit": 0.06,
	&"hit_armor": 0.10,
	&"hit_heavy": 0.06,
	&"skeleton_windup": 0.36,
	&"enemy_swing": 0.07,
	&"skeleton_hurt": 0.07,
	&"enemy_death": 0.08,
	&"ember_charge": 0.78,
	&"ember_throw": 0.08,
	&"ember_fly_loop": 1.31,
	&"ember_burst": 0.22,
	&"ember_death": 0.13,
	&"brute_windup": 0.35,
	&"brute_swing": 0.20,
	&"brute_slam": 0.11,
	&"brute_step": 0.05,
	&"brute_hurt": 0.06,
	&"brute_death": 1.80,
	&"king_roar": 0.73,
	&"king_windup": 0.35,
	&"king_swing": 0.32,
	&"king_slam": 0.07,
	&"king_enrage": 0.76,
	&"king_hurt": 0.14,
	&"king_death": 3.12,
	&"enemy_spawn": 1.00,
	&"drop_common": 0.10,
	&"drop_rare": 0.07,
	&"drop_epic": 0.10,
	&"drop_legendary": 0.13,
	&"item_pickup": 0.06,
	&"inventory_open": 0.10,
	&"inventory_close": 0.06,
	&"ui_confirm": 0.05,
	&"ui_back": 0.14,
	&"gate_open": 2.80,
	&"level_up": 0.41,
}

## Songs and ambiences: the stream, its volume in dB and where the loop returns (-1 plays once).
const SONGS: Dictionary[StringName, Array] = {
	&"music_battle": [preload("res://assets/audio/music/music_battle.ogg"), -6.0, 17.391304],
	&"music_boss": [preload("res://assets/audio/music/music_boss.ogg"), -6.0, 9.600000],
	&"music_camp": [preload("res://assets/audio/music/music_camp.ogg"), -6.0, 9.473684],
	&"music_menu": [preload("res://assets/audio/music/music_menu.ogg"), -6.0, 12.000000],
	&"music_victory": [preload("res://assets/audio/music/music_victory.ogg"), -5.0, -1.0],
	&"music_defeat": [preload("res://assets/audio/music/music_defeat.ogg"), -5.0, -1.0],
	&"ember_fly_loop": [preload("res://assets/audio/ambience/ember_fly_loop.ogg"), -4.9, 0.000000],
	&"fire_loop": [preload("res://assets/audio/ambience/fire_loop.ogg"), -8.0, 0.000000],
	&"amb_forest": [preload("res://assets/audio/ambience/amb_forest.ogg"), -6.0, 0.000000],
	&"amb_cemetery": [preload("res://assets/audio/ambience/amb_cemetery.ogg"), -6.0, 0.000000],
	&"amb_court": [preload("res://assets/audio/ambience/amb_court.ogg"), -6.0, 0.000000],
}
