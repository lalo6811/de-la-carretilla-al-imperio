extends Node2D
## Cabecera de los planos y de la tienda. Los controles están en el panel de juego.

const SIZE := Vector2(360, 158)
const CREAM := Color("fff2cd")
const BRASS := Color("f0bf66")
const MUTED := Color("cfdbbd")
const PLAN := Color("263f4f")
const STORE := Color("25483f")

var section := "upgrades"


func _ready() -> void:
	Game.changed.connect(queue_redraw)


func _draw() -> void:
	var upgrade := section == "upgrades"
	var color := PLAN if upgrade else STORE
	draw_rect(Rect2(Vector2.ZERO, SIZE), color)
	draw_rect(Rect2(0, 0, SIZE.x, 5), BRASS)
	draw_rect(Rect2(0, 154, SIZE.x, 4), color.darkened(0.27))
	if upgrade:
		for x in range(12, 360, 15):
			draw_line(Vector2(x, 6), Vector2(x, 154), Color("7692a138"))
		for y in range(9, 154, 15):
			draw_line(Vector2(0, y), Vector2(360, y), Color("7692a138"))
		_draw_shop_plan()
	else:
		_draw_hardware()
	var title := L.t("tab_upgrades" if upgrade else "tab_store")
	draw_string(UI.f_title, Vector2(17, 55), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 33, CREAM)
	var text := L.t("shop_stage_%d" % Game.shop_stage()) if upgrade else L.t("bolts_title")
	draw_string(UI.f_ui, Vector2(18, 82), text, HORIZONTAL_ALIGNMENT_LEFT, 180, 13, MUTED)
	var value := UI.money(Game.money()) if upgrade else UI.fmt(Game.bolts())
	draw_style_box(UI.sb(color.darkened(0.24), color.lightened(0.16), 1, 0, false, 7), Rect2(18, 96, 96, 29))
	draw_string(UI.f_ui_bold, Vector2(28, 116), value, HORIZONTAL_ALIGNMENT_LEFT, 76, 16, BRASS)


func _draw_shop_plan() -> void:
	var line := Color("c1d7d7")
	var extension := BRASS if Game.shop_stage() >= 2 else Color("91aaae")
	var shell := PackedVector2Array([Vector2(209, 117), Vector2(209, 45), Vector2(290, 45), Vector2(290, 117), Vector2(263, 117)])
	draw_polyline(shell, line, 1.75, true)
	draw_line(Vector2(209, 117), Vector2(238, 117), line, 1.75, true)
	draw_rect(Rect2(219, 53, 43, 12), line, false, 1.2)
	draw_rect(Rect2(222, 75, 16, 24), line, false, 1.2)
	for x in [218, 232, 246]:
		draw_line(Vector2(x, 54), Vector2(x, 64), line, 1)
	draw_rect(Rect2(290, 45, 42, 59), Color(extension, 0.13))
	for y in [45, 104]:
		draw_dashed_line(Vector2(293, y), Vector2(333, y), extension, 1.8, 5.0)
	draw_dashed_line(Vector2(333, 45), Vector2(333, 104), extension, 1.8, 5.0)
	for pos in [Vector2(209, 45), Vector2(209, 117), Vector2(290, 45), Vector2(333, 104)]:
		draw_circle(pos, 2.4, CREAM, true, -1, true)


func _draw_hardware() -> void:
	draw_style_box(UI.sb(Color("305b4d"), Color("426a52"), 1, 0, false, 15), Rect2(210, 22, 128, 113))
	for y in range(34, 135, 12):
		for x in range(222, 333, 12):
			draw_circle(Vector2(x, y), 1.15, Color("759470"), true, -1, true)
	var areas := [Rect2(222, 46, 48, 48), Rect2(278, 42, 46, 46), Rect2(253, 83, 44, 44)]
	for i in areas.size():
		var tex := Art.tex(["ic_bolt", "ic_martillo", "ic_box"][i])
		if tex:
			draw_texture_rect(tex, areas[i], false)
