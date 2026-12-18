extends Node3D

const PLAYER_START := Vector3(0.0, 1.0, 8.0)
const WALK_SPEED := 4.2
const RUN_SPEED := 7.2
const GROUND_ACCELERATION := 25.0
const GROUND_DECELERATION := 32.0
const AIR_ACCELERATION := 8.0
const GRAVITY := 22.0
const JUMP_VELOCITY := 7.2
const CAMERA_OFFSET := Vector3(0.0, 6.0, 10.5)

var player: CharacterBody3D
var camera: Camera3D
var visual_root: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var move_input := Vector2.ZERO
var running := false
var jump_requested := false
var jump_just_pressed := false
var walk_phase := 0.0
var hud: CanvasLayer

func _ready() -> void:
    _make_environment()
    _make_city()
    _make_player()
    _make_camera()
    _make_mobile_hud()

func _material(color: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    return mat

func _make_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.31, 0.52)
    sky_mat.sky_horizon_color = Color(0.72, 0.83, 0.91)
    sky_mat.ground_bottom_color = Color(0.13, 0.19, 0.20)
    sky_mat.ground_horizon_color = Color(0.58, 0.67, 0.67)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.79, 0.90)
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.66, 0.76, 0.84)
    env.fog_density = 0.0018
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 90.0
    sun.light_energy = 1.25
    add_child(sun)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision: bool = false, roughness: float = 0.88) -> Node3D:
    var body: Node3D
    if collision:
        var static_body := StaticBody3D.new()
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        shape_node.shape = shape
        static_body.add_child(shape_node)
        body = static_body
    else:
        body = Node3D.new()
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _material(color, roughness)
    body.add_child(mesh_instance)
    parent.add_child(body)
    return body

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    part.mesh = mesh
    part.position = pos
    part.material_override = _material(color)
    parent.add_child(part)
    return part

func _make_city() -> void:
    # Preserve the Sunset Bay street grid and building placement.
    _box(self, Vector3(0, -0.42, 0), Vector3(150, 0.5, 200), Color(0.20, 0.39, 0.24), true)
    _box(self, Vector3(0, -0.08, 0), Vector3(18, 0.16, 200), Color(0.105, 0.12, 0.14))
    _box(self, Vector3(-9.25, 0.0, 0), Vector3(0.5, 0.22, 200), Color(0.58, 0.59, 0.56))
    _box(self, Vector3(9.25, 0.0, 0), Vector3(0.5, 0.22, 200), Color(0.58, 0.59, 0.56))
    # Lane markings and pedestrian crossings.
    for z in range(-90, 91, 12):
        _box(self, Vector3(0, 0.012, float(z)), Vector3(0.16, 0.025, 4.2), Color(0.94, 0.88, 0.68))
    for crossing_z in [-48.0, 0.0, 48.0]:
        for stripe in range(7):
            _box(self, Vector3(-6.8 + float(stripe) * 2.25, 0.025, crossing_z), Vector3(1.35, 0.035, 0.42), Color(0.90, 0.91, 0.87))
    for x_road in [-40.0, -20.0, 20.0, 40.0]:
        _box(self, Vector3(x_road, -0.07, 0), Vector3(7.5, 0.16, 200), Color(0.13, 0.15, 0.17))
        for z in range(-84, 85, 24):
            _box(self, Vector3(x_road - 3.65, 0.025, float(z)), Vector3(0.13, 0.025, 3.0), Color(0.91, 0.83, 0.64))
    for z_road in [-72.0, -24.0, 24.0, 72.0]:
        _box(self, Vector3(0, -0.07, z_road), Vector3(150, 0.16, 7.5), Color(0.13, 0.15, 0.17))
    for side in [-1.0, 1.0]:
        _box(self, Vector3(side * 10.2, 0.04, 0), Vector3(2.0, 0.20, 200), Color(0.63, 0.65, 0.62))
        _box(self, Vector3(side * 11.35, 0.01, 0), Vector3(0.32, 0.12, 200), Color(0.83, 0.80, 0.70))

    var palettes := [
        Color(0.79, 0.69, 0.57), Color(0.58, 0.72, 0.77),
        Color(0.72, 0.75, 0.69), Color(0.68, 0.59, 0.54),
        Color(0.77, 0.77, 0.69), Color(0.54, 0.65, 0.69)
    ]
    for z in range(-84, 85, 24):
        for side in [-1.0, 1.0]:
            for lane in range(2):
                var bx: float = side * (13.5 + float(lane) * 14.5)
                var height: float = (6.2 + float(abs(z / 24) % 3) * 1.1) if lane == 0 else (7.5 + float(abs(z / 24) % 2) * 1.6)
                var wall: Color = palettes[(abs(z / 24) + lane * 2 + int(side + 1.0)) % palettes.size()]
                _make_building(Vector3(bx, 0, float(z)), height, wall, lane == 0)
    _make_street_furniture()
    _make_road_wear()
    _make_park_details()
    _make_parked_cars()

