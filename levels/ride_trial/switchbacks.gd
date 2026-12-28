extends Node3D

const BRIDGE_Z: float = -54.75
const RUNWAY_Z: float = -92.0

var _wood: Material
var _gold: StandardMaterial3D = _paint(Color("ffba43"))
var _red: StandardMaterial3D = _paint(Color("cb4938"))
var _mint: StandardMaterial3D = _paint(Color("24d5bd"))
var _walls: Array[StaticBody3D] = []


func build(wood: Material) -> void:
	_wood = wood
	_deck("Crosswind", Vector3(13, 0, BRIDGE_Z), 18, 2.05)
	_deck("NorthTurn", Vector3(26, 0, BRIDGE_Z), 8, 8)
	_deck("Slalom", Vector3(26, 0, -73.375), 8, 29.25)
	_deck("WestTurn", Vector3(26, 0, RUNWAY_Z), 8, 8)
	_deck("Takeoff", Vector3(16.5, 0, RUNWAY_Z), 11, 3.4)
	_deck("Finish", Vector3(2, 0, RUNWAY_Z), 6, 5)
	_sign("SLOW   ›   RIGHT", Vector3(0, 1.0, -59))
	_sign("‹   LEFT", Vector3(29.8, 1.0, BRIDGE_Z), -PI / 2)
	_sign("‹   LEFT", Vector3(26, 1.0, -95.8))
	# Frame the landing zone without narrowing the playable surface.
	for side: float in [-1.0, 1.0]:
		var post: Vector3 = Vector3(4.65, 0, RUNWAY_Z + side * 2.42)
		_box(self, post + Vector3.UP * 1.15, Vector3(0.12, 2.3, 0.12), _gold)
		_box(self, post + Vector3(-0.53, 2, 0), Vector3(1.0, 0.56, 0.06), _mint)
	_sign("STOP", Vector3(-0.8, 1.0, RUNWAY_Z), PI / 2)
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(13, 0.012, BRIDGE_Z + side * 0.94), Vector3(18, 0.02, 0.11), _gold)
	for x: float in [6.0, 10.0, 14.0, 18.0, 21.0]:
		_chevron(Vector3(x, 0.025, BRIDGE_Z), 0, _mint)
	for i: int in 3:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = -63.5 - 10.0 * i
		var wall: StaticBody3D = _solid(
			"Baffle%d" % i, Vector3(26 + side * 1.8, 1.65, z), Vector3(4.4, 3.3, 0.65), _red
		)
		_walls.append(wall)
		for height: float in [-1.4, 1.4]:
			_box(wall, Vector3(0, height, 0), Vector3(4.44, 0.22, 0.7), _gold)
		_chevron(Vector3(26 - side * 2.1, 0.025, z + 1.4), PI, _mint)
	for z: float in [-53.5, -55.5]:
		_chevron(Vector3(1.8, 0.025, z), PI / 2, _gold)
	_chevron(Vector3(26, 0.025, -57), PI, _gold)
	_chevron(Vector3(24, 0.025, RUNWAY_Z), -PI / 2, _gold)
	_box(self, Vector3(11.8, 0.02, RUNWAY_Z), Vector3(0.25, 0.03, 3.4), _gold)
	for x: float in [-0.6, 4.6]:
		_box(self, Vector3(x, 0.02, RUNWAY_Z), Vector3(0.2, 0.03, 5), _mint)


func update_route(pos: Vector3) -> String:
	for wall: StaticBody3D in _walls:
		# Let the chase camera see through a barrier after passing its edge.
		wall.visible = pos.z > wall.position.z - 0.8
	if pos.x < 4.0 and pos.z > -61:
		return "Slow down   ·   Turn right onto the narrow bridge"
	if pos.x < 22.0 and pos.z > -61:
		return "Crosswind →   ·   Steer left to balance"
	if pos.z > -59:
		return "Slow down   ·   Turn left"
	if pos.z > -86:
		return "Slalom   ·   Follow the mint arrows"
	if pos.x > 22:
		return "Turn left   ·   Accelerate for the gap"
	return (
		"Jump at the stripe   ·   Release drive on landing"
		if pos.x > 6
		else "Stop between mint stripes   ·   Release drive"
	)


func _deck(title: String, center: Vector3, width: float, depth: float) -> void:
	_solid(title, center - Vector3.UP * 0.3, Vector3(width, 0.6, depth), _wood)


func _solid(title: String, center: Vector3, size: Vector3, paint: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = title
	body.position = center
	add_child(body)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	_box(body, Vector3.ZERO, size, paint)
	return body


func _chevron(at: Vector3, yaw: float, paint: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var offset: Vector3 = Vector3(side * 0.25, 0, 0).rotated(Vector3.UP, yaw)
		var mark: MeshInstance3D = _box(self, at + offset, Vector3(0.76, 0.02, 0.16), paint)
		mark.rotation.y = yaw + side * 0.75


func _box(parent: Node3D, center: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = paint
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = box
	instance.position = center
	parent.add_child(instance)
	return instance


func _sign(message: String, center: Vector3, yaw: float = 0.0) -> void:
	var label: Label3D = Label3D.new()
	label.text = message
	label.font_size = 104
	label.outline_size = 28
	label.position = center
	label.rotation.y = yaw
	label.modulate = Color("ffcc66")
	add_child(label)


func _paint(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	return paint
