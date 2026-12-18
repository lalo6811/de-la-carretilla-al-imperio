extends Node2D
## Presenta el personaje 3D en las escenas con decorado plano y en la interfaz.

const RIG := preload("res://scripts/core/person_3d.gd")
const BODY_SIZE := Vector2(144, 202)
## La vista 2D conserva las unidades que usan las filas, el transporte y las escenas antiguas.
const B := {"head": Vector2(0, -143), "hr": 29.0}

var look: Dictionary
var walking := false
var pushing := false
var shoveling := false
var mood := "idle"
var portrait := false
var preview_width := 0.0
var _mood_seconds := 0.0
var _needs_shovel := false
var _rig: RIG
var _viewport: SubViewport
var _camera: Camera3D
var _sprite: Sprite2D
var _display_scale: Vector2


func setup(value: Dictionary) -> void:
	look = value


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(112, 112) if portrait else Vector2i(144, 202)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if portrait else SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)

	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff5e0")
	environment.environment.ambient_light_energy = 0.62
	_viewport.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-41, -26, 0)
	light.light_energy = 0.73
	_viewport.add_child(light)

	_rig = RIG.new()
	_rig.setup(look)
	_rig.rotation.y = 0.33 if portrait else 0.68
	_viewport.add_child(_rig)
	if mood != "idle":
		_rig.set_mood(mood, _mood_seconds)
	else:
		mood = _rig.mood
	if _needs_shovel:
		_rig.give_shovel()

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 0.73 if portrait else 1.46
	_viewport.add_child(_camera)
	var focus := Vector3(0, 1.064, 0.005) if portrait else Vector3(0, 0.69, 0.01)
	_camera.position = focus + Vector3(0, 0.31 if portrait else 0.49, 4)
	_camera.look_at(focus)
	_camera.make_current()

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _viewport.get_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var extent := Vector2.ONE * preview_width if portrait else BODY_SIZE
	_display_scale = extent / Vector2(_viewport.size)
	_sprite.scale = _display_scale
	_sprite.position = Vector2.ZERO if portrait else -_camera.unproject_position(Vector3.ZERO) * _display_scale
	add_child(_sprite)
	if portrait:
		_rig.set_process(false)
		set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_sprite):
		_sprite.texture = null


func _process(_delta: float) -> void:
	_rig.walking = walking
	_rig.pushing = pushing
	_rig.shoveling = shoveling
	_rig.rotation.y = 1.02 if pushing else (0.97 if walking else 0.68)
	mood = _rig.mood


func set_mood(value: String, seconds := 0.0) -> void:
	mood = value
	_mood_seconds = seconds
	if _rig:
		_rig.set_mood(value, seconds)
		if portrait:
			_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func wave() -> void:
	if _rig:
		_rig.wave()


func give_shovel() -> void:
	_needs_shovel = true
	if _rig:
		_rig.give_shovel()


func animation_time() -> float:
	return _rig.clock if _rig else 0.0


func hands_local() -> Vector2:
	if not _camera:
		return Vector2(33, -94)
	return _sprite.position + _camera.unproject_position(_rig.hand_position()) * _display_scale
