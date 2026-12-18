extends CanvasLayer

signal move_changed(value: Vector2)
signal jump_changed(pressed: bool)
signal run_changed(pressed: bool)

class VirtualJoystick:
    extends Control
    signal value_changed(value: Vector2)
    var value := Vector2.ZERO
    var active_index := -1
    var radius := 78.0

    func _ready() -> void:
        custom_minimum_size = Vector2(180, 180)
        queue_redraw()

    func _draw() -> void:
        var center := size * 0.5
        draw_circle(center, radius, Color(0.04, 0.08, 0.13, 0.38))
        draw_arc(center, radius, 0.0, TAU, 64, Color(0.8, 0.9, 1.0, 0.65), 3.0)
        draw_circle(center + value * 48.0, 30.0, Color(0.55, 0.75, 0.95, 0.8))

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            if event.pressed:
                active_index = event.index
                _update_value(event.position)
            elif event.index == active_index:
                active_index = -1
                _set_value(Vector2.ZERO)
        elif event is InputEventScreenDrag and event.index == active_index:
            _update_value(event.position)
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                active_index = 0
                _update_value(event.position)
            else:
                active_index = -1
                _set_value(Vector2.ZERO)
        elif event is InputEventMouseMotion and active_index == 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
            _update_value(event.position)

    func _update_value(point: Vector2) -> void:
        var delta := (point - size * 0.5) / radius
        _set_value(delta.limit_length(1.0))

    func _set_value(next_value: Vector2) -> void:
        value = next_value
        value_changed.emit(value)
        queue_redraw()

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    var stick := VirtualJoystick.new()
    stick.anchor_left = 0.0
    stick.anchor_top = 1.0
    stick.anchor_right = 0.0
    stick.anchor_bottom = 1.0
    stick.offset_left = 28.0
    stick.offset_top = -205.0
    stick.offset_right = 208.0
    stick.offset_bottom = -25.0
    stick.value_changed.connect(func(value: Vector2): move_changed.emit(value))
    root.add_child(stick)

    var jump_button := _make_button("ПРЫЖОК", Vector2(-145, -112), Vector2(-28, -32), root)
    jump_button.button_down.connect(func(): jump_changed.emit(true))
    jump_button.button_up.connect(func(): jump_changed.emit(false))

    var run_button := _make_button("БЕГ", Vector2(-265, -112), Vector2(-150, -32), root)
    run_button.button_down.connect(func(): run_changed.emit(true))
    run_button.button_up.connect(func(): run_changed.emit(false))

    var title := Label.new()
    title.text = "FROST DISTRICT"
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
    title.position = Vector2(28, 20)
    root.add_child(title)

func _make_button(caption: String, top_left: Vector2, bottom_right: Vector2, parent: Control) -> Button:
    var button := Button.new()
    button.text = caption
    button.anchor_left = 1.0
    button.anchor_top = 1.0
    button.anchor_right = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = top_left.x
    button.offset_top = top_left.y
    button.offset_right = bottom_right.x
    button.offset_bottom = bottom_right.y
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 17)
    parent.add_child(button)
    return button