func _make_building(center: Vector3, height: float, wall_color: Color, shop: bool) -> void:
    _box(self, center + Vector3(0, height * 0.5, 0), Vector3(8.4, height, 10.5), wall_color, true)
    _box(self, center + Vector3(0, height + 0.18, 0), Vector3(8.8, 0.36, 10.9), Color(0.20, 0.25, 0.30))
    _box(self, center + Vector3(0, height + 0.40, 0), Vector3(8.55, 0.12, 10.65), wall_color.darkened(0.20))
    var floor_count := 2 if height < 8.5 else 3
    for floor in range(floor_count):
        for wx in range(-1, 2):
            var wy := 1.55 + float(floor) * 2.35
            for face in [-1.0, 1.0]:
                _box(self, center + Vector3(float(wx) * 2.55, wy, face * 5.31), Vector3(1.35, 1.35, 0.12), Color(0.045, 0.16, 0.24))
                _box(self, center + Vector3(float(wx) * 2.55, wy, face * 5.39), Vector3(1.13, 1.13, 0.05), Color(0.10, 0.39, 0.55), false, 0.28)
                _box(self, center + Vector3(float(wx) * 2.55, wy - 0.74, face * 5.48), Vector3(1.48, 0.10, 0.32), Color(0.86, 0.82, 0.70))
            if floor == 1 and wx != 0:
                _make_balcony(center + Vector3(float(wx) * 2.55, wy - 0.62, -5.82))
    for side in [-1.0, 1.0]:
        for floor in range(floor_count):
            var ac_y := 1.25 + float(floor) * 2.35
            _box(self, center + Vector3(side * 4.34, ac_y, 2.2), Vector3(0.42, 0.52, 0.86), Color(0.76, 0.79, 0.80))
            _box(self, center + Vector3(side * 4.57, ac_y, 2.2), Vector3(0.06, 0.32, 0.58), Color(0.32, 0.38, 0.40))
    _box(self, center + Vector3(0, 1.05, -5.38), Vector3(1.35, 2.0, 0.18), Color(0.27, 0.18, 0.13))
    _box(self, center + Vector3(-2.2, 0.52, -5.48), Vector3(1.55, 0.92, 0.18), Color(0.09, 0.25, 0.30))
    _box(self, center + Vector3(2.2, 0.52, -5.48), Vector3(1.55, 0.92, 0.18), Color(0.09, 0.25, 0.30))
    if shop:
        var sign_color := Color(0.05, 0.25, 0.34) if int(center.z) % 2 == 0 else Color(0.48, 0.12, 0.09)
        _box(self, center + Vector3(0, 2.9, -5.48), Vector3(3.9, 0.58, 0.20), sign_color)
        var sign := Label3D.new()
        sign.text = "MARKET" if int(center.z) % 2 == 0 else "CAFE"
        sign.font_size =  thirty_two()
        sign.position = center + Vector3(0, 2.78, -5.61)
        sign.pixel_size = 0.006
        sign.modulate = Color(1.0, 0.91, 0.72)
        add_child(sign)

