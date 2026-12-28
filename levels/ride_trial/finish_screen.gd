extends ColorRect

const Score = preload("res://levels/courses/run_score.gd")
const GOLD := Color("ffce48")
const INK := Color("352034")
const CARD_SIZE := Vector2(600, 426)

var menu := Button.new()
var retry := Button.new()
var next := Button.new()
var stars: Array[Label] = []
var _card := PanelContainer.new()


func present(score: Score, elapsed: float, last: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("32153814")
	add_child(_card)
	_card.size = CARD_SIZE
	var style := _style(Color("39203bd9"), 38)
	style.set_border_width_all(4)
	style.border_color = Color("ffc148")
	style.shadow_color = Color("06132480")
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 8)
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	_card.add_theme_stylebox_override("panel", style)
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", 14)
	_card.add_child(rows)
	_text(rows, "Level complete!", 39, Color("ffe374"))
	var goals := _row(rows, 10)
	var animation := create_tween()
	animation.tween_interval(0.5)
	_goal(goals, "No flatten", score.stars & Score.CLEAN, animation)
	_goal(goals, "Under %d s" % score.time_goal, score.stars & Score.FAST, animation)
	_goal(goals, "%d+ points" % score.score_goal, score.stars & Score.SCORE, animation)
	var totals := _row(rows, 36)
	_text(totals, "Time   %.2f s" % elapsed, 26, Color.WHITE)
	_text(totals, "Score   %d" % score.points, 26, GOLD)
	_text(rows, "Time bonus   +%d" % score.bonus, 17, Color("9cded8"))
	var actions := _row(rows, 16)
	_button(actions, menu, "Menu", 182, Color("71ecd4"))
	_button(actions, retry, "Retry", 100, Color("ff9fbb"))
	_button(actions, next, "Level select" if last else "Next level", 182, GOLD)
	resized.connect(_layout)
	_layout()
	next.grab_focus()


func _layout() -> void:
	var wide := size.x > size.y * 1.15
	var space := size * (Vector2(0.53, 1) if wide else Vector2(1, 0.5))
	var ratio := minf(1.0, minf(space.x / 632, space.y / 458))
	_card.scale = Vector2.ONE * ratio
	_card.position = size - (space + CARD_SIZE * ratio) / 2


func _style(fill: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	return style


func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _text(parent: Control, caption: String, pixels: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _goal(row: HBoxContainer, title: String, earned: int, animation: Tween) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 156
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	var star := _text(column, "☆", 84, Color("e2badd"))
	stars.append(star)
	var caption := _text(column, title, 18, Color("ffe7f3"))
	if earned:
		animation.tween_callback(_light.bind(star, caption))
		animation.tween_property(star, "scale", Vector2.ONE * 1.28, 0.13)
		(
			animation
			. tween_property(star, "scale", Vector2.ONE, 0.28)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
	else:
		animation.tween_interval(0.32)


func _light(star: Label, caption: Label) -> void:
	star.pivot_offset = star.size / 2
	star.text = "★"
	for i: int in 12:
		var spark := ColorRect.new()
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.color = [GOLD, Color("71ecd4"), Color("ff9fbb")][i % 3]
		spark.size = Vector2(6, 12)
		spark.position = star.pivot_offset
		star.add_child(spark)
		var target := spark.position + Vector2.RIGHT.rotated(i * TAU / 12) * (60 + 14 * (i % 2))
		var burst := spark.create_tween().set_parallel()
		burst.tween_property(spark, "position", target, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT
		)
		burst.tween_property(spark, "rotation", float(i), 0.4)
		burst.tween_property(spark, "modulate:a", 0.0, 0.24).set_delay(0.16)
		burst.chain().tween_callback(spark.queue_free)
	star.add_theme_color_override("font_color", GOLD)
	star.add_theme_color_override("font_shadow_color", Color("ca7114"))
	star.add_theme_constant_override("shadow_offset_y", 4)
	caption.add_theme_color_override("font_color", GOLD)


func _button(row: HBoxContainer, button: Button, title: String, width: int, fill: Color) -> void:
	button.text = title
	button.custom_minimum_size = Vector2(width, 44 if button == retry else 58)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 17 if button == retry else 21)
	for state: String in ["normal", "hover", "pressed"]:
		var tint := fill.lightened(0.22) if state == "hover" else fill
		var style := _style(tint, 28)
		style.border_width_bottom = 1 if state == "pressed" else 4
		style.border_color = fill.darkened(0.3)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override(
			"font_color" if state == "normal" else "font_" + state + "_color", INK
		)
	button.add_theme_color_override("font_focus_color", INK)
	var focus := _style(Color.TRANSPARENT, 32)
	focus.set_expand_margin_all(4)
	focus.set_border_width_all(2)
	focus.border_color = Color.WHITE
	button.add_theme_stylebox_override("focus", focus)
	row.add_child(button)
