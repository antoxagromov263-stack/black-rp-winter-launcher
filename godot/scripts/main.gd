extends Node3D

const PLAYER_START := Vector3(0.0, 1.0, 8.0)
const WALK_SPEED := 4.2
const RUN_SPEED := 6.8
const GROUND_ACCELERATION := 24.0
const GROUND_DECELERATION := 30.0
const AIR_ACCELERATION := 8.0
const GRAVITY := 22.0
const JUMP_VELOCITY := 7.2
const CAMERA_OFFSET := Vector3(0.0, 5.2, 8.8)

var player: CharacterBody3D
var camera: Camera3D
var visual_root: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var move_input := Vector2.ZERO
var running := false
var jump_just_pressed := false
var walk_phase := 0.0
var hud: CanvasLayer

func _ready() -> void:
    _make_environment()
    _make_city()
    _make_player()
    _make_camera()
    _make_mobile_hud()

func _make_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.78, 0.86)
    env.ambient_light_energy = 0.65
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.shadow_enabled = true
    sun.light_energy = 1.15
    add_child(sun)

func _material(color: Color, roughness: float = 0.88) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision: bool = false) -> Node3D:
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
    mesh_instance.material_override = _material(color)
    body.add_child(mesh_instance)
    parent.add_child(body)
    return body

func _make_city() -> void:
    _box(self, Vector3(0, -0.35, 0), Vector3(150, 0.5, 200), Color(0.25, 0.48, 0.29))
    _box(self, Vector3(0, -0.04, 0), Vector3(10, 0.12, 200), Color(0.12, 0.14, 0.17))
    _box(self, Vector3(0, 0.03, 0), Vector3(0.12, 0.025, 200), Color(0.95, 0.78, 0.35))
    for x_road in [-40.0, -20.0, 20.0, 40.0]:
        _box(self, Vector3(x_road, -0.035, 0), Vector3(7.5, 0.13, 200), Color(0.15, 0.17, 0.19))
    for z_road in [-72.0, -48.0, -24.0, 0.0, 24.0, 48.0, 72.0]:
        _box(self, Vector3(0, -0.035, z_road), Vector3(150, 0.13, 7.5), Color(0.15, 0.17, 0.19))
    for side in [-1.0, 1.0]:
        _box(self, Vector3(side * 6.2, 0.06, 0), Vector3(2.0, 0.18, 200), Color(0.64, 0.66, 0.63))
    var palettes := [
        Color(0.83, 0.72, 0.59), Color(0.62, 0.75, 0.78),
        Color(0.77, 0.78, 0.70), Color(0.72, 0.64, 0.58)
    ]
    for z in range(-84, 85, 24):
        for side in [-1.0, 1.0]:
            for lane in range(2):
                var bx: float = side * (13.5 + float(lane) * 14.5)
                var height: float = (5.4 + float(abs(z / 24) % 3) * 0.8) if lane == 0 else (7.0 + float(abs(z / 24) % 2) * 1.4)
                var wall: Color = palettes[(abs(z / 24) + lane) % palettes.size()]
                _make_building(Vector3(bx, 0, float(z)), height, wall, lane == 0)