func _make_balcony(pos: Vector3) -> void:
    _box(self, pos, Vector3(1.85, 0.12, 0.72), Color(0.63, 0.66, 0.66))
    _box(self, pos + Vector3(0, 0.43, -0.31), Vector3(1.85, 0.08, 0.08), Color(0.18, 0.22, 0.25))
    for x in [-0.82, -0.42, 0.0, 0.42, 0.82]:
        _box(self, pos + Vector3(x, 0.22, -0.31), Vector3(0.055, 0.42, 0.055), Color(0.22, 0.27, 0.29))

func thirty_two() -> int:
    return 32

func _make_street_furniture() -> void:
    for z in range(-84, 85, 24):
        for side in [-1.0, 1.0]:
            var lamp_x: float = side * 11.1
            _cylinder(self, Vector3(lamp_x, 2.1, float(z) + 7.0), 0.075, 4.2, Color(0.16, 0.19, 0.22))
            _box(self, Vector3(lamp_x - side * 0.45, 4.15, float(z) + 7.0), Vector3(0.95, 0.12, 0.18), Color(0.18, 0.21, 0.23))
            var lamp := _box(self, Vector3(lamp_x - side * 0.85, 4.08, float(z) + 7.0), Vector3(0.42, 0.16, 0.48), Color(1.0, 0.83, 0.52), false, 0.35)
            var lamp_mesh := lamp.get_child(0) as MeshInstance3D
            var glow := StandardMaterial3D.new()
            glow.albedo_color = Color(1.0, 0.80, 0.42)
            glow.emission_enabled = true
            glow.emission = Color(1.0, 0.58, 0.20)
            glow.emission_energy_multiplier = 0.5
            lamp_mesh.material_override = glow
            _make_tree(Vector3(side * 12.2, 0, float(z) - 5.0))
            _make_bench(Vector3(side * 11.7, 0, float(z) + 2.0), side)
            _make_bin(Vector3(side * 10.9, 0, float(z) - 1.8))
            _make_road_sign(Vector3(side * 12.0, 0, float(z) + 10.0), "P")
            _make_bush(Vector3(side * 12.0, 0, float(z) - 8.0))
    for crossing_z in [-48.0, 0.0, 48.0]:
        _make_traffic_light(Vector3(-10.8, 0, crossing_z - 5.0))
        _make_traffic_light(Vector3(10.8, 0, crossing_z + 5.0))

func _make_bin(pos: Vector3) -> void:
    _box(self, pos + Vector3(0, 0.48, 0), Vector3(0.48, 0.88, 0.48), Color(0.16, 0.30, 0.29))
    _box(self, pos + Vector3(0, 0.94, 0), Vector3(0.54, 0.10, 0.54), Color(0.10, 0.17, 0.18))

func _make_road_sign(pos: Vector3, caption: String) -> void:
    _cylinder(self, pos + Vector3(0, 1.25, 0), 0.045, 2.5, Color(0.36, 0.39, 0.40))
    _box(self, pos + Vector3(0, 2.25, 0), Vector3(0.72, 0.62, 0.10), Color(0.08, 0.35, 0.22))
    var sign_text := Label3D.new()
    sign_text.text = caption
    sign_text.font_size = 30
    sign_text.position = pos + Vector3(0, 2.18, -0.065)
    sign_text.pixel_size = 0.006
    sign_text.modulate = Color.WHITE
    add_child(sign_text)

