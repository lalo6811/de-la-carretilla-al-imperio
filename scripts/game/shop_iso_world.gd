extends Node2D
## Local inicial en 3D. Los pedidos, existencias y etapas vienen de Game.

signal customer_tapped(c: Dictionary)
signal visitor_tapped
signal driver_tapped(vid: int)
signal inventory_tapped
signal expansion_tapped
signal facade_tapped

const VIEW_SIZE := Vector2i(360, 320)
const PERSON := preload("res://scripts/core/person_3d.gd")
const LABEL_SIZE := 14
const LABEL_HEIGHT := 28.0
const LABEL_ROW := 21.0
const DOOR := Vector3(-1.25, 0.0, 3.15)
const COUNTER := Vector3(-3.65, 0.0, -0.65)
const DIRT := [
	Vector3(-4.4, 0, 0.34), Vector3(-2.2, 0, -1.65), Vector3(-0.15, 0, -1.05),
	Vector3(-3.41, 0, 1.57), Vector3(-1.55, 0, 0.95), Vector3(0.05, 0, 1.65),
]
const STOCK_IDS := ["arena", "cemento"]
const BUILDING := preload("res://assets/models/local/local_inicial.glb")
const FACADE := preload("res://assets/models/local/fachada_local.glb")
const SHUTTER := preload("res://scripts/game/shutter_3d.gd")
const SHUTTER_TRAVEL_TIME := SHUTTER.TRAVEL_TIME
const ANNEX := preload("res://assets/models/local/anexo_local.glb")
const WHEELBARROW := preload("res://assets/models/local/carretilla.glb")
const SHOP_COUNTER := preload("res://assets/models/local/mostrador.glb")
const SHELVING := preload("res://assets/models/local/anaquel.glb")
const INK := Color("233c36")
const PAPER := Color("fff2ce")
const GOLD := Color("ffcf61")
const TEAL := Color("367760")
const WOOD := Color("805739")
const SAND := Color("d6aa6c")

var selected_cid := -1
var _viewport: SubViewport
var _display: Sprite2D
var _view_height := VIEW_SIZE.y
var _render_scale := 2 if OS.has_feature("mobile") else 3
var _camera: Camera3D
var _scene: Node3D
var _facade: Node3D
var _shutter: SHUTTER
var _shutter_open := false
var _annex: Node3D
var _lot: Node3D
var _stock: Node3D
var _dirt: Node3D
var _player: Node3D
var _clerk: Node3D
var _visitor: Node3D
var _materials := {}
var _customers := {}
var _drivers := {}
var _stock_amounts := {}
var _stock_delta_time := {}
var _stock_deltas := {}
var _last_dirt: Array = []
var _trash_nodes := {}
var _stage := -1
var _arrival := false
var _serve_time := 0.0
var _wants_redraw := false
var _outside := false
var _view_toggle_enabled := false


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(VIEW_SIZE.x, _view_height) * _render_scale
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)

	_display = Sprite2D.new()
	_display.texture = _viewport.get_texture()
	_display.centered = false
	_display.show_behind_parent = true
	_display.scale = Vector2.ONE / float(_render_scale)
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_display)

	_scene = Node3D.new()
	_viewport.add_child(_scene)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("e7cc9b")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff6e5")
	environment.environment.ambient_light_energy = 0.34
	_scene.add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-57, -32, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.69
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 24.0
	_scene.add_child(sun)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.far = 55.0
	_scene.add_child(_camera)
	_camera.make_current()

	_build_local()
	set_exterior(false, false)
	_annex = Node3D.new()
	_annex.name = "Ampliacion"
	_scene.add_child(_annex)
	_build_annex()
	_stock = Node3D.new()
	_scene.add_child(_stock)
	_dirt = Node3D.new()
	_scene.add_child(_dirt)

	_player = _person(Game.s["look"])
	_player.position = COUNTER
	_arrival = Game.has_meta("arrive") and Game.get_meta("arrive")
	if _arrival:
		Game.set_meta("arrive", false)
		_player.position = DOOR
	_clerk = _person({"top_color": 4, "hair": "coleta"})
	_clerk.position = Vector3(-4.6, 0, 0.25)
	_visitor = _person({"top_color": 6, "acc": "sombrero", "face": "bigote"})
	_visitor.position = Vector3(-4.15, 0, 2.0)

	Game.changed.connect(_refresh)
	Game.visitor_changed.connect(_refresh)
	Game.customer_arrived.connect(_on_arrived)
	Game.customer_left.connect(_on_left)
	for c in Game.customers + Game.clerk_customers:
		_on_arrived(c, true)
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(_display):
		_display.texture = null


