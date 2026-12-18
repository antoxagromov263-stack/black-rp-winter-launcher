extends CanvasLayer

signal move_changed(value: Vector2)
signal jump_changed(pressed: bool)
signal run_changed(pressed: bool)
signal action_pressed

var speed_label: Label
var location_label: Label

class VirtualJoystick:
    extends Control
    signal value_changed(value: Vector2)
    var value := Vector2.ZERO
    var active_index := -1
    var radius := 62.0

    func _ready() -> void:
        custom_minimum_size = Vector2(148, 148)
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
        custom_minimum_size = Vector2(118, 118)
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var center := size * 0.5
        draw_circle(center, 58.0, Color(0.025, 0.07, 0.10, 0.70))
        draw_circle(center, 54.0, Color(0.10, 0.22, 0.20, 0.78))
        for x in [-29.0, 0.0, 29.0]:
            draw_rect(Rect2(center + Vector2(x - 4.0, -54), Vector2(8, 108)), Color(0.23, 0.27, 0.29))
        for y in [-35.0, 0.0, 35.0]:
            draw_rect(Rect2(center + Vector2(-54, y - 4.0), Vector2(108, 8)), Color(0.23, 0.27, 0.29))
        for x in [-35.0, 0.0, 35.0]:
            draw_line(center + Vector2(x, -54), center + Vector2(x, 54), Color(0.87, 0.78, 0.55), 1.5)
        for y in [-35.0, 0.0, 35.0]:
            draw_line(center + Vector2(-54, y), center + Vector2(54, y), Color(0.87, 0.78, 0.55), 1.5)
        draw_circle(center + Vector2(7, 9), 5.0, Color(0.20, 0.80, 1.0))
        draw_circle(center + Vector2(-20, -15), 3.5, Color(1.0, 0.72, 0.18))
        draw_circle(center + Vector2(24, -23), 3.5, Color(0.95, 0.30, 0.24))
        draw_string(ThemeDB.fallback_font, center + Vector2(-4, -43), "N", HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Color(0.95, 0.98, 1.0, 0.9))
        draw_arc(center, 58.0, 0.0, TAU, 72, Color(0.76, 0.89, 0.97, 0.75), 2.0, true)

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    var brand := Label.new()
    brand.text = "ФРОСТ ДИСТРИКТ"
    brand.add_theme_font_size_override("font_size", 22)
    brand.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
    brand.position = Vector2(188, 20)
    root.add_child(brand)

    location_label = Label.new()
    location_label.text = "САНСЕТ-БЕЙ  /  ЦЕНТР"
    location_label.add_theme_font_size_override("font_size", 12)
    location_label.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96))
    location_label.position = Vector2(190, 48)
    root.add_child(location_label)

    var map := MiniMap.new()
    map.position = Vector2(18, 18)
    root.add_child(map)

    var stats := PanelContainer.new()
    stats.anchor_left = 1.0
    stats.anchor_right = 1.0
    stats.offset_left = -250
    stats.offset_right = -18
    stats.offset_top = 18
    stats.offset_bottom = 128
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
    money.text = "₽ 12 500"
    money.add_theme_font_size_override("font_size", 22)
    money.add_theme_color_override("font_color", Color(0.30, 0.94, 0.68))
    stat_column.add_child(money)
    var status := Label.new()
    status.text = "ЗДОРОВЬЕ 100   БРОНЯ 0"
    status.add_theme_font_size_override("font_size", 12)
    status.add_theme_color_override("font_color", Color(0.88, 0.93, 0.98))
    stat_column.add_child(status)
    var wanted := Label.new()
    wanted.text = "РОЗЫСК  ☆ ☆ ☆ ☆ ☆     УРОВЕНЬ 01"
    wanted.add_theme_font_size_override("font_size", 11)
    wanted.add_theme_color_override("font_color", Color(1.0, 0.79, 0.42))
    stat_column.add_child(wanted)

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
    stick.offset_left = 18.0
    stick.offset_top = -166.0
    stick.offset_right = 166.0
    stick.offset_bottom = -18.0
    stick.value_changed.connect(func(value: Vector2): move_changed.emit(value))
    root.add_child(stick)

    var jump_button := _make_button("ПРЫЖОК", Vector2(-112, -116), Vector2(-18, -22), root, Color(0.10, 0.57, 0.78))
    jump_button.add_theme_font_size_override("font_size", 12)
    jump_button.button_down.connect(func(): jump_changed.emit(true))
    jump_button.button_up.connect(func(): jump_changed.emit(false))

    var run_button := _make_button("БЕГ", Vector2(-218, -88), Vector2(-128, -22), root, Color(0.91, 0.48, 0.16))
    run_button.add_theme_font_size_override("font_size", 13)
    run_button.button_down.connect(func(): run_changed.emit(true))
    run_button.button_up.connect(func(): run_changed.emit(false))

    var action_button := _make_button("ДЕЙСТВИЕ", Vector2(-132, -198), Vector2(-18, -130), root, Color(0.15, 0.43, 0.60))
    action_button.add_theme_font_size_override("font_size", 11)
    action_button.pressed.connect(func(): action_pressed.emit())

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
    normal.bg_color = Color(tint.r, tint.g, tint.b, 0.70)
    normal.border_color = Color(0.90, 0.96, 1.0, 0.90)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(54)
    normal.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
    normal.shadow_size = 4
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = tint.lightened(0.18)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", normal)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    parent.add_child(button)
    return button
