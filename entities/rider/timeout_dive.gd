extends RefCounted

# Work in rider space. The nearest side of the track may be behind a turning rider.
var direction: Vector3
var distance: float
var ground: float
var time: float
var edge: Vector3
var _chase := preload("res://entities/rider/wheel_chase.gd").new()


func _init(rider: CharacterBody3D) -> void:
	var query := PhysicsRayQueryParameters3D.new()
	query.exclude = [rider.get_rid()]
	query.collision_mask = rider.collision_mask
	var space := rider.get_world_3d().direct_space_state
	for step: int in 41:
		for side: int in [1, -1]:
			var offset := Vector3.RIGHT * side * step * 0.2
			query.from = rider.global_position + offset + Vector3.UP * 0.55
			query.to = query.from + Vector3.DOWN * 5
			var hit := space.intersect_ray(query)
			if step == 0 and not hit.is_empty():
				ground = hit.position.y - rider.global_position.y
			if hit.is_empty() or step == 40:
				direction = rider.global_basis.inverse() * Vector3.RIGHT * side
				distance = maxf(0.65, step * 0.2 - 0.1)
				edge = direction * distance + Vector3.UP * ground
				_chase.direction = direction
				return


func advance(delta: float, mouse: Node3D, wheel: Node3D, radius: float) -> bool:
	time += delta
	var hop := clampf(time / 0.56, 0, 1)
	var kick := maxf(0, time - 0.81)
	var speed := maxf(3.6, distance / 0.7)
	var travel := 0.47 + kick * speed
	var fall := maxf(0, (travel - distance) / speed)
	var floor_y := ground * hop
	wheel.position = Vector3.UP * (radius + floor_y - 6.8 * fall * fall)
	wheel.position += direction * travel * smoothstep(0.0, 0.48, time)
	var yaw := atan2(-direction.x, -direction.z)
	wheel.basis = Basis(Vector3.UP, yaw * hop) * Basis(Vector3.RIGHT, -speed * kick / radius)
	var run := smoothstep(1.02, 2.14, time)
	var base := direction * maxf(0, distance - 0.24) * run + Vector3.UP * floor_y
	if time < 2.14:
		mouse.kick_and_run(time, base, yaw, hop, run)
	else:
		# Reuse the over-edge dive once the rider reaches the lip.
		mouse.follow_wheel(1.8 + time - 2.14, _chase)
		mouse.position += base
	return time >= 3.9
