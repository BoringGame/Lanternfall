class_name AudioDirector
extends Node
## Builds the looping night-village score in small per-frame steps so the game
## never freezes, then plays the sound effects. No external audio assets needed.

const MUSIC_SR := 22050
const MUSIC_SECS := 24.0
const PAD_NOTES := [2640.0 / 24.0, 3955.0 / 24.0, 5280.0 / 24.0, 6279.0 / 24.0, 7911.0 / 24.0]
const PAD_DET := [2645.0 / 24.0, 3963.0 / 24.0, 5291.0 / 24.0, 6292.0 / 24.0, 7927.0 / 24.0]

var player: Player

var music: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0

var steps: Array[AudioStream] = []
var jumps: Array[AudioStream] = []
var slashes: Array[AudioStream] = []
var impacts: Array[AudioStream] = []
var chimes: Array[AudioStream] = []
var whooshes: Array[AudioStream] = []

var ui_move_sfx: AudioStream
var ui_accept_sfx: AudioStream
var ui_back_sfx: AudioStream
var _ui_last: Dictionary[String, int] = {"move": -10000, "accept": -10000, "back": -10000}
var ui_play_count := 0

var _music_ready := false
var _t := 0.0
var _ducked := false


func duck(on: bool) -> void:
	if _ducked == on:
		return
	_ducked = on
	var idx := AudioServer.get_bus_index("Music")
	if idx < 0:
		return
	var base := Settings.get_bus_db("Music")
	var target := base - 9.0 if on else base
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v), AudioServer.get_bus_volume_db(idx), target, 0.35)


## One scheduled note in the baked music buffer.
class MusicEv:
	var kind := 0          # 0 pluck, 1 flute, 2 chime
	var start := 0
	var k := 0
	var length := 0
	var ks := PackedFloat32Array()
	var idx := 0
	var freq := 0.0
	var amp := 0.0


var _bake_buf := PackedFloat32Array()
var _bake_pcm := PackedByteArray()
var _bake_events: Array[MusicEv] = []
var _bake_n := 0
var _bake_i := 0
var _bake_peak := 0.0
var _bake_gain := 1.0
var _bake_stage := 0    # 0 render, 1 encode, 2 done


func setup(p: Player) -> void:
	player = p
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("audio")
	_load_sfx()
	_build_players()
	p.stepped.connect(_on_step)
	p.jumped.connect(_on_jump)
	p.attacked.connect(_on_attack)
	p.damaged.connect(_on_hurt)
	p.hit_landed.connect(play_impact)
	_start_bake()


func _load_sfx() -> void:
	steps.append(_make_step(11))
	steps.append(_make_step(23))
	steps.append(_make_step(37))
	for name in ["jump_1", "jump_2"]:
		var s := load("res://assets/gen/sfx/%s.wav" % name)
		if s:
			jumps.append(s)
	for name in ["slash_1", "slash_2"]:
		var s := load("res://assets/gen/sfx/%s.wav" % name)
		if s:
			slashes.append(s)
	for name in ["impact_1", "impact_2"]:
		var s := load("res://assets/gen/sfx/%s.wav" % name)
		if s:
			impacts.append(s)
	for name in ["chime_1", "chime_2"]:
		var s := load("res://assets/gen/sfx/%s.wav" % name)
		if s:
			chimes.append(s)
	whooshes.append(_make_whoosh(57))
	whooshes.append(_make_whoosh(58))
	ui_move_sfx = _make_ui_blip(0)
	ui_accept_sfx = _make_ui_blip(1)
	ui_back_sfx = _make_ui_blip(2)


func _make_whoosh(seed_val: int) -> AudioStreamWAV:
	var sr := 22050
	var n := int(0.2 * float(sr))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var hp := 0.0
	for i in n:
		var t := float(i) / float(sr)
		var attack: float = minf(t / 0.02, 1.0)
		var env := attack * exp(-t * 20.0)
		var white := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.18)
		hp = lerpf(hp, white, 0.7)
		buf[i] = (lp - hp) * env
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.7 / maxf(peak, 0.0001)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func _make_step(seed_val: int) -> AudioStreamWAV:
	var sr := 22050
	var n := int(0.15 * float(sr))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var hp := 0.0
	var f0 := rng.randf_range(84.0, 112.0)
	for i in n:
		var t := float(i) / float(sr)
		var attack: float = minf(t / 0.004, 1.0)
		var body := sin(TAU * f0 * (1.0 - 0.32 * minf(t / 0.13, 1.0)) * t) * exp(-t * 20.0)
		var white := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.38)
		var gravel := lp * exp(-t * 22.0)
		hp = lerpf(hp, white, 0.72)
		var scuff := (white - hp) * exp(-t * 70.0)
		buf[i] = (body * 0.45 + gravel * 0.95 + scuff * 0.30) * attack
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.90 / maxf(peak, 0.0001)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


