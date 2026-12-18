extends Node2D
## Escenarios animados de la historia, el menú y el trayecto, con la misma escala
## de personajes y los mismos modelos de fachada que el local jugable.

const PERSON := preload("res://scripts/core/person_3d.gd")
const BUILDING := preload("res://assets/models/local/local_inicial.glb")
const FACADE := preload("res://assets/models/local/fachada_local.glb")
const WHEELBARROW := preload("res://assets/models/local/carretilla.glb")
const SHUTTER := preload("res://scripts/game/shutter_3d.gd")
const SIZE := Vector2i(360, 272)
const PINE := Color("9b714c")
const DARK := Color("354d48")
const GREEN := Color("558372")
const COPPER := Color("b0684d")
const PAPER := Color("e8d6ae")

var chapter := "menu"
var look: Dictionary = {}
var transport := "pie"
var to_home := false
var _world: Node3D
var _display: Sprite2D
var _camera: Camera3D
var _lead: PERSON
var _vehicle: Node3D
var _shutter: SHUTTER
var _furniture: Node3D
var _scenery: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _paint := {}
var _t := 0.0
var _starting_x := 0.0
var _rain := false
var _wave_started := false


func _ready() -> void:
	var viewport := SubViewport.new()
	var density := 2 if OS.has_feature("mobile") else 3
	viewport.size = SIZE * density
	viewport.own_world_3d = true
	add_child(viewport)
	_display = Sprite2D.new()
	_display.centered = false
	_display.texture = viewport.get_texture()
	_display.scale = Vector2.ONE / float(density)
	_display.show_behind_parent = true
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_display)

	_world = Node3D.new()
	viewport.add_child(_world)
	_rain = chapter == "rain"
	var night := _rain or (chapter == "travel" and to_home)
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = Environment.new()
	atmosphere.environment.background_mode = Environment.BG_COLOR
	atmosphere.environment.background_color = Color("73847d") if night else Color("d2c59e")
	atmosphere.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.environment.ambient_light_color = Color("a5bcd3") if night else Color("ffedd0")
	atmosphere.environment.ambient_light_energy = 0.52 if night else 0.39
	_world.add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -30, 0)
	sun.light_color = Color("c0d4ef") if night else Color("ffecd2")
	sun.light_energy = 0.66 if night else 0.74
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 24.0
	_world.add_child(sun)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_world.add_child(_camera)
	_camera.make_current()
	match chapter:
		"office": _office()
		"rain", "travel": _street(night)
		"letter": _letter()
		_: _storefront()


func _exit_tree() -> void:
	if is_instance_valid(_display):
		_display.texture = null


func _frame(focus: Vector3, offset: Vector3, width: float) -> void:
	_camera.position = focus + offset
	_camera.look_at(focus)
	_camera.size = width


func _office() -> void:
	_frame(Vector3(0.0, 0.59, 0.08), Vector3(4.6, 4.7, 8.4), 8.3)
	_box(_world, Vector3(0, -0.12, 0), Vector3(7.6, 0.24, 4.75), Color("a7aa99"))
	_box(_world, Vector3(0, 1.21, -2.35), Vector3(7.65, 2.42, 0.17), Color("ded3ad"))
	_box(_world, Vector3(-3.76, 0.84, -0.03), Vector3(0.15, 1.68, 4.66), Color("c5c9a7"))
	_box(_world, Vector3(-0.82, 1.66, -2.24), Vector3(2.75, 0.95, 0.093), DARK)
	for i in 3:
		var x := -1.72 + i * 0.9
		_box(_world, Vector3(x, 1.66, -2.185), Vector3(0.83, 0.83, 0.03), Color("9bb9ae"))
	for i in 2:
		var x := -2.42 + i * 1.86
		_box(_world, Vector3(x, 0.49, -0.66), Vector3(1.49, 0.11, 0.78), PINE)
		for leg: float in [-0.61, 0.61]:
			_box(_world, Vector3(x + leg, 0.24, -0.66), Vector3(0.09, 0.47, 0.61), DARK)
		_box(_world, Vector3(x + 0.19, 0.68, -0.88), Vector3(0.54, 0.31, 0.11), DARK)
		_box(_world, Vector3(x + 0.19, 0.68, -0.814), Vector3(0.46, 0.24, 0.018), Color("a7c6ab"))
		var coworker := _actor({"top_color": 5 + i, "skin": i + 1, "hair": "de_lado" if i == 0 else "coleta"}, Vector3(x, 0, -1.31), 0.42)
		coworker.scale = Vector3.ONE * 0.82
	_actor({"body": "round", "face": "serio", "hair": "de_lado", "acc": "lentes", "top": "camisa", "top_color": 2},
		Vector3(2.08, 0, -0.86), -0.24)
	_lead = _actor(look, Vector3(0.48, 0, 0.79), 0.86)
	_lead.set_mood("sad")
	_lead.pushing = true
	_box(_lead, Vector3(0, 0.55, 0.39), Vector3(0.40, 0.32, 0.31), COPPER)
	_box(_lead, Vector3(0, 0.706, 0.39), Vector3(0.12, 0.023, 0.30), PAPER)


