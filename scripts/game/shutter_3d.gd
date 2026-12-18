extends Node3D
## Cortina enrollable del local. Las lamas que pasan el cajón dejan de dibujarse.

const SLAT := preload("res://assets/models/local/lama_cortina.glb")
const RAIL := preload("res://assets/models/local/perfil_cortina.glb")
const TRAVEL_TIME := 0.95
const CLOSED_Y := 0.041
const OPEN_Y := 1.319
const DRUM_Y := 1.83
const STEP := 0.056
const SLATS := 33

var initial_height := CLOSED_Y
var rail: Node3D
var slats: MultiMesh
var _motion: Tween


func _ready() -> void:
	rail = RAIL.instantiate() as Node3D
	add_child(rail)
	var source := SLAT.instantiate()
	var mesh := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	slats = MultiMesh.new()
	slats.transform_format = MultiMesh.TRANSFORM_3D
	slats.mesh = mesh.mesh
	slats.instance_count = SLATS
	source.free()
	var roller := MultiMeshInstance3D.new()
	roller.name = "Lamas"
	roller.multimesh = slats
	add_child(roller)
	_set_height(initial_height)


func move_to(open: bool) -> void:
	if _motion and _motion.is_running():
		_motion.kill()
	var target := OPEN_Y if open else CLOSED_Y
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(_set_height, rail.position.y, target, TRAVEL_TIME)


func _set_height(y: float) -> void:
	rail.position = Vector3(-1.25, y, 2.707)
	var first := y + 0.039
	var count := clampi(floori((DRUM_Y - first) / STEP) + 1, 0, SLATS)
	for i in count:
		var height := first + i * STEP
		slats.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-1.25, height, 2.701)))
	slats.visible_instance_count = count
