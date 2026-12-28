extends Control

const Score = preload("res://levels/courses/run_score.gd")
const GOLD := Color("ffda58")
const MINT := Color("86f4dc")

var _total := Label.new()
var _clock := Label.new()
var _left := Label.new()
var _popups := Control.new()
var _extra_time := Label.new()
var _time_fade: Tween
var _skeleton: Skeleton3D
var _head: int
var _slot: int
var _tick := AudioStreamPlayer.new()
var _last_beat := -1


func bind(mouse: Node3D) -> void:
	_skeleton = mouse.find_child("Skeleton3D", true, false) as Skeleton3D
	_head = _skeleton.find_bone("mixamorig_Head_05")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel("Score", _total, GOLD, false)
	_panel("Time", _clock, Color.WHITE, true)
	add_child(_extra_time)
	_extra_time.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_extra_time.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_extra_time.offset_right = -32
	_extra_time.offset_top = 74
	_extra_time.add_theme_color_override("font_color", Color("53ff88"))
	_extra_time.add_theme_color_override("font_outline_color", Color("10372b"))
	_extra_time.add_theme_constant_override("outline_size", 7)
	_extra_time.add_theme_font_size_override("font_size", 32)
	_extra_time.hide()
	_tick.stream = _clock_tick()
	_tick.volume_db = -16
	add_child(_tick)
	add_child(_popups)
	_popups.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _panel(title: String, value: Label, color: Color, right: bool) -> void:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT
	)
	if right:
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		panel.offset_right = -18
	else:
		panel.offset_left = 18
	panel.offset_top = 18
	var style := StyleBoxFlat.new()
	style.bg_color = Color("102333e8")
	style.set_corner_radius_all(16)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	panel.add_child(line)
	var caption := Label.new()
	caption.text = title
	caption.add_theme_color_override("font_color", Color("c7dce8"))
	line.add_child(caption)
	line.add_child(value)
	value.add_theme_color_override("font_color", color)
	value.add_theme_font_size_override("font_size", 24)
	if value == _clock:
		line.add_child(_left)
		_left.add_theme_color_override("font_color", MINT)
		_left.add_theme_font_size_override("font_size", 20)


func _clock_tick() -> AudioStreamWAV:
	# A short, damped double resonance gives the countdown a quiet mechanical click.
	var sample := AudioStreamWAV.new()
	sample.mix_rate = 22050
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	data.resize(2 * 990)
	for i: int in 990:
		var t := float(i) / sample.mix_rate
		var click := sin(TAU * 1260 * t) + 0.35 * sin(TAU * 2480 * t)
		data.encode_s16(i * 2, roundi(22000 * click * exp(-145 * t)))
	sample.data = data
	return sample


func add_time(seconds: float) -> void:
	if _time_fade:
		_time_fade.kill()
	_extra_time.text = "+%.0f s" % seconds
	_extra_time.show()
	_extra_time.modulate.a = 1.0
	_time_fade = create_tween()
	_time_fade.tween_property(_extra_time, "modulate:a", 0.0, 0.45).set_delay(0.55)
	_time_fade.tween_callback(_extra_time.hide)


func reset() -> void:
	_extra_time.hide()
	_tick.stop()
	_last_beat = -1
	for popup: Node in _popups.get_children():
		popup.queue_free()
	_slot = 0


func display(score: Score, elapsed: float, remaining: float = -1) -> void:
	_total.text = str(score.points)
	_clock.text = "%.2f s" % elapsed
	_left.visible = remaining >= 0
	if _left.visible:
		_left.text = "%.2f s left" % remaining
		var urgent := remaining < 2.0
		var beat := ceili(remaining * 2) if urgent else -1
		if beat > 0 and beat != _last_beat:
			_tick.play()
		_last_beat = beat
		var pulse := 0.5 + 0.5 * cos(TAU * 2 * remaining)
		var red := Color("ff9797").lerp(Color("ff3838"), pulse)
		_left.add_theme_color_override("font_color", red if urgent else MINT)


func _process(_delta: float) -> void:
	if not visible or _popups.get_child_count() == 0:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var head := _skeleton.to_global(_skeleton.get_bone_global_pose(_head).origin)
	_popups.visible = not camera.is_position_behind(head)
	_popups.position = camera.unproject_position(head + Vector3.UP * 0.68)
	_popups.position.y = maxf(88, _popups.position.y)


func flash(delta: int) -> void:
	if not visible:
		return
	var label := Label.new()
	label.text = "%+d" % delta
	label.add_theme_color_override("font_color", GOLD if delta > 0 else Color("ff5757"))
	label.add_theme_color_override("font_outline_color", Color("172332"))
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_font_size_override("font_size", 36)
	_popups.add_child(label)
	if _popups.get_child_count() == 1:
		_slot = 0
	label.position = Vector2([0, 65, -65][_slot], -26) - label.get_minimum_size() / 2
	_slot = (_slot + 1) % 3
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 40, 0.75)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.3)
	tween.tween_callback(label.queue_free)
