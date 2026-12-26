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

static func load_all() -> void:
	if not bank.is_empty(): return
	for g in Rules.GUNS.size(): bank["g%d" % g] = pick("g%d" % g, 3)
	bank["quiet"] = load("res://assets/sounds/quiet.wav")
	bank["step"] = pick("step", 8, 1.12)
	var lp := [0.0, 0.0]
	bank["boom"] = make(2.4, func(t):
		var n := randf_range(-1, 1)
		lp[0] = lerpf(lp[0], n, 0.03 + 0.7 * exp(-t * 16.0))
		lp[1] = lerpf(lp[1], n, 0.02)
		return tanh((n * exp(-t * 90.0) + lp[0] * exp(-t * 5.5) * 2.4 + sin(TAU * (34.0 * t + 2.2 * (1.0 - exp(-t * 14.0)))) * exp(-t * 4.0) * 1.1 + lp[1] * exp(-t * 1.6) * 2.6) * 1.6) * 0.95 * clampf((2.4 - t) * 3.0, 0, 1), false, 44100)
	bank["fizz"] = make(2.6, func(t): return randf_range(-1, 1) * (1.0 - exp(-t * 30.0)) * exp(-t * 1.3) * 0.4)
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
	var cr := [0.0]
	bank["crash"] = make(0.9, func(t):
		cr[0] = lerpf(cr[0], randf_range(-1, 1), 0.35)
		return tanh((cr[0] * exp(-t * 9.0) * 2.0 + sin(TAU * 62 * t) * exp(-t * 16.0) + (sin(TAU * 1370 * t) + sin(TAU * 2210 * t)) * exp(-t * 11.0) * 0.18 + (randf_range(-1, 1) * exp(-(t - 0.1) * 12.0) * 0.35 if t > 0.1 else 0.0)) * 1.4) * 0.8)
	var mt := [0.0]
	bank["motor"] = make(1.0, func(t): # electric whine over a low hum; every tone fits the loop a whole number of times
		mt[0] = lerpf(mt[0], randf_range(-1, 1), 0.12)
		return (sin(TAU * 58 * t) * 0.5 + sin(TAU * 116 * t + sin(TAU * 29 * t)) * 0.3 + sin(TAU * 348 * t) * 0.10 + sin(TAU * 522 * t) * 0.05 + mt[0] * 0.35) * 0.5, true)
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
