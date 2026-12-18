extends Node3D
## Un mismo personaje articulado para el local, las escenas y los retratos.
## El origen está entre los pies. La cara mira hacia +Z.

const INK := Color("392b2c")
const EYE_HEIGHT := 0.045

var walking := false
var pushing := false
var shoveling := false
var mood := "idle"
var clock := 0.0
var _mood_left := 0.0
var _resting_mood := "idle"
var _body: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _mouth: Node3D
var _smile: Node3D
var _frown: Node3D
var _shovel: Node3D
var _wave_left := 0.0
var _shade := {}


func setup(look: Dictionary) -> void:
	var skin := _palette(Art.SKINS, int(look.get("skin", 1)))
	var hair := _palette(Art.HAIR_COLORS, int(look.get("hair_color", 1)))
	var top := _palette(Art.CLOTH_COLORS, int(look.get("top_color", 0)))
	var pants := _palette(Art.PANTS_COLORS, int(look.get("pants_color", 0)))
	var shoe := _palette(Art.SHOE_COLORS, int(look.get("shoes", 0)))
	var style := str(look.get("top", "mandil"))
	var body_type := str(look.get("body", "normal"))
	var width := float({"thin": 0.87, "normal": 1.0, "round": 1.12, "broad": 1.22}.get(body_type, 1.0))
	var bottom := str(look.get("pants", "pantalon"))
	_body = _joint(self, Vector3.ZERO)
	var shoulders := 0.215 * width
	var torso := _round(_body, Vector3(0, 0.61, 0), 0.164 * width, 0.35, top, shoulders)
	torso.scale.z = 0.76
	_round(_body, Vector3(0, 0.797, 0), 0.088, 0.12, skin.darkened(0.07))
	_clothes(style, top, pants, width)
	if bottom == "falda":
		var skirt := _round(_body, Vector3(0, 0.382, 0), 0.206 * width, 0.25, pants, 0.146 * width)
		skirt.scale.z = 0.78
	for side: float in [-1.0, 1.0]:
		var hip := _joint(_body, Vector3(side * 0.09 * width, 0.43, 0))
		_legs.append(hip)
		var shin := skin if bottom in ["falda", "short"] else pants
		_box(hip, Vector3(0, -0.283, 0), Vector3(0.13, 0.193, 0.14), shin)
		if bottom != "falda":
			_box(hip, Vector3(0, -0.115, 0), Vector3(0.15, 0.2, 0.163), pants)
		_ball(hip, Vector3(0, -0.372, 0.048), Vector3(0.153, 0.115, 0.225), shoe)
		var arm := _joint(_body, Vector3(side * shoulders, 0.709, 0))
		_arms.append(arm)
		_round(arm, Vector3(side * 0.035, -0.09, 0), 0.059, 0.175, top, 0.072)
		_round(arm, Vector3(side * 0.043, -0.202, 0.018), 0.046, 0.14, skin, 0.052)
		_ball(arm, Vector3(side * 0.043, -0.279, 0.021), Vector3(0.106, 0.113, 0.104), skin)

	_head = _joint(_body, Vector3(0, 0.982, 0))
	_ball(_head, Vector3.ZERO, Vector3(0.434, 0.433, 0.387), skin)
	for side: float in [-1.0, 1.0]:
		_ball(_head, Vector3(side * 0.205, -0.02, 0), Vector3(0.079, 0.113, 0.092), skin)
		_eyes.append(_ball(_head, Vector3(side * 0.08, 0.017, 0.179), Vector3(0.033, EYE_HEIGHT, 0.024), INK))
		_box(_head, Vector3(side * 0.081, 0.067, 0.167), Vector3(0.047, 0.013, 0.018), hair).rotation.z = side * 0.15
	_ball(_head, Vector3(0, -0.029, 0.19), Vector3(0.074, 0.078, 0.084), skin.darkened(0.09))
	_mouth = _box(_head, Vector3(0, -0.096, 0.172), Vector3(0.07, 0.013, 0.022), INK)
	_smile = _joint(_head, Vector3(0, -0.095, 0.176))
	_frown = _joint(_head, Vector3(0, -0.109, 0.172))
	for side: float in [-1.0, 1.0]:
		_box(_smile, Vector3(side * 0.023, -0.002, 0), Vector3(0.053, 0.015, 0.023), INK).rotation.z = side * 0.34
		_box(_frown, Vector3(side * 0.023, 0.0, 0), Vector3(0.05, 0.012, 0.021), INK).rotation.z = -side * 0.30
	_hair(str(look.get("hair", "corto")), hair)
	_accessory(str(look.get("acc", "ninguno")), top)
	var face := str(look.get("face", "normal"))
	match face:
		"bigote":
			for side: float in [-1.0, 1.0]:
				_ball(_head, Vector3(side * 0.039, -0.066, 0.189), Vector3(0.096, 0.033, 0.039), hair.darkened(0.17)).rotation.z = side * 0.16
		"pecas":
			for side: float in [-1.0, 1.0]:
				for i in 3:
					_ball(_head, Vector3(side * (0.099 + i * 0.019), -0.045 + (i % 2) * 0.013, 0.170 - i * 0.011), Vector3.ONE * 0.015, skin.darkened(0.35))
		"feliz": mood = "smile"
		"serio": mood = "think"
	_resting_mood = mood
	_animate(0.0)


