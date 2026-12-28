extends Node3D

const Course = preload("res://levels/courses/course.gd")

var _coins: Array[MeshInstance3D] = []
var _face := CylinderMesh.new()
var _rim := TorusMesh.new()


func build(stage: Course.Stage) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ff990a")
	gold.emission_enabled = true
	gold.emission = Color("a84a00")
	_face.material = gold
	_face.top_radius = 0.27
	_face.bottom_radius = 0.27
	_face.height = 0.07
	var edge := StandardMaterial3D.new()
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.albedo_color = Color("ffe46a")
	_rim.material = edge
	_rim.inner_radius = 0.21
	_rim.outer_radius = 0.33
	if stage != Course.Stage.DRAFT:
		for point: Vector3 in (get_parent() as Course).track.coins:
			_place(point)
		return
	for distance: int in [2, 5, 8, 11, 14, 29, 32, 35, 41]:
		_place(Vector3(0.9 if distance < 16 else -0.65, 0.5, -distance))
	_place(Vector3(0, 1.85, -18.5))
	_place(Vector3(0, 1.1, -46.55))
	for x: int in [6, 10, 14, 18, 22]:
		_place(Vector3(x, 0.5, -54.75))


func _place(at: Vector3) -> void:
	var coin := MeshInstance3D.new()
	coin.mesh = _face
	coin.position = at
	coin.rotation.x = PI / 2
	if get_parent() is Course:
		coin.rotate_y(PI / 2)
	var rim := MeshInstance3D.new()
	rim.mesh = _rim
	coin.add_child(rim)
	add_child(coin)
	_coins.append(coin)


func _process(delta: float) -> void:
	for coin: MeshInstance3D in _coins:
		if coin.visible:
			coin.rotate_y(delta * 2.2)


func collect(wheel: Vector3) -> int:
	var local := to_local(wheel)
	var count := 0
	for coin: MeshInstance3D in _coins:
		if coin.visible and local.distance_squared_to(coin.position) <= 1.0:
			coin.hide()
			count += 1
	return count


func reset() -> void:
	for coin: MeshInstance3D in _coins:
		coin.show()
