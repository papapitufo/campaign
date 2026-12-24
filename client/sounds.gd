class_name Sounds
# All audio is synthesised here; there are no sound files.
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

# A powder shot: sharp crack, low chest thump, then the report rolling away between the buildings.
static func shot(len: float, thump: float, bright: float, tail: float) -> AudioStreamWAV:
	var st := [0.0, 0.0, 0.0]
	return make(len, func(t):
		var n := randf_range(-1, 1)
		st[0] = lerpf(st[0], n, 0.10 + bright * exp(-t * 28.0)) # blast, dulling fast
		st[1] = lerpf(st[1], n, 0.045) # rumble
		st[2] = lerpf(st[2], st[1], 0.35)
		var crack := n * exp(-t * 240.0) * 0.75
		var blast: float = st[0] * exp(-t * 26.0) * 1.5
		var boom := sin(TAU * (thump * t + thump * 0.045 * (1.0 - exp(-t * 28.0)))) * exp(-t * 19.0) * 0.8
		var roll: float = st[2] * tail * (exp(-t * 5.0 / len) + 0.45 * exp(-absf(t - 0.13) * 22.0)) * 2.4
		return tanh((crack + blast + boom + roll) * 1.5) * 0.9 * clampf((len - t) * 12.0, 0, 1), false, 44100)

static func load_all() -> void:
	if not bank.is_empty(): return
	bank["g0"] = shot(0.45, 105, 0.70, 0.5)
	bank["g1"] = shot(0.9, 58, 0.45, 1.0)
	bank["g2"] = shot(0.32, 120, 0.65, 0.45)
	bank["g3"] = shot(1.0, 80, 0.75, 1.1)
	bank["g4"] = shot(1.5, 56, 0.70, 1.5)
	bank["thud"] = make(0.12, func(t): return randf_range(-1, 1) * exp(-t * 60) * 0.5 + sin(TAU * 170 * t) * exp(-t * 45) * 0.3)
	bank["ping"] = make(0.25, func(t): return (sin(TAU * 2310 * t) + 0.6 * sin(TAU * 3570 * t)) * exp(-t * 26) * 0.25 + randf_range(-1, 1) * exp(-t * 130) * 0.4)
	bank["hit"] = make(0.06, func(t): return sin(TAU * 1500 * t) * exp(-t * 60) * 0.5)
	bank["head"] = make(0.12, func(t): return (sin(TAU * 1900 * t) + sin(TAU * 2850 * t)) * exp(-t * 35) * 0.35)
	bank["kill"] = make(0.35, func(t): return sin(TAU * (620 if t < 0.1 else 930) * t) * exp(-t * 9) * 0.45)
	bank["hurt"] = make(0.2, func(t): return (sin(TAU * 90 * t) + randf_range(-0.4, 0.4)) * exp(-t * 18) * 0.7)
	bank["pick"] = make(0.12, func(t): return sin(TAU * (500 + t * 3000) * t) * exp(-t * 25) * 0.35)
	bank["reload"] = make(0.5, func(t): return randf_range(-1, 1) * (exp(-t * 70) + (exp(-(t - 0.33) * 80) if t > 0.33 else 0.0)) * 0.4)
	bank["empty"] = make(0.05, func(t): return randf_range(-1, 1) * exp(-t * 130) * 0.4)
	bank["horn"] = make(2.4, func(t): return (sin(TAU * 98 * t) + 0.5 * sin(TAU * 147 * t) + 0.3 * sin(TAU * 196.5 * t)) * minf(t * 4, 1) * clampf((2.4 - t) * 1.5, 0, 1) * 0.3)
	var s := [0.0]
	bank["sea"] = make(6.0, func(t):
		s[0] = lerpf(s[0], randf_range(-1, 1), 0.05)
		return s[0] * (0.55 + 0.4 * sin(TAU * t / 6.0)), true)