func _palette(colors: Array, index: int) -> Color:
	return Color(colors[posmod(index, colors.size())])


func _clothes(style: String, top: Color, pants: Color, width: float) -> void:
	match style:
		"mandil", "overol", "overol_dorado":
			var bib := Color("dfae51") if style == "overol_dorado" else (pants if style == "overol" else top.lightened(0.20))
			_box(_body, Vector3(0, 0.568, 0.138), Vector3(0.237 * width, 0.263, 0.055), bib)
			_box(_body, Vector3(0, 0.52, 0.172), Vector3(0.121, 0.079, 0.024), bib.darkened(0.14))
			for side: float in [-1.0, 1.0]:
				_box(_body, Vector3(side * 0.073, 0.724, 0.112), Vector3(0.039, 0.13, 0.035), bib)
		"camisa":
			_box(_body, Vector3(0, 0.601, 0.145), Vector3(0.018, 0.271, 0.027), top.darkened(0.20))
			_box(_body, Vector3(-0.083, 0.65, 0.137), Vector3(0.082, 0.077, 0.035), top.lightened(0.15))
		"chaleco":
			for side: float in [-1.0, 1.0]:
				_box(_body, Vector3(side * 0.079, 0.60, 0.135), Vector3(0.051, 0.262, 0.043), Color("e3b968"))
		"sudadera":
			_ball(_body, Vector3(0, 0.738, -0.087), Vector3(0.28, 0.166, 0.148), top.darkened(0.13))


func _hair(style: String, shade: Color) -> void:
	if style == "rapado":
		_ball(_head, Vector3(0, 0.133, -0.05), Vector3(0.356, 0.146, 0.305), shade)
		return
	_ball(_head, Vector3(0, 0.122, -0.032), Vector3(0.451, 0.228, 0.389), shade)
	match style:
		"chongo", "coleta":
			var offset := Vector3(0, 0.17 if style == "chongo" else -0.046, -0.168)
			_ball(_head, offset, Vector3(0.198, 0.233, 0.2), shade)
		"largo", "melena":
			_ball(_head, Vector3(0, -0.075 if style == "melena" else -0.169, -0.121), Vector3(0.414, 0.29 if style == "melena" else 0.46, 0.251), shade)
		"rizado", "puntas":
			for i in 5:
				var x := (i - 2.0) * 0.069
				_ball(_head, Vector3(x, 0.181 + 0.035 * sin(i * 1.4), 0.058), Vector3(0.127, 0.127, 0.14), shade.lightened(0.05 if i % 2 == 0 else 0.0))
		"de_lado":
			_box(_head, Vector3(0.038, 0.131, 0.141), Vector3(0.248, 0.077, 0.091), shade).rotation.z = 0.22


