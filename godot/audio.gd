class_name GameAudio
extends Node

const RATE := 22050
const MUSIC_RATE := 16000

var muted := false
var streams := {}
var music_stream: AudioStreamWAV
var players: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -7.0
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -15.0
	add_child(music)
	_build_sfx()
	music_stream = _build_music()


func play(sound: String, pitch := 1.0) -> void:
	if muted:
		return
	var stream: AudioStreamWAV = streams.get(sound)
	if stream == null:
		return
	var p := players[_next]
	_next = (_next + 1) % players.size()
	p.stream = stream
	p.pitch_scale = pitch * randf_range(0.95, 1.06)
	p.play()


func start_music() -> void:
	if music_stream == null or music.playing:
		return
	music.stream = music_stream
	music.play()


func set_muted(v: bool) -> void:
	muted = v
	AudioServer.set_bus_mute(0, v)


func _build_sfx() -> void:
	streams["punch"] = _sweep(0.14, 230.0, 72.0, 0.55, 0, 0.28, 7.0, 24.0)
	streams["kick"] = _sweep(0.2, 150.0, 46.0, 0.6, 0, 0.22, 6.0, 18.0)
	streams["swing"] = _sweep(0.1, 800.0, 320.0, 0.0, 0, 0.22, 3.0, 8.0)
	streams["hit"] = _sweep(0.13, 430.0, 130.0, 0.5, 1, 0.32, 8.0, 15.0)
	streams["hurt"] = _sweep(0.2, 300.0, 90.0, 0.45, 2, 0.18, 5.0, 10.0)
	streams["block"] = _sweep(0.16, 1600.0, 1150.0, 0.32, 1, 0.08, 9.0, 22.0)
	streams["cast"] = _sweep(0.28, 240.0, 900.0, 0.3, 1, 0.0, 1.8, 0.0)
	streams["bolt"] = _sweep(0.42, 1300.0, 85.0, 0.34, 2, 0.45, 3.0, 6.0)
	streams["speed"] = _sweep(0.45, 170.0, 1250.0, 0.28, 0, 0.06, 1.2, 7.0)
	streams["jump"] = _sweep(0.12, 380.0, 700.0, 0.26, 0, 0.0, 5.0, 0.0)
	streams["pickup"] = _sweep(0.22, 620.0, 1240.0, 0.3, 1, 0.0, 3.0, 0.0)
	streams["upgrade"] = _sweep(0.75, 380.0, 1520.0, 0.3, 1, 0.0, 1.4, 0.0)
	streams["ko"] = _sweep(0.75, 430.0, 55.0, 0.5, 2, 0.12, 2.0, 4.0)
	streams["ui"] = _sweep(0.05, 880.0, 700.0, 0.26, 1, 0.0, 12.0, 0.0)
	streams["wave"] = _sweep(0.42, 880.0, 900.0, 0.22, 0, 0.0, 4.0, 0.0)
	streams["heal"] = _sweep(0.3, 520.0, 1040.0, 0.3, 0, 0.0, 3.0, 0.0)
	streams["energy"] = _sweep(0.26, 700.0, 1080.0, 0.26, 2, 0.0, 4.0, 0.0)


func _sweep(dur: float, f0: float, f1: float, amp: float, wave: int, noise: float, decay: float, ndecay: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in n:
		var k := float(i) / float(n)
		phase += TAU * lerpf(f0, f1, k) / float(RATE)
		var v := sin(phase)
		if wave == 1:
			v = 1.0 if sin(phase) >= 0.0 else -1.0
		elif wave == 2:
			v = (phase / TAU - floor(phase / TAU)) * 2.0 - 1.0
		var s := v * amp * exp(-decay * k)
		if noise > 0.0:
			s += randf_range(-1.0, 1.0) * noise * exp(-ndecay * k)
		buf[i] = clampf(s, -1.0, 1.0)
	return _wav(buf, RATE, false)


func _build_music() -> AudioStreamWAV:
	var bpm := 116.0
	var beat := 60.0 / bpm
	var beats := 8
	var n := int(MUSIC_RATE * beat * beats)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var steps := [0, 0, 3, 5, 7, 5, 3, -2]
	var root := 55.0
	var span := int(beat * MUSIC_RATE)
	for b in beats:
		var start := b * span
		var freq: float = root * pow(2.0, float(steps[b]) / 12.0)
		var phase := 0.0
		for i in span:
			var idx := start + i
			if idx >= n:
				break
			var k := float(i) / float(span)
			phase += TAU * freq / float(MUSIC_RATE)
			var saw: float = (phase / TAU - floor(phase / TAU)) * 2.0 - 1.0
			buf[idx] += (sin(phase) * 0.65 + saw * 0.35) * 0.34 * exp(-2.1 * k)
		if b % 2 == 0:
			var klen := int(0.16 * MUSIC_RATE)
			for i in klen:
				var idx2 := start + i
				if idx2 >= n:
					break
				var k2 := float(i) / float(klen)
				buf[idx2] += sin(TAU * lerpf(118.0, 42.0, k2) * float(i) / float(MUSIC_RATE)) * 0.5 * exp(-9.0 * k2)
		var hlen := int(0.04 * MUSIC_RATE)
		var hat_start := start + int(beat * 0.5 * MUSIC_RATE)
		for i in hlen:
			var idx3 := hat_start + i
			if idx3 >= n:
				break
			buf[idx3] += randf_range(-1.0, 1.0) * 0.1 * exp(-16.0 * float(i) / float(hlen))
	for i in n:
		buf[i] = clampf(buf[i], -1.0, 1.0)
	return _wav(buf, MUSIC_RATE, true)


func _wav(buf: PackedFloat32Array, rate: int, looped: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(buf[i] * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w
