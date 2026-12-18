extends Control
## Administrador de pantallas.

const SCREENS := {
	"menu": "res://scripts/screens/menu.gd",
	"slots": "res://scripts/screens/slots.gd",
	"options": "res://scripts/screens/options.gd",
	"creator": "res://scripts/screens/creator.gd",
	"intro": "res://scripts/screens/intro.gd",
	"game": "res://scripts/game/game_screen.gd",
}

# iPhone 16 vertical. En dispositivos se consulta el área segura del sistema.
const IPHONE_16_SIZE := Vector2(393, 852)
const IPHONE_16_INSETS := Vector2(59, 34)

var current: Control
var bg: ColorRect

func _ready() -> void:
	theme = UI.theme
	bg = ColorRect.new()
	bg.color = UI.NIGHT
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tile := TextureRect.new()
	tile.texture = Art.tex("bg_kraft")
	tile.stretch_mode = TextureRect.STRETCH_TILE
	tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.set_anchors_preset(Control.PRESET_FULL_RECT)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tile)
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	Sfx.apply_volume()
	resized.connect(_refresh_safe_area)
	goto("menu")
	_refresh_safe_area.call_deferred()
	if "--autotest" in OS.get_cmdline_user_args():
		add_child((load("res://tools/autotest.gd") as GDScript).new())
	if "--balance" in OS.get_cmdline_user_args():
		add_child((load("res://tools/balancesim.gd") as GDScript).new())
	if "--logictest" in OS.get_cmdline_user_args():
		add_child((load("res://tools/logictest.gd") as GDScript).new())

func goto(screen: String, args: Dictionary = {}) -> void:
	UI.clear_overlay()
	Game.playing = false
	if current:
		current.queue_free()
	var scr: GDScript = load(SCREENS[screen])
	var node: Control = scr.new()
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.theme = UI.theme
	if "args" in node:
		node.args = args
	node.set_meta("main", self)
	Sfx.play_music("game" if screen == "game" else "menu")
	current = node
	_refresh_safe_area()
	add_child(node)
	node.modulate.a = 0.0
	create_tween().tween_property(node, "modulate:a", 1.0, 0.18)

func _refresh_safe_area() -> void:
	var insets := Vector2.ZERO
	if OS.has_feature("mobile"):
		var screen := DisplayServer.window_get_current_screen()
		var screen_size := DisplayServer.screen_get_size(screen)
		var safe_area := DisplayServer.get_display_safe_area()
		if screen_size.y > 0 and safe_area.size.y > 0:
			var scale_y := size.y / float(screen_size.y)
			insets = Vector2(safe_area.position.y, screen_size.y - safe_area.end.y).max(Vector2.ZERO) * scale_y
	else:
		# La ventana de escritorio aproxima el espacio de Dynamic Island y del gesto inferior.
		var width_scale := size.x / IPHONE_16_SIZE.x
		var safe_height := (IPHONE_16_SIZE.y - IPHONE_16_INSETS.x - IPHONE_16_INSETS.y) * width_scale
		var available := clampf((size.y - safe_height) / (IPHONE_16_INSETS.x + IPHONE_16_INSETS.y), 0.0, width_scale)
		insets = IPHONE_16_INSETS * available
	insets = insets.round()
	if is_instance_valid(current):
		current.offset_top = insets.x
		current.offset_bottom = -insets.y
	UI.set_vertical_safe_insets(insets)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_refresh_safe_area.call_deferred()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.save_game()
		get_tree().quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if UI.overlay.get_child_count() > 0:
			UI.overlay.get_child(UI.overlay.get_child_count() - 1).queue_free()
		elif current and current.has_method("on_back"):
			current.on_back()
		else:
			Game.save_game()
			get_tree().quit()
