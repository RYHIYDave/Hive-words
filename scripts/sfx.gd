class_name Sfx
extends Node
## Tiny procedural sound kit so the prototype has feedback without audio files.
## (Final audio is AI-generated per the design doc; this is placeholder.)

const RATE := 22050

var players: Array[AudioStreamPlayer] = []
var cache: Dictionary = {}
var next := 0
var muted := false


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		players.append(p)


func _tone(notes: Array, note_len: float, wave: String = "sine") -> AudioStreamWAV:
	var data := PackedByteArray()
	var per := int(RATE * note_len)
	data.resize(per * notes.size() * 2)
	var idx := 0
	for f in notes:
		for i in per:
			var t := float(i) / RATE
			var env := minf(1.0, t * 80.0) * pow(1.0 - float(i) / per, 2.0)
			var v := 0.0
			if f > 0.0:
				if wave == "square":
					v = 0.5 if fmod(t * f, 1.0) < 0.5 else -0.5
				elif wave == "noise":
					v = randf_range(-1.0, 1.0) * 0.6
				else:
					v = sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)
			var s := int(clampf(v * env * 0.45, -1.0, 1.0) * 32767.0)
			data.encode_s16(idx, s)
			idx += 2
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _stream(name: String) -> AudioStreamWAV:
	if cache.has(name):
		return cache[name]
	var s: AudioStreamWAV
	match name:
		"tap": s = _tone([880.0], 0.05)
		"bad": s = _tone([220.0, 185.0], 0.09, "square")
		"comb": s = _tone([523.0, 659.0], 0.07)
		"worker": s = _tone([523.0, 659.0, 784.0], 0.07)
		"soldier": s = _tone([523.0, 659.0, 784.0, 1047.0], 0.07)
		"nurse": s = _tone([659.0, 784.0, 988.0], 0.08)
		"young": s = _tone([784.0, 988.0], 0.06)
		"propolis", "alarm", "heatball": s = _tone([392.0, 523.0, 659.0, 784.0, 1047.0], 0.07)
		"queen": s = _tone([523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0, 1319.0], 0.09)
		"wave": s = _tone([196.0, 0.0, 196.0, 262.0], 0.12, "square")
		"hit": s = _tone([0.0], 0.06, "noise")
		"win": s = _tone([523.0, 659.0, 784.0, 1047.0, 1319.0, 1568.0], 0.12)
		"lose": s = _tone([392.0, 330.0, 262.0, 196.0], 0.18)
		_: s = _tone([440.0], 0.05)
	cache[name] = s
	return s


func play(name: String) -> void:
	if muted or not is_inside_tree():
		return
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = _stream(name)
	p.play()
