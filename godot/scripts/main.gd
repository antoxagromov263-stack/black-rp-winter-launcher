extends Node3D

const PLAYER_START := Vector3(0.0, 1.0, 8.0)
var player: CharacterBody3D
var camera: Camera3D
var move_input := Vector2.ZERO
var running := false
var jump_requested := false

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
    # Central avenue and the same street grid as the existing Sunset Bay prototype.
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
                _box(self, center + Vector3(float(wx) * 2.55, wy, face * 5.31), Vector3(1.18, 1.12, 0.10), Color(0.10, 0.34, 0.48), false)
                _box(self, center + Vector3(float(wx) * 2.55, wy - 0.62, face * 5.42), Vector3(1.32, 0.09, 0.28), Color(0.86, 0.82, 0.70), false)
    _box(self, center + Vector3(0, 0.95, -5.38), Vector3(1.25, 1.85, 0.16), Color(0.30, 0.20, 0.15))
    if shop:
        _box(self, center + Vector3(0, 2.65, -5.43), Vector3(3.1, 0.42, 0.16), Color(0.08, 0.28, 0.36))
        _box(self, center + Vector3(0, 2.30, -5.55), Vector3(3.5, 0.16, 0.42), Color(0.80, 0.27, 0.17))

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = PLAYER_START
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    var visual := MeshInstance3D.new()
    visual.mesh = capsule
    visual.position.y = 0.9
    visual.material_override = _material(Color(0.18, 0.38, 0.72))
    player.add_child(visual)
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.8
    shape_node.shape = shape
    shape_node.position.y = 0.9
    player.add_child(shape_node)
    add_child(player)

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.current = true
    camera.position = Vector3(0, 5.5, 9.5)
    add_child(camera)
    camera.look_at(PLAYER_START + Vector3(0, 0.8, -2.0), Vector3.UP)

func _make_mobile_hud() -> void:
    var hud_script = load("res://scripts/mobile_hud.gd")
    var hud = hud_script.new()
    hud.move_changed.connect(func(value: Vector2): move_input = value)
    hud.jump_changed.connect(func(pressed: bool): jump_requested = pressed)
    hud.run_changed.connect(func(pressed: bool): running = pressed)
    add_child(hud)

func _physics_process(_delta: float) -> void:
    if player == null:
        return
    var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    var input_dir := move_input if move_input.length() > 0.05 else keyboard
    var direction := Vector3(input_dir.x, 0.0, input_dir.y)
    var speed := 8.0 if running else 5.0
    player.velocity.x = direction.x * speed
    player.velocity.z = direction.z * speed
    if jump_requested and player.is_on_floor():
        player.velocity.y = 7.0
    if not player.is_on_floor():
        player.velocity.y -= 20.0 * _delta
    player.move_and_slide()
    var target := player.global_position + Vector3(0, 5.5, 9.5)
    camera.global_position = camera.global_position.lerp(target, 0.08)
    camera.look_at(player.global_position + Vector3(0, 0.8, -2.0), Vector3.UP)
