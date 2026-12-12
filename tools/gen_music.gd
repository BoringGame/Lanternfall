extends SceneTree
## Offline generator for the demo's 24 s night theme.
## Run once:  godot --headless --path <project> --script res://tools/gen_music.gd
## Writes res://assets/gen/music/night_theme.wav ; the game just loads it.

const SR := 22050
const SECS := 24.0


func _initialize() -> void:
	var n := int(SR * SECS)
	var buf := PackedFloat32Array()
	buf.resize(n)
	buf.fill(0.0)

	# warm pad (A minor)
	var pad := [110.0, 164.81, 220.0, 261.63, 329.63]
	for i in n:
		var t := float(i) / float(SR)
		var v := 0.0
		for j in pad.size():
			v += sin(TAU * pad[j] * t + float(j) * 1.3) * 0.030
			v += sin(TAU * pad[j] * 1.002 * t + float(j)) * 0.012
		var swell := 0.55 + 0.45 * sin(TAU * t / 12.0 + 0.5)
		buf[i] = v * swell

	# bass pulse
	var bass_period := 4.0
	var bass_freq := 55.0
	var env_scale := 1.0
	for i in n:
		var t := float(i) / float(SR)
		var ph := fmod(t, bass_period)
		var env := exp(-ph * 1.1) * (1.0 - exp(-ph * 30.0))
		buf[i] += sin(TAU * bass_freq * t) * env * 0.10

	# koto plucks
	var scale := [440.0, 523.25, 587.33, 659.25, 783.99, 880.0, 659.25, 587.33]
	var times := [0.6, 2.9, 4.6, 6.9, 8.4, 10.9, 13.2, 15.6, 17.4, 19.8, 21.6, 23.0]
	for k in times.size():
		var f: float = scale[k % scale.size()]
		_pluck(buf, n, int(float(times[k]) * SR), f, 0.28, 2.6)

	# flute
	_flute(buf, n, 7.2, 440.0, 2.6, 0.05)
	_flute(buf, n, 16.0, 523.25, 3.2, 0.045)
	_flute(buf, n, 20.4, 392.0, 2.2, 0.04)

	# chimes
	_chime(buf, n, 5.2, 1174.66, 0.06)
	_chime(buf, n, 14.6, 1567.98, 0.05)
	_chime(buf, n, 22.2, 1318.51, 0.045)

	# wind
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in n:
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.01)
		buf[i] += lp * 0.05

	# normalise
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.72 / maxf(peak, 0.0001)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s := int(clampf(buf[i] * gain, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, s)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n

	var dir := DirAccess.open("res://")
	if dir and not dir.dir_exists("assets/gen/music"):
		dir.make_dir_recursive("assets/gen/music")
	var err := wav.save_to_wav("res://assets/gen/music/night_theme.wav")
	print("music saved: err=", err, " samples=", n)
	quit()


func _pluck(buf: PackedFloat32Array, n: int, start: int, freq: float, amp: float, decay: float) -> void:
	var delay := maxi(2, int(float(SR) / freq))
	var ks := PackedFloat32Array()
	ks.resize(delay)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 13.0)
	for i in delay:
		ks[i] = rng.randf_range(-1.0, 1.0)
	var idx := 0
	var length := int(float(SR) * decay)
	for k in length:
		var i := start + k
		if i >= n:
			break
		var cur := ks[idx]
		var nxt := ks[(idx + 1) % delay]
		ks[idx] = (cur + nxt) * 0.4985
		idx = (idx + 1) % delay
		var fade := 1.0 - float(k) / float(length)
		buf[i] += cur * amp * fade


func _flute(buf: PackedFloat32Array, n: int, st: float, freq: float, dur: float, amp: float) -> void:
	var start := int(st * float(SR))
	var length := int(dur * float(SR))
	var vib := 0.0
	for k in length:
		var i := start + k
		if i >= n:
			break
		var t := float(k) / float(SR)
		var env := sin(PI * minf(1.0, t / 0.35)) * (1.0 - float(k) / float(length))
		vib += 0.002
		var f := freq * (1.0 + sin(TAU * 5.2 * t) * 0.004)
		buf[i] += (sin(TAU * f * t) * 0.7 + sin(TAU * f * 2.0 * t) * 0.12) * env * amp


func _chime(buf: PackedFloat32Array, n: int, st: float, freq: float, amp: float) -> void:
	var start := int(st * float(SR))
	var length := int(2.2 * float(SR))
	for k in length:
		var i := start + k
		if i >= n:
			break
		var t := float(k) / float(SR)
		var env := exp(-t * 2.4)
		buf[i] += (sin(TAU * freq * t) + sin(TAU * freq * 2.76 * t) * 0.3) * env * amp
