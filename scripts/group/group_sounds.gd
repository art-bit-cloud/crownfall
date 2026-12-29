class_name GroupSounds
## Written by tools/make_group_sounds.js. Do not edit by hand.

## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.
const EFFECTS: Dictionary[StringName, Array] = {
	&"guard_rise": [
		[preload("res://assets/audio/group/guard_rise_1.wav"), -4.5],
		[preload("res://assets/audio/group/guard_rise_2.wav"), -4.5],
	],
	&"guard_land": [
		[preload("res://assets/audio/group/guard_land_1.wav"), -8.0],
		[preload("res://assets/audio/group/guard_land_2.wav"), -8.0],
		[preload("res://assets/audio/group/guard_land_3.wav"), -8.0],
	],
	&"guard_hit": [
		[preload("res://assets/audio/group/guard_hit_1.wav"), -4.0],
		[preload("res://assets/audio/group/guard_hit_2.wav"), -4.0],
		[preload("res://assets/audio/group/guard_hit_3.wav"), -4.0],
	],
	&"guard_break": [
		[preload("res://assets/audio/group/guard_break_1.wav"), -1.5],
		[preload("res://assets/audio/group/guard_break_2.wav"), -1.5],
	],
	&"guard_fade": [
		[preload("res://assets/audio/group/guard_fade.wav"), -11.0],
	],
	&"breach_open": [
		[preload("res://assets/audio/group/breach_open_1.wav"), -4.5],
		[preload("res://assets/audio/group/breach_open_2.wav"), -4.5],
		[preload("res://assets/audio/group/breach_open_3.wav"), -4.5],
	],
	&"breach_close": [
		[preload("res://assets/audio/group/breach_close_1.wav"), -2.0],
		[preload("res://assets/audio/group/breach_close_2.wav"), -2.0],
		[preload("res://assets/audio/group/breach_close_3.wav"), -2.0],
	],
	&"breach_duo": [
		[preload("res://assets/audio/group/breach_duo_1.wav"), 0.0],
		[preload("res://assets/audio/group/breach_duo_2.wav"), 0.0],
	],
	&"might_rise": [
		[preload("res://assets/audio/group/might_rise_1.wav"), -3.5],
		[preload("res://assets/audio/group/might_rise_2.wav"), -3.5],
	],
	&"might_land": [
		[preload("res://assets/audio/group/might_land_1.wav"), -7.0],
		[preload("res://assets/audio/group/might_land_2.wav"), -7.0],
		[preload("res://assets/audio/group/might_land_3.wav"), -7.0],
	],
	&"might_fade": [
		[preload("res://assets/audio/group/might_fade.wav"), -12.0],
	],
	&"haste_rise": [
		[preload("res://assets/audio/group/haste_rise_1.wav"), -5.0],
		[preload("res://assets/audio/group/haste_rise_2.wav"), -5.0],
	],
	&"haste_land": [
		[preload("res://assets/audio/group/haste_land_1.wav"), -9.0],
		[preload("res://assets/audio/group/haste_land_2.wav"), -9.0],
		[preload("res://assets/audio/group/haste_land_3.wav"), -9.0],
	],
	&"haste_fade": [
		[preload("res://assets/audio/group/haste_fade.wav"), -13.0],
	],
	&"mend_rise": [
		[preload("res://assets/audio/group/mend_rise_1.wav"), -4.5],
		[preload("res://assets/audio/group/mend_rise_2.wav"), -4.5],
	],
	&"mend_land": [
		[preload("res://assets/audio/group/mend_land_1.wav"), -8.0],
		[preload("res://assets/audio/group/mend_land_2.wav"), -8.0],
		[preload("res://assets/audio/group/mend_land_3.wav"), -8.0],
	],
}
