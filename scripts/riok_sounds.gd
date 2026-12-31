class_name RiokSounds
## Written by tools/make_riok_sounds.py. Do not edit by hand.

## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.
const EFFECTS: Dictionary[StringName, Array] = {
	&"riok_lend": [
		[preload("res://assets/audio/riok/riok_lend.wav"), -5.0],
	],
	&"riok_land": [
		[preload("res://assets/audio/riok/riok_land.wav"), -7.0],
	],
	&"riok_echo": [
		[preload("res://assets/audio/riok/riok_echo_1.wav"), -6.0],
		[preload("res://assets/audio/riok/riok_echo_2.wav"), -6.0],
		[preload("res://assets/audio/riok/riok_echo_3.wav"), -6.0],
	],
	&"riok_reach": [
		[preload("res://assets/audio/riok/riok_reach.wav"), -4.0],
	],
	&"riok_miss": [
		[preload("res://assets/audio/riok/riok_miss.wav"), -9.0],
	],
	&"riok_grab": [
		[preload("res://assets/audio/riok/riok_grab.wav"), -3.0],
	],
	&"riok_tear": [
		[preload("res://assets/audio/riok/riok_tear.wav"), -1.0],
	],
	&"riok_tithe": [
		[preload("res://assets/audio/riok/riok_tithe.wav"), -4.0],
	],
	&"riok_coin": [
		[preload("res://assets/audio/riok/riok_coin_1.wav"), -12.0],
		[preload("res://assets/audio/riok/riok_coin_2.wav"), -12.0],
		[preload("res://assets/audio/riok/riok_coin_3.wav"), -12.0],
	],
	&"riok_rise": [
		[preload("res://assets/audio/riok/riok_rise.wav"), -3.0],
	],
	&"riok_crush": [
		[preload("res://assets/audio/riok/riok_crush.wav"), 1.0],
	],
	&"riok_catch": [
		[preload("res://assets/audio/riok/riok_catch.wav"), -2.0],
	],
}
