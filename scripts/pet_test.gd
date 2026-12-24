extends Node3D
## BLENDED PET: a look test (Duff, Dec 22 2026). One pet made from fox, snake and owl, in a meadow.
## OTHER FACE steps through three versions of it, so Duff can pick one. Widescreen on a phone (Dec 23).
## Drag to walk around it, pinch or mouse wheel to zoom, tap the grass and it goes there.
## No fights, no saves: nothing here changes the player's monster.

const UI = preload("res://scripts/ui.gd")
const Pet = preload("res://scripts/pet_3d.gd")
const TUNE := {"cam_dist": [1.2, 6.0], "cam_pitch": [-0.05, 1.2], "cam_fov": [25.0, 70.0]}
const TAP_SLOP := 14.0           # canvas units a finger may drift and still count as a tap
const FACES := [["MORE OWL", "res://assets/pets/fso_owl"], ["FOX FIRST", "res://assets/pets/fso_fox"], ["MORE SNAKE", "res://assets/pets/fso_snake"]]
const FIELD := 7.0               # how far from the middle the pet may be sent

var cam_dist := 4.3
var cam_pitch := 0.16
var cam_fov := 38.0
var cam_yaw := 2.45
var pet: Pet
var cam: Camera3D
var close_up := false
var _focus := Vector3(0, 0.6, 0)
var _touch := {}
var _moved := 0.0
var _pinch := 0.0
var _fps: Label
var _face_btn: Button
var _wing_btn: Button
var _fur_btn: Button
var _fur := 2                   # 0 off, 1 light, 2 full
var _row: GridContainer
var _hint: Label
var _name: Label
var _which := 0
var _wings := 1                # 0 off, 1 folded, 2 open
var _base := Vector2i.ZERO     # the game's own canvas, put back on the way out


func _ready() -> void:
	add_to_group("tunable")
	_base = get_window().content_scale_size
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	get_window().size_changed.connect(_fit)
	_fit()
	_world()
	pet = Pet.new()
	pet.folder = FACES[0][1]
	add_child(pet)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 120.0
	add_child(cam)
	_hud()
	var dm := get_node_or_null("/root/DebugMenu")
	if dm != null:
		dm.apply_tune(self)
	_camera(1.0)


## Sideways screens get a sideways canvas, so buttons keep their size under a thumb.
func _fit() -> void:
	var w := get_window().size
	get_window().content_scale_size = Vector2i(_base.y, _base.x) if w.x > w.y else _base
	if _row != null:
		_row.columns = 5 if w.x > w.y else 2


func _exit_tree() -> void:
	get_window().content_scale_size = _base
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)


## The next version of the pet, standing where this one stood.
func next_face() -> void:
	_which = (_which + 1) % FACES.size()
	var at := pet.transform
	pet.free()
	pet = Pet.new()
	pet.folder = FACES[_which][1]
	pet.transform = at
	pet.wings_on = _wings > 0
	add_child(pet)
	pet.set_wing(1.0 if _wings == 2 else 0.0)
	pet.spread(_wings == 2)
	pet.set_fur(_fur)
	_name.text = "%s  (%d OF %d)" % [FACES[_which][0], _which + 1, FACES.size()]


## Wings are a part: off, folded, open.
func next_wings() -> void:
	_wings = (_wings + 1) % 3
	pet.wings_on = _wings > 0
	pet.spread(_wings == 2)
	_wing_btn.text = ["WINGS: OFF", "WINGS: FOLDED", "WINGS: OPEN"][_wings]


## Fur off, light or full, to compare the look and the FPS on this phone.
func next_fur() -> void:
	_fur = (_fur + 1) % 3
	pet.set_fur(_fur)
	_fur_btn.text = "FUR: " + Pet.FUR_NAMES[_fur]


func _low() -> bool:
	return get_node("/root/Settings").get_value("low_graphics")


func _world() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4f87b8")
	sm.sky_horizon_color = Color("f1d9b4")
	sm.ground_horizon_color = Color("b9b98a")
	sm.ground_bottom_color = Color("55663a")
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8d6cc")
	e.ambient_light_energy = 0.70
	e.fog_enabled = true
	e.fog_light_color = Color("e6d6b6")
	e.fog_density = 0.010
	e.fog_sky_affect = 0.15
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, -0.75, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 1.35
	sun.shadow_enabled = not _low()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.0
	sun.shadow_blur = 1.6
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(90, 90)
	ground.mesh = pl
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/meadow.gdshader")
	ground.material_override = gm
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 9:                               # far hills
		var h := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radial_segments = 32
		s.rings = 12
		h.mesh = s
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(30.0, 38.0)
		h.position = Vector3(cos(a) * r, -1.5, sin(a) * r)
		h.scale = Vector3(rng.randf_range(16, 26), rng.randf_range(6, 13), rng.randf_range(16, 26))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("3f5a30").lerp(Color("5c7048"), rng.randf())
		m.roughness = 1.0
		h.material_override = m
		add_child(h)
	_grass(rng)


