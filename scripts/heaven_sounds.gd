class_name HeavenSounds
## Written by tools/make_heaven_sounds.js. Do not edit by hand.

## The same shapes as in SoundBank.
const EFFECTS: Dictionary[StringName, Array] = {
	&"footstep_sky": [
		[preload("res://assets/audio/heaven/footstep_sky_1.wav"), -11.5],
		[preload("res://assets/audio/heaven/footstep_sky_2.wav"), -11.5],
		[preload("res://assets/audio/heaven/footstep_sky_3.wav"), -11.5],
		[preload("res://assets/audio/heaven/footstep_sky_4.wav"), -11.5],
	],
	&"heaven_gate": [
		[preload("res://assets/audio/heaven/heaven_gate.wav"), -3.0],
	],
	&"anvil": [
		[preload("res://assets/audio/heaven/anvil_1.wav"), -11.0],
		[preload("res://assets/audio/heaven/anvil_2.wav"), -11.0],
		[preload("res://assets/audio/heaven/anvil_3.wav"), -11.0],
	],
}

const SONGS: Dictionary[StringName, Array] = {
	&"amb_heaven": [preload("res://assets/audio/heaven/amb_heaven.wav"), -7.0, 0.0],
	&"heaven_gate_loop": [preload("res://assets/audio/heaven/heaven_gate_loop.wav"), -5.0, 0.0],
	&"heaven_wheels_loop": [preload("res://assets/audio/heaven/heaven_wheels_loop.wav"), -9.0, 0.0],
	&"heaven_star_loop": [preload("res://assets/audio/heaven/heaven_star_loop.wav"), -10.0, 0.0],
}
