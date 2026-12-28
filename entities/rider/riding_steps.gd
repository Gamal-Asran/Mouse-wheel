extends Node3D

signal paw_planted

const Dance = preload("res://entities/rider/victory_dance.gd")
const EarMotion = preload("res://entities/rider/ear_motion.gd")
const WheelChase = preload("res://entities/rider/wheel_chase.gd")
const PawGrip = preload("res://entities/rider/paw_grip.gd")

const CONTACT_HALF_ANGLE: float = 0.27
const STEP_LIFT: float = 0.061
const LEFT_ANKLE: String = "mixamorig_LeftFoot_049"
const RIGHT_ANKLE: String = "mixamorig_RightFoot_054"

var _elbows: Array[int] = []
var _elbow_rest: Array[Vector3] = []
var _right_pole: Marker3D
var _right_pole_rest: Vector3
var _right_hand: int
var _hand_rest: Vector3
var _skin: MeshInstance3D
var _idle: float = 0.0
var _idle_phase: float = 0.0
var _idle_bob: float = 0.0
var _idle_roll: float = 0.0
var _lean: float = 0.0
var _duck: float = 0.0
var _fall_start: Transform3D
var _paws: PawGrip
var _lift: float = 0.0
var _hips: int
var _hips_rest: Quaternion
var _bank: float = 0.0
var _spine: int
var _spine_rest: Quaternion
var _curl: float = 0.0
var _head_lag: float = 0.0
var _tuck: float = 0.0
var _breath: float = 0.0
var _neck: int
var _neck_rest: Quaternion
var _arms: TwoBoneIK3D
var _dive: float = 0.0
var _squeeze: float = 0.0
var _wrists: Array[Marker3D] = []
var _air: float = 0.0
var _landing: float = 0.0
var _was_airborne: bool = false
var _turn_per_stride: float = 4.16
var _salute: float = 0.0
var _fall_time: float = 0.0
var _phase: float = 0.0
var _step_weight: float = 0.0
var _legs: TwoBoneIK3D
var _left_rest: Vector3
var _right_rest: Vector3
var _left_basis: Basis
var _right_basis: Basis

var _moves := Dance.new()
var _ride_bones: Array[Transform3D] = []
@onready var _dance: AnimationPlayer = $Mousey/AnimationPlayer
@onready var _mouse: Node3D = $Mousey
@onready var _rest: Transform3D = _mouse.transform
@onready var _left_step: Marker3D = $LeftStep
@onready var _right_step: Marker3D = $RightStep
@onready var _left_knee: Marker3D = $LeftKnee
@onready var _right_knee: Marker3D = $RightKnee


class TreadFeet:
	extends SkeletonModifier3D
	var targets: Array[Marker3D] = []
	var ankles: PackedInt32Array

	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton: Skeleton3D = get_skeleton()
		var world_to_skeleton: Basis = skeleton.global_basis.inverse()
		for index: int in ankles.size():
			var ankle: int = ankles[index]
			var pose: Transform3D = skeleton.get_bone_global_pose(ankle)
			var target_basis: Basis = world_to_skeleton * targets[index].global_basis
			pose.basis = target_basis.orthonormalized().scaled_local(pose.basis.get_scale())
			skeleton.set_bone_global_pose(ankle, pose)


func _ready() -> void:
	# Soften the imported glossy material without changing the source GLB.
	var body: MeshInstance3D = _mouse.find_children("*", "MeshInstance3D", true, false)[0]
	var coat: StandardMaterial3D = body.get_active_material(0).duplicate()
	coat.metallic = 0.0
	coat.roughness_texture = null
	coat.roughness = 0.83
	_skin = body
	EarMotion.prepare(body)
	body.set_surface_override_material(0, coat)
	var skeleton: Skeleton3D = _mouse.find_child("Skeleton3D", true, false) as Skeleton3D
	_pose_arm(skeleton, "mixamorig_LeftArm_08", "mixamorig_LeftForeArm_09", 1.0)
	_pose_arm(skeleton, "mixamorig_RightArm_028", "mixamorig_RightForeArm_029", -1.0)

	for joint: String in ["mixamorig_LeftForeArm_09", "mixamorig_RightForeArm_029"]:
		var elbow: int = skeleton.find_bone(joint)
		_elbows.append(elbow)
		_elbow_rest.append(skeleton.get_bone_pose_position(elbow))
	_right_hand = skeleton.find_bone("mixamorig_RightHand_030")
	_hand_rest = skeleton.get_bone_pose_position(_right_hand)
	_hips = skeleton.find_bone("mixamorig_Hips_01")
	_hips_rest = skeleton.get_bone_pose_rotation(_hips)
	var head: int = skeleton.find_bone("mixamorig_Head_05")
	var chest: int = skeleton.find_bone("mixamorig_Spine2_04")
	skeleton.set_bone_pose_scale(
		head, skeleton.get_bone_pose_scale(head) * Vector3(1.04, 1.10, 1.08)
	)
	skeleton.set_bone_pose_scale(
		chest, skeleton.get_bone_pose_scale(chest) * Vector3(1.06, 1.0, 1.09)
	)
	_spine = skeleton.find_bone("mixamorig_Spine1_03")
	_spine_rest = skeleton.get_bone_pose_rotation(_spine)
	_neck = skeleton.find_bone("mixamorig_Neck_00")
	_neck_rest = skeleton.get_bone_pose_rotation(_neck)
	_arms = TwoBoneIK3D.new()
	_arms.setting_count = 2
	skeleton.add_child(_arms)
	_grip(0, "LeftArm_08", "LeftForeArm_09", "LeftHand_010", -1.0)
	_grip(1, "RightArm_028", "RightForeArm_029", "RightHand_030", 1.0)
	_legs = TwoBoneIK3D.new()
	_legs.setting_count = 2
	skeleton.add_child(_legs)
	_configure_leg(
		0, "mixamorig_LeftUpLeg_047", "mixamorig_LeftLeg_048", LEFT_ANKLE, _left_step, _left_knee
	)
	_configure_leg(
		1,
		"mixamorig_RightUpLeg_052",
		"mixamorig_RightLeg_053",
		RIGHT_ANKLE,
		_right_step,
		_right_knee
	)
	_left_rest = _left_step.position
	_right_rest = _right_step.position
	var left_ankle: int = skeleton.find_bone(LEFT_ANKLE)
	var right_ankle: int = skeleton.find_bone(RIGHT_ANKLE)
	var model_to_rider: Basis = global_basis.inverse() * skeleton.global_basis
	var left_bind: Basis = skeleton.get_bone_global_rest(left_ankle).basis
	var right_bind: Basis = skeleton.get_bone_global_rest(right_ankle).basis
	_left_basis = (model_to_rider * left_bind).orthonormalized()
	_right_basis = (model_to_rider * right_bind).orthonormalized()
	var feet: TreadFeet = TreadFeet.new()
	feet.ankles = PackedInt32Array([left_ankle, right_ankle])
	feet.targets.assign([_left_step, _right_step])
	skeleton.add_child(feet)
	_paws = PawGrip.new()
	_paws.frame = self
	skeleton.add_child(_paws)
	reset_steps()


