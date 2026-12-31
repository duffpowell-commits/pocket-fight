class_name ColorRule
extends RefCounted
## Wildmade's locked color rule (Duff, Dec 24, 2026: "1, all over"): the lead animal's colors go all over the pet.
## Every borrowed part keeps its shapes and marks, and takes the leader's hue, brightness and strength of color. Works for any mix.
##   var r := ColorRule.ramp(ColorRule.samples(leader_image, leader_mask))      # once per leader
##   var o := ColorRule.own(ColorRule.samples(part_image, part_mask))           # once per part
##   material.set_shader_parameter(...) from ColorRule.uniforms(r, o), with color_rule.gdshaderinc; or ColorRule.move(color, r, o) for one color
## Count only the texels an animal really shows: padding around the UV islands must stay out of the samples.

const N := 24
const BINS := 72
const LIFT := 0.75


static func lab(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	var x := pow(maxf(0.4122214708 * l.r + 0.5363325363 * l.g + 0.0514459929 * l.b, 0.0), 1.0 / 3.0)
	var y := pow(maxf(0.2119034982 * l.r + 0.6806995451 * l.g + 0.1073969566 * l.b, 0.0), 1.0 / 3.0)
	var z := pow(maxf(0.0883024619 * l.r + 0.2817188376 * l.g + 0.6299787005 * l.b, 0.0), 1.0 / 3.0)
	return Vector3(0.2104542553 * x + 0.7936177850 * y - 0.0040720468 * z, 1.9779984951 * x - 2.4285922050 * y + 0.4505937099 * z, 0.0259040371 * x + 0.7827717662 * y - 0.8086757660 * z)


static func rgb(v: Vector3) -> Color:
	var x := pow3(v.x + 0.3963377774 * v.y + 0.2158037573 * v.z)
	var y := pow3(v.x - 0.1055613458 * v.y - 0.0638541728 * v.z)
	var z := pow3(v.x - 0.0894841775 * v.y - 1.2914855480 * v.z)
	var c := Color(4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z, -1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z, -0.0041960863 * x - 0.7034186147 * y + 1.7076147010 * z)
	return c.clamp().linear_to_srgb()


static func pow3(x: float) -> float:
	return x * x * x


## About `count` colors of one animal, spread over its texels. mask: white where that animal shows (its own size may differ).
static func samples(img: Image, mask: Image = null, count := 2500) -> PackedVector3Array:
	var o := PackedVector3Array()
	var w := img.get_width()
	var h := img.get_height()
	var tries := count * 12
	for i in tries:                                  # an even scatter that is the same every time
		var u := fposmod(0.5 + i * 0.7548776662, 1.0)
		var v := fposmod(0.5 + i * 0.5698402910, 1.0)
		if mask and mask.get_pixel(int(u * mask.get_width()), int(v * mask.get_height())).r < 0.5:
			continue
		o.append(lab(img.get_pixel(int(u * w), int(v * h))))
		if o.size() >= count:
			break
	return o


static func quant(sorted: PackedFloat32Array, q: float) -> float:
	var p := q * (sorted.size() - 1)
	var i := int(p)
	return lerpf(sorted[i], sorted[mini(i + 1, sorted.size() - 1)], p - i)


## x = darkest, y = lightest, z = middle of one part
static func own(p: PackedVector3Array) -> Vector3:
	var l := PackedFloat32Array()
	for v in p:
		l.append(v.x)
	l.sort()
	return Vector3(quant(l, 0.03), quant(l, 0.97), quant(l, 0.5))


## The leader's color at 24 lightness steps. rows: lightness, hue direction x and y, strength. coat: lightness of its main coat.
static func ramp(p: PackedVector3Array) -> Dictionary:
	var n := p.size()
	var ls := PackedFloat32Array()
	var ch := PackedFloat32Array()
	var hu := PackedFloat32Array()
	var bi := PackedInt32Array()
	var hist := PackedFloat32Array()
	hist.resize(BINS)
	for v in p:
		ls.append(v.x)
		var c := Vector2(v.y, v.z).length() + 1e-6
		var h := atan2(v.z, v.y)
		var b := int(floorf((h + PI) / TAU * BINS + 0.5)) % BINS
		ch.append(c)
		hu.append(h)
		bi.append(b)
		hist[b] += c
	var ones := PackedFloat32Array()
	ones.resize(BINS)
	ones.fill(1.0)
	var main := _top(hist, ones)
	var ml := PackedFloat32Array()
	var mc := PackedFloat32Array()
	for i in n:
		if absf(angle_difference(hu[i], main)) < 0.6:
			ml.append(ls[i])
			mc.append(ch[i])
	ml.sort()
	mc.sort()
	var coat := quant(ml, 0.5)
	var deep := quant(mc, 0.6)
	var pull := PackedFloat32Array()
	for b in BINS:
		pull.append(1.0 + 1.5 * exp(-pow(angle_difference(_bin(b), main) / 0.35, 2.0)))
	var sl := ls.duplicate()
	sl.sort()
	var lo := quant(sl, 0.02)
	var hi := quant(sl, 0.98)
	var order := range(n)
	order.sort_custom(func(a: int, b: int) -> bool: return ch[a] < ch[b])
	var rows := PackedVector4Array()
	for s in N:
		var v := lerpf(lo, hi, s / float(N - 1))
		var w := PackedFloat32Array()
		w.resize(n)
		hist.fill(0.0)
		for i in n:
			w[i] = exp(-pow((ls[i] - v) / 0.035, 2.0)) + 1e-9
			hist[bi[i]] += w[i] * ch[i]
		var top := _top(hist, pull)
		var d := Vector2.ZERO
		var sum := 0.0
		for i in n:
			if absf(angle_difference(hu[i], top)) < 0.45:
				d += Vector2(p[i].y, p[i].z) * w[i]
				sum += w[i]
			else:
				w[i] = 0.0
		var c := 0.0
		var acc := 0.0
		for i: int in order:
			if w[i] > 0.0:
				acc += w[i]
				c = ch[i]
				if acc >= 0.65 * sum:
					break
		var hold := 1.0                                 # the coat's strength of color holds through the middle
		if v < coat - 0.12:
			hold = remap(v, lo, coat - 0.12, 0.35, 1.0)
		elif v > coat + 0.10:
			hold = remap(v, coat + 0.10, hi, 1.0, 0.12)
		d = d / maxf(d.length(), 1e-12)
		rows.append(Vector4(v, d.x, d.y, maxf(c, 0.80 * deep * hold)))
	return {"rows": rows, "coat": coat}


static func _bin(b: int) -> float:
	return -PI + TAU * b / BINS


static func _top(hist: PackedFloat32Array, pull: PackedFloat32Array) -> float:
	var best := -1.0
	var at := 0
	for b in BINS:
		var s := 0.0
		for k in range(-18, 19):
			s += hist[posmod(b + k, BINS)] * exp(-pow(TAU * k / BINS / 0.22, 2.0))
		s *= pull[b]
		if s > best:
			best = s
			at = b
	return _bin(at)


static func move(c: Color, r: Dictionary, o: Vector3) -> Color:
	var g: PackedVector4Array = r["rows"]
	var lo := g[0].x
	var hi := g[N - 1].x
	var to := o.z + LIFT * maxf(0.0, r["coat"] - o.z)
	var gain := clampf((hi - lo) / (o.y - o.x + 1e-6), 1.0, 1.35)
	var l := clampf(to + (lab(c).x - o.z) * gain, lo, hi)
	var f := (l - lo) / maxf(hi - lo, 1e-6) * (N - 1)
	var i := mini(int(f), N - 2)
	var q := g[i].lerp(g[i + 1], f - i)
	var d := Vector2(q.y, q.z).normalized() * q.w
	return rgb(Vector3(l, d.x, d.y))


static func uniforms(r: Dictionary, o: Vector3) -> Dictionary:
	return {"rule_rows": r["rows"], "rule_own": Vector4(o.x, o.y, o.z, r["coat"])}