func _make_building(center: Vector3, height: float, wall_color: Color, shop: bool) -> void:
    _box(self, center + Vector3(0, height * 0.5, 0), Vector3(8.4, height, 10.5), wall_color, true)
    _box(self, center + Vector3(0, height + 0.18, 0), Vector3(8.8, 0.36, 10.9), Color(0.25, 0.30, 0.34))
    _box(self, center + Vector3(0, height + 0.42, 0), Vector3(2.0, 0.18, 2.2), Color(0.70, 0.22, 0.17))
    for floor in range(2):
        for wx in range(-1, 2):
            var wy := 1.5 + float(floor) * 2.35
            for face in [-1.0, 1.0]:
                _box(self, center + Vector3(float(wx) * 2.55, wy, face * 5.31), Vector3(1.18, 1.12, 0.10), Color(0.10, 0.34, 0.48))
                _box(self, center + Vector3(float(wx) * 2.55, wy - 0.62, face * 5.42), Vector3(1.32, 0.09, 0.28), Color(0.86, 0.82, 0.70))
    _box(self, center + Vector3(0, 0.95, -5.38), Vector3(1.25, 1.85, 0.16), Color(0.30, 0.20, 0.15))
    if shop:
        _box(self, center + Vector3(0, 2.65, -5.43), Vector3(3.1, 0.42, 0.16), Color(0.08, 0.28, 0.36))
        _box(self, center + Vector3(0, 2.30, -5.55), Vector3(3.5, 0.16, 0.42), Color(0.80, 0.27, 0.17))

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
    player.floor_max_angle = deg_to_rad(48.0)

    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.36
    shape.height = 1.75
    shape_node.shape = shape
    shape_node.position.y = 0.88
    player.add_child(shape_node)

    visual_root = Node3D.new()
    visual_root.position.y = 0.0
    player.add_child(visual_root)
    _add_visual_box(visual_root, Vector3(0, 1.08, 0), Vector3(0.62, 0.72, 0.34), Color(0.12, 0.34, 0.72))
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position = Vector3(0, 1.68, 0)
    head.material_override = _material(Color(0.86, 0.68, 0.54))
    visual_root.add_child(head)

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.39, 1.36, 0)
    visual_root.add_child(left_arm)
    _add_visual_box(left_arm, Vector3(0, -0.27, 0), Vector3(0.19, 0.62, 0.22), Color(0.10, 0.29, 0.62))
    right_arm = Node3D.new()
    right_arm.position = Vector3(0.39, 1.36, 0)
    visual_root.add_child(right_arm)
    _add_visual_box(right_arm, Vector3(0, -0.27, 0), Vector3(0.19, 0.62, 0.22), Color(0.10, 0.29, 0.62))

    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.17, 0.76, 0)
    visual_root.add_child(left_leg)
    _add_visual_box(left_leg, Vector3(0, -0.38, 0), Vector3(0.23, 0.76, 0.25), Color(0.12, 0.15, 0.22))
    right_leg = Node3D.new()
    right_leg.position = Vector3(0.17, 0.76, 0)
    visual_root.add_child(right_leg)
    _add_visual_box(right_leg, Vector3(0, -0.27, 0), Vector3(0.23, 0.62, 0.25), Color(0.12, 0.15, 0.22))
    add_child(player)

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.current = true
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

    # Movement follows the camera direction, so joystick up always means forward.
    var camera_right := camera.global_transform.basis.x
    camera_right.y = 0.0
    camera_right = camera_right.normalized()
    var camera_back := camera.global_transform.basis.z
    camera_back.y = 0.0
    camera_back = camera_back.normalized()
    var wish_direction := camera_right * input_vector.x + camera_back * input_vector.y
    if wish_direction.length() > 1.0:
        wish_direction = wish_direction.normalized()

    var keyboard_run := Input.is_key_pressed(KEY_SHIFT)\n    var target_speed := RUN_SPEED if (running or keyboard_run) else WALK_SPEED
    var acceleration := GROUND_ACCELERATION if player.is_on_floor() else AIR_ACCELERATION
    var horizontal_velocity := Vector3(player.velocity.x, 0.0, player.velocity.z)
    var target_velocity := wish_direction * target_speed
    if wish_direction.length() > 0.05:
        horizontal_velocity = horizontal_velocity.move_toward(target_velocity, acceleration * delta)
    else:
        horizontal_velocity = horizontal_velocity.move_toward(Vector3.ZERO, GROUND_DECELERATION * delta)
    player.velocity.x = horizontal_velocity.x
    player.velocity.z = horizontal_velocity.z

    jump_just_pressed = jump_just_pressed or Input.is_action_just_pressed("ui_accept")\n    if jump_just_pressed and player.is_on_floor():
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
        walk_phase += delta * (10.0 if running else 7.0) * minf(horizontal_speed / WALK_SPEED, 1.5)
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
    camera.global_position = camera.global_position.lerp(camera_target, 1.0 - exp(-6.0 * delta))
    camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)
    if hud and hud.has_method("set_speed"):
        hud.set_speed(horizontal_speed)
