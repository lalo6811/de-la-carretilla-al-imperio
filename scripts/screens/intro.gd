extends Control
## Intro en vinetas: pierdes tu trabajo, tu abuelo te deja el local y la carretilla.

var args := {}
var page := 0
var scene: Node2D
var text_label: Label
var hint: Label
var _shown := 0.0
var _full := ""
const STAGE := preload("res://scripts/screens/story_stage.gd")
const PAGES := [
	{"text": "intro_1", "chapter": "office"},
	{"text": "intro_2", "chapter": "rain"},
	{"text": "intro_3", "chapter": "letter"},
	{"text": "intro_4", "chapter": "arrival"},
	{"text": "intro_5", "chapter": "opening"},
]


func _ready() -> void:
	var holder := Control.new()
	holder.position = Vector2(0, 60)
	holder.size = Vector2(360, 272)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	scene = Node2D.new()
	holder.add_child(scene)
	var top := UI.hbox()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12; top.offset_right = -12; top.offset_top = 12
	add_child(top)
	var t := UI.label(L.t("intro_title"), 16, UI.BONE, true)
	t.add_theme_font_size_override("font_size", 18)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UI.btn(L.t("skip"), _finish, "ghost", 34))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.paper_style(14))
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 14; box.offset_right = -14; box.offset_top = 348; box.offset_bottom = -64
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	text_label = UI.talk_label("", 21)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text_label)
	hint = UI.label(L.t("tap_continue"), 14, UI.SAND)
	hint.add_theme_font_override("font", UI.f_ui_bold)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -52; hint.offset_bottom = -30
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	_show_page()

func _show_page() -> void:
	for c in scene.get_children():
		scene.remove_child(c)
		c.queue_free()
	var p: Dictionary = PAGES[page]
	var vignette := STAGE.new()
	vignette.chapter = p["chapter"]
	vignette.look = Game.s.get("look", Art.default_look("m"))
	scene.add_child(vignette)
	vignette.modulate.a = 0.30
	vignette.create_tween().tween_property(vignette, "modulate:a", 1.0, 0.25)
	if vignette.chapter == "letter":
		var letter := UI.card(Color("faebc5"), Color("a77d4b"), 10)
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		letter.position = Vector2(96, 82)
		letter.size.x = 248
		var message := UI.hand_label(L.t("letter_text"), 17, UI.BONE)
		message.mouse_filter = Control.MOUSE_FILTER_IGNORE
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		letter.add_child(message)
		scene.add_child(letter)
	_full = L.t(p["text"])
	_shown = 0.0
	text_label.text = ""
	Sfx.play("page")


func _process(delta: float) -> void:
	if _shown < _full.length():
		_shown += delta * 43.0
		text_label.text = _full.substr(0, int(_shown))
	hint.visible = _shown >= _full.length()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()

func _advance() -> void:
	if _shown < _full.length():
		_shown = _full.length()
		text_label.text = _full
		return
	page += 1
	if page >= PAGES.size():
		_finish()
	else:
		_show_page()

func _finish() -> void:
	Game.s["intro_seen"] = true
	Game.save_game()
	get_parent().goto("game")

func on_back() -> void:
	_finish()
