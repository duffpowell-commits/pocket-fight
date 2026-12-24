extends Label
## Says on screen that the last fight isn't gone yet, for as long as that's true. Empty the rest of the time.

const Kept = preload("res://scripts/kept.gd")
const UI = preload("res://scripts/ui.gd")
const WORDS := {Kept.YES: "", Kept.PENDING: "Clearing the last fight...",
	Kept.NO: "The last fight isn't cleared yet. Close the game now and it can come back."}

var _page := Kept.new()


func _init() -> void:
	name = "ClearNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_constant_override("outline_size", 10)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))


func _ready() -> void:
	add_theme_font_size_override("font_size", UI.font_size(18))
	add_theme_color_override("font_color", UI.key("warn"))
	_process(0.0)


func _process(_dt: float) -> void:
	var now: String = WORDS[Kept.clear_state()]
	if now != text:
		text = now
		_page.show("clear", now)
