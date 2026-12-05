extends Node3D

const TouchControls = preload("res://scripts/touch_controls.gd")

var player: CharacterBody3D
var controls: Control
var hud: Label
var enemies: Array[Node3D] = []
var player_hp := 100.0
var player_xp := 0
var player_gold := 0
var player_level := 1
var defeated := 0
var damage_clock := 0.0
var autosave_clock := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_build_environment()
	_build_world()
	_build_player()
	_build_enemies()
	_build_controls()
	_load_game()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.40, 0.59, 0.72)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.76, 0.68)
	environment.ambient_light_energy = 0.8
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material

func _mesh_node(mesh: Mesh, material: Material, parent: Node, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance

func _build_world() -> void:
	var grass := _material(Color(0.24, 0.43, 0.22))
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(100.0, 100.0)
	_mesh_node(ground_mesh, grass, self, Vector3.ZERO)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.22
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100.0, 0.44, 100.0)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var trunk_material := _material(Color(0.28, 0.18, 0.10))
	var leaf_material := _material(Color(0.12, 0.32, 0.16))
	for i in range(34):
		var x := rng.randf_range(-27.0, 27.0)
		var z := rng.randf_range(-27.0, 27.0)
		if Vector2(x, z).length() < 6.0:
			continue
		var tree := Node3D.new()
		tree.position = Vector3(x, 0.0, z)
		add_child(tree)
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.16
		trunk.bottom_radius = 0.24
		trunk.height = 1.8
		_mesh_node(trunk, trunk_material, tree, Vector3(0.0, 0.9, 0.0))
		var crown := SphereMesh.new()
		crown.radius = 0.92
		crown.height = 1.65
		_mesh_node(crown, leaf_material, tree, Vector3(0.0, 2.0, 0.0))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Hero"
	player.position = Vector3(0.0, 0.05, 0.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.88
	player.add_child(shape)
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.75
	_mesh_node(body_mesh, _material(Color(0.16, 0.34, 0.68)), player, Vector3(0.0, 0.88, 0.0))
	var head := SphereMesh.new()
	head.radius = 0.30
	head.height = 0.60
	_mesh_node(head, _material(Color(0.86, 0.68, 0.49)), player, Vector3(0.0, 1.92, 0.0))
	var sword := BoxMesh.new()
	sword.size = Vector3(0.12, 0.12, 0.95)
	_mesh_node(sword, _material(Color(0.78, 0.80, 0.84)), player, Vector3(0.48, 1.02, -0.36))
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 6.8, 9.5)
	camera.rotation_degrees = Vector3(-31.0, 0.0, 0.0)
	camera.current = true
	camera.fov = 66.0
	player.add_child(camera)
	add_child(player)

func _create_enemy(at: Vector3) -> void:
	var enemy := Node3D.new()
	enemy.position = at
	enemy.set_meta("hp", 2)
	var body := CapsuleMesh.new()
	body.radius = 0.53
	body.height = 1.45
	_mesh_node(body, _material(Color(0.42, 0.18, 0.52)), enemy, Vector3(0.0, 0.74, 0.0))
	var head := SphereMesh.new()
	head.radius = 0.35
	head.height = 0.70
	_mesh_node(head, _material(Color(0.57, 0.27, 0.64)), enemy, Vector3(0.0, 1.62, 0.0))
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.055
	eye_mesh.height = 0.11
	var eye_mat := _material(Color(1.0, 0.82, 0.24))
	_mesh_node(eye_mesh, eye_mat, enemy, Vector3(-0.13, 1.68, -0.29))
	_mesh_node(eye_mesh, eye_mat, enemy, Vector3(0.13, 1.68, -0.29))
	add_child(enemy)
	enemies.append(enemy)

func _build_enemies() -> void:
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var distance := rng.randf_range(7.0, 15.0)
		_create_enemy(Vector3(cos(angle) * distance, 0.0, sin(angle) * distance))