func _street(night: bool) -> void:
	_frame(Vector3(0, 0.63, 0.08), Vector3(1.25, 2.75, 9.8), 8.35)
	var asphalt := Color("4b6466") if night else Color("788b80")
	_box(_world, Vector3(0, -0.21, 0), Vector3(50, 0.34, 12), asphalt)
	_box(_world, Vector3(0, -0.056, -0.51), Vector3(48, 0.10, 1.67), Color("baab8e"))
	for i in 3:
		var tile := Node3D.new()
		_world.add_child(tile)
		tile.position.x = -8.0 + i * 8.0
		_scenery.append(tile)
		for j in 3:
			var x := -2.7 + 2.67 * j
			var tint: Color = [Color("c9a673"), Color("879b82"), Color("c8b593")][j]
			_box(tile, Vector3(x, 1.25, -2.2), Vector3(2.55, 2.50, 1.21), tint)
			_box(tile, Vector3(x, 2.52, -2.2), Vector3(2.65, 0.12, 1.36), tint.darkened(0.16))
			_box(tile, Vector3(x - 0.43, 1.42, -1.57), Vector3(0.94, 0.74, 0.123), DARK)
			_box(tile, Vector3(x - 0.43, 1.43, -1.497), Vector3(0.77, 0.61, 0.03), Color("a68156") if night else Color("a4b7a6"))
			_box(tile, Vector3(x + 0.62, 0.77, -1.55), Vector3(0.57, 1.53, 0.105), tint.darkened(0.29))
			_box(tile, Vector3(x + 0.72, 0.81, -1.48), Vector3(0.054, 0.054, 0.02), PAPER)
			_box(tile, Vector3(x, 0.01, 1.46), Vector3(0.82, 0.015, 0.044), PAPER)
	var direction := -1.0 if to_home else 1.0
	_lead = _actor(look, Vector3(0, 0, 0.44), direction * 0.94)
	_lead.walking = true
	if _rain:
		_starting_x = -3.15
		_lead.position.x = _starting_x
		_lead.set_mood("sad")
		_vehicle = _make_transport("vocho", true)
		_vehicle.position = Vector3(5.6, 0, 1.72)
	if chapter == "travel" and transport != "pie":
		_vehicle = _make_transport(transport, night)
		_vehicle.position = Vector3(0.14 * direction, 0, 0.39)
		_vehicle.rotation.y = 0.0 if direction > 0.0 else PI
		_lead.walking = false
		if transport == "vocho":
			_lead.hide()
		else:
			_lead.position = _vehicle.position + Vector3(-0.17 * direction, 0.23, -0.04)
			_lead.pushing = true