func _make_traffic_light(pos: Vector3) -> void:
    _cylinder(self, pos + Vector3(0, 2.1, 0), 0.055, 4.2, Color(0.16, 0.18, 0.20))
    _box(self, pos + Vector3(0, 4.0, 0), Vector3(0.34, 0.92, 0.34), Color(0.045, 0.055, 0.065))
    for i in range(3):
        var bulb := _cylinder(self, pos + Vector3(0, 4.28 - float(i) * 0.28, -0.19), 0.095, 0.07, [Color(0.85, 0.12, 0.08), Color(0.92, 0.63, 0.08), Color(0.12, 0.72, 0.28)][i])
        var mat := _material([Color(0.85, 0.12, 0.08), Color(0.92, 0.63, 0.08), Color(0.12, 0.72, 0.28)][i], 0.3)
        mat.emission_enabled = true
        mat.emission = mat.albedo_color
        mat.emission_energy_multiplier = 0.25
        bulb.material_override = mat

func _make_bush(pos: Vector3) -> void:
    for offset in [Vector3.ZERO, Vector3(0.42, 0.05, 0.12), Vector3(-0.38, 0.03, -0.10)]:
        var shrub := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.48
        sphere.height = 0.72
        shrub.mesh = sphere
        shrub.position = pos + offset + Vector3(0, 0.40, 0)
        shrub.material_override = _material(Color(0.10, 0.31, 0.17))
        add_child(shrub)

func _make_road_wear() -> void:
    # Small irregular dark patches and repaired seams break up the clean asphalt.
    for i in range(34):
        var z := -88.0 + float((i * 37) % 176)
        var x := -7.0 + float((i * 19) % 14)
        var length := 0.7 + float(i % 4) * 0.35
        var crack := _box(self, Vector3(x, 0.012, z), Vector3(0.035, 0.012, length), Color(0.055, 0.065, 0.070))
        crack.rotation.y = float(i % 7) * 0.19
    for z in [-60.0, -12.0, 36.0, 84.0]:
        for side in [-1.0, 1.0]:
            _box(self, Vector3(side * 9.0, 0.018, z), Vector3(0.52, 0.018, 2.4), Color(0.18, 0.17, 0.14))
    for z in [-32.0, -8.0, 16.0, 40.0, 64.0]:
        for side in [-1.0, 1.0]:
            _box(self, Vector3(side * 7.25, 0.035, z), Vector3(0.10, 0.025, 5.0), Color(0.83, 0.85, 0.82))

func _make_tree(pos: Vector3) -> void:
    _cylinder(self, pos + Vector3(0, 0.9, 0), 0.22, 1.8, Color(0.30, 0.17, 0.09))
    var crown := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.05
    mesh.height = 2.0
    crown.mesh = mesh
    crown.position = pos + Vector3(0, 2.25, 0)
    crown.material_override = _material(Color(0.10, 0.36, 0.22))
    add_child(crown)
    var crown2 := MeshInstance3D.new()
    var mesh2 := SphereMesh.new()
    mesh2.radius = 0.72
    mesh2.height = 1.4
    crown2.mesh = mesh2
    crown2.position = pos + Vector3(0.55, 2.55, 0.12)
    crown2.material_override = _material(Color(0.14, 0.43, 0.27))
    add_child(crown2)

func _make_bench(pos: Vector3, side: float) -> void:
    _box(self, pos + Vector3(0, 0.48, 0), Vector3(1.6, 0.13, 0.52), Color(0.42, 0.24, 0.12))
    _box(self, pos + Vector3(0, 0.92, -side * 0.20), Vector3(1.6, 0.72, 0.12), Color(0.38, 0.21, 0.12))
    for x in [-0.58, 0.58]:
        _box(self, pos + Vector3(x, 0.22, 0), Vector3(0.10, 0.50, 0.42), Color(0.17, 0.19, 0.20))

func _make_park_details() -> void:
    for z in [-60.0, -12.0, 36.0, 84.0]:
        _box(self, Vector3(31.0, 0.12, z), Vector3(7.0, 0.18, 8.0), Color(0.68, 0.65, 0.55))
        _make_tree(Vector3(29.0, 0, z - 1.8))
        _make_tree(Vector3(33.0, 0, z + 1.8))
        _box(self, Vector3(31.0, 0.35, z), Vector3(1.6, 0.7, 1.6), Color(0.28, 0.43, 0.47))

