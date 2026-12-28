@tool
extends Node3D

const CENTER: float = 0.35
const TUBE: float = 0.17
const COLORS: Array[Color] = [
	Color("fff3cf"), Color("54ebce"), Color("ffcc37"), Color("9e58ae"), Color("fc5545")
]

var _spin: float = 0.0
var _pastry: Node3D
var _squash: float = 0.0
var _spring: float = 0.0


func _ready() -> void:
	_pastry = Node3D.new()
	_pastry.name = "Pastry"
	add_child(_pastry)
	var bread: TorusMesh = TorusMesh.new()
	bread.inner_radius = CENTER - TUBE
	bread.outer_radius = CENTER + TUBE
	bread.material = _paint(Color("d67a35"))
	var pastry: MeshInstance3D = MeshInstance3D.new()
	pastry.mesh = bread
	pastry.rotation.z = PI / 2.0
	_pastry.add_child(pastry)
	_icing()
	_sprinkles()


func roll(turn: float, compression: float, radius: float, delta: float, bank: float) -> Vector3:
	_spin = wrapf(_spin - turn, -PI, PI)
	basis = Basis(Vector3.BACK, -bank) * Basis(Vector3.RIGHT, _spin)
	# Apply squash in the rider frame, even when the axle has turned.
	var target: float = 0.22 * compression
	_spring += (target - _squash) * 620.0 * delta
	_spring *= exp(-17.0 * delta)
	_squash += _spring * delta
	var bulge: float = 1.0 + _squash * 0.46
	var stretch: Vector3 = Vector3(bulge, 1.0 - _squash, bulge) * (radius / 0.52)
	_pastry.basis = basis.inverse() * Basis.from_scale(stretch) * basis
	# A torus rests on its rounded edge. Track the opposite point for the paws.
	var rim: Vector3 = Vector3(sin(bank), cos(bank), 0) * CENTER
	return (rim + Vector3.UP * TUBE) * stretch


func reset(radius: float) -> void:
	_spin = 0.0
	_spring = 0.0
	_squash = 0.0
	transform = Transform3D(Basis.IDENTITY, Vector3.UP * radius)
	_pastry.basis = Basis.from_scale(Vector3.ONE * (radius / 0.52))


func _paint(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	return material


func _icing() -> void:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 129:
		var angle: float = TAU * i / 128
		var radial: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, angle)
		var edge: float = 0.25 + 0.16 * sin(9 * angle) + 0.09 * cos(17 * angle)
		for j: int in 25:
			var arc: float = lerpf(-1.5 - edge, 1.38 + edge, j / 24.0)
			var normal: Vector3 = radial * cos(arc) + Vector3.RIGHT * sin(arc)
			var depth: float = 0.008 if j > 0 and j < 24 else -0.004
			surface.set_normal(normal)
			surface.add_vertex(radial * CENTER + normal * (TUBE + depth))
			if i > 0 and j > 0:
				var k: int = i * 25 + j
				for idx: int in [k - 26, k - 25, k, k - 26, k, k - 1]:
					surface.add_index(idx)
	var glaze: MeshInstance3D = MeshInstance3D.new()
	glaze.mesh = surface.commit()
	var sugar: StandardMaterial3D = _paint(Color("ff82ab"))
	sugar.cull_mode = BaseMaterial3D.CULL_DISABLED
	sugar.roughness = 0.34
	glaze.material_override = sugar
	_pastry.add_child(glaze)


func _sprinkles() -> void:
	var candy: CapsuleMesh = CapsuleMesh.new()
	candy.radius = 0.009
	candy.height = 0.049
	candy.radial_segments = 6
	candy.rings = 2
	var paint: StandardMaterial3D = _paint(Color.WHITE)
	paint.vertex_color_use_as_albedo = true
	candy.material = paint
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = candy
	batch.instance_count = 144
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 141
	for i: int in batch.instance_count:
		var angle: float = TAU * (floori(i / 6.0) + rng.randf() * 0.65) / 24
		var radial: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, angle)
		var arc: float = (i % 6 - 2.5) * 0.49 + rng.randf_range(-0.15, 0.15)
		var normal: Vector3 = radial * cos(arc) + Vector3.RIGHT * sin(arc)
		var tangent: Vector3 = radial.cross(Vector3.RIGHT).rotated(normal, rng.randf() * PI)
		var axes: Basis = Basis(normal, tangent, normal.cross(tangent))
		batch.set_instance_transform(i, Transform3D(axes, radial * CENTER + normal * 0.183))
		batch.set_instance_color(i, COLORS[i % COLORS.size()])
	var topping: MultiMeshInstance3D = MultiMeshInstance3D.new()
	topping.multimesh = batch
	_pastry.add_child(topping)


func flatten(
	amount: float, target: Vector3, radius: float, delta: float, start_angle: float, rising: bool
) -> void:
	var side: float = -1.0 if start_angle < 0 else 1.0
	var angle: float = lerpf(0.0 if rising else start_angle, side * PI * 0.5, amount)
	position = roll(0.0, 0.0, radius, delta, angle)
	position.x *= 0.0 if rising else 1.0 - amount
	var stretch: Vector3 = Vector3.ONE.lerp(target, amount)
	_pastry.basis = basis.inverse() * Basis.from_scale(stretch) * basis * (radius / 0.52)
	position.y *= stretch.y
