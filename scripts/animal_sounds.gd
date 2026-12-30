class_name AnimalSounds
## Written by tools/make_animal_sounds.js. Do not edit by hand.

## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.
const EFFECTS: Dictionary[StringName, Array] = {
	&"graze_tear": [
		[preload("res://assets/audio/animals/graze_tear_1.wav"), -7.0],
		[preload("res://assets/audio/animals/graze_tear_2.wav"), -7.0],
		[preload("res://assets/audio/animals/graze_tear_3.wav"), -7.0],
	],
	&"graze_chew": [
		[preload("res://assets/audio/animals/graze_chew_1.wav"), -14.0],
		[preload("res://assets/audio/animals/graze_chew_2.wav"), -14.0],
		[preload("res://assets/audio/animals/graze_chew_3.wav"), -14.0],
		[preload("res://assets/audio/animals/graze_chew_4.wav"), -14.0],
	],
	&"root_dig": [
		[preload("res://assets/audio/animals/root_dig_1.wav"), -6.0],
		[preload("res://assets/audio/animals/root_dig_2.wav"), -6.0],
		[preload("res://assets/audio/animals/root_dig_3.wav"), -6.0],
	],
	&"boar_grunt": [
		[preload("res://assets/audio/animals/boar_grunt_1.wav"), -9.0],
		[preload("res://assets/audio/animals/boar_grunt_2.wav"), -9.0],
		[preload("res://assets/audio/animals/boar_grunt_3.wav"), -9.0],
	],
	&"flesh_tear": [
		[preload("res://assets/audio/animals/flesh_tear_1.wav"), -7.0],
		[preload("res://assets/audio/animals/flesh_tear_2.wav"), -7.0],
		[preload("res://assets/audio/animals/flesh_tear_3.wav"), -7.0],
	],
	&"flesh_chew": [
		[preload("res://assets/audio/animals/flesh_chew_1.wav"), -12.0],
		[preload("res://assets/audio/animals/flesh_chew_2.wav"), -12.0],
		[preload("res://assets/audio/animals/flesh_chew_3.wav"), -12.0],
	],
	&"wolf_growl": [
		[preload("res://assets/audio/animals/wolf_growl_1.wav"), -13.0],
		[preload("res://assets/audio/animals/wolf_growl_2.wav"), -13.0],
	],
}
