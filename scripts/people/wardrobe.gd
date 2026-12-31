extends RefCounted
## Who you are: everything the player maker lets you change (Duff, Dec 30 2026: "There a way to add the customizable player?" "Yes, start it"),
## and the four people you can start from, exactly as Duff approved them. A person is a small Dictionary of names, so it's easy to save, and a
## name this version doesn't know falls back to the one you started from.

const FROM := ["ponytail", "locs", "bob", "waves"]
## Bodies (Duff, Dec 30 2026: "Yes, add body sizes"). The first is how the four were made; the rest are in the order wardrobe.py cuts them.
const SIZES := {"slim": "SLIM", "average": "AVERAGE", "curvy": "CURVY", "broad": "BROAD", "heavy": "HEAVY"}
const HEIGHTS := {"short": "SHORT", "shorter": "A BIT SHORT", "medium": "MEDIUM", "taller": "A BIT TALL", "tall": "TALL"}
const HOW_TALL := {"short": 0.90, "shorter": 0.95, "medium": 1.0, "taller": 1.05, "tall": 1.10}
const FACES := {"ponytail": "OVAL", "locs": "STRONG", "bob": "ROUND", "waves": "LONG"}
const EYES := {"ponytail": "BRIGHT", "locs": "CALM", "bob": "WIDE", "waves": "KEEN", "sleepy": "SLEEPY", "sharp": "SHARP"}
const HAIR := {"ponytail": "PONYTAIL", "locs": "LOCS", "bob": "BOB", "waves": "SWEPT BACK", "crop": "CROP", "bun": "BUN", "afro": "AFRO", "long": "LONG"}
const GLASSES := {"none": "NONE", "round": "ROUND", "square": "SQUARE"}
const EARRINGS := {"none": "NONE", "hoops": "HOOPS", "studs": "STUDS"}
const TOPS := {"vest": "VEST", "hoodie": "HOODIE", "flannel": "CHECK SHIRT", "jacket": "JACKET"}
const PANTS := {"jeans": "STRAIGHT", "wide": "WIDE", "joggers": "JOGGERS", "shorts": "SHORTS"}
const SHOES := {"sneakers": "SNEAKERS", "boots": "BOOTS", "slipons": "SLIP-ONS"}
const COVERS_EARS := ["bob", "long"]            # no ears under these, so no earrings either

## Colors by name. Skin: skin, its shade, lips. Hair: hair, second color, brows. Eyes: dark, light. Cloth: main, dark, light. Shoes: shoe, sole, laces.
const SKIN := {"porcelain": ["ecc0ae", "c78c80", "cc7274"], "rose": ["eebba0", "c98374", "d4686a"], "honey": ["e2ab83", "c07a62", "c4645c"], "tan": ["d9a27a", "aa6d58", "b56a5a"],
	"olive": ["c69468", "956548", "b0645a"], "bronze": ["a56a48", "774534", "a8554a"], "brown": ["7d4a34", "56302a", "9a5148"], "deep": ["5a3426", "3b2020", "83443c"]}
const HAIR_COLOR := {"chestnut": ["6a332a", "d9763f", "47201c"], "umber": ["2a1d20", "b0713a", "1d1315"], "copper": ["cf5a24", "f29a48", "8a3a1c"], "cocoa": ["33262c", "6b4a48", "241a1e"],
	"black": ["1f1b26", "4a5578", "17141c"], "gold": ["c9923a", "eec76c", "80571f"], "silver": ["8d8b9b", "c6c3d2", "5a5768"], "teal": ["1f6f78", "6fc9bd", "1c3f48"], "pink": ["c9527c", "f5a3b4", "7c3150"]}
const EYE_COLOR := {"amber": ["9c5a1c", "e0963a"], "brown": ["6b3b1c", "b06a2c"], "green": ["3f8a5c", "8fd08a"], "hazel": ["51331f", "94602f"], "blue": ["2f6ea8", "86c4ec"], "gray": ["5a6a78", "b0c0c8"], "violet": ["6a4a9c", "b79ae0"]}
const CLOTH := {"teal": ["2f8f94", "1d5964", "cfe6dc"], "mustard": ["eda62e", "9a6420", "fbe2a0"], "red": ["c9434c", "8a3540", "f0cf94"], "green": ["4d8a62", "27463a", "cfe0b0"], "navy": ["34486a", "1f2a44", "c3cfe0"],
	"plum": ["7a4a72", "47294a", "e6c4d4"], "orange": ["e07a3a", "97461f", "fbd9a8"], "charcoal": ["4a4650", "2b2830", "c9c4cc"], "sky": ["6fa3ba", "3b677f", "d3e6ea"], "cream": ["d9c6a2", "94784f", "f3e6cb"]}
const PANTS_COLOR := {"denim": "3d4a63", "olive": "4a4f45", "navy": "2f3b52", "tan": "6d5a44", "charcoal": "38343c", "sand": "b39a70", "wine": "6b3440", "gray": "85858c"}
const SHOE_COLOR := {"leather": ["7a4a2e", "efe0c2", "e3b24a"], "white": ["d8dde2", "f3e9d8", "c9862f"], "red": ["a83a2c", "f0e6cf", "f0e6cf"], "dark": ["3a2f2c", "8d7458", "d9b25a"], "teal": ["2f7f86", "f3e9d8", "f3e9d8"], "yellow": ["e0a030", "3a2f2c", "3a2f2c"]}
## What never changes: the tee, trims, leather, gold.
const PLAIN := {"tee": "fbf0dc", "trim": "e2d3bb", "cream": "f4e6c7", "navy": "34486a", "leather": "7a4a2e", "gold": "efb540", "steel": "d8dde2", "frame": "33242a"}

