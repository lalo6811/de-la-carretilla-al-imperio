extends Node2D
## Trayecto entre la casa y el local con los personajes y vehículos de la historia.

signal finished

const STAGE := preload("res://scripts/screens/story_stage.gd")
var to_home := true
var duration := 2.8
var _t := 0.0
var _done := false


func _ready() -> void:
	var stage := STAGE.new()
	stage.chapter = "travel"
	stage.look = Game.s["look"]
	stage.transport = Game.s["transport"]
	stage.to_home = to_home
	add_child(stage)

	var card := UI.card(Color("263f36"), Color("263f36"), 10)
	card.position = Vector2(12, 9)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(UI.label(L.t("walking_home") if to_home else L.t("walking_shop"), 16, UI.LIGHT, true))
	add_child(card)


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration and not _done:
		_done = true
		finished.emit()


func handle_tap(_pos: Vector2) -> void:
	pass