func _make_parked_cars() -> void:
    _make_car(Vector3(-7.3, 0.0, 14.0), Color(0.72, 0.12, 0.10), 0.0)
    _make_car(Vector3(7.3, 0.0, -16.0), Color(0.10, 0.35, 0.72), PI)
    _make_car(Vector3(-7.3, 0.0, -39.0), Color(0.82, 0.72, 0.20), 0.0)
    _make_car(Vector3(7.3, 0.0, 43.0), Color(0.14, 0.48, 0.34), PI)

func _make_car(pos: Vector3, paint: Color, yaw: float) -> void:
    var car := Node3D.new()
    car.position = pos
    car.rotation.y = yaw
    add_child(car)
    _box(car, Vector3(0, 0.62, 0), Vector3(2.0, 0.62, 3.7), paint, true, 0.34)
    _box(car, Vector3(0, 1.08, -0.12), Vector3(1.62, 0.62, 1.9), paint, false, 0.30)
    _box(car, Vector3(0, 1.12, -0.12), Vector3(1.48, 0.42, 1.72), Color(0.10, 0.22, 0.29), false, 0.20)
    _box(car, Vector3(0, 0.62, -1.91), Vector3(1.5, 0.20, 0.08), Color(0.95, 0.82, 0.65))
    _box(car, Vector3(0, 0.62, 1.91), Vector3(1.5, 0.20, 0.08), Color(0.70, 0.08, 0.06))
    for wx in [-0.96, 0.96]:
        for wz in [-1.18, 1.18]:
            var wheel := _cylinder(car, Vector3(wx, 0.42, wz), 0.38, 0.20, Color(0.035, 0.04, 0.05))
            wheel.rotation.z = PI / 2.0
            var hub := _cylinder(car, Vector3(wx * 1.015, 0.42, wz), 0.17, 0.215, Color(0.52, 0.57, 0.61))
            hub.rotation.z = PI / 2.0

func _add_visual_box(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.mesh = mesh
    part.material_override = _material(color)
    part.position = position
    parent.add_child(part)
    return part

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = PLAYER_START
    player.floor_snap_length = 0.25
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.36
    shape.height = 1.75
    shape_node.shape = shape
    shape_node.position.y = 0.88
    player.add_child(shape_node)

    visual_root = Node3D.new()
    player.add_child(visual_root)
    _add_visual_box(visual_root, Vector3(0, 1.08, 0), Vector3(0.62, 0.72, 0.34), Color(0.07, 0.28, 0.68))
    _add_visual_box(visual_root, Vector3(0, 0.69, 0), Vector3(0.56, 0.18, 0.32), Color(0.88, 0.88, 0.90))
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position = Vector3(0, 1.68, 0)
    head.material_override = _material(Color(0.86, 0.68, 0.54))
    visual_root.add_child(head)
    _add_visual_box(visual_root, Vector3(0, 1.88, 0), Vector3(0.48, 0.13, 0.43), Color(0.10, 0.12, 0.17))

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.39, 1.36, 0)
    visual_root.add_child(left_arm)
    _add_visual_box(left_arm, Vector3(0, -0.27, 0), Vector3(0.19, 0.62, 0.22), Color(0.07, 0.25, 0.62))
    right_arm = Node3D.new()
    right_arm.position = Vector3(0.39, 1.36, 0)
    visual_root.add_child(right_arm)
    _add_visual_box(right_arm, Vector3(0, -0.27, 0), Vector3(0.19, 0.62, 0.22), Color(0.07, 0.25, 0.62))
    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.17, 0.76, 0)
    visual_root.add_child(left_leg)
    _add_visual_box(left_leg, Vector3(0, -0.38, 0), Vector3(0.23, 0.76, 0.25), Color(0.10, 0.13, 0.20))
    right_leg = Node3D.new()
    right_leg.position = Vector3(0.17, 0.76, 0)
    visual_root.add_child(right_leg)
    _add_visual_box(right_leg, Vector3(0, -0.38, 0), Vector3(0.23, 0.76, 0.25), Color(0.10, 0.13, 0.20))
    add_child(player)

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 68.0
    camera.position = PLAYER_START + CAMERA_OFFSET
    add_child(camera)
    camera.look_at(PLAYER_START + Vector3(0, 1.0, 0), Vector3.UP)