func _grass(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 5:                               # one tuft: five bent blades
		var a := TAU * b / 5.0 + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.012
		var root := out * 0.02
		var tip := out * rng.randf_range(0.05, 0.11) + Vector3(0, rng.randf_range(0.10, 0.20), 0)
		for q in [[root - side, 0.0], [root + side, 0.0], [tip, 1.0]]:
			st.set_color(Color(q[1], q[1], q[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 500 if _low() else 2600
	for i in mm.instance_count:
		var r := sqrt(rng.randf()) * 11.0
		var a := rng.randf() * TAU
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.15)), Vector3(cos(a) * r, 0, sin(a) * r))
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/grass_tuft.gdshader")
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var row := GridContainer.new()              # five across when sideways, two a row when upright
	_row = row
	row.add_theme_constant_override("h_separation", UI.GAP)
	row.add_theme_constant_override("v_separation", UI.GAP)
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = UI.GAP
	row.offset_right = -UI.GAP
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_top = -UI.MIN_TOUCH - 28
	row.offset_bottom = -28
	root.add_child(row)
	var back := UI.button("BACK", leave)
	_face_btn = UI.button("SEE FACE", _toggle_face)
	var other := UI.button("OTHER FACE", next_face)
	_wing_btn = UI.button("WINGS: FOLDED", next_wings)
	_fur = 2 if pet.shell_count() > 6 else 1           # the graphics setting picks where it starts
	_fur_btn = UI.button("FUR: " + Pet.FUR_NAMES[_fur], next_fur)
	for b in [back, _face_btn, other, _wing_btn, _fur_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_fit()
	_hint = UI.label("TAP THE GRASS", 24)
	_hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 56
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.add_theme_color_override("font_outline_color", UI.BG)
	root.add_child(_hint)
	_name = UI.label("%s  (1 OF %d)" % [FACES[0][0], FACES.size()], 20)
	_name.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_name.offset_top = 92
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_theme_constant_override("outline_size", 8)
	_name.add_theme_color_override("font_outline_color", UI.BG)
	root.add_child(_name)
	_fps = UI.label("", 16)
	_fps.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_fps.offset_top = 24
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.add_theme_constant_override("outline_size", 6)
	_fps.add_theme_color_override("font_outline_color", UI.BG)
	root.add_child(_fps)
	for l in [_fps, _hint, _name]:              # top left, clear of the pet's ears
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.offset_left = 28


func _toggle_face() -> void:
	close_up = not close_up
	_face_btn.text = "SEE ALL" if close_up else "SEE FACE"


func _process(dt: float) -> void:
	pet.look = cam.global_position
	_fps.text = "%d FPS" % roundi(Engine.get_frames_per_second())
	_camera(1.0 - exp(-7.0 * dt))


func _camera(k: float) -> void:
	var sk := pet.skeleton
	var head := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin
	var want := head + Vector3(0, 0.05, 0) if close_up else pet.global_position + Vector3(0, 0.42, 0)
	_focus = _focus.lerp(want, k)
	var tall := get_viewport().get_visible_rect().size.aspect() < 1.0
	cam.keep_aspect = Camera3D.KEEP_WIDTH if tall else Camera3D.KEEP_HEIGHT
	cam.fov = cam_fov
	var d := cam_dist * (0.30 if close_up else 1.0)
	var pitch := maxf(cam_pitch, 0.02)
	var at := _focus + Vector3(sin(cam_yaw) * cos(pitch), sin(pitch), cos(cam_yaw) * cos(pitch)) * d
	at.y = maxf(at.y, 0.08)
	cam.global_position = cam.global_position.lerp(at, 1.0 if k >= 1.0 else minf(1.0, k * 1.6))
	cam.look_at(_focus)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touch[e.index] = e.position
			if _touch.size() == 1:
				_moved = 0.0
			else:
				_moved = 999.0
				_pinch = 0.0
		else:
			if _touch.has(e.index) and _touch.size() == 1 and _moved < TAP_SLOP:
				send_to(e.position)
			_touch.erase(e.index)
	elif e is InputEventScreenDrag and _touch.has(e.index):
		_touch[e.index] = e.position
		if _touch.size() == 1:
			_moved += e.relative.length()
			if _moved >= TAP_SLOP:
				cam_yaw -= e.relative.x * 0.009
				cam_pitch = clampf(cam_pitch + e.relative.y * 0.006, 0.0, 1.2)
		elif _touch.size() == 2:
			var p: Array = _touch.values()
			var d: float = (p[0] as Vector2).distance_to(p[1])
			if _pinch > 0.0 and d > 1.0:
				cam_dist = clampf(cam_dist * _pinch / d, 1.2, 6.0)
			_pinch = d
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		cam_dist = clampf(cam_dist * (0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.08), 1.2, 6.0)


## Send the pet to the spot of grass under this screen point.
func send_to(p: Vector2) -> void:
	var from := cam.project_ray_origin(p)
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, cam.project_ray_normal(p))
	if hit == null:
		return
	var v := Vector2(hit.x, hit.z).limit_length(FIELD)
	pet.go_to(Vector3(v.x, 0, v.y))
	_hint.visible = false


func leave() -> void:
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_touch.clear()                      # a call must not leave a finger stuck down; nothing to save
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back.call_deferred()


func _back() -> void:
	var sheets := get_tree().get_nodes_in_group("sheet")
	if sheets.size() > 0:
		sheets[-1].queue_free()
	else:
		leave()