func set_exterior(outside: bool, can_toggle: bool) -> void:
	_outside = outside
	_view_toggle_enabled = can_toggle
	_facade.visible = outside
	_frame_shop()
	queue_redraw()


func _frame_shop() -> void:
	var expanded := _stage >= 2
	var focus := Vector3(-0.55 if expanded else -2.05, 0.72 if _outside else 0.18, 0.18)
	var angle := Vector3(6.55, 5.12, 12.9) if _outside else Vector3(10.5, 10.55, 9.85)
	_camera.position = focus + angle
	_camera.look_at(focus)
	_camera.size = 11.75 if expanded else 9.85


func set_view_height(height: int) -> void:
	_view_height = height
	if is_instance_valid(_viewport):
		_viewport.size = Vector2i(VIEW_SIZE.x, height) * _render_scale
		queue_redraw()


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		_materials[color] = material
	return _materials[color]


func _piece(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(color)
	parent.add_child(instance)
	instance.position = pos
	return instance


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _piece(parent, mesh, pos, color)


func _round(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, top_radius := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 0
	return _piece(parent, mesh, pos, color)


func _sign(parent: Node3D, pos: Vector3, text: String, color: Color, size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = UI.f_ui_bold
	label.font_size = 48
	label.pixel_size = size
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	parent.add_child(label)
	label.position = pos


func _build_local() -> void:
	var asphalt := Color("6c7d76")
	_box(_scene, Vector3(-0.6, -0.55, 0), Vector3(28, 0.65, 26), Color("c7ab80"))
	_box(_scene, Vector3(-0.6, -0.22, 4.1), Vector3(19, 0.1, 2.1), asphalt)
	for i in 5:
		_box(_scene, Vector3(i * 2.45 - 5.6, -0.15, 4.12), Vector3(1.2, 0.018, 0.035), Color("c8c6a2"))

	var building := _place_model(_scene, BUILDING, Vector3.ZERO)
	_sign(building, Vector3(-2.05, 1.71, -2.853), L.t("iso_materials"), PAPER, 0.005)
	_facade = _place_model(_scene, FACADE, Vector3.ZERO)
	_sign(_facade, Vector3(-1.226, 2.11, 2.742), L.t("iso_materials"), PAPER, 0.0044)
	_build_shutter()

	var fixtures := Node3D.new()
	fixtures.name = "Mobiliario"
	_scene.add_child(fixtures)
	_place_model(fixtures, SHOP_COUNTER, Vector3(-3.0, 0, -0.25))
	_place_model(fixtures, SHELVING, Vector3(-3.64, 0, -2.41))
	_place_model(fixtures, WHEELBARROW, Vector3(-4.20, 0, 2.06))
	_pallet(fixtures, Vector3(-0.58, 0, -2.11), 1.78, 1.07)
	_pallet(fixtures, Vector3(0.25, 0, 0.4), 1.08, 1.55)

	_lot = Node3D.new()
	_scene.add_child(_lot)
	_box(_lot, Vector3(2.48, -0.21, -0.8), Vector3(2.94, 0.025, 4.48), Color("b59a72"))
	for i in 3:
		_box(_lot, Vector3(1.18 + i * 1.13, 0.23, -2.94), Vector3(0.085, 0.66, 0.12), WOOD)
	_box(_lot, Vector3(2.35, 0.33, -2.94), Vector3(2.57, 0.1, 0.12), WOOD)
	var plant := Vector3(4.05, -0.11, 1.7)
	_round(_scene, plant + Vector3.UP * 0.15, 0.19, 0.3, Color("b76544"), 0.25)
	_round(_scene, plant + Vector3.UP * 0.48, 0.23, 0.44, TEAL, 0.065)
	_round(_scene, plant + Vector3(0.16, 0.49, 0.02), 0.15, 0.33, Color("659258"), 0.025)


func _build_shutter() -> void:
	_shutter_open = Game.shop_open()
	_shutter = SHUTTER.new()
	_shutter.initial_height = SHUTTER.OPEN_Y if _shutter_open else SHUTTER.CLOSED_Y
	_facade.add_child(_shutter)


func _sync_shutter() -> void:
	var open := Game.shop_open()
	if _shutter_open != open:
		_shutter_open = open
		_shutter.move_to(open)


func _place_model(parent: Node3D, model: PackedScene, pos: Vector3) -> Node3D:
	var instance := model.instantiate() as Node3D
	instance.position = pos
	parent.add_child(instance)
	return instance


func _pallet(parent: Node3D, pos: Vector3, width: float, depth: float) -> void:
	for i in 4:
		var x := width * (float(i) - 1.5) / 4.0
		_box(parent, pos + Vector3(x, 0.06, 0), Vector3(width * 0.21, 0.12, depth), WOOD)


func _build_annex() -> void:
	var building := _place_model(_annex, ANNEX, Vector3.ZERO)
	_sign(building, Vector3(2.50, 1.468, -2.851), L.t("iso_shelves"), PAPER, 0.0035)
	var shelf := _place_model(_annex, SHELVING, Vector3(2.5, 0, -2.38))
	shelf.scale.x = 1.12
	_pallet(_annex, Vector3(2.76, 0, -0.35), 1.9, 1.02)


func _person(look: Dictionary) -> Node3D:
	var person := PERSON.new()
	person.setup(look)
	person.rotation_degrees.y = 35.0
	_scene.add_child(person)
	return person


func _refresh() -> void:
	_sync_shutter()
	if _stage != Game.shop_stage():
		_stage = Game.shop_stage()
		_annex.visible = _stage >= 2
		_lot.visible = not _annex.visible
		_frame_shop()
		_wants_redraw = true
	if _last_dirt != Game.s["dirt"]:
		_last_dirt = Game.s["dirt"].duplicate()
		_refresh_trash()
		_wants_redraw = true

	var amounts := {}
	for id in ["arena", "cemento", "grava", "cal", "clavos"]:
		var count := Game.inv_qty(id)
		amounts[id] = count
		if id in STOCK_IDS and _stock_amounts.has(id) and count != _stock_amounts[id]:
			_stock_deltas[id] = count - int(_stock_amounts[id])
			_stock_delta_time[id] = 1.9
	if amounts != _stock_amounts:
		_stock_amounts = amounts
		_rebuild_stock()
		_wants_redraw = true

	_player.visible = not Game.player_away()
	_clerk.visible = int(Game.s["clerks"]) > 0
	_visitor.visible = Game.visitor_active
	_sync_drivers()


func _refresh_trash() -> void:
	for idx: int in _trash_nodes.keys():
		if idx in _last_dirt:
			continue
		var pile: Node3D = _trash_nodes[idx]
		_trash_nodes.erase(idx)
		var clean := pile.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		clean.set_parallel(true)
		clean.tween_property(pile, "scale", Vector3.ONE * 0.04, 0.22)
		clean.tween_property(pile, "position:y", pile.position.y + 0.32, 0.22)
		clean.chain().tween_callback(pile.queue_free)
	for idx: int in _last_dirt:
		if _trash_nodes.has(idx):
			continue
		var pile := Node3D.new()
		pile.name = "Basura_%d" % idx
		pile.position = DIRT[idx]
		pile.rotation.y = deg_to_rad(idx * 19.0)
		_dirt.add_child(pile)
		_trash_nodes[idx] = pile
		_build_trash(pile, idx)


func _build_trash(pile: Node3D, idx: int) -> void:
	var bag := Color("4c6250")
	var paper := Color("f0deaf")
	var cardboard := Color("aa663a")
	var broken_tile := Color("b75e48")
	match idx:
		0, 4:
			var size := 1.0 if idx == 0 else 0.89
			_round(pile, Vector3(0, 0.145 * size, 0), 0.24 * size, 0.29 * size, bag, 0.171 * size)
			_round(pile, Vector3(0, 0.33 * size, 0), 0.174 * size, 0.13 * size, bag.lightened(0.12), 0.049 * size)
			_box(pile, Vector3(0, 0.411 * size, 0), Vector3(0.13, 0.072, 0.11), bag.lightened(0.24))
			_box(pile, Vector3(-0.26, 0.056, 0.137), Vector3(0.27, 0.10, 0.17), paper).rotation.y = 0.49
		1, 3:
			_box(pile, Vector3(0, 0.132, 0), Vector3(0.49, 0.264, 0.36), cardboard)
			_box(pile, Vector3(0, 0.269, 0), Vector3(0.485, 0.028, 0.12), paper.darkened(0.23))
			_box(pile, Vector3(-0.157, 0.31, -0.102), Vector3(0.22, 0.04, 0.16), cardboard.lightened(0.17)).rotation.z = 0.46
			_box(pile, Vector3(0.18, 0.065, 0.242), Vector3(0.281, 0.13, 0.132), paper).rotation.y = -0.44
		_:
			for i in 4:
				var block := _box(pile, Vector3((i % 2 - 0.5) * 0.26, 0.065 + (i / 2.0) * 0.035, 0.112 - 0.10 * i),
					Vector3(0.264, 0.115, 0.214), broken_tile.lightened(i * 0.09))
				block.rotation_degrees = Vector3(i * 9.0, i * 24.0, 12.0 - i * 5.0)
			_box(pile, Vector3(0.142, 0.09, 0.24), Vector3(0.22, 0.08, 0.19), paper).rotation.y = 0.49


func _clear_pieces(parent: Node3D) -> void:
	for node in parent.get_children():
		parent.remove_child(node)
		node.queue_free()


func _rebuild_stock() -> void:
	_clear_pieces(_stock)
	for i in mini(int(_stock_amounts["arena"]), 8):
		var pos := Vector3(-1.11 + (i % 4) * 0.35, 0.27 + floorf(float(i) / 4.0) * 0.29, -1.97)
		_round(_stock, pos, 0.135, 0.28, Color("ad6c43"), 0.158)
		_round(_stock, pos + Vector3.UP * 0.138, 0.136, 0.046, SAND, 0.149)
	for i in mini(int(_stock_amounts["cemento"]), 8):
		var pos := Vector3(0.24, 0.211 + floorf(float(i) / 3.0) * 0.17, -0.05 + (i % 3) * 0.45)
		_box(_stock, pos, Vector3(0.76, 0.17, 0.36), PAPER)
		_box(_stock, pos + Vector3(0.0, 0.087, 0), Vector3(0.2, 0.01, 0.36), TEAL)
	for i in mini(int(_stock_amounts["grava"]), 4):
		var pos := Vector3(-1.18 + i * 0.36, 0.23, -2.44)
		_round(_stock, pos, 0.135, 0.21, Color("677b71"), 0.15)
		_round(_stock, pos + Vector3.UP * 0.11, 0.135, 0.038, Color("9d9c89"))
	for i in mini(int(_stock_amounts["cal"]), 3):
		_box(_stock, Vector3(-3.22 - i * 0.38, 0.832, -2.4), Vector3(0.34, 0.18, 0.46), Color("e7daa3"))
	for i in mini(int(_stock_amounts["clavos"]), 4):
		_box(_stock, Vector3(-4.24 + i * 0.32, 1.4, -2.42), Vector3(0.28, 0.24, 0.35), Color("a97448"))


func _sync_drivers() -> void:
	var available := []
	for v: Dictionary in Game.s["fleet"]:
		if v["driver"] and v["trip"] == null:
			available.append(int(v["id"]))
	for vid in _drivers.keys():
		if vid not in available:
			_drivers[vid].queue_free()
			_drivers.erase(vid)
	for vid in available:
		if not _drivers.has(vid):
			_drivers[vid] = _person({"top_color": 5, "acc": "gorra"})
		var driver: Node3D = _drivers[vid]
		var index := available.find(vid)
		driver.position = Vector3(1.5 + float(index % 3) * 0.75, 0, 2.15 - floorf(float(index) / 3.0) * 0.55)


func _queue_position(c: Dictionary) -> Vector3:
	if c.has("clerk"):
		var slot := Game.clerk_customers.find(c)
		return Vector3(-4.6 + maxf(slot, 0) * 0.7, 0.0, 1.08)
	var slot := Game.customers.find(c)
	return Vector3(-2.0 + maxf(slot, 0) * 0.66, 0.0, 0.25 + maxf(slot, 0) * 0.47)


func _on_arrived(c: Dictionary, instant := false) -> void:
	var person := _person(c["look"])
	person.position = _queue_position(c) if instant else DOOR
	_customers[c["cid"]] = {"c": c, "person": person, "leaving": false}
	if not instant and is_visible_in_tree():
		Sfx.play("bell")


func _on_left(c: Dictionary, happy: bool) -> void:
	var cid: int = c["cid"]
	if not _customers.has(cid):
		return
	_customers[cid]["leaving"] = true
	var actor: Node3D = _customers[cid]["person"]
	actor.set_mood("happy" if happy else "sad", 1.5)
	if selected_cid == cid:
		selected_cid = -1
	if happy and is_visible_in_tree() and not _outside:
		var person: Node3D = _customers[cid]["person"]
		var paid := int(c.get("_paid", c["price"]))
		UI.float_text(self, _project(person.position + Vector3.UP * 1.7) - Vector2(20, 0), "+" + UI.money(paid), GOLD)


func play_serve_anim() -> void:
	_serve_time = 0.8
	_player.wave(0.7)


func _process(delta: float) -> void:
	_serve_time = maxf(0.0, _serve_time - delta)
	var target := COUNTER + (Vector3(0.45, 0, 0.1) if _serve_time > 0.32 else Vector3.ZERO)
	var next_step := Vector3(-4.15, 0, 0.98) if _arrival and _player.position.z > 1.02 else target
	_move_person(_player, next_step, delta, 3.7)
	if _player.position.distance_to(target) < 0.05:
		_arrival = false
	for cid in _customers.keys():
		var data: Dictionary = _customers[cid]
		var person: Node3D = data["person"]
		var destination := DOOR if data["leaving"] else _queue_position(data["c"])
		_move_person(person, destination, delta, 3.0)
		if data["leaving"] and person.position.distance_to(DOOR) < 0.08:
			person.queue_free()
			_customers.erase(cid)
		_wants_redraw = true
	for id in _stock_delta_time.keys():
		_stock_delta_time[id] = float(_stock_delta_time[id]) - delta
		if _stock_delta_time[id] <= 0.0:
			_stock_delta_time.erase(id)
		_wants_redraw = true
	if _wants_redraw:
		queue_redraw()
		_wants_redraw = false


func _move_person(person: Node3D, target: Vector3, delta: float, speed: float) -> void:
	var difference := target - person.position
	person.walking = difference.length_squared() > 0.008
	person.position = person.position.move_toward(target, delta * speed)
	var facing := atan2(difference.x, difference.z) if person.walking else 0.63
	person.rotation.y = lerp_angle(person.rotation.y, facing, minf(1.0, delta * 10.0))


func _project(pos: Vector3) -> Vector2:
	return _camera.unproject_position(pos) / float(_render_scale)


func _pill_rect(center: Vector2, text: String, size: int) -> Rect2:
	var width := UI.f_ui_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 20.0
	return Rect2(center - Vector2(width / 2.0, LABEL_HEIGHT / 2.0), Vector2(width, LABEL_HEIGHT))


func _pill(rect: Rect2, text: String, bg: Color, fg: Color, size: int = LABEL_SIZE) -> void:
	var font: Font = UI.f_ui_bold
	draw_style_box(UI.sb(bg, bg, 0, 0, false, 8), rect)
	var baseline := rect.position.y + (rect.size.y - font.get_height(size)) * 0.5 + font.get_ascent(size)
	draw_string(font, Vector2(rect.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, fg)


func _stock_text(id: String) -> String:
	var count := int(_stock_amounts.get(id, 0))
	return "%s  %d" % [L.t("item_" + id).capitalize(), count]


func _stock_rect(id: String) -> Rect2:
	return _pill_rect(Vector2(57 if id == "arena" else 161, _view_height - LABEL_ROW), _stock_text(id), LABEL_SIZE)


func _expansion_rect() -> Rect2:
	return _pill_rect(Vector2(294, _view_height - LABEL_ROW), L.t("iso_expand"), LABEL_SIZE)


func _view_toggle_text() -> String:
	return L.t("iso_inside") if _outside else L.t("iso_facade")


func _view_toggle_rect() -> Rect2:
	return _pill_rect(Vector2(294, _view_height - 59.0), _view_toggle_text(), LABEL_SIZE)


func _customer_rect(person: Node3D, c: Dictionary) -> Rect2:
	var above := _project(person.position + Vector3.UP * 1.65)
	return _pill_rect(above, c["name"], LABEL_SIZE)


func _dirt_rect(idx: int) -> Rect2:
	var bottom := _project(DIRT[idx])
	var top := _project(DIRT[idx] + Vector3.UP * 0.48)
	return Rect2(top - Vector2(21, 15), Vector2(42, bottom.y - top.y + 27))


func tutorial_target() -> Rect2:
	if not _outside and _stage == 0 and not _last_dirt.is_empty():
		return _dirt_rect(int(_last_dirt[0])).grow(5)
	return Rect2()


func _draw() -> void:
	if not is_instance_valid(_camera):
		return
	if _view_toggle_enabled:
		_pill(_view_toggle_rect(), _view_toggle_text(), INK, PAPER)
	if _outside:
		return
	for id: String in STOCK_IDS:
		var rect := _stock_rect(id)
		var changing := _stock_delta_time.has(id)
		_pill(rect, _stock_text(id), GOLD if changing else INK, INK if changing else PAPER)
		if changing:
			var delta := int(_stock_deltas[id])
			var text := ("+" if delta > 0 else "") + str(delta)
			var center := rect.get_center() - Vector2(0, 34)
			_pill(_pill_rect(center, text, LABEL_SIZE), text, Color("9f5139"), PAPER)
	if _stage == 1 and int(Game.s["tutorial"]) >= 2:
		_pill(_expansion_rect(), L.t("iso_expand"), GOLD, INK)
	for idx: int in _last_dirt:
		var floor_pos := _project(DIRT[idx])
		var tip := _project(DIRT[idx] + Vector3.UP * 0.53)
		draw_set_transform(floor_pos, 0.0, Vector2(1.0, 0.48))
		draw_arc(Vector2.ZERO, 12.5, 0, TAU, 24, Color("996236"), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		draw_circle(tip, 8.0, GOLD, true, -1, true)
		draw_polyline(PackedVector2Array([tip - Vector2(3, 1), tip + Vector2(0, 2), tip + Vector2(3, -1)]), INK, 1.8, true)
	for data: Dictionary in _customers.values():
		if data["leaving"] or data["c"].has("clerk"):
			continue
		var c: Dictionary = data["c"]
		var point := _customer_rect(data["person"], c)
		var on := selected_cid == int(c["cid"])
		_pill(point, c["name"], GOLD if on else PAPER, INK)


func handle_tap(pos: Vector2) -> void:
	if _view_toggle_enabled and _view_toggle_rect().grow(5).has_point(pos):
		facade_tapped.emit()
		return
	if _outside:
		return
	for id: String in STOCK_IDS:
		if _stock_rect(id).grow(4).has_point(pos):
			inventory_tapped.emit()
			return
	if _stage == 1 and int(Game.s["tutorial"]) >= 2 and _expansion_rect().grow(4).has_point(pos):
		expansion_tapped.emit()
		return
	var dirt_idx := -1
	var best_distance := INF
	for idx: int in _last_dirt:
		var marker := _dirt_rect(idx)
		if marker.has_point(pos):
			var distance := marker.get_center().distance_squared_to(pos)
			if distance < best_distance:
				dirt_idx = idx
				best_distance = distance
	if dirt_idx >= 0:
		if Game.clean_spot(dirt_idx):
			UI.float_text(self, pos, "-1 " + L.t("energy"), GOLD)
		return
	for data: Dictionary in _customers.values():
		var c: Dictionary = data["c"]
		if data["leaving"] or c.has("clerk"):
			continue
		var person: Node3D = data["person"]
		if _customer_rect(person, c).grow(4).has_point(pos) or _person_rect(person).has_point(pos):
			selected_cid = int(c["cid"])
			customer_tapped.emit(c)
			return
	if _visitor.visible and _person_rect(_visitor).has_point(pos):
		visitor_tapped.emit()
		return
	for vid in _drivers:
		if _person_rect(_drivers[vid]).has_point(pos):
			driver_tapped.emit(vid)
			return


func _person_rect(person: Node3D) -> Rect2:
	return Rect2(_project(person.position + Vector3.UP * 1.5) - Vector2(15, 3), Vector2(30, 49))