func _accessory(style: String, top: Color) -> void:
	match style:
		"gorra", "casco", "sombrero":
			var shade := Color("e1ae42") if style == "casco" else (Color("a97749") if style == "sombrero" else top.darkened(0.13))
			_round(_head, Vector3(0, 0.172, 0), 0.325 if style == "sombrero" else 0.229, 0.041, shade)
			_round(_head, Vector3(0, 0.235, -0.009), 0.168 if style == "sombrero" else 0.204, 0.132, shade, 0.133)
			if style != "sombrero":
				_ball(_head, Vector3(0, 0.164, 0.14), Vector3(0.351, 0.04, 0.216), shade)
		"lentes", "lentes_oscuros":
			_box(_head, Vector3(0, 0.031, 0.207), Vector3(0.084, 0.018, 0.023), INK)
			for side: float in [-1.0, 1.0]:
				var x := side * 0.081
				for y: float in [-0.013, 0.062]:
					_box(_head, Vector3(x, y, 0.201), Vector3(0.123, 0.018, 0.019), INK)
				for dx: float in [-0.056, 0.056]:
					_box(_head, Vector3(x + dx, 0.023, 0.201), Vector3(0.015, 0.069, 0.019), INK)
				if style == "lentes_oscuros":
					_box(_head, Vector3(x, 0.024, 0.198), Vector3(0.112, 0.071, 0.024), Color("4a5751"))
		"paliacate":
			_ball(_head, Vector3(0, 0.124, 0.123), Vector3(0.43, 0.085, 0.184), Color("b85e48"))


func give_shovel() -> void:
	if is_instance_valid(_shovel):
		return
	_shovel = _joint(_arms[0], Vector3(-0.05, -0.268, 0.012))
	_round(_shovel, Vector3(0, -0.115, 0), 0.023, 0.66, Color("aa8156"))
	_box(_shovel, Vector3(0, -0.473, 0.016), Vector3(0.16, 0.194, 0.042), Color("889b91"))


func set_mood(value: String, seconds := 0.0) -> void:
	mood = value
	_mood_left = seconds
	if is_instance_valid(_body):
		_animate(0.0)


func wave(seconds := 1.15) -> void:
	_wave_left = seconds
	set_mood("happy", seconds)


func hand_position() -> Vector3:
	return _arms[1].to_global(Vector3(0.045, -0.279, 0.021))


func _process(delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(_body):
		_animate(delta)


func _animate(delta: float) -> void:
	clock += delta
	_wave_left = maxf(0.0, _wave_left - delta)
	if _mood_left > 0.0:
		_mood_left -= delta
		if _mood_left <= 0.0:
			mood = _resting_mood
	var stride := sin(clock * 9.6) if walking else 0.0
	var swing := sin(clock * 4.5)
	_body.position.y = 0.008 * sin(clock * 3.0) + absf(stride) * 0.032
	_head.rotation.x = 0.19 if mood in ["sad", "sleep"] else -0.045 * stride
	_head.rotation.z = 0.09 if mood == "think" else stride * 0.045
	for i in 2:
		var phase := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = stride * 0.46 * phase
		_arms[i].rotation.x = -0.35 * stride * phase
		_arms[i].rotation.z = phase * -0.12
		if pushing:
			_arms[i].rotation.x = -1.0
			_arms[i].rotation.z = phase * 0.21
		elif shoveling:
			_arms[i].rotation.x = -0.78 + swing * 0.53
			_arms[i].rotation.z = phase * 0.32
	if _wave_left > 0.0:
		_arms[1].rotation.z = -2.50 + sin(clock * 13.0) * 0.24
		_arms[1].rotation.x = -0.27
	if is_instance_valid(_shovel):
		_shovel.rotation.x = -0.42 if shoveling else -1.30
		_shovel.rotation.z = 0.26
	var blink := fmod(clock + 1.7, 4.1) < 0.105 or mood == "sleep"
	for eye in _eyes:
		eye.scale.y = EYE_HEIGHT * (0.18 if blink else 1.0)
	_smile.visible = mood in ["happy", "smile"]
	_frown.visible = mood == "sad"
	_mouth.visible = not (_smile.visible or _frown.visible)


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


func _piece(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if not _shade.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.84
		_shade[color] = material
	node.material_override = _shade[color]
	node.position = pos
	parent.add_child(node)
	return node


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _piece(parent, mesh, pos, color)


func _ball(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 14
	mesh.rings = 7
	var node := _piece(parent, mesh, pos, color)
	node.scale = size
	return node


func _round(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 0
	return _piece(parent, mesh, pos, color)
