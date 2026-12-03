extends Node
## Tiny synthesizer: every sound effect is generated at startup (no audio files needed).

const RATE := 22050
const VOICES := 10

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last_played := {}
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build()
	if "--audio-test" in OS.get_cmdline_user_args():
		for k in _streams:
			assert(_streams[k].data.size() > 0)
		print("AUDIO OK (%d sounds)" % _streams.size())
		get_tree().quit.call_deferred()


func play(sound: String, pitch_jitter := 0.08, volume_db := 0.0, pitch := 1.0) -> void:
	if not _streams.has(sound):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -1000)) < 45:
		return
	_last_played[sound] = now
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[sound]
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	p.volume_db = volume_db
	p.play()


# --- synthesis helpers -------------------------------------------------------------------------

func _osc(wave: String, phase: float) -> float:
	match wave:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"saw":
			return fmod(phase, 1.0) * 2.0 - 1.0
		"tri":
			return absf(fmod(phase, 1.0) * 4.0 - 2.0) - 1.0
		"noise":
			return randf() * 2.0 - 1.0
	return sin(phase * TAU)


## A note sliding from f0 to f1 Hz, with attack/decay envelope, optional vibrato and noise mix.
func _tone(f0: float, f1: float, dur: float, wave := "sine", vol := 0.5, noise := 0.0, vib := 0.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t) * (1.0 + vib * sin(i / float(RATE) * TAU * 9.0))
		phase += f / RATE
		var env := minf(1.0, t * 40.0) * pow(1.0 - t, 1.6)
		var s := _osc(wave, phase) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise
		out[i] = s * env * vol
	return out


func _cat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var other := b if a.size() >= b.size() else a
	for i in other.size():
		out[i] += other[i]
	return out


func _silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _build() -> void:
	var s := {}
	s["stretch"] = _tone(180, 420, 0.35, "saw", 0.18, 0.2)
	s["creak"] = _tone(260, 300, 0.07, "tri", 0.2, 0.25)
	s["twang"] = _mix(_tone(170, 95, 0.45, "saw", 0.22, 0.05, 0.12), _tone(340, 180, 0.3, "sine", 0.18))
	s["launch"] = _mix(_tone(900, 200, 0.4, "noise", 0.35, 1.0), _tone(500, 900, 0.25, "tri", 0.25))
	s["wood"] = _mix(_tone(160, 90, 0.18, "square", 0.25, 0.5), _tone(300, 120, 0.1, "noise", 0.3, 1.0))
	s["wood_break"] = _cat([_tone(400, 100, 0.08, "noise", 0.5, 1.0), _tone(180, 70, 0.25, "square", 0.3, 0.6)])
	s["ice"] = _tone(2400, 1800, 0.15, "sine", 0.3, 0.2)
	s["ice_break"] = _mix(_tone(3200, 900, 0.35, "noise", 0.35, 0.7), _tone(1800, 2600, 0.3, "sine", 0.2))
	s["stone"] = _tone(110, 60, 0.2, "tri", 0.45, 0.4)
	s["stone_break"] = _mix(_tone(200, 50, 0.45, "noise", 0.5, 0.9), _tone(90, 40, 0.4, "square", 0.25))
	s["boom"] = _mix(_tone(120, 30, 0.8, "noise", 0.7, 1.0), _tone(80, 25, 0.7, "sine", 0.6))
	s["bug_hit"] = _tone(500, 260, 0.18, "square", 0.25, 0.1, 0.05)
	s["bug_pop"] = _cat([_tone(300, 900, 0.1, "square", 0.3), _tone(900, 200, 0.2, "tri", 0.35, 0.3)])
	s["bug_giggle"] = _cat([_tone(380, 420, 0.08, "square", 0.18), _silence(0.04), _tone(360, 400, 0.08, "square", 0.18), _silence(0.04), _tone(340, 300, 0.12, "square", 0.18)])
	# Bird voices
	s["silvan"] = _tone(900, 1500, 0.22, "square", 0.25, 0.1, 0.06)  # baby squawk
	s["silvan_rage"] = _cat([_tone(700, 1300, 0.1, "saw", 0.35, 0.3), _tone(1300, 600, 0.25, "saw", 0.35, 0.4, 0.08)])
	s["ulises"] = _cat([_tone(260, 340, 0.15, "saw", 0.3, 0.0, 0.04), _tone(340, 220, 0.2, "saw", 0.3, 0.0, 0.04)])
	s["ulises_yell"] = _cat([
		_tone(240, 320, 0.12, "saw", 0.5, 0.15), _silence(0.03), _tone(260, 340, 0.12, "saw", 0.5, 0.15),
		_silence(0.03), _tone(280, 200, 0.4, "saw", 0.55, 0.2, 0.06)])
	s["emilia"] = _cat([_tone(1046, 1046, 0.08, "sine", 0.3), _tone(1318, 1318, 0.08, "sine", 0.3), _tone(1568, 1568, 0.16, "sine", 0.3)])
	s["emilia_magic"] = _mix(_cat([_tone(1568, 1568, 0.07, "tri", 0.3), _tone(2093, 2093, 0.07, "tri", 0.3), _tone(2637, 2637, 0.07, "tri", 0.3), _tone(3136, 3136, 0.2, "tri", 0.3)]), _tone(4000, 6000, 0.4, "noise", 0.1, 1.0))
	s["pipo"] = _cat([_tone(500, 1100, 0.12, "sine", 0.35, 0.0, 0.1), _tone(1100, 800, 0.1, "sine", 0.3)])  # "wheee"
	s["boing"] = _mix(_tone(160, 520, 0.32, "sine", 0.45, 0.0, 0.25), _tone(320, 1040, 0.2, "tri", 0.15))
	s["luna"] = _cat([_tone(430, 400, 0.18, "sine", 0.35, 0.02, 0.02), _silence(0.08), _tone(430, 380, 0.3, "sine", 0.35, 0.02, 0.02)])  # hoo-hoo
	s["luna_whirl"] = _mix(_tone(250, 1300, 1.2, "noise", 0.3, 1.0, 0.4), _tone(200, 600, 1.2, "tri", 0.12, 0.0, 0.3))
	s["thud"] = _mix(_tone(95, 38, 0.3, "sine", 0.6), _tone(300, 80, 0.12, "noise", 0.3, 1.0))
	s["poof"] = _tone(600, 200, 0.2, "noise", 0.25, 0.8)
	s["click"] = _tone(800, 700, 0.05, "square", 0.2)
	s["win"] = _cat([_tone(523, 523, 0.14, "square", 0.25), _tone(659, 659, 0.14, "square", 0.25), _tone(784, 784, 0.14, "square", 0.25), _tone(1046, 1046, 0.45, "square", 0.25, 0.0, 0.02)])
	s["lose"] = _cat([_tone(392, 380, 0.25, "tri", 0.35), _tone(330, 320, 0.25, "tri", 0.35), _tone(262, 220, 0.6, "tri", 0.35, 0.0, 0.03)])
	s["star"] = _tone(1200, 2400, 0.25, "sine", 0.35)
	for k in s:
		_streams[k] = _wav(s[k])
