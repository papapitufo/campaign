class_name Sounds
# Guns and footsteps are CC0 recordings (see ASSETS.md); everything else is synthesised here.
static var bank := {}

static func make(seconds: float, f: Callable, loop := false, rate := 22050) -> AudioStreamWAV:
	var n := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n: data.encode_s16(i * 2, int(clampf(f.call(float(i) / rate), -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

static func pick(prefix: String, n: int, vary := 1.05) -> AudioStreamRandomizer: # one of several recordings each time
	var r := AudioStreamRandomizer.new()
	for i in n: r.add_stream(i, load("res://assets/sounds/%s_%d.wav" % [prefix, i]))
	r.random_pitch = vary
	r.random_volume_offset_db = 1.0
	return r

# Shots go through a bus of their own that squeezes them together, a second one that rings like a room; the ambience ducks under them.
static func _mixer() -> void:
	if AudioServer.get_bus_index("Guns") >= 0: return
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for n in ["Guns", "Room", "Air"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	var press := AudioEffectCompressor.new()
	press.threshold = -5.0
	press.ratio = 2.0
	press.attack_us = 2000.0 # its slowest: the first crack gets through
	press.release_ms = 90.0
	press.gain = 1.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Guns"), press)
	var room := AudioServer.get_bus_index("Room")
	AudioServer.set_bus_send(room, "Guns")
	var ring := AudioEffectReverb.new()
	ring.room_size = 0.42
	ring.damping = 0.35
	ring.wet = 0.32
	ring.dry = 0.95
	ring.hipass = 0.05
	AudioServer.add_bus_effect(room, ring)
	var duck := AudioEffectCompressor.new()
	duck.sidechain = "Guns"
	duck.threshold = -30.0
	duck.ratio = 6.0
	duck.attack_us = 800.0
	duck.release_ms = 380.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Air"), duck)

# Decibels for a gun fired by this player: light ones hold back so that heavy ones can be heavy
static func level(gun: Dictionary) -> float: return lerpf(-12.5, 1.5, smoothstep(0.22, 0.85, Avatar.shove(gun))) + minf((gun.big - 1.0) * 8.0, 0.5)

static func load_all() -> void:
	if not bank.is_empty(): return
	_mixer()
	for g in Rules.GUNS.size(): # made by art/sound/guns.py: close by, and from streets away
		bank["g%d" % g] = pick("g%d" % g, 3, 1.03)
		bank["f%d" % g] = load("res://assets/sounds/f%d.wav" % g)
	for n in ["quiet", "tail_s", "tail_m", "tail_l"]: bank[n] = load("res://assets/sounds/%s.wav" % n)
	for n in ["brake", "chime", "gates"]: bank[n] = load("res://assets/sounds/%s.wav" % n) # art/sound/trains.py
	bank["train"] = (load("res://assets/sounds/train.wav") as AudioStreamWAV).duplicate()
	bank["train"].loop_mode = AudioStreamWAV.LOOP_FORWARD
	bank["train"].loop_end = int(bank["train"].get_length() * bank["train"].mix_rate)
	bank["step"] = pick("step", 8, 1.12)
	var lp := [0.0, 0.0]
	bank["boom"] = make(2.4, func(t):
		var n := randf_range(-1, 1)
		lp[0] = lerpf(lp[0], n, 0.03 + 0.7 * exp(-t * 16.0))
		lp[1] = lerpf(lp[1], n, 0.02)
		return tanh((n * exp(-t * 90.0) + lp[0] * exp(-t * 5.5) * 2.4 + sin(TAU * (34.0 * t + 2.2 * (1.0 - exp(-t * 14.0)))) * exp(-t * 4.0) * 1.1 + lp[1] * exp(-t * 1.6) * 2.6) * 1.6) * 0.95 * clampf((2.4 - t) * 3.0, 0, 1), false, 44100)
	bank["fizz"] = make(2.6, func(t): return randf_range(-1, 1) * (1.0 - exp(-t * 30.0)) * exp(-t * 1.3) * 0.4)
	var hiss := [0.0, 0.0]
	bank["rocket"] = make(1.3, func(t): # a slap, then tearing air that thins out as it goes
		var n := randf_range(-1, 1)
		hiss[0] = lerpf(hiss[0], n, 0.08 + 0.5 * exp(-t * 3.2))
		hiss[1] = lerpf(hiss[1], n, 0.03)
		return tanh((n * exp(-t * 120.0) * 0.8 + sin(TAU * (95.0 * t - 20.0 * t * t)) * exp(-t * 16.0) * 0.8 + hiss[0] * exp(-t * 2.6) * 1.1 + hiss[1] * exp(-t * 2.0) * 1.8) * 1.3) * 0.75 * clampf((1.3 - t) * 4.0, 0, 1), false, 44100)
	bank["unfold"] = make(0.34, func(t): # a servo and two catches
		var c := 0.0
		for q in [0.0, 0.17, 0.25]: if t > q: c += (sin(TAU * 1450 * (t - q)) * 0.4 + randf_range(-1, 1) * 0.6) * exp(-(t - q) * 90.0)
		return (c * 0.6 + sin(TAU * (260.0 * t + 420.0 * t * t)) * 0.13 * clampf(t * 30, 0, 1) * clampf((0.26 - t) * 20, 0, 1)) * 0.6)
	bank["clang"] = make(0.55, func(t): # a round stopped by thick plate
		var c := randf_range(-1, 1) * exp(-t * 240.0) * 0.9
		for q in [[412.0, 11.0, 0.5], [1130.0, 17.0, 0.34], [1874.0, 22.0, 0.26], [2951.0, 34.0, 0.18]]: c += sin(TAU * q[0] * t) * exp(-t * q[1]) * q[2]
		return tanh(c) * 0.62)
	bank["shatter"] = make(1.1, func(t):
		var c := randf_range(-1, 1) * (exp(-t * 60.0) + 0.35 * exp(-t * 7.0))
		for q in [[196.0, 6.0, 0.7], [523.0, 9.0, 0.45], [1377.0, 12.0, 0.3]]: c += sin(TAU * q[0] * t * (1.0 - 0.12 * t)) * exp(-t * q[1]) * q[2]
		return tanh(c * 1.4) * 0.8 * clampf((1.1 - t) * 4.0, 0, 1))
	bank["throw"] = make(0.16, func(t): return (sin(TAU * 1900 * t) * exp(-t * 60.0) + randf_range(-1, 1) * exp(-t * 28.0) * 0.4) * 0.4)
	for k in 3: # supersonic crack and tearing air of a near miss
		bank["whiz%d" % k] = make(0.22, func(t):
			lp[0] = lerpf(lp[0], randf_range(-1, 1), 0.55 - t * 1.8)
			return randf_range(-1, 1) * exp(-t * 420.0) * 0.8 + (lp[0] * 0.8 + sin(TAU * ((2400.0 + k * 300.0) * t - 3600.0 * t * t)) * 0.16) * exp(-absf(t - 0.05) * 26.0) * 0.8, false, 44100)
	bank["thud"] = make(0.12, func(t): return randf_range(-1, 1) * exp(-t * 60) * 0.5 + sin(TAU * 170 * t) * exp(-t * 45) * 0.3)
	bank["ping"] = make(0.25, func(t): return (sin(TAU * 2310 * t) + 0.6 * sin(TAU * 3570 * t)) * exp(-t * 26) * 0.25 + randf_range(-1, 1) * exp(-t * 130) * 0.4)
	bank["hit"] = make(0.06, func(t): return sin(TAU * 1500 * t) * exp(-t * 60) * 0.5)
	bank["head"] = make(0.12, func(t): return (sin(TAU * 1900 * t) + sin(TAU * 2850 * t)) * exp(-t * 35) * 0.35)
	bank["kill"] = make(0.35, func(t): return sin(TAU * (620 if t < 0.1 else 930) * t) * exp(-t * 9) * 0.45)
	bank["hurt"] = make(0.2, func(t): return (sin(TAU * 90 * t) + randf_range(-0.4, 0.4)) * exp(-t * 18) * 0.7)
	bank["pick"] = make(0.12, func(t): return sin(TAU * (500 + t * 3000) * t) * exp(-t * 25) * 0.35)
	bank["reload"] = make(0.5, func(t): return randf_range(-1, 1) * (exp(-t * 70) + (exp(-(t - 0.33) * 80) if t > 0.33 else 0.0)) * 0.4)
	bank["empty"] = make(0.05, func(t): return randf_range(-1, 1) * exp(-t * 130) * 0.4)
	bank["door"] = make(0.35, func(t): return (randf_range(-1, 1) * 0.6 + sin(TAU * 120 * t)) * (exp(-t * 60) * 0.5 + (exp(-(t - 0.12) * 40) * 0.7 if t > 0.12 else 0.0)))
	var sp := [0.0, 0.0]
	bank["stomp"] = make(1.1, func(t): # tonnes of metal meeting concrete, then grit falling
		sp[0] = lerpf(sp[0], randf_range(-1, 1), 0.06 + 0.5 * exp(-t * 40.0))
		return tanh((sin(TAU * (46.0 * t + 1.6 * (1.0 - exp(-t * 22.0)))) * exp(-t * 7.0) * 1.5 + sp[0] * exp(-t * 9.0) * 2.6 + (sin(TAU * 410 * t) + sin(TAU * 655 * t)) * exp(-t * 24.0) * 0.18 + (randf_range(-1, 1) * exp(-(t - 0.12) * 6.0) * 0.12 * float(randf() < 0.35) if t > 0.12 else 0.0)) * 1.3) * 0.9)
	var td := [0.0]
	bank["tread"] = make(0.34, func(t): # a dull thump with a rattle of loose plates
		td[0] = lerpf(td[0], randf_range(-1, 1), 0.05 + 0.4 * exp(-t * 60.0))
		return tanh((sin(TAU * (52.0 * t + 0.9 * (1.0 - exp(-t * 45.0)))) * exp(-t * 17.0) * 1.3 + td[0] * exp(-t * 22.0) * 1.8 + (sin(TAU * 730 * t) + sin(TAU * 1130 * t)) * exp(-absf(t - 0.035) * 75.0) * 0.07) * 1.2) * 0.85)
	bank["strain"] = make(0.42, func(t): # servos taking the load, then letting go
		var f: float = 170.0 * t + 260.0 * t * t
		return (sin(TAU * f) * 0.5 + sin(TAU * f * 3.02) * 0.22 + sin(TAU * f * 7.1) * 0.08) * sin(PI * clampf(t / 0.42, 0, 1)) * 0.5 + randf_range(-1, 1) * exp(-absf(t - 0.30) * 40.0) * 0.12)
	bank["latch"] = make(0.5, func(t): # handle, then hinges
		return randf_range(-1, 1) * exp(-t * 110.0) * 0.5 + sin(TAU * 900 * t) * exp(-t * 70.0) * 0.25 + sin(TAU * (210.0 * t + 9.0 * sin(t * 23.0))) * exp(-absf(t - 0.22) * 14.0) * 0.07)
	bank["shut"] = make(0.4, func(t): return (sin(TAU * 105 * t) * 0.8 + randf_range(-1, 1) * 0.4) * exp(-t * 38.0) + randf_range(-1, 1) * exp(-absf(t - 0.05) * 160.0) * 0.4)
	var gl := [0.0]
	bank["glide"] = make(0.7, func(t):
		gl[0] = lerpf(gl[0], randf_range(-1, 1), 0.25)
		return (gl[0] * 0.5 + sin(TAU * (240.0 + 60.0 * sin(t * 4.5)) * t) * 0.10) * sin(PI * clampf(t / 0.7, 0, 1)) + randf_range(-1, 1) * exp(-absf(t - 0.62) * 90.0) * 0.3)
	var cn := [0.0]
	bank["canopy"] = make(0.9, func(t): # cloth cracking open, then rushing air
		cn[0] = lerpf(cn[0], randf_range(-1, 1), 0.08 + 0.5 * exp(-absf(t - 0.16) * 18.0))
		return tanh(cn[0] * (exp(-absf(t - 0.16) * 14.0) * 3.0 + exp(-t * 3.0) * 0.9 * minf(t * 8.0, 1.0)) + sin(TAU * 70.0 * t) * exp(-absf(t - 0.17) * 30.0) * 0.8) * 0.8)
	var cr := [0.0]
	bank["crash"] = make(0.9, func(t):
		cr[0] = lerpf(cr[0], randf_range(-1, 1), 0.35)
		return tanh((cr[0] * exp(-t * 9.0) * 2.0 + sin(TAU * 62 * t) * exp(-t * 16.0) + (sin(TAU * 1370 * t) + sin(TAU * 2210 * t)) * exp(-t * 11.0) * 0.18 + (randf_range(-1, 1) * exp(-(t - 0.1) * 12.0) * 0.35 if t > 0.1 else 0.0)) * 1.4) * 0.8)
	var mt := [0.0]
	bank["motor"] = make(1.0, func(t): # electric whine over a low hum; every tone fits the loop a whole number of times
		mt[0] = lerpf(mt[0], randf_range(-1, 1), 0.12)
		return (sin(TAU * 58 * t) * 0.5 + sin(TAU * 116 * t + sin(TAU * 29 * t)) * 0.3 + sin(TAU * 348 * t) * 0.10 + sin(TAU * 522 * t) * 0.05 + mt[0] * 0.35) * 0.5, true)
	bank["bell"] = make(1.9, func(t): # a doorbell for the whole town
		var u: float = t - 0.55
		return (sin(TAU * 659.3 * t) + 0.35 * sin(TAU * 1977.0 * t) * exp(-t * 6.0)) * exp(-t * 2.6) * 0.34 * minf(t * 200.0, 1.0) + ((sin(TAU * 523.3 * u) + 0.35 * sin(TAU * 1569.0 * u) * exp(-u * 6.0)) * exp(-u * 2.4) * 0.38 * minf(u * 200.0, 1.0) if u > 0.0 else 0.0))
	bank["horn"] = make(2.4, func(t): return (sin(TAU * 98 * t) + 0.5 * sin(TAU * 147 * t) + 0.3 * sin(TAU * 196.5 * t)) * minf(t * 4, 1) * clampf((2.4 - t) * 1.5, 0, 1) * 0.3)
	var f := [0.0, 0.0]
	bank["front"] = make(4.0, func(t): # static and a low electrical hum
		f[0] = lerpf(f[0], randf_range(-1, 1), 0.35)
		if randf() < 0.0012: f[1] = randf_range(0.4, 1.0)
		f[1] *= 0.985
		return f[0] * 0.28 + randf_range(-1, 1) * f[1] * 0.6 + (sin(TAU * 60 * t) + 0.5 * sin(TAU * 119.5 * t)) * 0.13, true)
	var s := [0.0]
	bank["sea"] = make(6.0, func(t):
		s[0] = lerpf(s[0], randf_range(-1, 1), 0.05)
		return s[0] * (0.55 + 0.4 * sin(TAU * t / 6.0)), true)