## Tiny procedural menu sounds: a paper tick for hover, a warm two-note
## tock for accept and a soft falling tone for back. Kept well under the
## game SFX so the ears notice them without the mix getting busy.
func _make_ui_blip(kind: int) -> AudioStreamWAV:
	var sr := 22050
	var dur := 0.085
	if kind == 1:
		dur = 0.24
	elif kind == 2:
		dur = 0.16
	var n := int(dur * float(sr))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / float(sr)
		var attack: float = clampf(t / 0.003, 0.0, 1.0)
		var s := 0.0
		if kind == 0:
			var env := exp(-t * 78.0) * attack
			s = (sin(TAU * 1480.0 * t) * 0.5 + sin(TAU * 2960.0 * t) * 0.18) * env
		elif kind == 1:
			var e1 := exp(-t * 25.0) * attack
			var e2 := 0.0
			if t > 0.018:
				e2 = exp(-(t - 0.018) * 21.0)
			s = sin(TAU * 560.0 * t) * 0.5 * e1 + sin(TAU * 840.0 * t) * 0.32 * e2 + sin(TAU * 1680.0 * t) * 0.07 * e2
			# A breath of noise gives the tock a wooden edge.
			s += sin(TAU * 127.0 * t) * 0.12 * exp(-t * 55.0)
		else:
			var f := lerpf(620.0, 330.0, clampf(t / dur, 0.0, 1.0))
			ph += TAU * f / float(sr)
			s = sin(ph) * exp(-t * 30.0) * attack
		buf[i] = s
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.82 / maxf(peak, 0.0001)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func play_ui_move() -> void:
	_play_ui("move", ui_move_sfx, -13.0, randf_range(0.98, 1.03))


func play_ui_accept() -> void:
	_play_ui("accept", ui_accept_sfx, -4.0, randf_range(0.995, 1.005))


func play_ui_back() -> void:
	_play_ui("back", ui_back_sfx, -6.0, 1.0)


func _play_ui(key: String, stream: AudioStream, vol: float, pitch: float) -> void:
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	var last := int(_ui_last.get(key, -10000))
	if now - last < 35:
		return
	_ui_last[key] = now
	ui_play_count += 1
	_play(stream, pitch, vol)


func _build_players() -> void:
	music = AudioStreamPlayer.new()
	music.name = "Music"
	music.bus = &"Music"
	music.volume_db = -13.0
	add_child(music)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.name = "SFX%d" % i
		p.bus = &"SFX"
		p.volume_db = -8.0
		add_child(p)
		sfx_pool.append(p)


func _play(stream: AudioStream, pitch: float = 1.0, vol: float = 0.0) -> void:
	if stream == null:
		return
	var p := sfx_pool[_sfx_index % sfx_pool.size()]
	_sfx_index += 1
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = -8.0 + vol
	p.play()


func _on_step() -> void:
	if steps.is_empty():
		return
	_play(steps[randi() % steps.size()], randf_range(0.92, 1.06), -0.5)


func _on_jump() -> void:
	if jumps.is_empty():
		return
	_play(jumps[0], randf_range(0.95, 1.05), -1.0)


func _on_attack() -> void:
	if slashes.is_empty():
		return
	_play(slashes[0], randf_range(0.92, 1.08), -2.0)


func _on_hurt(_amount: int) -> void:
	if impacts.is_empty():
		return
	_play(impacts[0], randf_range(0.85, 0.95), 0.0)


func play_chime() -> void:
	if chimes.is_empty():
		return
	_play(chimes[0], 0.8, -5.0)


func play_bolt() -> void:
	if whooshes.is_empty():
		return
	_play(whooshes[randi() % whooshes.size()], randf_range(0.9, 1.12), -3.0)


func play_impact() -> void:
	if impacts.is_empty():
		return
	_play(impacts[1] if impacts.size() > 1 else impacts[0], randf_range(0.9, 1.1), 0.0)


func _process(delta: float) -> void:
	_t += delta
	if _bake_stage < 2:
		_bake_step()


# ---------------------------------------------------------------------------
# Procedural score, rendered a few thousand samples per frame
# ---------------------------------------------------------------------------

func _start_bake() -> void:
	_bake_n = int(float(MUSIC_SR) * MUSIC_SECS)
	_bake_buf = PackedFloat32Array()
	_bake_buf.resize(_bake_n)
	_bake_buf.fill(0.0)
	_bake_pcm = PackedByteArray()
	_bake_pcm.resize(_bake_n * 2)
	_bake_events.clear()

	var scale := [440.0, 523.25, 587.33, 659.25, 783.99, 880.0, 659.25, 587.33]
	var times := [0.6, 2.9, 4.6, 6.9, 8.4, 10.9, 13.2, 15.6, 17.4, 19.8, 21.6, 23.0]
	for k in times.size():
		_bake_events.append(_mk_pluck(int(float(times[k]) * MUSIC_SR), scale[k % scale.size()], 0.30, 2.8))
	_bake_events.append(_mk_flute(7.2, 440.0, 2.6, 0.05))
	_bake_events.append(_mk_flute(16.0, 523.25, 3.2, 0.045))
	_bake_events.append(_mk_flute(20.4, 392.0, 2.2, 0.04))
	_bake_events.append(_mk_chime(5.2, 1174.66, 0.06))
	_bake_events.append(_mk_chime(14.6, 1567.98, 0.05))
	_bake_events.append(_mk_chime(22.2, 1318.51, 0.045))

	_bake_i = 0
	_bake_peak = 0.0
	_bake_stage = 0


