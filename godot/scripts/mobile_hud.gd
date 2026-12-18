extends CanvasLayer

signal move_changed(value: Vector2)
signal jump_changed(pressed: bool)
signal run_changed(pressed: bool)

var speed_label: Label
var location_label: Label

class VirtualJoystick:
    extends Control
    signal value_changed(value: Vector2)
    var value := Vector2.ZERO
    var active_index := -1
    var radius := 78.0

    func _ready() -> void:
        custom_minimum_size = Vector2(180, 180)
        mouse_filter = Control.MOUSE_FILTER_STOP
        queue_redraw()

    func _draw() -> void:
        var center := size * 0.5
        draw_circle(center, radius + 5.0, Color(0.02, 0.04, 0.08, 0.18))
        draw_circle(center, radius, Color(0.025, 0.055, 0.10, 0.60))
        draw_arc(center, radius, 0.0, TAU, 72, Color(0.65, 0.83, 1.0, 0.82), 3.0, true)
        draw_circle(center, 5.0, Color(0.85, 0.92, 1.0, 0.50))
        draw_circle(center + value * 48.0, 30.0, Color(0.20, 0.61, 0.88, 0.96))
        draw_arc(center + value * 48.0, 30.0, 0.0, TAU, 48, Color(0.91, 0.97, 1.0), 2.0, true)

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            if event.pressed and active_index == -1:
                active_index = event.index
                _update_value(event.position)
                accept_event()
            elif not event.pressed and event.index == active_index:
                active_index = -1
                _set_value(Vector2.ZERO)
                accept_event()
        elif event is InputEventScreenDrag and event.index == active_index:
            _update_value(event.position)
            accept_event()
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                active_index = 0
                _update_value(event.position)
            else:
                active_index = -1
                _set_value(Vector2.ZERO)
            accept_event()
        elif event is InputEventMouseMotion and active_index == 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
            _update_value(event.position)
            accept_event()

    func _update_value(point: Vector2) -> void:
        var delta := (point - size * 0.5) / radius
        _set_value(delta.limit_length(1.0))

    func _set_value(next_value: Vector2) -> void:
        value = next_value
        value_changed.emit(value)
        queue_redraw()

class MiniMap extends Control:
    func _ready() -> void:
        custom_minimum_size = Vector2(142, 142)
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var center := size * 0.5
        draw_circle(center, 70.0, Color(0.025, 0.07, 0.10, 0.90))
        draw_circle(center, 65.0, Color(0.10, 0.22, 0.20, 1.0))
        for x in [-35.0, 0.0, 35.0]:
            draw_rect(Rect2(center + Vector2(x - 5.0, -65), Vector2(10, 130)), Color(0.23, 0.27, 0.29))
        for y in [-35.0, 0.0, 35.0]:
            draw_rect(Rect2(center + Vector2(-65, y - 5.0), Vector2(130, 10)), Color(0.23, 0.27, 0.29))
        for x in [-35.0, 0.0, 35.0]:
            draw_line(center + Vector2(x, -65), center + Vector2(x, 65), Color(0.87, 0.78, 0.55), 1.5)
        for y in [-35.0, 0.0, 35.0]:
            draw_line(center + Vector2(-65, y), center + Vector2(65, y), Color(0.87, 0.78, 0.55), 1.5)
        draw_circle(center + Vector2(8, 10), 7.0, Color(0.20, 0.80, 1.0))
        draw_arc(center, 70.0, 0.0, TAU, 72, Color(0.76, 0.89, 0.97, 0.95), 3.0, true)

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    var brand := Label.new()
    brand.text = "FROST DISTRICT"
    brand.add_theme_font_size_override("font_size", 22)
    brand.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
    brand.position = Vector2(188, 20)
    root.add_child(brand)

    location_label = Label.new()
    location_label.text = "SUNSET BAY  /  ЦЕНТР"
    location_label.add_theme_font_size_override("font_size", 12)
    location_label.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96))
    location_label.position = Vector2(190, 48)
    root.add_child(location_label)

    var map := MiniMap.new()
    map.position = Vector2(24, 18)
    root.add_child(map)

    var stats := PanelContainer.new()
    stats.anchor_left = 1.0
    stats.anchor_right = 1.0
    stats.offset_left = -228
    stats.offset_right = -24
    stats.offset_top = 20
    stats.offset_bottom = 112
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.025, 0.065, 0.105, 0.88)
    panel_style.border_color = Color(0.22, 0.54, 0.72, 0.85)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 16
    panel_style.content_margin_right = 16
    panel_style.content_margin_top = 9
    panel_style.content_margin_bottom = 8
    stats.add_theme_stylebox_override("panel", panel_style)
    root.add_child(stats)

    var stat_column := VBoxContainer.new()
    stat_column.add_theme_constant_override("separation", 3)
    stats.add_child(stat_column)
    var money := Label.new()
    money.text = "$ 12 500"
    money.add_theme_font_size_override("font_size", 22)
    money.add_theme_color_override("font_color", Color(0.30, 0.94, 0.68))
    stat_column.add_child(money)
    var status := Label.new()
    status.text = "HP  100     LVL  01"
    status.add_theme_font_size_override("font_size", 12)
    status.add_theme_color_override("font_color", Color(0.88, 0.93, 0.98))
    stat_column.add_child(status)

    speed_label = Label.new()
    speed_label.text = "0 км/ч"
    speed_label.add_theme_font_size_override("font_size", 15)
    speed_label.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0))
    speed_label.position = Vector2(190, 72)
    root.add_child(speed_label)

    var stick := VirtualJoystick.new()
    stick.anchor_left = 0.0
    stick.anchor_top = 1.0
    stick.anchor_right = 0.0
    stick.anchor_bottom = 1.0
    stick.offset_left = 24.0
    stick.offset_top = -204.0
    stick.offset_right = 204.0
    stick.offset_bottom = -24.0
    stick.value_changed.connect(func(value: Vector2): move_changed.emit(value))
    root.add_child(stick)

    var jump_button := _make_button("↑", Vector2(-142, -160), Vector2(-24, -42), root, Color(0.10, 0.57, 0.78))
    jump_button.button_down.connect(func(): jump_changed.emit(true))
    jump_button.button_up.connect(func(): jump_changed.emit(false))

    var run_button := _make_button("БЕГ", Vector2(-270, -132), Vector2(-164, -26), root, Color(0.91, 0.48, 0.16))
    run_button.button_down.connect(func(): run_changed.emit(true))
    run_button.button_up.connect(func(): run_changed.emit(false))

func set_speed(speed: float) -> void:
    if is_instance_valid(speed_label):
        speed_label.text = "%d км/ч" % int(speed * 3.6)

func _make_button(caption: String, top_left: Vector2, bottom_right: Vector2, parent: Control, tint: Color) -> Button:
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
    button.add_theme_font_size_override("font_size", 24 if caption == "↑" else 16)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(tint.r, tint.g, tint.b, 0.91)
    normal.border_color = Color(0.90, 0.96, 1.0, 0.90)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(54)
    normal.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
    normal.shadow_size = 8
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = tint.lightened(0.18)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", normal)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    parent.add_child(button)
    return button
