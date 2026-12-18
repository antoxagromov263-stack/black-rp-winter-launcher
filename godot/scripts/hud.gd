extends CanvasLayer

@export var player_path: NodePath
var player: CharacterBody3D
var stick_touch := -1
var stick_origin := Vector2(112, -118)
var stick_value := Vector2.ZERO
var stick_radius := 66.0
var stick_visual: Control

func _ready() -> void:
	player = get_node(player_path) as CharacterBody3D
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	stick_visual = Control.new()
	stick_visual.position = Vector2(28, -206)
	stick_visual.size = Vector2(168, 168)
	stick_visual.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick_visual.draw.connect(_draw_stick.bind(stick_visual))
	layer.add_child(stick_visual)
	_add_action_button(layer, "JUMP", Vector2(-118, -150), Color("#36c5e8"), _jump)
	_add_action_button(layer, "RUN", Vector2(-244, -128), Color("#e8a34c"), _toggle_run)
	_add_label(layer)

func _add_action_button(parent: Control, label: String, offset: Vector2, color: Color, callback: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.size = Vector2(94, 94)
	button.position = offset
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 48
	style.corner_radius_top_right = 48
	style.corner_radius_bottom_left = 48
	style.corner_radius_bottom_right = 48
	style.border_width_left = 4
	style.border_width_right = 4
	style.border_width_top = 4
	style.border_width_bottom = 4
	style.border_color = Color("#263b4b")
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	parent.add_child(button)
	button.pressed.connect(callback)

func _add_label(parent: Control) -> void:
	var label := Label.new()
	label.text = "FROST DISTRICT  •  SUNSET BAY"
	label.position = Vector2(24, 18)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color.WHITE)
	parent.add_child(label)

func _jump() -> void:
	player.jump_requested = true

func _toggle_run() -> void:
	player.run_held = not player.run_held

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < 230 and event.position.y > get_viewport().get_visible_rect().size.y - 230:
			stick_touch = event.index
			stick_origin = event.position
			_update_stick(event.position)
		elif not event.pressed and event.index == stick_touch:
			stick_touch = -1
			stick_value = Vector2.ZERO
			player.move_input = Vector2.ZERO
			stick_visual.queue_redraw()
	elif event is InputEventScreenDrag and event.index == stick_touch:
		_update_stick(event.position)

func _update_stick(position: Vector2) -> void:
	stick_value = ((position - stick_origin) / stick_radius).limit_length(1.0)
	player.move_input = Vector2(stick_value.x, -stick_value.y)
	stick_visual.queue_redraw()

func _draw_stick(control: Control) -> void:
	var center := control.size * 0.5
	control.draw_circle(center, 70, Color(0.04, 0.08, 0.12, 0.48))
	control.draw_arc(center, 70, 0, TAU, 48, Color(0.75, 0.85, 0.9, 0.75), 3)
	control.draw_circle(center + stick_value * 42, 28, Color("#48c6df"))

func _process(_delta: float) -> void:
	if stick_visual:
		stick_visual.queue_redraw()