func _build_controls() -> void:
	controls = TouchControls.new()
	controls.attack_pressed.connect(_attack)
	add_child(controls)
	hud = Label.new()
	hud.position = Vector2(22.0, 18.0)
	hud.size = Vector2(620.0, 120.0)
	hud.add_theme_font_size_override("font_size", 23)
	hud.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	hud.add_theme_color_override("font_shadow_color", Color(0.05, 0.08, 0.04, 0.9))
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	controls.add_child(hud)

func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	if controls != null:
		direction.x = controls.movement_vector.x
		direction.z = controls.movement_vector.y
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.z += 1.0
	if direction.length() > 1.0:
		direction = direction.normalized()
	player.velocity.x = direction.x * 5.0
	player.velocity.z = direction.z * 5.0
	if not player.is_on_floor():
		player.velocity.y -= 22.0 * delta
	else:
		player.velocity.y = 0.0
	player.move_and_slide()
	if direction.length() > 0.08:
		player.rotation.y = atan2(direction.x, direction.z)
	_update_enemies(delta)
	damage_clock += delta
	if damage_clock >= 0.5:
		damage_clock = 0.0
		for enemy in enemies:
			if is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 1.55:
				player_hp = maxf(0.0, player_hp - 2.0)
				break
	if player_hp <= 0.0:
		player_hp = 100.0
		player.position = Vector3.ZERO
	_update_hud()
	autosave_clock += delta
	if autosave_clock >= 25.0:
		autosave_clock = 0.0
		_save_game()

func _update_enemies(delta: float) -> void:
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var offset := player.global_position - enemy.global_position
		var distance := Vector2(offset.x, offset.z).length()
		if distance > 1.35 and distance < 22.0:
			var step := Vector3(offset.x, 0.0, offset.z).normalized()
			enemy.position += step * 1.45 * delta
			if step.length() > 0.1:
				enemy.rotation.y = atan2(step.x, step.z)

func _attack() -> void:
	var target: Node3D = null
	var best_distance := 3.4
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var distance := player.global_position.distance_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			target = enemy
	if target == null:
		return
	var remaining := int(target.get_meta("hp")) - 1
	if remaining <= 0:
		enemies.erase(target)
		target.queue_free()
		defeated += 1
		player_xp += 15
		player_gold += 3
		if player_xp >= player_level * 45:
			player_xp -= player_level * 45
			player_level += 1
			player_hp = 100.0
		_create_enemy(Vector3(rng.randf_range(-18.0, 18.0), 0.0, rng.randf_range(-18.0, 18.0)))
	else:
		target.set_meta("hp", remaining)
	_update_hud()

func _update_hud() -> void:
	if hud == null:
		return
	hud.text = "MYKO OFFLINE 3D   |   Seviye %d\nCan: %d/100   XP: %d   Altın: %d\nGörev: 5 canavar yen   (%d/5)" % [player_level, int(player_hp), player_xp, player_gold, mini(defeated, 5)]

func _save_game() -> void:
	if player == null:
		return
	var save := ConfigFile.new()
	save.set_value("hero", "position", player.position)
	save.set_value("hero", "hp", player_hp)
	save.set_value("hero", "xp", player_xp)
	save.set_value("hero", "gold", player_gold)
	save.set_value("hero", "level", player_level)
	save.set_value("hero", "defeated", defeated)
	save.save("user://myko3d_save.cfg")

func _load_game() -> void:
	var save := ConfigFile.new()
	if save.load("user://myko3d_save.cfg") != OK:
		return
	player.position = save.get_value("hero", "position", Vector3.ZERO)
	player_hp = float(save.get_value("hero", "hp", 100.0))
	player_xp = int(save.get_value("hero", "xp", 0))
	player_gold = int(save.get_value("hero", "gold", 0))
	player_level = int(save.get_value("hero", "level", 1))
	defeated = int(save.get_value("hero", "defeated", 0))
