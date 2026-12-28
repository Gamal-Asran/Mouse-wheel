extends Node3D

# Each burst lives in world space and frees itself. No emitter runs between events.
var last_count: int = 0
var _crumb: BoxMesh = BoxMesh.new()


func _ready() -> void:
	var glaze: StandardMaterial3D = StandardMaterial3D.new()
	glaze.vertex_color_use_as_albedo = true
	glaze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glaze.roughness = 0.8
	_crumb.size = Vector3(0.024, 0.020, 0.030)
	_crumb.material = glaze


func scatter(center: Vector3, radius: float, count: int, strength: float, landing: bool) -> void:
	last_count = count
	if count <= 0:
		return
	var puff: CPUParticles3D = CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.amount = count
	puff.lifetime = 0.15 + strength * 0.21
	puff.mesh = _crumb
	puff.local_coords = false
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var points: PackedVector3Array = []
	for i: int in 32:
		var angle: float = TAU * i / 32.0
		var radial: Vector3 = Vector3(0, cos(angle), sin(angle))
		if landing:
			radial.y = -absf(radial.y)
		points.append((radial * 0.87 + Vector3.RIGHT * (0.22 if i % 2 else -0.22)) * radius)
	puff.emission_points = points
	puff.direction = Vector3.UP
	puff.spread = lerpf(19, 62, strength)
	puff.initial_velocity_min = 0.65 + 0.95 * strength
	puff.initial_velocity_max = 1.2 + 2.0 * strength
	puff.gravity = Vector3.DOWN * 12.0
	puff.angular_velocity_max = 540.0
	puff.scale_amount_min = 0.65
	puff.scale_amount_max = 0.9 + strength * 0.28
	var size_curve: Curve = Curve.new()
	size_curve.add_point(Vector2(0, 1))
	size_curve.add_point(Vector2(0.6, 0.9))
	size_curve.add_point(Vector2(1, 0))
	puff.scale_amount_curve = size_curve
	var tint: Gradient = Gradient.new()
	tint.colors = PackedColorArray([Color("fff5d5"), Color("ff81bb")])
	puff.color_initial_ramp = tint
	add_child(puff)
	puff.position = center
	puff.finished.connect(puff.queue_free)
	puff.emitting = true


func clear() -> void:
	last_count = 0
	for puff: Node in get_children():
		puff.queue_free()
