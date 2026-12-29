class_name BossClips
extends RefCounted
## Written by art/bosses/make.py. Length in ticks and ground speed of each clip, and the places of the lights.

const ALL: Dictionary[StringName, Dictionary] = {
	&"bishop": {
		&"idle": {"ticks": 220, "loop": true, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"walk": {"ticks": 123, "loop": true, "speed": 0.512, "ends": [0.0, 0.0, -0.0]},
		&"slam": {"ticks": 224, "loop": false, "speed": 0, "ends": [0.0, -0.0002, -0.0]},
		&"toll": {"ticks": 160, "loop": false, "speed": 0, "ends": [0.0, 0.0001, -0.0]},
		&"grab": {"ticks": 172, "loop": false, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"sweep": {"ticks": 146, "loop": false, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"pray": {"ticks": 184, "loop": false, "speed": 0, "ends": [0.0, -0.0, -0.0]},
		&"hurt": {"ticks": 51, "loop": false, "speed": 0, "ends": [0.0, -0.0042, -0.0]},
		&"fall": {"ticks": 154, "loop": false, "speed": 0, "ends": [0.0, -0.2128, -0.0]},
		&"low_idle": {"ticks": 200, "loop": true, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"low_grab": {"ticks": 155, "loop": false, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"low_toll": {"ticks": 136, "loop": false, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"death": {"ticks": 169, "loop": false, "speed": 0, "ends": [0.0, 0.0, -0.0]},
	},
	&"duelist": {
		&"idle": {"ticks": 200, "loop": true, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"walk": {"ticks": 86, "loop": true, "speed": 0.913, "ends": [0.0, 0.0, -0.0]},
		&"lunge": {"ticks": 117, "loop": false, "speed": 0, "ends": [0.1589, -0.0001, 0.0018]},
		&"slash": {"ticks": 113, "loop": false, "speed": 0, "ends": [0.0, -0.0003, -0.0]},
		&"riposte": {"ticks": 102, "loop": false, "speed": 0, "ends": [0.0, -0.0004, -0.0]},
		&"guard": {"ticks": 120, "loop": true, "speed": 0, "ends": [0.0, 0.0, -0.0]},
		&"cast": {"ticks": 152, "loop": false, "speed": 0, "ends": [0.0, -0.001, -0.0]},
		&"hurt": {"ticks": 48, "loop": false, "speed": 0, "ends": [0.0, 0.0013, -0.0]},
		&"broken": {"ticks": 236, "loop": false, "speed": 0, "ends": [0.0, 0.0003, -0.0]},
		&"death": {"ticks": 156, "loop": false, "speed": 0, "ends": [0.0, -0.9121, -0.0]},
	},
}

## Bone and place from the bone, in the space of the body.
const WICKS: Array[Array] = [
	[&"head", Vector3(0.0871, 0.714, 0.2218)],
	[&"head", Vector3(0.2541, 0.6288, 0.1748)],
	[&"head", Vector3(-0.0584, 0.5737, 0.211)],
	[&"head", Vector3(0.037, 0.5712, 0.0534)],
	[&"head", Vector3(0.1886, 0.5566, 0.0622)],
	[&"head", Vector3(0.1325, 0.5509, 0.3282)],
	[&"head", Vector3(-0.1001, 0.4452, 0.0604)],
	[&"head", Vector3(0.26, 0.4078, -0.0232)],
	[&"chest", Vector3(0.0478, 0.6846, 0.1676)],
	[&"chest", Vector3(0.1506, 0.6326, 0.1811)],
	[&"chest", Vector3(-0.0772, 0.5967, 0.2541)],
]
const BELL: Vector3 = Vector3(-0.2403, 0.0001, 1.1912)
