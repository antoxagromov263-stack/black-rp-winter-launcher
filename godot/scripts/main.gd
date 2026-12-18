extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")

var player: CharacterBody3D

func _ready() -> void:
	_build_environment()
	_build_city()
	_build_traffic()
	_spawn_player()
	_spawn_hud()

func _material(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _box(parent: Node3D, position: Vector3, size: Vector3, color: Color, collision: bool = false) -> Node3D:
	var body: Node3D
	if collision:
		body = StaticBody3D.new()
		parent.add_child(body)
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
	else:
		body = Node3D.new()
		parent.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)
	body.position = position
	return body

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.48, 0.78)
	sky_material.sky_horizon_color = Color(0.68, 0.82, 0.91)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	environment.ambient_light_energy = 0.8
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	_box(self, Vector3(0, -0.55, 0), Vector3(230, 1, 260), Color(0.20, 0.43, 0.24), true)

func _build_city() -> void:
	var road_color := Color(0.105, 0.12, 0.14)
	var sidewalk := Color(0.63, 0.64, 0.61)
	for x in [-72.0, -48.0, -24.0, 0.0, 24.0, 48.0, 72.0]:
		_box(self, Vector3(x, -0.015, 0), Vector3(9, 0.12, 240), road_color)
		_box(self, Vector3(x - 5.2, 0.02, 0), Vector3(1.3, 0.18, 240), sidewalk)
		_box(self, Vector3(x + 5.2, 0.02, 0), Vector3(1.3, 0.18, 240), sidewalk)
	for z in [-96.0, -72.0, -48.0, -24.0, 0.0, 24.0, 48.0, 72.0, 96.0]:
		_box(self, Vector3(0, -0.01, z), Vector3(220, 0.12, 8), road_color)
		_box(self, Vector3(0, 0.02, z - 4.7), Vector3(220, 0.18, 1.2), sidewalk)
		_box(self, Vector3(0, 0.02, z + 4.7), Vector3(220, 0.18, 1.2), sidewalk)
	var palette: Array[Color] = [
		Color("#d9c19a"), Color("#b9d1d8"), Color("#d8d5c7"),
		Color("#c7b5a3"), Color("#d7c7ad"), Color("#aebfc2")
	]
	for block_x in range(-3, 4):
		for block_z in range(-4, 5):
			for side in [-1, 1]:
				var x := float(block_x) * 24.0 + float(side) * 8.0
				var z := float(block_z) * 24.0 + 8.0
				var height := 5.5 + float(posmod(block_x * 3 + block_z * 5 + side * 7, 4)) * 1.35
				var color: Color = palette[posmod(block_x - block_z + side * 2, palette.size())]
				_build_building(Vector3(x, 0, z), Vector3(10, height, 12), color)
				if posmod(block_x + block_z, 2) == 0:
					_build_tree(Vector3(x + float(side) * 7.0, 0, z + 8.0))

func _build_building(origin: Vector3, size: Vector3, wall_color: Color) -> void:
	_box(self, origin + Vector3(0, size.y * 0.5, 0), size, wall_color, true)
	_box(self, origin + Vector3(0, size.y + 0.18, 0), Vector3(size.x + 0.5, 0.36, size.z + 0.5), Color("#414a52"))
	for floor_index in range(maxi(1, int(size.y / 2.7))):
		var y := 1.5 + float(floor_index) * 2.55
		for column in range(3):
			var x := -3.2 + float(column) * 3.2
			_box(self, origin + Vector3(x, y, -size.z * 0.5 - 0.07), Vector3(1.25, 1.15, 0.12), Color("#315e75"))
			_box(self, origin + Vector3(x, y, size.z * 0.5 + 0.07), Vector3(1.25, 1.15, 0.12), Color("#315e75"))
	_box(self, origin + Vector3(0, 1.0, -size.z * 0.5 - 0.12), Vector3(1.35, 2.0, 0.18), Color("#654632"))
	_box(self, origin + Vector3(0, size.y + 0.45, 0), Vector3(2.2, 0.2, 2.4), Color("#a74435"))

func _build_tree(at: Vector3) -> void:
	_box(self, at + Vector3(0, 1.1, 0), Vector3(0.45, 2.2, 0.45), Color("#60432d"))
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.5
	sphere.height = 3.0
	crown.mesh = sphere
	crown.material_override = _material(Color("#397c45"))
	crown.position = at + Vector3(0, 3.0, 0)
	add_child(crown)

func _build_traffic() -> void:
	for data in [
		[Vector3(-3.0, 0.0, -18.0), Color("#b43b32")],
		[Vector3(3.0, 0.0, 31.0), Color("#315d91")],
		[Vector3(-50.0, 0.0, -53.0), Color("#d5d7d2")],
		[Vector3(50.0, 0.0, 42.0), Color("#c6a43d")]
	]:
		_build_car(data[0], data[1])

func _build_car(at: Vector3, color: Color) -> void:
	var car := Node3D.new()
	car.position = at
	add_child(car)
	_box(car, Vector3(0, 0.65, 0), Vector3(2.1, 0.75, 4.0), color)
	_box(car, Vector3(0, 1.25, 0.25), Vector3(1.65, 0.75, 2.0), Color("#243b4c"))
	for x in [-1.08, 1.08]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.material_override = _material(Color("#17191c"))
			wheel.position = Vector3(x, 0.38, z)
			wheel.rotation_degrees.z = 90
			car.add_child(wheel)

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	add_child(player)
	player.position = Vector3(0, 0.2, 5)

func _spawn_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	hud.set("player_path", NodePath("../Player"))
	add_child(hud)