func _letter() -> void:
	_frame(Vector3(-0.1, 0.73, 0.0), Vector3(3.0, 5.7, 9.0), 7.3)
	_box(_world, Vector3(0, -0.15, 0), Vector3(11, 0.3, 8), Color("ab9173"))
	_box(_world, Vector3(0.17, 1.16, -2.42), Vector3(8, 2.32, 0.17), Color("dfbd8e"))
	_box(_world, Vector3(0.55, .49, 0.0), Vector3(2.32, .15, 1.59), PINE)
	for x: float in [-0.42, 1.5]:
		_box(_world, Vector3(x, .238, 0), Vector3(.16, .47, 1.27), DARK)
	_furniture = _box(_world, Vector3(0.49, .585, -0.012), Vector3(1.32, .032, .94), PAPER)
	_furniture.rotation.y = 0.18
	for i in 5:
		_box(_furniture, Vector3(0.026, 0.021, (i - 2) * 0.115), Vector3(0.82 - (i % 2) * 0.135, .008, .023), Color("867058"))
	_actor(Art.grandpa_look(), Vector3(-2.19, 0, -0.13), 0.46).set_mood("smile")
	_lead = _actor(look, Vector3(1.77, 0, 0.58), -0.62)
	_lead.set_mood("think")


func _storefront() -> void:
	var menu := chapter == "menu"
	var ending := chapter == "opening"
	_frame(Vector3(-1.5, .48, 0.42), Vector3(3.95, 3.4, 9.0), 8.75)
	_box(_world, Vector3(-0.5, -0.45, 0), Vector3(22, .45, 21), Color("d2b788"))
	_box(_world, Vector3(-0.6, -0.18, 4.02), Vector3(19, .10, 2.16), Color("7f8f7e"))
	_model(BUILDING, _world, Vector3.ZERO)
	var facade := _model(FACADE, _world, Vector3.ZERO)
	var label := Label3D.new()
	label.text = L.t("iso_materials")
	label.font = UI.f_ui_bold
	label.font_size = 48
	label.pixel_size = 0.0045
	label.modulate = PAPER
	label.outline_size = 0
	facade.add_child(label)
	label.position = Vector3(-1.226, 2.11, 2.743)
	_shutter = SHUTTER.new()
	_shutter.initial_height = 0.28 if menu else 0.39
	facade.add_child(_shutter)
	_starting_x = -5.4 if menu else (-4.48 if not ending else -1.83)
	_lead = _actor(look, Vector3(_starting_x, 0, 3.24), 1.1)
	_vehicle = _model(WHEELBARROW, _world, Vector3(-0.12, 0, 3.22))
	if menu:
		_lead.walking = true
		_lead.pushing = true
	elif ending:
		_lead.rotation.y = 0.41
		_lead.set_mood("smile")


func _process(delta: float) -> void:
	_t += delta
	match chapter:
		"office":
			_lead.position.x = move_toward(_lead.position.x, 2.95, delta * 0.72)
			_lead.walking = _lead.position.x < 2.94
		"rain":
			_lead.position.x = -3.15 + fmod(_t * 0.92, 6.81)
			_vehicle.position.x = 5.6 - fmod(_t * 4.0 + 1.3, 12)
			_vehicle.rotation.y = PI
			queue_redraw()
		"letter":
			_furniture.position.y = 0.585 + minf(_t, 0.84) * 0.064
			_furniture.rotation.x = minf(_t, 0.84) * 0.24
		"arrival":
			_lead.position.x = move_toward(_lead.position.x, -1.63, delta * 1.14)
			_lead.walking = _lead.position.x < -1.65
			if not _lead.walking:
				_lead.rotation.y = lerp_angle(_lead.rotation.y, 0.135, minf(delta * 5.0, 1.0))
		"opening":
			if _t > 0.3 and not _wave_started:
				_wave_started = true
				_lead.wave(1.2)
				_shutter.move_to(true)
		"menu":
			_lead.position.x = _starting_x + fmod(_t * 1.03, 9.4)
			_vehicle.position.x = _lead.position.x + 1.10
		"travel":
			var direction := -1.0 if to_home else 1.0
			for i in _scenery.size():
				var offset := float(i) * 8.0 - fposmod(_t * (1.25 if transport == "pie" else 2.55) * direction, 8.0)
				_scenery[i].position.x = offset - 8.0
			for wheel in _wheels:
				wheel.rotate_object_local(Vector3.FORWARD, delta * 7.2 * direction)
			if _vehicle:
				_vehicle.position.y = sin(_t * 13.0) * 0.017
				if _lead.visible:
					_lead.position.y = _vehicle.position.y + 0.23