func update_steps(wheel_turn: float, wheel_radius: float, delta: float, cadence: float) -> void:
	_turn_per_stride = 1.0 / cadence
	if is_zero_approx(wheel_turn):
		_step_weight = move_toward(_step_weight, 0.0, 8.0 * delta)
	else:
		# A paw plants every half stride. Reverse travel enters at the other end of contact.
		var offset := 2.0 * CONTACT_HALF_ANGLE if wheel_turn < 0 else 0.0
		var half_stride := _turn_per_stride * 0.5
		var before := floori((_phase - offset) / half_stride)
		if floori((_phase + wheel_turn - offset) / half_stride) != before:
			paw_planted.emit()
		_phase = fposmod(_phase + wheel_turn, _turn_per_stride)
		_step_weight = move_toward(_step_weight, 1.0, 12.0 * delta)
	_place_foot(_left_step, _left_rest, _left_basis, _phase, wheel_radius)
	_place_foot(
		_right_step, _right_rest, _right_basis, _phase + _turn_per_stride * 0.5, wheel_radius
	)


func _grip(index: int, arm: String, elbow: String, hand: String, side: float) -> void:
	var wrist: Marker3D = Marker3D.new()
	var pole: Marker3D = Marker3D.new()
	add_child(wrist)
	add_child(pole)
	_wrists.append(wrist)
	wrist.position = Vector3(side * 0.16, 1.075, -0.185)
	pole.position = Vector3(side * 0.55, 1.3, 0.2)
	if index == 1:
		_right_pole = pole
		_right_pole_rest = pole.position
	_arms.set_root_bone_name(index, "mixamorig_" + arm)
	_arms.set_middle_bone_name(index, "mixamorig_" + elbow)
	_arms.set_end_bone_name(index, "mixamorig_" + hand)
	_arms.set_target_node(index, _arms.get_path_to(wrist))
	_arms.set_pole_node(index, _arms.get_path_to(pole))


func counterbalance(bank: float, contact: Vector3, delta: float) -> void:
	_bank = bank
	var target: float = bank * (0.66 - _dive * 0.48)
	rotation.z = lerpf(rotation.z, target, 1.0 - exp(-13.0 * delta))
	# Pivot at the tread so the feet stay on the wheel during a correction.
	position = contact - basis.y * 1.04


func ride_pose(
	idle: bool, duck: bool, speed: float, wiggle: float, cadence: float, sway: float, delta: float
) -> void:
	_idle = move_toward(_idle, 1.0 if idle else 0.0, delta * 5.5)
	_idle_phase += delta * cadence
	_idle_bob = _idle * wiggle * sin(_idle_phase * 1.7)
	_idle_roll = _idle * sway * sin(_idle_phase)
	_lean = lerpf(_lean, speed * 0.17, 1.0 - exp(-11.0 * delta))
	_duck = move_toward(_duck, 1.0 if duck else 0.0, delta * (13.0 if duck else 5.6))
	for i: int in 2:
		var twitch: float = pow(maxf(0.0, cos(_idle_phase * 0.63 + i * 0.32)), 32.0)
		_skin.set_blend_shape_value(i, _duck + (1.0 - _duck) * _idle * twitch * 0.2)


