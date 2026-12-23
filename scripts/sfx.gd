class_name Sfx
extends Node
## Small synthesized sounds, so nothing has to be downloaded.

var bank := {}
var flat: Array[AudioStreamPlayer] = []
var spat: Array[AudioStreamPlayer3D] = []
var wind: AudioStreamPlayer
var muted := false
var _n := 0
var _m := 0


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		flat.append(p)
	for i in 8:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 70.0
		add_child(p)
		spat.append(p)
	bank["bark"] = _tone([[330, 150, 0.08, "saw", 0.5], [300, 140, 0.10, "saw", 0.45]])
	bank["jump"] = _tone([[360, 620, 0.10, "sine", 0.35]])
	bank["land"] = _tone([[160, 60, 0.10, "noise", 0.35]])
	bank["step1"] = _tone([[0, 0, 0.07, "crunch", 0.35]])
	bank["step2"] = _tone([[0, 0, 0.055, "crunch", 0.30]])
	bank["wood"] = _tone([[190, 120, 0.05, "tri", 0.4]])
	bank["elf"] = _tone([[880, 880, 0.07, "bell", 0.4], [1175, 1175, 0.07, "bell", 0.4], [1568, 1568, 0.2, "bell", 0.4]])
	bank["beep"] = _tone([[620, 620, 0.06, "sq", 0.16], [0, 0, 0.03, "sine", 0.0], [930, 930, 0.05, "sq", 0.16], [740, 740, 0.08, "sq", 0.16]])
	bank["bell"] = _tone([[1320, 1320, 0.09, "bell", 0.45], [1760, 1760, 0.30, "bell", 0.4]])
	bank["jingle"] = _tone([[2100, 2100, 0.08, "bell", 0.3], [2350, 2350, 0.08, "bell", 0.3], [2100, 2100, 0.08, "bell", 0.3], [2640, 2640, 0.25, "bell", 0.3]])
	bank["whistle"] = _tone([[0, 0, 0.45, "whistle", 0.4], [0, 0, 0.1, "sine", 0.0], [0, 0, 0.9, "whistle", 0.42]])
	bank["chug"] = _tone([[0, 0, 0.13, "crunch", 0.5]])
	bank["select"] = _tone([[880, 880, 0.05, "bell", 0.4], [1320, 1320, 0.14, "bell", 0.4]])
	wind = AudioStreamPlayer.new()
	wind.stream = _wind()
	wind.volume_db = -25.0
	add_child(wind)


func play(n: String, pitch := 1.0, db := 0.0) -> void:
	if muted:
		return
	_n = (_n + 1) % flat.size()
	var p := flat[_n]
	p.stream = bank[n]
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.volume_db = db - 5.0
	p.play()


func play_at(n: String, at: Vector3, pitch := 1.0, db := 0.0) -> void:
	if muted or at.distance_squared_to(G.cam.position) > 4900.0:
		return
	_m = (_m + 1) % spat.size()
	var p := spat[_m]
	p.position = at
	p.stream = bank[n]
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.volume_db = db - 3.0
	p.play()


func step(wood: bool) -> void:
	play("wood" if wood else ("step1" if randf() < 0.5 else "step2"), randf_range(0.85, 1.15), -15.0)


func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size():
		b.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = b
	return w


func _tone(notes: Array) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	var low := 0.0
	for n in notes:
		var count := int(n[2] * 22050.0)
		var ph := 0.0
		for i in count:
			var t := float(i) / count
			ph += lerpf(n[0], n[1], t) / 22050.0
			var v := 0.0
			var env := (1.0 - t) * minf(1.0, i / 120.0)
			match n[3]:
				"sq": v = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
				"saw": v = fmod(ph, 1.0) * 2.0 - 1.0
				"tri": v = absf(fmod(ph, 1.0) * 4.0 - 2.0) - 1.0
				"bell": v = sin(ph * TAU) * 0.6 + sin(ph * TAU * 2.76) * 0.25 + sin(ph * TAU * 5.4) * 0.15
				"noise": v = randf() * 2.0 - 1.0
				"crunch":
					low = lerpf(low, randf() * 2.0 - 1.0, 0.35)
					v = low * (0.5 + 0.5 * signf(sin(i * 0.05)))
				"whistle":
					var q := i / 22050.0 * TAU
					v = (sin(q * 440.0) + sin(q * 554.0) + sin(q * 659.0)) * 0.3 + (randf() - 0.5) * 0.12
					env = minf(1.0, minf(i / 900.0, (count - i) / 1800.0))
				_: v = sin(ph * TAU)
			out.append(v * env * n[4])
	return _wav(out)


func _wind() -> AudioStreamWAV:
	var n := 22050 * 4
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		a = lerpf(a, randf() * 2.0 - 1.0, 0.03)
		b = lerpf(b, a, 0.06)
		s[i] = b * 5.0 * (0.6 + 0.4 * sin(i * TAU / n * 2.0))
	for i in 3000:  # seamless loop
		var t := i / 3000.0
		s[n - 3000 + i] = lerpf(s[n - 3000 + i], s[i], t)
	var w := _wav(s)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 3000
	w.loop_end = n
	return w
