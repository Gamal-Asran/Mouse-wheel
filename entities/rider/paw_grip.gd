extends SkeletonModifier3D

# Apply palm orientation after arm IK so elbow movement cannot twist the grip.
var frame: Node3D
var closure: float = 0.0
var shrug: float = 0.0
var flips := Vector2.ZERO
var palms: float
var salute: float = 0.0
var _hands: PackedInt32Array
var _fingers: PackedInt32Array
var _toes: PackedInt32Array


func _ready() -> void:
	var sk: Skeleton3D = get_skeleton()
	for hand: String in ["mixamorig_LeftHand_010", "mixamorig_RightHand_030"]:
		var wrist: int = sk.find_bone(hand)
		_hands.append(wrist)
		for digit: int in sk.get_bone_children(wrist):
			# Each digit has three joints followed by a tip marker.
			var joint: int = digit
			for segment: int in 3:
				_fingers.append(joint)
				joint = sk.get_bone_children(joint)[0]
	_toes = PackedInt32Array(
		[sk.find_bone("mixamorig_LeftToeBase_050"), sk.find_bone("mixamorig_RightToeBase_055")]
	)


func flex(grip: float, squeeze: float, lift: float, tuck: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	closure = grip
	for i: int in _fingers.size():
		var joint: int = _fingers[i]
		var segment: int = i % 3
		var curl: float = smoothstep(0.32 + segment * 0.12, 1.0, grip)
		var angle: float = 0.08 + curl * (0.24 + squeeze * 0.22) - lift * 0.18
		if sk.get_bone_name(joint).contains("Thumb"):
			angle *= 0.58
		_bend(sk, joint, angle)
	for toe: int in _toes:
		_bend(sk, toe, -0.32 * lift + 0.42 * tuck)


func _bend(sk: Skeleton3D, joint: int, angle: float) -> void:
	var rest: Quaternion = sk.get_bone_rest(joint).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(joint, rest * Quaternion(Vector3.RIGHT, angle))


func _process_modification_with_delta(_delta: float) -> void:
	if closure <= 0.0 and salute <= 0.0 and shrug <= 0.0 and palms <= 0.0:
		return
	var sk: Skeleton3D = get_skeleton()
	var local: Basis = (sk.global_basis.inverse() * frame.global_basis).orthonormalized()
	for i: int in _hands.size():
		var normal: Vector3 = Vector3.RIGHT if i == 0 else Vector3.LEFT
		var fingers: Vector3 = Vector3(0, -1, 0.34).normalized()
		var weight: float = closure
		if palms > 0:
			fingers = Vector3.FORWARD
			normal = Vector3.DOWN.rotated(fingers, (1 if i == 0 else -1) * PI * flips[i])
			weight = palms
		elif shrug > 0.0:
			normal = Vector3.UP
			fingers = Vector3(-1 if i == 0 else 1, 0, -0.27).normalized()
			weight = shrug
		elif i == 1 and salute > 0.0:
			normal = Vector3.DOWN
			fingers = Vector3(-1, 0, -0.28).normalized()
			weight = salute
		var palm: Basis = local * Basis(fingers.cross(normal), fingers, normal)
		var pose: Transform3D = sk.get_bone_global_pose(_hands[i])
		var size: Vector3 = pose.basis.get_scale()
		pose.basis = pose.basis.orthonormalized().slerp(palm, weight).scaled_local(size)
		sk.set_bone_global_pose(_hands[i], pose)
