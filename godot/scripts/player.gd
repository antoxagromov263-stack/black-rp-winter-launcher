extends CharacterBody3D

@export var walk_speed := 5.0
@export var run_speed := 8.0
@export var jump_velocity := 5.0
var move_input := Vector2.ZERO
var run_held := false
var jump_requested := false
var gait := 0.0
var camera_pivot: Node3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	body.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#2376c7")
	body.material_override = material
	body.position.y = 0.9
	add_child(body)
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 2.6, 0)
	add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.spring_length = 6.0
	spring.position = Vector3(0, 0.2, 0)
	camera_pivot.add_child(spring)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 72.0
	spring.add_child(camera)
	camera.position = Vector3(0, 0, 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * 0.003)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * 0.002, -0.65, 0.45)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif jump_requested:
		velocity.y = jump_velocity
	jump_requested = false
	var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var keyboard_direction := Vector2(keyboard.x, -keyboard.y)
	var direction_input := move_input if move_input.length() > 0.05 else keyboard_direction
	var basis := camera_pivot.global_transform.basis
	var direction := (basis.x * direction_input.x + -basis.z * direction_input.y)
	direction.y = 0
	direction = direction.normalized()
	var speed := run_speed if run_held or Input.is_key_pressed(KEY_SHIFT) else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if direction.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
		gait += delta * (13.0 if speed == run_speed else 8.0)
	move_and_slide()
