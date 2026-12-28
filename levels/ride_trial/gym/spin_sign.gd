@tool
extends Node3D


# At the top of the hoop, positive X rotation carries the surface toward +Z.
# Rotating both faces together around Y reverses every arrow without mirroring a mesh.
func point(speed: float) -> void:
	visible = not is_zero_approx(speed)
	rotation.y = PI if speed < 0 else 0.0


func build(radius: float, length: float, color: Color) -> void:
	var band := SurfaceTool.new()
	var arrows := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	arrows.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1, 1]:
		var x := side * (length / 2 + 0.035)
		for i: int in 96:
			var a := Vector3.UP.rotated(Vector3.RIGHT, TAU * i / 96)
			var b := Vector3.UP.rotated(Vector3.RIGHT, TAU * (i + 1) / 96)
			var outer := radius + 0.5
			for v: Vector3 in [a * radius, a * outer, b * outer, a * radius, b * outer, b * radius]:
				band.add_vertex(Vector3.RIGHT * x + v)
		for i: int in 12:
			var frame := Basis(Vector3.RIGHT, TAU * i / 12)
			for offset: float in [-0.18, 0.16]:
				for wing: float in [-0.19, 0.19]:
					var tip := Vector3(x + side * 0.012, radius + 0.25, offset + 0.18)
					var tail := tip + Vector3(0, wing, -0.19)
					var back := Vector3.FORWARD * 0.15
					for v: Vector3 in [tip, tail, tail + back, tip, tail + back, tip + back]:
						arrows.add_vertex(frame * v)
	_finish(band, Color("10233c"))
	_finish(arrows, color)


func _finish(surface: SurfaceTool, color: Color) -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.albedo_color = color
	surface.set_material(ink)
	var face := MeshInstance3D.new()
	face.mesh = surface.commit()
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)
