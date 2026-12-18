extends Node2D
## Escenario de la casa.

const FLOOR := 198.0
var bg: Sprite2D
var _stage := -1
var player: Node2D
var ride: Sprite2D
var overlay: Node2D
var _t := 0.0
var _x := 200.0
var _target := 200.0
var _wait := 2.0
var sleeping := 0.0
var _sleep_path_start := Vector2.ZERO
var _was_sleeping := false

class Overlay extends Node2D:
	var world
	func _draw() -> void:
		if world == null or world.sleeping <= 0.0: return
		var a := clampf((1.14 - world.sleeping) * 3.5, 0.0, 0.70)
		if a <= 0.0: return
		draw_rect(Rect2(0, 0, 360, 272), Color(0.07, 0.10, 0.16, a * 0.56))
		for i in 3:
			var y := 56.0 - fmod(world._t * 16.0 + i * 11.0, 31.0)
			draw_string(UI.f_title, Vector2(119 + i * 10, y), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 15 + i * 3, Color("fff4d7"))

func _ready() -> void:
	bg = Sprite2D.new(); bg.centered = false; bg.scale = Vector2(1.0 / 3.0, 1.0 / 3.0)
	add_child(bg)
	_update_background()
	ride = Sprite2D.new(); ride.centered = false; ride.scale = Vector2(1.0 / 3.0, 1.0 / 3.0)
	add_child(ride)
	player = Art.person(Game.s["look"])
	player.scale = Vector2(0.62, 0.62)
	add_child(player)
	overlay = Overlay.new(); overlay.world = self; add_child(overlay)

func _update_background() -> void:
	_stage = Game.house_stage()
	bg.texture = load("res://assets/scenarios/casa_%d.webp" % _stage) as Texture2D


func _process(delta: float) -> void:
	_t += delta
	if _stage != Game.house_stage(): _update_background()
	var tex: String = DB.TRANSPORTS[Game.s["transport"]]["tex"]
	ride.visible = tex != ""
	if ride.visible:
		ride.texture = Art.tex(tex)
		ride.position = Vector2(318 - ride.texture.get_width() / 3.0, 254 - ride.texture.get_height() / 3.0)
	if sleeping > 0.0:
		_update_sleep(delta)
	else:
		if _was_sleeping:
			_was_sleeping = false
			player.rotation = 0.0
			player.set_mood("idle")
		var moving := absf(_x - _target) > 0.6
		if not moving:
			_wait -= delta
			if _wait <= 0.0:
				_target = randf_range(135.0, 216.0)
				_wait = randf_range(2.5, 5.0)
		_x = move_toward(_x, _target, delta * 30.0)
		player.visible = not Game.player_away()
		player.position = Vector2(_x, FLOOR + (_x - 170.0) * 0.24)
		player.walking = moving
		player.scale = Vector2(0.62 * (-1.0 if moving and _target < _x else 1.0), 0.62)
	overlay.queue_redraw()


func _update_sleep(delta: float) -> void:
	if not _was_sleeping:
		_was_sleeping = true
		_sleep_path_start = player.position
	sleeping -= delta
	var approach := clampf((1.60 - sleeping) / 0.48, 0.0, 1.0)
	var lie_down := clampf((1.12 - sleeping) / 0.24, 0.0, 1.0)
	player.visible = true
	player.walking = approach < 1.0
	player.scale = Vector2(0.59, 0.59) if player.walking else Vector2.ONE * lerpf(0.59, 0.47, lie_down)
	player.position = _sleep_path_start.lerp(Vector2(112, 143), approach).lerp(Vector2(88, 129), lie_down)
	player.rotation = lerpf(0.0, 0.53, lie_down)
	if lie_down > 0.0 and player.mood != "sleep":
		player.set_mood("sleep")

func handle_tap(_pos: Vector2) -> void:
	player.set_mood("happy", 1.2)
