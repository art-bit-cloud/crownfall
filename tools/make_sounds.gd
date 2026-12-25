extends SceneTree
## Synthesizes the placeholder sounds into assets/audio. Everything here is original.
## Usage: godot --headless --path . -s res://tools/make_sounds.gd

const RATE: int = 44100

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 7
	_save("swing", _noise(0.16, 900.0, 3200.0, 0.35, 0.06))
	_save("swing_heavy", _noise(0.26, 400.0, 2200.0, 0.5, 0.1))
	_save("enemy_swing", _noise(0.2, 300.0, 1300.0, 0.4, 0.08))
	_save("dodge", _noise(0.22, 2600.0, 500.0, 0.35, 0.03))
	_save("hit", _mix([_thump(0.16, 210.0, 70.0, 0.8), _noise(0.07, 3500.0, 1200.0, 0.6, 0.0)]))
	_save("hit_heavy", _mix([_thump(0.32, 170.0, 42.0, 1.0), _noise(0.13, 3000.0, 500.0, 0.7, 0.0)]))
	_save("enemy_death", _mix([_clack(0.0, 900.0), _clack(0.05, 700.0), _clack(0.11, 1100.0), _clack(0.19, 620.0), _clack(0.3, 820.0)]))
	_save("player_hurt", _mix([_thump(0.25, 140.0, 60.0, 0.9), _tone(0.0, 0.18, 220.0, 0.25, 6.0)]))
	_save("potion", _notes([392.0, 494.0, 587.0], 0.06, 0.25, 0.3))
	_save("coin", _notes([1318.0, 1760.0], 0.05, 0.16, 0.22))
	_save("equip", _mix([_clack(0.0, 1500.0), _clack(0.06, 2100.0), _tone(0.06, 0.3, 880.0, 0.25, 9.0)]))
	_save("wave", _mix([_tone(0.0, 0.7, 98.0, 0.5, 3.0), _tone(0.0, 0.7, 147.0, 0.3, 3.0), _thump(0.5, 90.0, 40.0, 0.6)]))
	_save("level_up", _notes([523.0, 659.0, 784.0, 1047.0], 0.09, 0.6, 0.3))
	_save("drop_common", _notes([660.0], 0.0, 0.14, 0.25))
	_save("drop_rare", _notes([660.0, 990.0], 0.09, 0.3, 0.3))
	_save("drop_epic", _notes([523.0, 784.0, 1047.0, 1319.0], 0.045, 0.7, 0.28))
	_save("drop_legendary", _mix([_notes([392.0, 523.0, 659.0, 784.0, 1047.0, 1319.0, 1568.0], 0.11, 1.4, 0.24), _tone(0.0, 2.0, 130.8, 0.35, 1.5), _thump(0.6, 120.0, 40.0, 0.7)]))
	_save("lock_on", _notes([880.0, 1320.0], 0.035, 0.1, 0.16))
	_save("lock_off", _notes([1100.0, 740.0], 0.035, 0.1, 0.12))
	quit()


func _noise(length: float, from_hz: float, to_hz: float, volume: float, attack: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = []
	var low: float = 0.0
	var lower: float = 0.0
	var count: int = int(length * RATE)
	for i: int in count:
		var t: float = float(i) / count
		var amount: float = 1.0 - exp(-TAU * lerpf(from_hz, to_hz, t) / RATE)
		low += (_rng.randf_range(-1.0, 1.0) - low) * amount
		lower += (low - lower) * amount * 0.25
		var seconds: float = float(i) / RATE
		var envelope: float = minf(seconds / attack, 1.0) if attack > 0.0 else 1.0
		samples.append((low - lower) * envelope * pow(1.0 - t, 1.6) * volume * 1.8)
	return samples


func _thump(length: float, from_hz: float, to_hz: float, volume: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = []
	var phase: float = 0.0
	var count: int = int(length * RATE)
	for i: int in count:
		var t: float = float(i) / count
		phase += TAU * (to_hz + (from_hz - to_hz) * exp(-t * 7.0)) / RATE
		samples.append(sin(phase) * pow(1.0 - t, 2.0) * volume)
	return samples


func _tone(start: float, length: float, hz: float, volume: float, decay: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = []
	samples.resize(int(start * RATE))
	for i: int in int(length * RATE):
		var t: float = float(i) / RATE
		var wave: float = sin(TAU * hz * t) + 0.35 * sin(TAU * hz * 2.0 * t) + 0.12 * sin(TAU * hz * 3.0 * t)
		samples.append(wave * minf(t / 0.004, 1.0) * exp(-decay * t) * minf((length - t) / 0.02, 1.0) * volume * 0.7)
	return samples


func _clack(start: float, hz: float) -> PackedFloat32Array:
	return _mix([_tone(start, 0.07, hz, 0.45, 60.0), _tone(start, 0.05, hz * 1.52, 0.3, 80.0)])


func _notes(pitches: Array[float], gap: float, length: float, volume: float) -> PackedFloat32Array:
	var parts: Array[PackedFloat32Array] = []
	for i: int in pitches.size():
		parts.append(_tone(i * gap, length, pitches[i], volume, 5.0 / length))
	return _mix(parts)


func _mix(parts: Array[PackedFloat32Array]) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	for part: PackedFloat32Array in parts:
		if part.size() > result.size():
			result.resize(part.size())
		for i: int in part.size():
			result[i] += part[i]
	return result


func _save(file: String, samples: PackedFloat32Array) -> void:
	var bytes: PackedByteArray = []
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(tanh(samples[i]) * 30000.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	var error: Error = stream.save_to_wav("res://assets/audio/%s.wav" % file)
	if error != OK:
		push_error("Could not save %s: %s" % [file, error_string(error)])
