extends CanvasLayer

signal play_requested

const Course = preload("res://levels/courses/course.gd")
const Records = preload("res://ui/startup/records.gd")

var records: Records
var selected: Course.Stage = Course.Stage.WOOD
var play: Button = Button.new()
var _select := Button.new()
var _levels := VBoxContainer.new()
var _stack: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	layer = 5
	var logo: TextureRect = TextureRect.new()
	logo.texture = preload("res://ui/startup/mouse.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(540, 180)
	add_child(_stack)
	_stack.add_theme_constant_override("separation", 18)
	_stack.add_child(logo)
	play.name = "Play"
	play.text = "▶   PLAY"
	_style(play, Vector2(260, 78), 34)
	_stack.add_child(play)
	_select.text = "LEVEL SELECT"
	_style(_select, Vector2(260, 56), 22)
	_stack.add_child(_select)
	_select.pressed.connect(_toggle.bind(true))
	_stack.add_child(_levels)
	_levels.add_theme_constant_override("separation", 16)
	_levels.hide()
	_choice("01   Wood", Course.Stage.WOOD)
	_choice("02   Ice", Course.Stage.ICE)
	_choice("03   Time Rings", Course.Stage.TIME)
	var back := Button.new()
	back.text = "Back"
	_style(back, Vector2(160, 48), 20)
	_levels.add_child(back)
	back.pressed.connect(_toggle.bind(false))
	var hint: Label = Label.new()
	hint.text = "WASD Ride    Space Jump    Shift Sprint    M Mute    Esc Menu"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color", Color("352034"))
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_font_size_override("font_size", 19)
	_stack.add_child(hint)
	play.pressed.connect(_start)
	play.grab_focus(true)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var portrait: bool = size.x < size.y
	var width: float = size.x * (0.87 if portrait else 0.52)
	var ratio: float = minf(width / 540.0, size.y / 560.0)
	_stack.scale = Vector2.ONE * ratio
	var center: Vector2 = size * (Vector2(0.5, 0.25) if portrait else Vector2(0.3, 0.48))
	_stack.position = center - Vector2(270, 256 if _levels.visible else 196) * ratio


func _style(button: Button, size: Vector2, font_size: int) -> void:
	button.custom_minimum_size = size
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("ffe374") if state == "hover" else Color("ffc148")
		style.border_color = Color("352034")
		style.set_border_width_all(5)
		style.set_corner_radius_all(36)
		style.shadow_size = 5 if state != "pressed" else 0
		style.shadow_offset = Vector2(0, 4)
		style.shadow_color = Color("352034")
		if state == "focus":
			style = StyleBoxFlat.new()
			style.draw_center = false
			style.set_border_width_all(3)
			style.set_corner_radius_all(42)
			style.set_expand_margin_all(6)
			style.border_color = Color.WHITE
		button.add_theme_stylebox_override(state, style)
	for color: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		button.add_theme_color_override(color, Color("352034"))


func _choice(title: String, stage: Course.Stage) -> void:
	var button := Button.new()
	var best := records.best(stage)
	button.text = title + ("     PR  %.2f s" % best if best > 0 else "")
	if best > 0:
		button.text += "    "
		for flag: int in [1, 2, 4]:
			button.text += "★" if records.stars(stage) & flag else "☆"
	_style(button, Vector2(490, 56), 21)
	_levels.add_child(button)
	button.pressed.connect(_start.bind(stage))


func _toggle(open: bool) -> void:
	play.visible = not open
	_select.visible = not open
	_levels.visible = open
	if open:
		_levels.get_child(0).grab_focus(true)
	else:
		_select.grab_focus(true)
	_stack.reset_size()
	_layout()


func _unhandled_input(event: InputEvent) -> void:
	if _levels.visible and event.is_action_pressed(&"ui_cancel"):
		_toggle(false)


func _start(stage: Course.Stage = Course.Stage.WOOD) -> void:
	if play.disabled:
		return
	selected = stage
	play.disabled = true
	_select.disabled = true
	for button: Button in _levels.get_children():
		button.disabled = true
	play.release_focus()
	play_requested.emit()
	var fade: Tween = create_tween()
	fade.tween_property(_stack, "modulate:a", 0.0, 0.26)
	fade.tween_callback(queue_free)