func _mk_pluck(start: int, freq: float, amp: float, decay: float) -> MusicEv:
	var e := MusicEv.new()
	e.kind = 0
	e.start = start
	e.length = mini(int(decay * float(MUSIC_SR)), _bake_n)
	e.freq = freq
	e.amp = amp
	var delay := maxi(2, int(float(MUSIC_SR) / freq))
	e.ks.resize(delay)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 13.0)
	for i in delay:
		e.ks[i] = rng.randf_range(-1.0, 1.0)
	return e


func _mk_flute(start_s: float, freq: float, dur_s: float, amp: float) -> MusicEv:
	var e := MusicEv.new()
	e.kind = 1
	e.start = int(start_s * float(MUSIC_SR))
	e.length = int(dur_s * float(MUSIC_SR))
	e.freq = freq
	e.amp = amp
	return e


func _mk_chime(start_s: float, freq: float, amp: float) -> MusicEv:
	var e := MusicEv.new()
	e.kind = 2
	e.start = int(start_s * float(MUSIC_SR))
	e.length = int(3.5 * float(MUSIC_SR))
	e.freq = freq
	e.amp = amp
	return e


func _bake_step() -> void:
	if _bake_stage == 0:
		_bake_render()
	else:
		_bake_encode()


func _bake_render() -> void:
	var a := _bake_i
	var b := mini(a + 4096, _bake_n)
	if a >= _bake_n:
		_bake_stage = 1
		_bake_i = 0
		_bake_gain = 0.9 / maxf(_bake_peak, 0.0001)
		return

	var sr := float(MUSIC_SR)
	for i in range(a, b):
		var t := float(i) / sr
		var v := 0.0
		for j in PAD_NOTES.size():
			v += sin(TAU * PAD_NOTES[j] * t + float(j) * 1.3) * 0.030
			v += sin(TAU * PAD_DET[j] * t + float(j)) * 0.012
		var swell := 0.55 + 0.45 * sin(TAU * t / 12.0 + 0.5)
		var sample := v * swell

		var ph := fmod(t, 4.0)
		var env := exp(-ph * 1.1) * (1.0 - exp(-ph * 30.0))
		sample += sin(TAU * 55.0 * t) * env * 0.10

		_bake_buf[i] += sample
		_bake_peak = maxf(_bake_peak, absf(_bake_buf[i]))

	for e in _bake_events:
		_render_event(e, a, b)

	_bake_i = b


func _render_event(e: MusicEv, a: int, b: int) -> void:
	var s := e.start + e.k
	if s >= b:
		return
	var e_end := e.start + e.length
	while s < b and s < e_end:
		if s >= a:
			var o := s % _bake_n
			var t := float(s - e.start) / float(MUSIC_SR)
			if e.kind == 0:
				var dur := float(e.length) / float(MUSIC_SR)
				var env := exp(-2.6 * t)
				_bake_buf[o] += e.ks[e.idx] * e.amp * env
				var cur := e.ks[e.idx]
				var nxt := e.ks[(e.idx + 1) % e.ks.size()]
				e.ks[e.idx] = (cur + nxt) * 0.5 * 0.996
				e.idx = (e.idx + 1) % e.ks.size()
			elif e.kind == 1:
				var rel := float(s - e.start) / float(e.length)
				var env2 := sin(PI * clampf(rel, 0.0, 1.0))
				var vib := 1.0 + 0.004 * sin(TAU * 5.2 * t)
				_bake_buf[o] += (sin(TAU * e.freq * vib * t) * 0.7 + sin(TAU * e.freq * 2.0 * vib * t) * 0.15) * env2 * e.amp
			else:
				var env3 := exp(-2.2 * t)
				_bake_buf[o] += (sin(TAU * e.freq * t) + sin(TAU * e.freq * 2.76 * t) * 0.4) * env3 * e.amp
			# Normalise against the finished mix, not just the pad bed: the
			# plucks peak well above it and used to clip hard on every attack.
			_bake_peak = maxf(_bake_peak, absf(_bake_buf[o]))
		s += 1
		e.k += 1


func _bake_encode() -> void:
	var a := _bake_i
	var b := mini(a + 8192, _bake_n)
	for i in range(a, b):
		var v := int(clampf(_bake_buf[i] * _bake_gain, -1.0, 1.0) * 32000.0)
		_bake_pcm.encode_s16(i * 2, v)
	_bake_i = b
	if b >= _bake_n:
		_finish_music()


func _finish_music() -> void:
	_bake_stage = 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUSIC_SR
	wav.stereo = false
	wav.data = _bake_pcm
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = _bake_n
	_bake_buf = PackedFloat32Array()
	_bake_pcm = PackedByteArray()
	_bake_events.clear()
	if music == null:
		return
	music.stream = wav
	music.play()
	_music_ready = true
