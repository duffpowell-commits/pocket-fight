extends Node3D
## WHO ARE YOU?: four people in the meadow. Tap one and they step forward. Who walks with your pet from now on (person.gd).

const UI = preload("res://scripts/ui.gd")
const Person = preload("res://scripts/person.gd")
const Meadow = preload("res://scripts/meadow.gd")
const APART := 0.92
static var after := "res://scenes/title.tscn"

var people: Array[Person] = []
var picked := 0
var cam := Camera3D.new()
var _root: Control


func _ready() -> void:
	var s := get_node("/root/Settings")
	Meadow.build(self, s.get_value("low_graphics"))
	for i in Person.WHO.size():
		var p := Person.new()
		p.style = Person.WHO[i]
		add_child(p)
		p.position = Vector3((i - 1.5) * APART, 0, 0)
		p.face = PI
		p.rotation.y = PI
		people.append(p)
	picked = Person.WHO.find(Person.picked())
	people[picked].position.z = 0.55
	cam.fov = 28.0
	cam.near = 0.05
	cam.far = 120.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.35, 5.6), Vector3(0, 1.02, 0))
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.theme = UI.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	var row := HBoxContainer.new()                # a tall, empty button over each of them
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_top = 100
	row.offset_bottom = -20
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(row)
	for i in people.size():
		var b := Button.new()
		b.name = "P%d" % i
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(180, 0)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(pick.bind(i))
		row.add_child(b)
	var title := UI.label("WHO ARE YOU?", 40)
	title.anchor_right = 1.0
	title.offset_top = 26
	title.add_theme_color_override("font_outline_color", UI.PAPER_INK)
	title.add_theme_constant_override("outline_size", 10)
	_root.add_child(title)
	var back := UI.button("BACK", leave.bind("res://scenes/title.tscn"))
	back.position = Vector2(20, 14)
	_root.add_child(back)
	var go := UI.main(UI.button("THIS IS ME", done, 84))
	go.name = "Me"
	go.anchor_left = 1.0
	go.anchor_right = 1.0
	go.offset_left = -270
	go.offset_right = -24
	go.offset_top = 14                       # up here it covers nobody
	go.offset_bottom = 98
	_root.add_child(go)


func pick(i: int) -> void:
	picked = i
	UI.buzz(15)
	get_node("/root/Audio").sfx("click")


func done() -> void:
	get_node("/root/Settings").set_value("person", Person.WHO[picked])
	leave(after)


func leave(to: String) -> void:
	get_tree().change_scene_to_file(to)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	for i in people.size():
		var p := people[i]
		var to := Vector3((i - 1.5) * APART, 0, 0.55 if i == picked else 0.0)
		var d := to.z - p.position.z
		p.speed = move_toward(p.speed, clampf(absf(d) * 4.0, 0.0, 1.1), dt * 6.0)
		p.position.z += clampf(d, -p.speed * dt, p.speed * dt)
		p.look = cam.global_position + Vector3(0 if i == picked else signf(picked - i) * 0.9, 0, 0)       # every face stays readable: a glance at the one you picked, no more
		p.pose(dt * signf(d) if absf(d) > 0.02 and d < 0.0 else dt)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		leave.call_deferred("res://scenes/title.tscn")
