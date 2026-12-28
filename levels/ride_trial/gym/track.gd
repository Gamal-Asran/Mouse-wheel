@tool
extends Node3D

# Forward is local +X. The lane turns this frame toward world -X.
const NAVY := Color("29355b")
const MINT := Color("27bcae")
const BLUE := Color("4778d8")
const GOLD := Color("ffbb39")
const RED := Color("ed4260")
const CREAM := Color("fff0bc")
const ICE := Color("a7eaff")
const VIOLET := Color("8754c6")

var motions: Array[Callable] = []
var _paints: Dictionary[Color, StandardMaterial3D] = {}


func paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.48
		_paints[color] = material
	return _paints[color]


func mark(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = paint(color)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = at
	parent.add_child(visual)
	return visual


func block(
	parent: CollisionObject3D, at: Vector3, size: Vector3, color: Color, angle: float = 0
) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	hit.position = at
	hit.rotation.x = angle
	parent.add_child(hit)
	mark(parent, at, size, color).rotation.x = angle


func solid(at: Vector3, moving: bool = false) -> StaticBody3D:
	var body: StaticBody3D = AnimatableBody3D.new() if moving else StaticBody3D.new()
	body.position = at
	add_child(body)
	return body


func deck(
	a: float, b: float, width: float, color: Color = BLUE, height: float = 0, moving: bool = false
) -> StaticBody3D:
	var body := solid(Vector3((a + b) / 2, height, 0), moving)
	block(body, Vector3.DOWN * 0.25, Vector3(b - a, 0.5, width), color)
	for side: float in [-1, 1]:
		mark(body, Vector3(0, 0.008, side * (width / 2 - 0.12)), Vector3(b - a, 0.015, 0.12), CREAM)
	return body


func stripe(x: float, width: float, height: float = 0) -> void:
	mark(self, Vector3(x, height + 0.018, 0), Vector3(0.24, 0.026, width), GOLD)


func disc(
	at: Vector3, radius: float, color: Color, spin: float = 0, height: float = 0.55
) -> StaticBody3D:
	var body := solid(at, spin != 0)
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	var hit := CollisionShape3D.new()
	hit.shape = cylinder
	hit.position.y = -height / 2
	body.add_child(hit)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.material = paint(color)
	var visual := MeshInstance3D.new()
	visual.position = hit.position
	visual.mesh = mesh
	body.add_child(visual)
	if spin != 0:
		for i: int in 8:
			var angle: float = i * TAU / 8
			var pos := Vector3(radius * 0.7, 0.012, 0).rotated(Vector3.UP, angle)
			mark(body, pos, Vector3(radius * 0.49, 0.02, 0.19), CREAM).rotation.y = angle
		motions.append(func(t: float) -> void: body.basis = Basis(Vector3.UP, spin * t))
	return body


func zone(at: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 0
	area.position = at
	var hit := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	hit.shape = bounds
	area.add_child(hit)
	add_child(area)
	return area


func tube(
	a: float, b: float, radius: float, kind: String, center_height: float = -1
) -> StaticBody3D:
	var hoop: bool = kind == "hoop"
	var spinning: bool = kind == "barrel"
	var body := solid(
		Vector3((a + b) / 2, radius if center_height < 0 else center_height, 0), spinning or hoop
	)
	var slices: int = 32
	var thickness: float = 0.26
	var length: float = b - a
	for i: int in range(-16, 16):
		if kind == "open" and absi(i) > 7:
			continue
		if kind == "broken" and absi(i) < 2:
			continue
		var angle: float = i * TAU / slices
		var at := Vector3.DOWN.rotated(Vector3.RIGHT, angle) * (radius + thickness / 2)
		var size := Vector3(length, thickness, 2 * (radius + thickness) * tan(PI / slices))
		var color := MINT if hoop else BLUE
		if i % 4 == 0:
			color = CREAM if hoop else NAVY
		if kind == "broken" and absi(i) == 2:
			color = GOLD
		block(body, at, size, color, angle)
		if not hoop:
			for side: float in [-1, 1]:
				var edge := at + Vector3.RIGHT * side * (length / 2 - 0.1)
				mark(body, edge, Vector3(0.18, 0.29, size.z), GOLD).rotation.x = angle
	if spinning:
		var arrows := preload("res://levels/ride_trial/gym/spin_sign.gd").new()
		body.add_child(arrows)
		arrows.build(radius, length, GOLD)
		var rate := 0.54
		arrows.point(rate)
		motions.append(func(t: float) -> void: body.basis = Basis(Vector3.RIGHT, t * rate))
	if hoop:
		body.add_to_group(&"tube_rim")
	return body


func arrows(parent: Node3D, count: int) -> void:
	for i: int in count:
		for side: float in [-1, 1]:
			var pos := Vector3((i - (count - 1) * 0.5) * 1.25, 0.02, side * 0.53)
			mark(parent, pos, Vector3(1.35, 0.03, 0.2), GOLD).rotation.y = side * 0.9