func balance(charge: float, grounded: bool, delta: float) -> void:
	if grounded and _was_airborne:
		_landing = 1.0
	_was_airborne = not grounded
	_landing = move_toward(_landing, 0.0, delta * 4.0)
	var absorb: float = sin(PI * pow(_landing, 2.0))
	_air = move_toward(_air, 0.0 if grounded else 1.0, delta * 3.8)
	_breath = fposmod(_breath + delta * 6.8, TAU)
	# The hands lead the dive. The ankles trail it and the head settles last.
	if grounded:
		_lift = sin(PI * smoothstep(0.0, 0.32, charge))
		_dive = smoothstep(0.14, 0.48, charge)
		_squeeze = smoothstep(0.22, 1.0, charge)
	else:
		_lift *= exp(-delta * 18.0)
		_dive *= exp(-delta * 22.0 * smoothstep(0.38, 1.0, _air))
		_squeeze *= exp(-delta * 8.0)
	_curl = lerpf(_curl, _dive, 1.0 - exp(-20.0 * delta))
	_head_lag = lerpf(_head_lag, _curl, 1.0 - exp(-13.0 * delta))
	_tuck = lerpf(_tuck, smoothstep(0.18, 0.88, _dive), 1.0 - exp(-23.0 * delta))
	var grip: float = smoothstep(0.02, 0.74, _dive)
	_arms.influence = grip
	_paws.flex(grip, _squeeze, _lift, _tuck)
	var pulse: float = sin(_breath * 1.55) * _squeeze
	var shift: float = cos(_breath * 1.55) * _squeeze
	var stride: float = TAU * _phase / _turn_per_stride
	var sway: float = sin(stride) * 0.075 * _step_weight
	var bob: float = absf(cos(stride)) * 0.025 * _step_weight
	var hips: Vector3 = Vector3(0, 1.168, 0.03)
	var pitch: float = -1.05 * _dive - 0.22 * _squeeze + 0.045 * pulse
	pitch += 0.16 * _lift
	pitch += (0.14 * _air - 0.45 * absorb) * (1.0 - _dive)
	pitch -= (_lean + 0.30 * _duck) * (1.0 - _dive)
	sway += _idle_roll
	bob += _idle_bob - 0.09 * _duck
	var tilt: Basis = Basis(Vector3.RIGHT, pitch)
	tilt = Basis(Vector3.BACK, (sway + rotation.z * 0.23) * (1.0 - _dive)) * tilt
	_mouse.transform = Transform3D(tilt, hips - tilt * hips) * _rest
	_mouse.position.y += (bob + 0.055 * _air - 0.065 * absorb) * (1.0 - _dive)
	_mouse.position.y += 0.15 * _lift + 0.042 * _dive - 0.074 * _squeeze + 0.026 * pulse
	_mouse.position.x += 0.032 * shift
	_mouse.position.z += 0.035 * pulse + 0.12 * _dive + 0.05 * sin(PI * _dive)
	_wrap_leg(_left_step, _left_basis, -1.0, _tuck)
	_wrap_leg(_right_step, _right_basis, 1.0, _tuck)
	for wrist: Marker3D in _wrists:
		wrist.position.x = signf(wrist.position.x) * (0.164 + 0.035 * grip)
		wrist.position.y = 1.05 - 0.09 * grip - 0.075 * _squeeze
		wrist.position.z = -0.19 - 0.055 * grip
		wrist.position = wrist.position.lerp(
			Vector3(signf(wrist.position.x) * 0.29, 1.78, -0.19), _duck
		)
	_arms.influence = maxf(grip, _duck)
	_stretch_arms(_duck * 0.95)
	_left_step.position.y += maxf(0.0, _idle_roll) * 0.29
	_right_step.position.y += maxf(0.0, -_idle_roll) * 0.29
	var sk: Skeleton3D = _arms.get_skeleton()
	var hip_roll: Quaternion = Quaternion(Vector3.BACK, 0.12 * shift + sway * 0.5)
	sk.set_bone_pose_rotation(_hips, _hips_rest * hip_roll)
	var arch: float = 0.30 * _curl + 0.17 * absorb - 0.12 * sin(PI * _air)
	sk.set_bone_pose_rotation(
		_spine, _spine_rest * hip_roll.inverse() * Quaternion(Vector3.RIGHT, arch)
	)
	var chin: float = -0.78 * _head_lag - 0.08 * pulse + 0.12 * absorb
	var glance: float = _idle * sin(_idle_phase * 0.54) * 0.29
	sk.set_bone_pose_rotation(
		_neck,
		(
			_neck_rest
			* Quaternion(Vector3.UP, glance)
			* Quaternion(Vector3.RIGHT, chin + _idle_bob * 2.0)
		)
	)
	_pose_arm(sk, "mixamorig_LeftArm_08", "mixamorig_LeftForeArm_09", 1.0)
	_pose_arm(sk, "mixamorig_RightArm_028", "mixamorig_RightForeArm_029", -1.0)


func _wrap_leg(foot: Marker3D, rest_basis: Basis, side: float, grip: float) -> void:
	# Lift away from the tread before dropping the ankles outside the sidewalls.
	var lift: float = sin(PI * grip) * 0.105 + _lift * 0.15
	var tucked: Vector3 = Vector3(side * 0.202, 1.027 - 0.098 * _squeeze, 0.245)
	foot.position = foot.position.lerp(_left_rest if side < 0 else _right_rest, _lift)
	foot.position = foot.position.lerp(tucked, grip) + Vector3.UP * lift
	foot.basis = foot.basis.slerp(Basis(Vector3.RIGHT, -1.13) * rest_basis, grip)


func one_leg(side: float, effort: float, center: Vector3) -> void:
	var planted: Marker3D = _right_step if side > 0 else _left_step
	var free: Marker3D = _left_step if side > 0 else _right_step
	var ankle: Vector3 = _right_rest if side > 0 else _left_rest
	# Keep the sole on the highest point even when the torso counter-rotates.
	var tread: Vector3 = center * 2
	var anchor: Vector3 = tread + Vector3.UP * 0.077 - basis * ankle
	position = position.lerp(anchor, effort)
	planted.position = planted.position.lerp(ankle, effort)
	planted.basis = planted.basis.slerp(
		basis.inverse() * (_right_basis if side > 0 else _left_basis), effort
	)
	free.position = free.position.lerp(Vector3(-side * 0.37, 1.24, 0.1), effort)
	free.basis = free.basis.slerp(
		Basis(Vector3.RIGHT, -0.76) * (_left_basis if side > 0 else _right_basis), effort
	)
	_arms.influence = effort
	for wrist: Marker3D in _wrists:
		var sign_x: float = signf(wrist.position.x)
		var flap: float = sign_x * (sin(_breath * 2.6) * 0.14 - side * 0.22)
		wrist.position = Vector3(sign_x * 0.49, 1.57 + flap, -0.1)
	_stretch_arms(effort * 0.77)
	_mouse.rotation.z += side * effort * 0.12