func _make_mobile_hud() -> void:
    var hud_script = load("res://scripts/mobile_hud.gd")
    hud = hud_script.new()
    hud.move_changed.connect(_on_move_changed)
    hud.jump_changed.connect(_on_jump_changed)
    hud.run_changed.connect(_on_run_changed)
    add_child(hud)

func _on_move_changed(value: Vector2) -> void:
    move_input = value

func _on_jump_changed(pressed: bool) -> void:
    if pressed and not jump_requested:
        jump_just_pressed = true
    jump_requested = pressed

func _on_run_changed(pressed: bool) -> void:
    running = pressed

func _physics_process(delta: float) -> void:
    if player == null:
        return
    var input_vector := move_input
    if input_vector.length() < 0.05:
        input_vector = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

    var camera_right := camera.global_transform.basis.x
    camera_right.y = 0.0
    camera_right = camera_right.normalized()
    var camera_back := camera.global_transform.basis.z
    camera_back.y = 0.0
    camera_back = camera_back.normalized()
    var wish_direction := camera_right * input_vector.x + camera_back * input_vector.y
    if wish_direction.length() > 1.0:
        wish_direction = wish_direction.normalized()

    var keyboard_run := Input.is_key_pressed(KEY_SHIFT)
    var target_speed := RUN_SPEED if (running or keyboard_run) else WALK_SPEED
    var acceleration := GROUND_ACCELERATION if player.is_on_floor() else AIR_ACCELERATION
    var horizontal_velocity := Vector3(player.velocity.x, 0.0, player.velocity.z)
    var target_velocity := wish_direction * target_speed
    if wish_direction.length() > 0.05:
        horizontal_velocity = horizontal_velocity.move_toward(target_velocity, acceleration * delta)
    else:
        horizontal_velocity = horizontal_velocity.move_toward(Vector3.ZERO, GROUND_DECELERATION * delta)
    player.velocity.x = horizontal_velocity.x
    player.velocity.z = horizontal_velocity.z

    jump_just_pressed = jump_just_pressed or Input.is_action_just_pressed("ui_accept")
    if jump_just_pressed and player.is_on_floor():
        player.velocity.y = JUMP_VELOCITY
    jump_just_pressed = false
    if not player.is_on_floor():
        player.velocity.y -= GRAVITY * delta
    elif player.velocity.y < 0.0:
        player.velocity.y = 0.0
    player.move_and_slide()

    if wish_direction.length() > 0.08:
        var target_yaw := atan2(wish_direction.x, wish_direction.z)
        visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(12.0 * delta, 1.0))

    var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
    if horizontal_speed > 0.15 and player.is_on_floor():
        walk_phase += delta * (11.0 if (running or keyboard_run) else 7.0) * minf(horizontal_speed / WALK_SPEED, 1.6)
        var swing := sin(walk_phase) * 0.48
        left_leg.rotation.x = swing
        right_leg.rotation.x = -swing
        left_arm.rotation.x = -swing * 0.72
        right_arm.rotation.x = swing * 0.72
    else:
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, 0.0, minf(10.0 * delta, 1.0))
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.0, minf(10.0 * delta, 1.0))
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, 0.0, minf(10.0 * delta, 1.0))
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, 0.0, minf(10.0 * delta, 1.0))

    var camera_target := player.global_position + CAMERA_OFFSET
    camera.global_position = camera.global_position.lerp(camera_target, 1.0 - exp(-5.0 * delta))
    camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)
    if hud and hud.has_method("set_speed"):
        hud.set_speed(horizontal_speed)