func _draw() -> void:
	if not _rain:
		return
	for i in 55:
		var y := fmod(_t * 242.0 + i * 47.0, 289.0)
		var x := fposmod(i * 79.3 - y * 0.23, 370.0)
		draw_line(Vector2(x, y) - Vector2(-3, 10), Vector2(x, y), Color(0.75, 0.85, 0.95, 0.47), 1.14, true)
	for i in 6:
		var x := 26.0 + i * 57.0
		var a := fmod(_t * 2.3 + i * 0.41, 1.0)
		draw_arc(Vector2(x, 224 + i % 3 * 12), 3.0 + a * 8.0, PI, TAU, 10, Color(0.87, 0.93, 1.0, 0.50 * (1.0 - a)), 1.0, true)


func _make_transport(kind: String, night: bool) -> Node3D:
	var root := Node3D.new()
	_world.add_child(root)
	var short := kind != "vocho"
	var spread := 0.41 if short else 0.69
	for x: float in [-spread, spread]:
		for z: float in [0.18] if short else [-0.38, 0.38]:
			var wheel := Node3D.new()
			root.add_child(wheel)
			wheel.position = Vector3(x, 0.203 if short else 0.227, z)
			_wheels.append(wheel)
			var tire := CylinderMesh.new()
			tire.top_radius = 0.195 if short else 0.222
			tire.bottom_radius = tire.top_radius
			tire.height = 0.075 if short else 0.142
			tire.radial_segments = 16
			var instance := _mesh(wheel, tire, Vector3.ZERO, Color("333c39"))
			instance.rotation.x = PI / 2.0
			for i in 4:
				var spoke := _box(wheel, Vector3(0, 0, 0.068), Vector3(0.29, 0.021, 0.023), Color("b3b8a0"))
				spoke.rotation.z = i * PI / 4.0
	if short:
		_box(root, Vector3(0, 0.34, 0.17), Vector3(0.89, 0.126, 0.137), COPPER)
		_box(root, Vector3(0.29, 0.53, 0.17), Vector3(0.10, 0.52, 0.09), DARK).rotation.z = -0.24
		_box(root, Vector3(0.29, 0.775, 0.17), Vector3(0.135, 0.068, 0.34), DARK)
		_box(root, Vector3(-0.159, 0.49, 0.17), Vector3(0.302, 0.084, 0.186), DARK)
		if kind == "moto":
			_box(root, Vector3(0.0, 0.43, 0.17), Vector3(0.48, 0.24, 0.268), GREEN)
	else:
		_box(root, Vector3(0, 0.385, 0), Vector3(1.96, 0.42, 0.87), COPPER)
		_box(root, Vector3(-0.06, 0.688, 0), Vector3(0.91, 0.35, 0.76), COPPER.darkened(0.1))
		_box(root, Vector3(0.116, 0.694, 0.39), Vector3(0.59, 0.21, 0.025), Color("729590"))
		for z: float in [-0.26, 0.26]:
			_box(root, Vector3(0.986, 0.412, z), Vector3(0.022, 0.117, 0.147), PAPER)
		if night:
			var headlight := SpotLight3D.new()
			headlight.light_color = Color("fff0c1")
			headlight.light_energy = 2.2
			headlight.spot_range = 3.25
			headlight.spot_angle = 29.0
			headlight.position = Vector3(1.03, 0.40, 0)
			headlight.rotation.y = -PI / 2.0
			root.add_child(headlight)
	return root


func _actor(person_look: Dictionary, pos: Vector3, yaw: float) -> PERSON:
	var node := PERSON.new()
	node.setup(person_look)
	node.position = pos
	node.rotation.y = yaw
	_world.add_child(node)
	return node


func _model(scene: PackedScene, parent: Node3D, pos: Vector3) -> Node3D:
	var node := scene.instantiate() as Node3D
	node.position = pos
	parent.add_child(node)
	return node


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, pos, color)


func _mesh(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if not _paint.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.86
		_paint[color] = material
	node.mesh = mesh
	node.material_override = _paint[color]
	node.position = pos
	parent.add_child(node)
	return node