func fall_pose(active: bool, shrug: bool, speed: float, delta: float) -> void:
	_fall_time = _fall_time + delta if active else 0.0
	_salute = move_toward(_salute, 1.0 if active else 0.0, delta * (7.5 if active else 6.0))
	_paws.salute = 0.0 if shrug else _salute
	_paws.shrug = _salute if shrug else 0.0
	_right_pole.position = _right_pole_rest.lerp(Vector3(1.12, 1.79, -0.36), _paws.salute)
	if _salute <= 0.0:
		_arms.get_skeleton().set_bone_pose_position(_right_hand, _hand_rest)
		return
	var wind: float = clampf(-speed / 11.0, 0.0, 1.0)
	# Raise the hips by the difference between the bind sole and the tread.
	# Both ankle targets stay on the wheel throughout the held pose.
	var upright: Transform3D = _rest
	upright.origin.y += 0.118
	_mouse.transform = _mouse.transform.interpolate_with(upright, _salute)
	_left_step.transform = _left_step.transform.interpolate_with(
		Transform3D(_left_basis, _left_rest), _salute
	)
	_right_step.transform = _right_step.transform.interpolate_with(
		Transform3D(_right_basis, _right_rest), _salute
	)
	var sk: Skeleton3D = _arms.get_skeleton()
	sk.set_bone_pose_rotation(_hips, sk.get_bone_pose_rotation(_hips).slerp(_hips_rest, _salute))
	sk.set_bone_pose_rotation(_spine, sk.get_bone_pose_rotation(_spine).slerp(_spine_rest, _salute))
	sk.set_bone_pose_rotation(_neck, sk.get_bone_pose_rotation(_neck).slerp(_neck_rest, _salute))
	_arms.influence = _salute
	if shrug:
		_shrug(sk)
	else:
		_salute_brow(sk)
	for i: int in 2:
		var flutter: float = 0.18 + 0.13 * sin(_breath * 5.0 + float(i))
		_skin.set_blend_shape_value(i, flutter * wind * _salute)


func _shrug(sk: Skeleton3D) -> void:
	# Check the drop, then lift both palms and give the camera a head tilt.
	var beat: float = smoothstep(0.12, 0.37, _fall_time)
	var pop: float = sin(PI * smoothstep(0.16, 0.48, _fall_time))
	var pitch: float = lerpf(0.35, -0.05, beat)
	var shrug: Quaternion = (
		Quaternion(Vector3.BACK, -0.22 * beat) * Quaternion(Vector3.RIGHT, pitch)
	)
	sk.set_bone_pose_rotation(_neck, _neck_rest * Quaternion.IDENTITY.slerp(shrug, _salute))
	for i: int in 2:
		var side: float = -1 if i == 0 else 1
		var lift: float = beat * (0.14 + side * 0.032) + pop * 0.04
		_wrists[i].position = Vector3(side * (0.29 + 0.07 * beat), 1.53 + lift, -0.07)
	sk.set_bone_pose_position(_right_hand, _hand_rest)


func _salute_brow(sk: Skeleton3D) -> void:
	# Give the right forearm enough reach to clear the cheek with the elbow out.
	sk.set_bone_pose_position(_elbows[0], _elbow_rest[0] * (1.0 + 1.15 * _salute))
	sk.set_bone_pose_position(_elbows[1], _elbow_rest[1] * (1.0 + 2.85 * _salute))
	sk.set_bone_pose_position(_right_hand, _hand_rest * (1.0 + 1.08 * _salute))
	_wrists[1].position = Vector3(0.245, 2.025, -0.19)
	_wrists[0].position = Vector3(-0.205, 1.33, 0.015)


func recoil(progress: float) -> void:
	var snap: float = sin(PI * clampf(progress, 0, 1))
	var sk: Skeleton3D = _arms.get_skeleton()
	sk.set_bone_pose_rotation(_neck, _neck_rest * Quaternion(Vector3.RIGHT, -0.68 * snap))
	_mouse.position.y -= snap * 0.13


func stumble(time: float) -> void:
	var flail: float = sin(PI * smoothstep(0.0, 0.38, time))
	_mouse.position.y += 0.08 * flail
	_mouse.rotation.z += 0.31 * flail
	var sk: Skeleton3D = _arms.get_skeleton()
	sk.set_bone_pose_rotation(_neck, _neck_rest * Quaternion(Vector3.RIGHT, 0.52 * flail))


