extends StyleBox
## Wildmade's buttons and cards (Duff picked logo B, Dec 31 2026): a park-sign plank with glass ends, fox ears on top and, on the one
## button a screen is for, a rattle off the end. The pictures come from wildmade/logo/final/buttons. Words are never in the picture.
##   kind: "main" (orange), "warm", "cool" (brown, the glass alternates), "card" (a sheet's panel)

const DIR := "res://assets/ui/sign/"
const PLANK := {"main": preload(DIR + "plank_main.png"), "warm": preload(DIR + "plank_warm.png"), "cool": preload(DIR + "plank_cool.png"), "card": preload(DIR + "card.png")}
const EARS := preload(DIR + "ears.png")
const TAIL := preload(DIR + "tail.png")
const CARD_TAIL := preload(DIR + "card_tail.png")
const PX := 3.0                    # button pictures: pixels to one UI unit
const CARD_PX := 2.0
const PAD := 6.0                   # a plank's picture has this much room around it for its outline and drop
const CAP := 38.0                  # the glass end, PAD included, never stretched
const CARD_PAD := 8.0
const CARD_EDGE := 52.0            # a card's corner, CARD_PAD included

@export var kind := "warm"
@export var tint := Color.WHITE    # pressed and disabled are the same picture, darker or faded


func _draw(on: RID, r: Rect2) -> void:
	if kind == "card":
		if r.position.y > 26.0:
			_put(on, EARS, Rect2(r.position + Vector2(44, -44), Vector2(EARS.get_size()) / PX * 1.7))
		_put(on, CARD_TAIL, Rect2(r.end + Vector2(-30, -CARD_TAIL.get_height() / CARD_PX - 14), Vector2(CARD_TAIL.get_size()) / CARD_PX))
		_nine(on, PLANK.card, Rect2(r.position - Vector2.ONE * CARD_PAD, r.size + Vector2(16, 20)), CARD_PX, CARD_EDGE, CARD_EDGE, CARD_EDGE)
		return
	var big := kind == "main"
	if r.size.x > 110.0:
		var k := 0.72 if big else 0.52      # high enough to see, low enough to keep off the line above
		var s := Vector2(EARS.get_size()) / PX * k
		_put(on, EARS, Rect2(r.position + Vector2(24, 8 - s.y), s))
	if big and r.size.x > 110.0:
		var s := Vector2(TAIL.get_size()) / PX * clampf(r.size.y / 88.0, 0.7, 1.0)
		_put(on, TAIL, Rect2(Vector2(r.end.x - 18, r.end.y - s.y - 2), s))
	_nine(on, PLANK[kind], r.grow(PAD), PX, minf(CAP, r.size.x * 0.24 + PAD), 14.0, 16.0)


func _put(on: RID, t: Texture2D, r: Rect2) -> void:
	RenderingServer.canvas_item_add_texture_rect(on, r, t.get_rid(), false, tint)


## Corners and glass ends keep their size, the wood between them stretches. Drawn as nine pieces because the pictures are finer than
## the screen's units (the engine's own nine-patch would draw the edges three times too big).
func _nine(on: RID, t: Texture2D, r: Rect2, px: float, side: float, top: float, bottom: float) -> void:
	var z := t.get_size()
	var cut := CAP * px if px == PX else side * px
	var sx := [0.0, cut, z.x - cut, z.x]
	var sy := [0.0, top * px, z.y - bottom * px, z.y]
	var dx := [r.position.x, r.position.x + side, r.end.x - side, r.end.x]
	var dy := [r.position.y, r.position.y + top, r.end.y - bottom, r.end.y]
	for i in 3:
		for j in 3:
			RenderingServer.canvas_item_add_texture_rect_region(on, Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j]), t.get_rid(),
				Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), tint)
