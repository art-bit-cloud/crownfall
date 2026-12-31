class_name CrowSounds
## Written by tools/make_crow_sounds.js. Do not edit by hand.

## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.
const EFFECTS: Dictionary[StringName, Array] = {
	&"crow_bolt": [
		[preload("res://assets/audio/crow/crow_bolt_1.wav"), -7.0],
		[preload("res://assets/audio/crow/crow_bolt_2.wav"), -7.0],
		[preload("res://assets/audio/crow/crow_bolt_3.wav"), -7.0],
	],
	&"crow_bolt_hit": [
		[preload("res://assets/audio/crow/crow_bolt_hit_1.wav"), -7.0],
		[preload("res://assets/audio/crow/crow_bolt_hit_2.wav"), -7.0],
		[preload("res://assets/audio/crow/crow_bolt_hit_3.wav"), -7.0],
	],
	&"dark_ring": [
		[preload("res://assets/audio/crow/dark_ring_1.wav"), -4.0],
		[preload("res://assets/audio/crow/dark_ring_2.wav"), -4.0],
	],
	&"disc_throw": [
		[preload("res://assets/audio/crow/disc_throw_1.wav"), -3.5],
		[preload("res://assets/audio/crow/disc_throw_2.wav"), -3.5],
	],
	&"disc_break": [
		[preload("res://assets/audio/crow/disc_break_1.wav"), -1.5],
		[preload("res://assets/audio/crow/disc_break_2.wav"), -1.5],
	],
	&"disc_shard": [
		[preload("res://assets/audio/crow/disc_shard_1.wav"), -7.0],
		[preload("res://assets/audio/crow/disc_shard_2.wav"), -7.0],
		[preload("res://assets/audio/crow/disc_shard_3.wav"), -7.0],
	],
	&"eclipse_open": [
		[preload("res://assets/audio/crow/eclipse_open.wav"), -1.5],
	],
	&"eclipse_hum": [
		[preload("res://assets/audio/crow/eclipse_hum_1.wav"), -12.0],
		[preload("res://assets/audio/crow/eclipse_hum_2.wav"), -12.0],
	],
	&"eclipse_end": [
		[preload("res://assets/audio/crow/eclipse_end.wav"), -9.0],
	],
	&"star_pull": [
		[preload("res://assets/audio/crow/star_pull.wav"), -5.0],
	],
	&"star_hit": [
		[preload("res://assets/audio/crow/star_hit_1.wav"), 1.0],
		[preload("res://assets/audio/crow/star_hit_2.wav"), 1.0],
	],
	&"planets_rise": [
		[preload("res://assets/audio/crow/planets_rise.wav"), -2.0],
	],
	&"planet_fall": [
		[preload("res://assets/audio/crow/planet_fall_1.wav"), -6.0],
		[preload("res://assets/audio/crow/planet_fall_2.wav"), -6.0],
	],
	&"planet_hit": [
		[preload("res://assets/audio/crow/planet_hit_1.wav"), -2.0],
		[preload("res://assets/audio/crow/planet_hit_2.wav"), -2.0],
		[preload("res://assets/audio/crow/planet_hit_3.wav"), -2.0],
	],
	&"planet_last": [
		[preload("res://assets/audio/crow/planet_last.wav"), 2.0],
	],
}