func hang_from(
	anchor: Vector3, facing: Basis, time: float, duration: float, gravity: float
) -> void:
	var catch: float = smoothstep(0, 0.19, time)
	var beat: float = time / duration
	var drop: float = maxf(0, time - duration)
	var release: float = smoothstep(0, 0.14, drop)
	var swing: float = sin(time * 9) * exp(-time * 1.9)
	var grip: Vector3 = Vector3(0, 1.96, 0.21)
	var pose: Basis = (
		facing * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.32 * swing + 0.3 * release)
	)
	var offset: Vector3 = anchor - pose * grip + facing.z * 0.12
	offset.y -= gravity * drop * drop * 0.5
	transform = _fall_start.interpolate_with(Transform3D(pose, offset), catch)
	_mouse.transform = _mouse.transform.interpolate_with(_rest, catch)
	_arms.influence = catch * (1.0 - release)
	_paws.flex(_arms.influence, 0.8, release, 0.0)
	for wrist: Marker3D in _wrists:
		wrist.position = grip + Vector3.RIGHT * signf(wrist.position.x) * 0.40
	var sk: Skeleton3D = _arms.get_skeleton()
	_stretch_arms(_arms.influence * 2.4)
	var look: float = smoothstep(0.47, 0.69, beat) * (1.0 - release)
	var shake: float = sin(beat * 36) * sin(PI * smoothstep(0.14, 0.54, beat))
	var camera: Camera3D = get_viewport().get_camera_3d()
	var target: Vector3 = Vector3.FORWARD
	if camera:
		target = to_local(camera.global_position) - Vector3.UP * 1.60
	var yaw: float = atan2(-target.x, -target.z)
	var nod: float = atan2(target.y, Vector2(target.x, target.z).length())
	var turn: float = lerpf(shake * 0.53, clampf(yaw, -1.35, 1.35), look)
	var pitch: float = lerpf(-0.42, nod, look)
	sk.set_bone_pose_rotation(
		_neck, _neck_rest * Quaternion(Vector3.UP, turn) * Quaternion(Vector3.RIGHT, -pitch)
	)
	sk.set_bone_pose_rotation(_spine, _spine_rest)
	sk.set_bone_pose_rotation(_hips, _hips_rest)
	_left_step.position = _left_rest + Vector3(0, -0.07, swing * 0.18)
	_right_step.position = _right_rest + Vector3(0, -0.06, -swing * 0.18)


func slump(progress: float, center: Vector3, amount: float) -> void:
	if progress <= 2.0:
		sit_in_wheel(progress * 0.62, center)
		var nod: float = amount * (0.52 + 0.12 * sin(progress * 12.0))
		_arms.get_skeleton().set_bone_pose_rotation(
			_neck, _neck_rest * Quaternion(Vector3.RIGHT, nod)
		)
	else:
		remount(1.70 + (progress - 2.0) * 0.93, Vector3.ZERO, center)


func begin_tumble() -> void:
	_clear_expression()
	_fall_start = transform
	_lift = 0.0
	_paws.flex(0.0, 0.0, 0.0, 0.0)


func tumble(time: float) -> void:
	_arms.influence = 0.0
	var pivot: Vector3 = Vector3(0, 1.4, 0)
	var spin: Basis = Basis(Vector3.BACK, -time * 5.0) * Basis(Vector3.RIGHT, time * 3.5)
	position = pivot - spin * pivot + Vector3(1.8 * time, time * (2.8 - 7.5 * time), time)
	basis = spin
	transform = _fall_start.interpolate_with(transform, smoothstep(0.0, 0.15, time))


func sit_in_wheel(time: float, center: Vector3) -> void:
	var drop: float = smoothstep(0.07, 0.48, time)
	var settle: float = smoothstep(0.42, 0.72, time)
	var bounce: float = sin(PI * smoothstep(0.48, 0.7, time))
	var hips: Vector3 = Vector3(0, 1.168, 0.03)
	var seat: Vector3 = center + Vector3.UP * (0.07 + 0.07 * bounce)
	var start: Vector3 = _fall_start * hips
	basis = _fall_start.basis.slerp(Basis.IDENTITY, smoothstep(0.0, 0.42, time))
	position = start.lerp(seat, drop) - basis * hips
	_mouse.transform = _mouse.transform.interpolate_with(_rest, smoothstep(0.0, 0.25, time))
	_arms.influence = 0.0
	_bank = 0.0
	_air = 1.0 - settle
	_step_weight = 0.0
	var sk: Skeleton3D = _arms.get_skeleton()
	sk.set_bone_pose_rotation(_hips, _hips_rest)
	sk.set_bone_pose_rotation(_spine, _spine_rest * Quaternion(Vector3.RIGHT, -0.24 * drop))
	sk.set_bone_pose_rotation(_neck, _neck_rest * Quaternion(Vector3.RIGHT, 0.28 * settle))
	_pose_arm(sk, "mixamorig_LeftArm_08", "mixamorig_LeftForeArm_09", 1.0)
	_pose_arm(sk, "mixamorig_RightArm_028", "mixamorig_RightForeArm_029", -1.0)
	for foot: Marker3D in [_left_step, _right_step]:
		var left: bool = foot == _left_step
		var ankle: Vector3 = Vector3(-0.14 if left else 0.14, 1.29, -0.18)
		var sole: Basis = Basis(Vector3.RIGHT, 0.75) * (_left_basis if left else _right_basis)
		foot.transform = foot.transform.interpolate_with(
			Transform3D(sole, ankle), smoothstep(0.0, 0.4, time)
		)


