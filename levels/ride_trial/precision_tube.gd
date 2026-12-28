extends StaticBody3D

const SEGMENTS: int = 48
const THICKNESS: float = 0.26
const Rider = preload("res://entities/rider/rider.gd")

@export var opening_radius: float = 1.54
@export var length: float = 0.54
@export var drivable: bool = false

var _top: Area3D
var _bottom: Area3D
var _head: Area3D
var _ears: Area3D


func _ready() -> void:
	process_physics_priority = -5
	if not drivable:
		add_to_group(&"tube_rim")
	var wall: BoxShape3D = BoxShape3D.new()
	var outer: float = opening_radius + THICKNESS
	wall.size = Vector3(2.0 * outer * tan(PI / SEGMENTS), THICKNESS, length)
	for index: int in SEGMENTS:
		var angle: float = TAU * index / SEGMENTS
		var segment: CollisionShape3D = CollisionShape3D.new()
		segment.shape = wall
		segment.rotation.z = angle
		segment.position = segment.basis.y * (opening_radius + THICKNESS * 0.5)
		add_child(segment)

	_shell(opening_radius, Color("247a87"))
	_shell(outer, Color("12455c"))
	var lip: TorusMesh = TorusMesh.new()
	lip.inner_radius = opening_radius
	lip.outer_radius = outer
	lip.material = _paint(Color("ff9435"))
	for side: float in [-1.0, 1.0]:
		_mount(lip, side * length * 0.5)
		if drivable:
			_mount(lip, side * length * 0.32)
	_top = _zone("TopRimGrabZone", opening_radius, 1.6, 1.1)
	_bottom = _zone("BottomRimGrabZone", -opening_radius, 1.5, 1.1)
	_head = _zone("HeadBonkZone", opening_radius - 0.35, 1.4, 1.1)
	_ears = _zone("EarProximityZone", opening_radius - 0.6, 2.0, 1.8)


func _zone(title: String, height: float, span: float, lead: float) -> Area3D:
	var area: Area3D = Area3D.new()
	area.name = title
	area.collision_layer = 0
	area.position = Vector3(0, height, lead * 0.5)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(opening_radius * 2.0, span, length + lead)
	shape.shape = box
	area.add_child(shape)
	add_child(area)
	return area


func _physics_process(_delta: float) -> void:
	if collision_layer == 0:
		return
	for zone: Area3D in [_bottom, _top, _head, _ears]:
		for body: Node3D in zone.get_overlapping_bodies():
			if body is Rider and not body.is_crashing():
				_check_pass(body, zone)


func _check_pass(rider: Rider, zone: Area3D) -> void:
	var p: Vector3 = to_local(rider.global_position)
	var front: float = length * 0.5
	var gap: float = p.z - front
	if absf(p.x) >= opening_radius or p.z < -front - 0.35:
		return
	var radius: float = sqrt(opening_radius * opening_radius - p.x * p.x)
	var speed: float = maxf(0.1, -global_basis.z.dot(rider.velocity))
	var gravity: float = absf(rider.get_gravity().y)
	var vy: float = rider.velocity.y
	# Test the swept jump against the circular opening, not the whole body capsule.
	var arrival: float = clampf(gap / speed, 0.0, 0.24)
	var peak: float = clampf(vy / gravity, arrival, maxf(arrival, (p.z + front) / speed))
	var high: float = p.y + peak * (vy - gravity * peak * 0.5)
	var anchor: Vector3 = to_global(Vector3(p.x, radius if zone == _top else -radius, front))
	if zone == _bottom:
		if (
			gap < 0.72
			and gap > 0.0
			and p.y + 1.9 >= -radius
			and p.y + arrival * (vy - gravity * arrival * 0.5) < -radius - 0.02
		):
			rider.grab_rim(false, anchor, global_basis, length, radius)
	elif zone == _top and gap < 0.50 and high + 1.75 >= radius:
		rider.grab_rim(true, anchor, global_basis, length, radius)
	elif zone == _head and gap < 0.48 and high + 2.05 >= radius and p.y + 2.30 >= radius:
		rider.bonk(self, length, drivable)
	elif (
		zone == _ears
		and (
			rider.state == Rider.State.EAR_DUCK
			or high + 2.32 + rider.ear_duck_trigger_margin >= radius
		)
		and high + 2.05 < radius
	):
		rider.duck_ears()


func _shell(radius: float, color: Color) -> void:
	var shell: CylinderMesh = CylinderMesh.new()
	shell.top_radius = radius
	shell.bottom_radius = radius
	shell.height = length
	shell.cap_top = false
	shell.cap_bottom = false
	shell.radial_segments = SEGMENTS
	shell.material = _paint(color)
	_mount(shell, 0.0)


func _mount(mesh: Mesh, depth: float) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.rotation.x = PI * 0.5
	part.position.z = depth
	add_child(part)


func _paint(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.38
	paint.metallic = 0.22
	return paint