## The four, as approved: "Yes, that's it" (Duff, Dec 30 2026). Don't change these.
const FOUR := {
	"ponytail": {"face": "ponytail", "skin": "honey", "eyes": "ponytail", "eye_color": "amber", "hair": "ponytail", "hair_color": "chestnut", "glasses": "none", "earrings": "hoops", "freckles": false, "stubble": false,
		"top": "vest", "top_color": "teal", "pants": "jeans", "pants_color": "denim", "shoes": "sneakers", "shoe_color": "leather"},
	"locs": {"face": "locs", "skin": "brown", "eyes": "locs", "eye_color": "brown", "hair": "locs", "hair_color": "umber", "glasses": "none", "earrings": "none", "freckles": false, "stubble": false,
		"top": "hoodie", "top_color": "mustard", "pants": "jeans", "pants_color": "olive", "shoes": "sneakers", "shoe_color": "white"},
	"bob": {"face": "bob", "skin": "rose", "eyes": "bob", "eye_color": "green", "hair": "bob", "hair_color": "copper", "glasses": "round", "earrings": "none", "freckles": true, "stubble": false,
		"top": "flannel", "top_color": "red", "pants": "jeans", "pants_color": "navy", "shoes": "sneakers", "shoe_color": "red"},
	"waves": {"face": "waves", "skin": "tan", "eyes": "waves", "eye_color": "hazel", "hair": "waves", "hair_color": "cocoa", "glasses": "none", "earrings": "none", "freckles": false, "stubble": true,
		"top": "jacket", "top_color": "green", "pants": "jeans", "pants_color": "tan", "shoes": "sneakers", "shoe_color": "dark"},
}
const CHOICES := {"size": SIZES, "height": HEIGHTS, "face": FACES, "skin": SKIN, "eyes": EYES, "eye_color": EYE_COLOR, "hair": HAIR, "hair_color": HAIR_COLOR, "glasses": GLASSES, "earrings": EARRINGS,
	"top": TOPS, "top_color": CLOTH, "pants": PANTS, "pants_color": PANTS_COLOR, "shoes": SHOES, "shoe_color": SHOE_COLOR}


static func start(who: String) -> Dictionary:
	var from := who if who in FROM else FROM[0]
	var d: Dictionary = (FOUR[from] as Dictionary).duplicate()
	d["from"] = from
	d["size"] = "slim"
	d["height"] = "medium"
	return d


## Whatever a file says, a person comes out: anything missing or unknown is as it was on the one you started from.
static func clean(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return start(FROM[0])
	var from: Variant = v.get("from")
	var d := start(from if from is String else FROM[0])
	for k: String in CHOICES:
		if v.get(k) is String and (CHOICES[k] as Dictionary).has(v[k]):
			d[k] = v[k]
	for k: String in ["freckles", "stubble"]:
		if v.get(k) is bool:
			d[k] = v[k]
	return d


static func _settings() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")


## The player's own person. A save from before the player maker only has a name: that one, as it was.
static func mine() -> Dictionary:
	var s := _settings()
	if s == null:
		return start(FROM[0])
	var d: Variant = s.get_value("player")
	return clean(d) if d is Dictionary and not d.is_empty() else start(str(s.get_value("person")))


static func keep(d: Dictionary) -> void:
	var s := _settings()
	d = clean(d)
	s.values["person"] = d.from                    # an older version of the game still finds somebody it knows
	s.set_value("player", d)


## Anybody at all, on one of the four builds.
static func anyone(rng: RandomNumberGenerator) -> Dictionary:
	var d := start(FROM[rng.randi() % 4])
	for k: String in CHOICES:
		var all: Array = (CHOICES[k] as Dictionary).keys()
		d[k] = all[rng.randi() % all.size()]
	d.glasses = d.glasses if rng.randf() < 0.45 else "none"
	d.freckles = rng.randf() < 0.3
	d.stubble = rng.randf() < 0.22
	return d


## The next or the one before, round and round.
static func step(d: Dictionary, k: String, by: int) -> String:
	var all: Array = (CHOICES[k] as Dictionary).keys()
	return all[posmod(all.find(d[k]) + by, all.size())]


static func pack(hexes: Array) -> PackedColorArray:
	var c := PackedColorArray()
	for h: String in hexes:
		c.append(Color(h))
	return c


## What a part's color names mean on this person.
static func color(d: Dictionary, part: String, name_: String) -> Color:
	var cloth: Array = CLOTH[d.top_color]
	match name_:
		"skin": return Color(SKIN[d.skin][0])
		"shade": return Color(SKIN[d.skin][1])
	if part.begins_with("pants"):
		var c := Color(PANTS_COLOR[d.pants_color])
		return c.darkened(0.30) if name_ == "dark" else c
	if part.begins_with("shoes"):
		return Color(SHOE_COLOR[d.shoe_color][{"main": 0, "sole": 1, "lace": 2}[name_]])
	match name_:
		"main": return Color(cloth[0])
		"dark": return Color(cloth[1])
		"light": return Color(cloth[2])
	return Color(PLAIN[name_])