func remount(time: float, seat: Vector3, wheel: Vector3) -> void:
	# Wind up twice, slam both paws down, then push off from the seat.
	var anger: float = (
		smoothstep(WheelChase.STAND, 1.14, time) * (1.0 - smoothstep(1.53, 1.72, time))
	)
	var beat: float = TAU * (time - WheelChase.STAND) / 0.27
	var strike: float = anger * (0.5 - 0.5 * cos(beat))
	var shake: float = sin(beat * 0.5) * anger
	var coil: float = sin(PI * smoothstep(1.46, 1.76, time))
	var flight: float = clampf((time - 1.70) / 0.60, 0.0, 1.0)
	var arc: float = 4.0 * flight * (1.0 - flight)
	var stand: float = smoothstep(0.0, 0.62, flight)
	var land: float = sin(PI * smoothstep(2.30, 2.61, time))
	var hips: Vector3 = Vector3(0, 1.168, 0.03)
	var seated: Vector3 = seat + Vector3.UP * (0.24 - 0.05 * strike - 0.08 * coil)
	var upright: Vector3 = hips + Vector3.UP * (wheel.y * 2.0 - 1.04 - 0.06 * land)
	var target: Vector3 = seated.lerp(upright, stand) + Vector3.UP * arc * 0.62
	basis = Basis(Vector3.BACK, 0.17 * shake)
	position = target - basis * hips
	var sk: Skeleton3D = _arms.get_skeleton()
	var pitch: float = -0.24 * (1.0 - stand) + 0.58 * strike + 0.64 * coil + 0.36 * land
	var chin: float = 0.28 * (1.0 - stand) + 0.34 * anger - 0.25 * arc
	sk.set_bone_pose_rotation(_spine, _spine_rest * Quaternion(Vector3.RIGHT, pitch))
	sk.set_bone_pose_rotation(
		_neck, _neck_rest * Quaternion(Vector3.UP, -0.48 * shake) * Quaternion(Vector3.RIGHT, chin)
	)
	_air = arc
	_arms.influence = anger
	_paws.flex(anger, anger, arc, 0.0)
	for wrist: Marker3D in _wrists:
		var side: float = signf(wrist.position.x)
		wrist.position = Vector3(side * 0.24, 1.58 - 0.35 * strike + side * 0.06 * shake, -0.18)
	_pose_arm(sk, "mixamorig_LeftArm_08", "mixamorig_LeftForeArm_09", 1.0)
	_pose_arm(sk, "mixamorig_RightArm_028", "mixamorig_RightForeArm_029", -1.0)
	for foot: Marker3D in [_left_step, _right_step]:
		var left: bool = foot == _left_step
		var ankle: Vector3 = Vector3(-0.14 if left else 0.14, 1.29, -0.18)
		foot.position = ankle.lerp(_left_rest if left else _right_rest, stand)
		foot.position.y += 0.08 * arc + 0.06 * land
		foot.basis = (
			Basis(Vector3.RIGHT, 0.75 * (1.0 - stand) - 0.48 * arc)
			* (_left_basis if left else _right_basis)
		)


func follow_wheel(time: float, chase: WheelChase) -> void:
	var rise: float = smoothstep(WheelChase.STAND, WheelChase.STAND + 0.32, time)
	var turn: float = smoothstep(WheelChase.STAND + 0.1, WheelChase.EDGE, time)
	var look: float = smoothstep(WheelChase.EDGE - 0.18, WheelChase.EDGE + 0.25, time)
	var crouch: float = sin(PI * smoothstep(WheelChase.DIVE - 0.3, WheelChase.DIVE + 0.04, time))
	var dive: float = smoothstep(WheelChase.DIVE, WheelChase.DIVE + 0.5, time)
	var yaw: float = atan2(-chase.direction.x, -chase.direction.z)
	basis = Basis(Vector3.UP, yaw * turn) * Basis(Vector3.RIGHT, -2.14 * dive)
	var hips: Vector3 = Vector3(0, 1.168, 0.03)
	var height: float = lerpf(0.24, 0.128, rise) - 0.075 * crouch
	position = chase.feet(time) + Vector3.UP * height - basis * hips
	var sk: Skeleton3D = _arms.get_skeleton()
	var pitch: float = -0.24 * (1.0 - rise) + 0.22 * look + 0.45 * crouch
	sk.set_bone_pose_rotation(_spine, _spine_rest * Quaternion(Vector3.RIGHT, pitch))
	var nod: float = 0.28 * (1.0 - rise) + 0.54 * look - 0.85 * dive
	var search: float = sin(PI * turn) * yaw * 0.5
	sk.set_bone_pose_rotation(
		_neck, _neck_rest * Quaternion(Vector3.UP, search) * Quaternion(Vector3.RIGHT, nod)
	)
	_air = maxf(sin(PI * rise), dive)
	_pose_arm(sk, "mixamorig_LeftArm_08", "mixamorig_LeftForeArm_09", 1.0)
	_pose_arm(sk, "mixamorig_RightArm_028", "mixamorig_RightForeArm_029", -1.0)
	for foot: Marker3D in [_left_step, _right_step]:
		var left: bool = foot == _left_step
		var side: float = -1.0 if left else 1.0
		var ankle: Vector3 = Vector3(0.14 * side, 1.29, -0.18)
		var rest: Vector3 = _left_rest if left else _right_rest
		foot.position = ankle.lerp(rest, rise)
		foot.position.y += 0.075 * crouch
		foot.basis = (
			Basis(Vector3.RIGHT, 0.75 * (1.0 - rise) - dive * 0.75)
			* (_left_basis if left else _right_basis)
		)


func _stretch_arms(weight: float) -> void:
	# Extend the arm reach for the oversized head and the overhead grip.
	var sk: Skeleton3D = _arms.get_skeleton()
	for i: int in _elbows.size():
		sk.set_bone_pose_position(_elbows[i], _elbow_rest[i] * (1.0 + weight))


func _clear_expression() -> void:
	_stretch_arms(0.0)
	_idle = 0.0
	_salute = 0.0
	_paws.palms = 0
	_paws.salute = 0.0
	_paws.shrug = 0.0
	_fall_time = 0.0
	_right_pole.position = _right_pole_rest
	_arms.get_skeleton().set_bone_pose_position(_right_hand, _hand_rest)
	_idle_phase = 0.0
	_duck = 0.0
	_lean = 0.0
	_idle_roll = 0.0
	_idle_bob = 0.0
	for i: int in 2:
		_skin.set_blend_shape_value(i, 0.0)


func reset_steps() -> void:
	_moves = Dance.new()
	if not _ride_bones.is_empty():
		_dance.stop(true)
		for i: int in _ride_bones.size():
			_arms.get_skeleton().set_bone_pose(i, _ride_bones[i])
		_ride_bones.clear()
	_clear_expression()
	transform = Transform3D.IDENTITY
	_bank = 0.0
	_lift = 0.0
	_paws.flex(0.0, 0.0, 0.0, 0.0)
	_arms.get_skeleton().set_bone_pose_rotation(_hips, _hips_rest)
	_mouse.transform = _rest
	_arms.get_skeleton().set_bone_pose_rotation(_neck, _neck_rest)
	_arms.get_skeleton().set_bone_pose_rotation(_spine, _spine_rest)
	_curl = 0.0
	_head_lag = 0.0
	_tuck = 0.0
	_breath = 0.0
	_dive = 0.0
	_squeeze = 0.0
	_air = 0.0
	_landing = 0.0
	_was_airborne = false
	_arms.influence = 0.0
	_phase = CONTACT_HALF_ANGLE
	_step_weight = 0.0
	_left_step.transform = Transform3D(_left_basis, _left_rest)
	_right_step.transform = Transform3D(_right_basis, _right_rest)


func _configure_leg(
	index: int, thigh: String, knee: String, ankle: String, target: Marker3D, pole: Marker3D
) -> void:
	_legs.set_root_bone_name(index, thigh)
	_legs.set_middle_bone_name(index, knee)
	_legs.set_end_bone_name(index, ankle)
	_legs.set_target_node(index, _legs.get_path_to(target))
	_legs.set_pole_node(index, _legs.get_path_to(pole))


func _pose_arm(skeleton: Skeleton3D, arm_name: String, forearm_name: String, side: float) -> void:
	var arm_index: int = skeleton.find_bone(arm_name)
	var forearm_index: int = skeleton.find_bone(forearm_name)
	var arm_pose: Transform3D = skeleton.get_bone_global_pose(arm_index)
	var elbow: Vector3 = skeleton.get_bone_global_pose(forearm_index).origin
	var rest_direction: Vector3 = (elbow - arm_pose.origin).normalized()
	var swing: float = sin(TAU * _phase / _turn_per_stride) * _step_weight
	var effort: float = smoothstep(0.02, 0.65, absf(_bank))
	var reach: float = maxf(maxf(effort, _lift * 0.8), smoothstep(0.48, 1.0, _air))
	var wave: float = sin(_breath * 1.9) * effort
	var balance_direction: Vector3 = (
		Vector3(
			side * (0.54 + 0.56 * reach),
			-0.8 + 0.87 * reach + side * (_bank * 0.68 + wave * 0.3),
			0.23 + side * (swing * 0.55 + wave * 0.42)
		)
		. normalized()
	)
	var tilt: Quaternion = Quaternion(rest_direction, balance_direction)
	var parent_bone: int = skeleton.get_bone_parent(arm_index)
	var parent_basis: Basis = skeleton.get_bone_global_pose(parent_bone).basis.orthonormalized()
	var arm_basis: Basis = arm_pose.basis.orthonormalized()
	var rotation: Quaternion = (
		parent_basis.get_rotation_quaternion().inverse()
		* tilt
		* arm_basis.get_rotation_quaternion()
	)
	skeleton.set_bone_pose_rotation(arm_index, rotation.normalized())


func _place_foot(
	target: Marker3D, rest: Vector3, rest_basis: Basis, phase: float, radius: float
) -> void:
	var progress: float = fposmod(phase, _turn_per_stride)
	var contact_turn: float = CONTACT_HALF_ANGLE * 2.0
	# While planted, subtract the same angle the wheel turns to keep the sole on one tread point.
	var angle: float = CONTACT_HALF_ANGLE - progress
	var lift: float = 0.0
	if progress > contact_turn:
		var swing: float = (progress - contact_turn) / (_turn_per_stride - contact_turn)
		angle = lerpf(-CONTACT_HALF_ANGLE, CONTACT_HALF_ANGLE, smoothstep(0.0, 1.0, swing))
		lift = sin(PI * swing) * STEP_LIFT

	var pitch: Basis = Basis(Vector3.RIGHT, angle * _step_weight)
	var axle: Vector3 = Vector3(rest.x, radius, 0.0)
	var ankle: Vector3 = axle + pitch * (rest - axle)
	ankle.y += lift * _step_weight
	target.transform = Transform3D(pitch * rest_basis, ankle)


func cheer(weight: float) -> void:
	_arms.influence = weight
	_stretch_arms(0.85 * weight)
	_wrists[0].position = Vector3(-0.35, 1.46, -0.12)
	_wrists[1].position = Vector3(0.29, 1.59 + 0.32 * weight, -0.11)
	_paws.flex(weight, weight, 0, 0)
	_mouse.position.y += 0.06 * weight


func glide(time: float, deck: Basis, center: Vector3, delta: float) -> void:
	# Reach out in surprise, then tuck both feet and brace against the icing.
	var fold := smoothstep(0.13, 0.92, time)
	var reach := sin(PI * smoothstep(0, 0.8, time))
	var blend := 1.0 - exp(-delta * 12)
	var seat := Vector3(0, lerpf(0.54, 0.19, fold) + reach * 0.16, 0.025)
	var origin := center + deck * (seat - Vector3(0, 1.266, 0.03))
	transform = transform.interpolate_with(Transform3D(deck, origin), blend)
	_mouse.transform = _mouse.transform.interpolate_with(_rest, blend)
	var sk := _arms.get_skeleton()
	var lean := 0.38 * fold + 0.04 * sin(time * 2.0)
	var glance := 0.18 * sin(time * 1.6) * fold
	var head := Quaternion(Vector3.UP, glance) * Quaternion(Vector3.RIGHT, reach * 0.5 - lean)
	for bone: int in [_hips, _spine, _neck]:
		var target := _hips_rest
		if bone == _spine:
			target = _spine_rest * Quaternion(Vector3.RIGHT, lean)
		elif bone == _neck:
			target = _neck_rest * head
		sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(target, blend))
	_arms.influence = lerpf(_arms.influence, 1, blend)
	_stretch_arms(0.72 * smoothstep(0, 0.38, time))
	_paws.flex(0.65 * fold, 0, 0, 0)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var wrist := Vector3(side * 0.43, 1.58 + reach * 0.21, -0.1)
		wrist = wrist.lerp(Vector3(side * 0.26, 1.29, -0.26), fold)
		_wrists[i].position = _wrists[i].position.lerp(wrist, blend)
		var foot := _left_step if i == 0 else _right_step
		var ankle := Vector3(side * 0.14, 1.1 + 0.19 * fold, -0.16 * fold)
		var sole := Basis(Vector3.RIGHT, 0.74 * fold) * (_left_basis if i == 0 else _right_basis)
		foot.transform = foot.transform.interpolate_with(Transform3D(sole, ankle), blend)
		_skin.set_blend_shape_value(i, 0.33 * fold + 0.12 * sin(16 * time + i) * fold)


func celebrate(time: float, routine: Dance.Routine = Dance.Routine.WOOD) -> void:
	if routine != Dance.Routine.WOOD:
		_choreography(time, routine)
		return
	var sk := _arms.get_skeleton()
	if _ride_bones.is_empty():
		for i: int in sk.get_bone_count():
			_ride_bones.append(sk.get_bone_pose(i))
		_dance.play(&"mixamo_com")
		_dance.pause()
	# Remove the clip's sideways travel so the dancer stays on the tread.
	_dance.seek(minf(8.2, 0.5 + time * 2), true)
	var intro := smoothstep(0, 0.32, time)
	var pose := smoothstep(3.8, 4.32, time)
	if pose > 0 or intro < 1:
		for i: int in _ride_bones.size():
			sk.set_bone_pose(
				i, sk.get_bone_pose(i).interpolate_with(_ride_bones[i], 1 - intro + pose)
			)
		sk.set_bone_pose_rotation(
			_neck, sk.get_bone_pose_rotation(_neck) * Quaternion(Vector3.BACK, -0.48 * pose)
		)
	_mouse.transform = _rest
	_mouse.position.y += 0.116 * intro
	_mouse.position.x -= to_local(sk.to_global(sk.get_bone_global_pose(_hips).origin)).x * 0.8
	_arms.influence = pose
	_stretch_arms(0.81 * pose)
	_wrists[0].position = Vector3(-0.36, 1.88, -0.12)
	_wrists[1].position = Vector3(0.34, 1.34, -0.14)
	_paws.shrug = pose
	_left_step.position = _left_rest + Vector3(-0.17, 0.24, -0.12) * pose
	_right_step.position = _right_rest + Vector3.LEFT * 0.075 * pose


func _choreography(time: float, routine: Dance.Routine) -> void:
	if routine == Dance.Routine.MACARENA:
		_moves.macarena(time)
	else:
		_moves.clock(time)
	var weight := smoothstep(0, 0.32, time)
	transform = Transform3D(Basis(Vector3.UP, _moves.turn), Vector3.UP * _moves.hop)
	_mouse.transform = _rest
	_mouse.position += (Vector3.UP * 0.116 + _moves.hips) * weight
	var sk := _arms.get_skeleton()
	var lean := Quaternion(Vector3.BACK, _moves.tilt * weight)
	sk.set_bone_pose_rotation(_spine, _spine_rest * lean)
	sk.set_bone_pose_rotation(_neck, _neck_rest * lean.inverse().slerp(Quaternion.IDENTITY, 0.5))
	_arms.influence = weight
	_stretch_arms(weight * 1.05)
	_paws.palms = _moves.palms
	_paws.flips = _moves.flips
	for i: int in 2:
		_wrists[i].position = _moves.hands[i]
	_left_step.position = _left_rest + _moves.feet[0] * weight
	_right_step.position = _right_rest + _moves.feet[1] * weight


func kick_and_run(time: float, base: Vector3, yaw: float, hop: float, run: float) -> void:
	var stride := sin(8 * PI * run)
	var swing := sin(PI * smoothstep(0.62, 1.06, time))
	var lift := 0.33 * sin(PI * hop) + 0.055 * absf(stride)
	basis = Basis(Vector3.UP, yaw * hop)
	position = base + Vector3.UP * (lift - 1.04 * hop)
	_mouse.position.y = _rest.origin.y + 0.116
	_left_step.position = _left_rest + Vector3(0, maxf(0, stride) * 0.11, 0.13 * stride)
	_right_step.position = (
		_right_rest
		+ Vector3(0, 0.19 * swing + maxf(0, -stride) * 0.11, -0.35 * swing - 0.13 * stride)
	)
	_arms.influence = 1 - smoothstep(1.88, 2.14, time)
	_wrists[0].position = Vector3(-0.28, 1.39 + swing * 0.19, -0.15 * stride)
	_wrists[1].position = Vector3(0.28, 1.39, 0.15 * stride)
