extends Node3D

const TouchControls = preload("res://scripts/touch_controls.gd")

var player: CharacterBody3D
var gameplay_camera: Camera3D
var controls: Control
var hud: Label
var player_body: MeshInstance3D
var player_weapon: MeshInstance3D
var bow_weapon: MeshInstance3D
var staff_weapon: MeshInstance3D
var sword_hilt: MeshInstance3D
var bow_string_node: MeshInstance3D
var magic_crystal: MeshInstance3D
var active_weapon: MeshInstance3D
var player_arms: Array[MeshInstance3D] = []
var player_legs: Array[MeshInstance3D] = []
var animation_clock := 0.0
var selection_layer: CanvasLayer
var selection_info: Label
var selected_class := "Savaşçı"
var player_max_hp := 100.0
var attack_power := 2
var player_defense := 0.0
var enemies: Array[Node3D] = []
var player_hp := 100.0
var player_xp := 0
var player_gold := 0
var player_level := 1
var defeated := 0
var damage_clock := 0.0
var autosave_clock := 0.0
var world_clock := 0.0
var attack_cooldown := 0.0
var skill_cooldowns := [0.0, 0.0]
var attack_tween: Tween
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_build_environment()
	_build_world()
	_build_player()
	_build_enemies()
	_build_controls()
	_load_game()
	_build_character_selection()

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
	sun.shadow_enabled = false
	add_child(sun)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _mesh_node(mesh: Mesh, material: Material, parent: Node, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance

func _build_world() -> void:
	var grass := _material(Color(0.20, 0.38, 0.19))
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

	var trunk_material := _material(Color(0.25, 0.15, 0.08))
	var leaf_dark := _material(Color(0.08, 0.25, 0.12))
	var leaf_mid := _material(Color(0.13, 0.34, 0.16))
	var leaf_light := _material(Color(0.20, 0.42, 0.18))
	var stone_material := _material(Color(0.34, 0.36, 0.34))
	var path_material := _material(Color(0.48, 0.43, 0.32))

	# A winding old stone trail leads away from the starting clearing.
	for i in range(18):
		var slab := BoxMesh.new()
		slab.size = Vector3(rng.randf_range(1.0, 1.7), 0.12, rng.randf_range(0.65, 1.0))
		var z := -float(i) * 2.0 - 1.5
		var x := sin(float(i) * 0.34) * 1.8
		var stone := _mesh_node(slab, path_material, self, Vector3(x, 0.08, z))
		stone.rotation.y = rng.randf_range(-0.18, 0.18)

	# Mixed woodland: trunks, layered crowns and scattered stones.
	for i in range(20):
		var x := rng.randf_range(-34.0, 34.0)
		var z := rng.randf_range(-34.0, 34.0)
		if Vector2(x, z).length() < 7.0:
			continue
		var tree := Node3D.new()
		tree.position = Vector3(x, 0.0, z)
		tree.rotation.y = rng.randf_range(0.0, TAU)
		var scale_factor := rng.randf_range(0.78, 1.28)
		tree.scale = Vector3.ONE * scale_factor
		add_child(tree)
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.13
		trunk.bottom_radius = 0.25
		trunk.height = 2.25
		_mesh_node(trunk, trunk_material, tree, Vector3(0.0, 1.12, 0.0))
		for tier in range(2):
			var crown := SphereMesh.new()
			crown.radius = 0.95 - float(tier) * 0.12
			crown.height = 1.55 - float(tier) * 0.12
			var leaf_mat: Material = leaf_dark if tier == 0 else (leaf_mid if tier == 1 else leaf_light)
			_mesh_node(crown, leaf_mat, tree, Vector3(0.0, 2.0 + float(tier) * 0.58, 0.0))
		if i % 2 == 0:
			var rock := SphereMesh.new()
			rock.radius = rng.randf_range(0.35, 0.7)
			rock.height = rng.randf_range(0.45, 0.9)
			var rock_node := _mesh_node(rock, stone_material, self, Vector3(x + rng.randf_range(-1.4, 1.4), 0.18, z + rng.randf_range(-1.4, 1.4)))
			rock_node.scale = Vector3(1.4, 0.7, 1.0)

	# Small ruined stone pillars give the clearing an old fantasy-world feel.
	for side in [-1.0, 1.0]:
		for i in range(3):
			var pillar := CylinderMesh.new()
			pillar.top_radius = 0.34
			pillar.bottom_radius = 0.42
			pillar.height = rng.randf_range(1.6, 2.5)
			var px: float = side * (7.0 + float(i % 2) * 1.2)
			var pz := -8.0 - float(i) * 3.0
			_mesh_node(pillar, stone_material, self, Vector3(px, pillar.height * 0.5, pz))
			var cap := BoxMesh.new()
			cap.size = Vector3(1.0, 0.22, 1.0)
			_mesh_node(cap, path_material, self, Vector3(px, pillar.height + 0.04, pz))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Hero"
	player.position = Vector3(0.0, 0.05, 0.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.9
	shape.shape = capsule
	shape.position.y = 0.95
	player.add_child(shape)

	# Original low-poly adventurer built from separate armor pieces.
	var armor := _material(Color(0.16, 0.34, 0.68))
	var leather := _material(Color(0.25, 0.16, 0.10))
	var skin := _material(Color(0.78, 0.57, 0.39))
	var steel := _material(Color(0.78, 0.82, 0.88))
	var dark := _material(Color(0.10, 0.12, 0.16))
	var torso := CapsuleMesh.new()
	torso.radius = 0.36
	torso.height = 1.05
	player_body = _mesh_node(torso, armor, player, Vector3(0.0, 1.12, 0.0))
	var chest := BoxMesh.new()
	chest.size = Vector3(0.54, 0.44, 0.13)
	_mesh_node(chest, steel, player, Vector3(0.0, 1.22, -0.30))
	var head := SphereMesh.new()
	head.radius = 0.27
	head.height = 0.54
	_mesh_node(head, skin, player, Vector3(0.0, 1.88, 0.0))
	var helmet := SphereMesh.new()
	helmet.radius = 0.31
	helmet.height = 0.34
	_mesh_node(helmet, steel, player, Vector3(0.0, 2.08, 0.0))
	var helmet_peak := BoxMesh.new()
	helmet_peak.size = Vector3(0.42, 0.08, 0.38)
	_mesh_node(helmet_peak, steel, player, Vector3(0.0, 2.12, -0.12))
	for side in [-1.0, 1.0]:
		var arm := CapsuleMesh.new()
		arm.radius = 0.13
		arm.height = 0.72
		var arm_node := _mesh_node(arm, armor, player, Vector3(side * 0.48, 1.18, 0.0))
		arm_node.rotation_degrees.z = side * -13.0
		player_arms.append(arm_node)
		var glove := SphereMesh.new()
		glove.radius = 0.15
		glove.height = 0.30
		_mesh_node(glove, leather, player, Vector3(side * 0.55, 0.78, -0.02))
		var leg := CapsuleMesh.new()
		leg.radius = 0.15
		leg.height = 0.72
		var leg_node := _mesh_node(leg, dark, player, Vector3(side * 0.19, 0.38, 0.02))
		player_legs.append(leg_node)
		var boot := BoxMesh.new()
		boot.size = Vector3(0.30, 0.16, 0.42)
		_mesh_node(boot, leather, player, Vector3(side * 0.19, 0.10, -0.09))
	var sword := BoxMesh.new()
	sword.size = Vector3(0.10, 0.10, 0.92)
	player_weapon = _mesh_node(sword, steel, player, Vector3(0.66, 1.03, -0.36))
	player_weapon.rotation_degrees.x = -18.0
	var hilt := BoxMesh.new()
	hilt.size = Vector3(0.34, 0.09, 0.12)
	sword_hilt = _mesh_node(hilt, leather, player, Vector3(0.66, 1.03, 0.05))

	# Archer bow: a wooden curved loop with a visible string.
	var bow_mesh := TorusMesh.new()
	bow_mesh.inner_radius = 0.34
	bow_mesh.outer_radius = 0.42
	bow_weapon = _mesh_node(bow_mesh, _material(Color(0.48, 0.27, 0.12)), player, Vector3(0.66, 1.08, -0.30))
	bow_weapon.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var bow_string := CylinderMesh.new()
	bow_string.top_radius = 0.012
	bow_string.bottom_radius = 0.012
	bow_string.height = 0.76
	bow_string_node = _mesh_node(bow_string, _material(Color(0.85, 0.82, 0.72)), player, Vector3(0.66, 1.08, -0.30))
	bow_string_node.rotation_degrees.z = 90.0

	# Mage staff: dark shaft and a bright magical crystal.
	var staff_mesh := CylinderMesh.new()
	staff_mesh.top_radius = 0.045
	staff_mesh.bottom_radius = 0.065
	staff_mesh.height = 1.65
	staff_weapon = _mesh_node(staff_mesh, _material(Color(0.30, 0.18, 0.12)), player, Vector3(0.66, 1.15, -0.28))
	var crystal := SphereMesh.new()
	crystal.radius = 0.19
	crystal.height = 0.38
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.22, 0.78, 1.0)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.10, 0.55, 1.0)
	crystal_mat.emission_energy_multiplier = 1.4
	magic_crystal = _mesh_node(crystal, crystal_mat, player, Vector3(0.66, 2.02, -0.28))
	# Add the player to the active scene before creating the camera.
	# This ensures Godot activates the camera after it enters the scene tree.
	add_child(player)
	var camera := Camera3D.new()
	camera.name = "GameplayCamera"
	camera.top_level = true
	camera.fov = 66.0
	add_child(camera)
	gameplay_camera = camera
	gameplay_camera.global_position = player.global_position + Vector3(0.0, 6.8, 9.5)
	gameplay_camera.look_at(player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	camera.make_current()
	camera.current = true
func _create_enemy(at: Vector3) -> void:
	var enemy := Node3D.new()
	enemy.position = at
	enemy.set_meta("hp", 5)
	# Original forest goblin silhouette, assembled from low-poly pieces.
	var hide_mat := _material(Color(0.28, 0.38, 0.18))
	var belly_mat := _material(Color(0.40, 0.31, 0.16))
	var skin_mat := _material(Color(0.43, 0.56, 0.25))
	var bone_mat := _material(Color(0.77, 0.72, 0.52))
	var dark_mat := _material(Color(0.12, 0.14, 0.10))
	var enemy_arms: Array[MeshInstance3D] = []
	var enemy_legs: Array[MeshInstance3D] = []
	var body := CapsuleMesh.new()
	body.radius = 0.43
	body.height = 1.25
	_mesh_node(body, hide_mat, enemy, Vector3(0.0, 0.78, 0.0))
	var belly := SphereMesh.new()
	belly.radius = 0.38
	belly.height = 0.55
	_mesh_node(belly, belly_mat, enemy, Vector3(0.0, 0.78, -0.27))
	var head := SphereMesh.new()
	head.radius = 0.34
	head.height = 0.62
	_mesh_node(head, skin_mat, enemy, Vector3(0.0, 1.57, 0.0))
	for side in [-1.0, 1.0]:
		var ear := CylinderMesh.new()
		ear.top_radius = 0.0
		ear.bottom_radius = 0.14
		ear.height = 0.42
		var ear_node := _mesh_node(ear, skin_mat, enemy, Vector3(side * 0.39, 1.64, 0.0))
		ear_node.rotation_degrees.z = side * -75.0
		var leg := CapsuleMesh.new()
		leg.radius = 0.16
		leg.height = 0.62
		var leg_node := _mesh_node(leg, dark_mat, enemy, Vector3(side * 0.20, 0.24, 0.02))
		enemy_legs.append(leg_node)
		var arm := CapsuleMesh.new()
		arm.radius = 0.15
		arm.height = 0.70
		var arm_node := _mesh_node(arm, skin_mat, enemy, Vector3(side * 0.48, 0.87, 0.0))
		arm_node.rotation_degrees.z = side * -22.0
		enemy_arms.append(arm_node)
	var brow := BoxMesh.new()
	brow.size = Vector3(0.52, 0.10, 0.12)
	_mesh_node(brow, dark_mat, enemy, Vector3(0.0, 1.73, -0.30))
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.055
	eye_mesh.height = 0.11
	var eye_mat := _material(Color(1.0, 0.78, 0.18))
	_mesh_node(eye_mesh, eye_mat, enemy, Vector3(-0.13, 1.59, -0.31))
	_mesh_node(eye_mesh, eye_mat, enemy, Vector3(0.13, 1.59, -0.31))
	var tooth := CylinderMesh.new()
	tooth.top_radius = 0.0
	tooth.bottom_radius = 0.07
	tooth.height = 0.20
	var tooth_node := _mesh_node(tooth, bone_mat, enemy, Vector3(0.0, 1.34, -0.32))
	tooth_node.rotation_degrees.x = 180.0
	enemy.set_meta("arms", enemy_arms)
	enemy.set_meta("legs", enemy_legs)
	add_child(enemy)
	enemies.append(enemy)
func _build_enemies() -> void:
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var distance := rng.randf_range(7.0, 15.0)
		_create_enemy(Vector3(cos(angle) * distance, 0.0, sin(angle) * distance))

func _build_controls() -> void:
	controls = TouchControls.new()
	controls.attack_pressed.connect(_attack)
	controls.skill_pressed.connect(_use_skill)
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

func _build_character_selection() -> void:
	controls.visible = false
	selection_layer = CanvasLayer.new()
	selection_layer.layer = 10
	add_child(selection_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	selection_layer.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.035, 0.055, 0.94)
	root.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	root.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var heading := Label.new()
	heading.text = "KARAKTERİNİ SEÇ"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 34)
	heading.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48))
	column.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "Macera için sınıfını belirle. Her sınıfın farklı güçlü yönleri vardır."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.83, 0.86, 0.91))
	column.add_child(subtitle)
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 18)
	column.add_child(cards)
	cards.add_child(_class_card("SAVAŞÇI", "Yüksek can ve savunma\nYakın dövüş uzmanı", "Savaşçı"))
	cards.add_child(_class_card("OKÇU", "Dengeli can\nHızlı ve güçlü saldırı", "Okçu"))
	cards.add_child(_class_card("BÜYÜCÜ", "Düşük can\nEn yüksek saldırı gücü", "Büyücü"))
	selection_info = Label.new()
	selection_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection_info.add_theme_font_size_override("font_size", 20)
	selection_info.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	column.add_child(selection_info)
	var confirm := Button.new()
	confirm.text = "BU KARAKTERLE BAŞLA"
	confirm.custom_minimum_size = Vector2(280, 58)
	confirm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	confirm.add_theme_font_size_override("font_size", 22)
	confirm.pressed.connect(_confirm_character)
	column.add_child(confirm)
	_apply_class(selected_class)

func _class_card(title: String, description: String, hero_class: String) -> Button:
	var card := Button.new()
	card.text = title + "\n\n" + description
	card.custom_minimum_size = Vector2(230, 190)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_font_size_override("font_size", 21)
	card.pressed.connect(_choose_class.bind(hero_class))
	return card

func _choose_class(hero_class: String) -> void:
	selected_class = hero_class
	_apply_class(hero_class)

func _apply_class(hero_class: String) -> void:
	match hero_class:
		"Savaşçı":
			player_max_hp = 140.0
			attack_power = 2
			player_defense = 2.0
			if player_body != null:
				player_body.material_override = _material(Color(0.16, 0.34, 0.72))
			if player_weapon != null:
				player_weapon.material_override = _material(Color(0.82, 0.84, 0.90))
		"Okçu":
			player_max_hp = 100.0
			attack_power = 3
			player_defense = 1.0
			if player_body != null:
				player_body.material_override = _material(Color(0.20, 0.48, 0.27))
			if player_weapon != null:
				player_weapon.material_override = _material(Color(0.55, 0.34, 0.16))
		"Büyücü":
			player_max_hp = 85.0
			attack_power = 4
			player_defense = 0.0
			if player_body != null:
				player_body.material_override = _material(Color(0.43, 0.20, 0.65))
			if player_weapon != null:
				player_weapon.material_override = _material(Color(0.30, 0.78, 0.95))
	if player_weapon != null:
		player_weapon.visible = hero_class == "Savaşçı"
	if sword_hilt != null:
		sword_hilt.visible = hero_class == "Savaşçı"
	if bow_weapon != null:
		bow_weapon.visible = hero_class == "Okçu"
	if bow_string_node != null:
		bow_string_node.visible = hero_class == "Okçu"
	if staff_weapon != null:
		staff_weapon.visible = hero_class == "Büyücü"
	if magic_crystal != null:
		magic_crystal.visible = hero_class == "Büyücü"
	active_weapon = player_weapon
	if hero_class == "Okçu":
		active_weapon = bow_weapon
	elif hero_class == "Büyücü":
		active_weapon = staff_weapon
	player_hp = minf(player_hp, player_max_hp)
	if selection_info != null:
		selection_info.text = "%s   |   Can: %.0f   |   Saldırı: %d   |   Savunma: %.0f" % [hero_class, player_max_hp, attack_power, player_defense]

func _confirm_character() -> void:
	player_hp = player_max_hp
	player.position = Vector3(0.0, 0.05, 0.0)
	_save_game()
	selection_layer.queue_free()
	controls.visible = true
	_update_hud()

func _process(delta: float) -> void:
	# Smooth independent camera follow to reduce visible judder while moving.
	if is_instance_valid(gameplay_camera) and is_instance_valid(player):
		var camera_target := player.global_position + Vector3(0.0, 6.8, 9.5)
		gameplay_camera.global_position = gameplay_camera.global_position.lerp(camera_target, 1.0 - exp(-8.0 * delta))
		gameplay_camera.look_at(player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	if controls != null:
		if is_instance_valid(gameplay_camera):
			var camera_basis := gameplay_camera.global_transform.basis
			direction = camera_basis.x * controls.movement_vector.x + camera_basis.z * controls.movement_vector.y
			direction.y = 0.0
		else:
			direction = Vector3(controls.movement_vector.x, 0.0, controls.movement_vector.y)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.z += 1.0
	if direction.length() > 0.08:
		direction = direction.normalized()
	player.velocity.x = direction.x * 5.0
	player.velocity.z = direction.z * 5.0
	if not player.is_on_floor():
		player.velocity.y -= 22.0 * delta
	else:
		player.velocity.y = 0.0
	player.move_and_slide()
	if direction.length() > 0.08:
		player.rotation.y = atan2(direction.x, -direction.z)
	animation_clock += delta * (7.5 if direction.length() > 0.08 else 2.0)
	var walk_amount := 1.0 if direction.length() > 0.08 else 0.0
	player_body.position.y = 1.12 + absf(sin(animation_clock)) * 0.07 * walk_amount
	for i in range(player_arms.size()):
		player_arms[i].rotation_degrees.x = sin(animation_clock + float(i) * PI) * 28.0 * walk_amount
	for i in range(player_legs.size()):
		player_legs[i].rotation_degrees.x = sin(animation_clock + float(i) * PI) * 24.0 * walk_amount
	world_clock += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	for i in range(skill_cooldowns.size()):
		skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - delta)
	_update_enemies(delta)
	damage_clock += delta
	if damage_clock >= 0.5:
		damage_clock = 0.0
		for enemy in enemies:
			if is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 1.55:
				player_hp = maxf(0.0, player_hp - maxf(1.0, 3.0 - player_defense))
				break
	if player_hp <= 0.0:
		player_hp = player_max_hp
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
		enemy.position.y = sin(world_clock * 3.0 + enemy.position.x) * 0.025
		var offset := player.global_position - enemy.global_position
		var distance := Vector2(offset.x, offset.z).length()
		if distance > 1.35 and distance < 22.0:
			var step := Vector3(offset.x, 0.0, offset.z).normalized()
			enemy.position += step * 1.45 * delta
			if step.length() > 0.1:
				enemy.rotation.y = atan2(step.x, -step.z)
			var phase := world_clock * 7.0 + enemy.position.x
			var arms: Array = enemy.get_meta("arms")
			var legs: Array = enemy.get_meta("legs")
			for i in range(arms.size()):
				arms[i].rotation_degrees.x = sin(phase + float(i) * PI) * 22.0
			for i in range(legs.size()):
				legs[i].rotation_degrees.x = sin(phase + float(i) * PI) * 19.0

func _attack() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.35
	if is_instance_valid(active_weapon):
		if attack_tween != null and attack_tween.is_running():
			attack_tween.kill()
		var rest_rotation := active_weapon.rotation_degrees
		attack_tween = create_tween()
		attack_tween.tween_property(active_weapon, "rotation_degrees", rest_rotation + Vector3(0.0, 0.0, -65.0), 0.10)
		attack_tween.tween_property(active_weapon, "rotation_degrees", rest_rotation, 0.16)
	var target: Node3D = null
	var attack_range := 3.4
	if selected_class == "Okçu":
		attack_range = 7.0
	elif selected_class == "Büyücü":
		attack_range = 4.8
	var best_distance := attack_range
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var to_enemy := enemy.global_position - player.global_position
		var distance := to_enemy.length()
		var facing := -player.global_transform.basis.z
		if distance < best_distance and facing.dot(to_enemy.normalized()) > 0.15:
			best_distance = distance
			target = enemy
	if target == null:
		return
	var remaining := int(target.get_meta("hp")) - attack_power
	if remaining <= 0:
		enemies.erase(target)
		target.queue_free()
		defeated += 1
		player_xp += 15
		player_gold += 3
		if player_xp >= player_level * 45:
			player_xp -= player_level * 45
			player_level += 1
			player_hp = player_max_hp
		_create_enemy(Vector3(rng.randf_range(-18.0, 18.0), 0.0, rng.randf_range(-18.0, 18.0)))
	else:
		target.set_meta("hp", remaining)
	_update_hud()

func _use_skill(skill_index: int) -> void:
	if skill_index < 0 or skill_index >= skill_cooldowns.size() or skill_cooldowns[skill_index] > 0.0:
		return
	var skill_damage := attack_power * (3 if skill_index == 0 else 2)
	var skill_range := 5.0 if skill_index == 0 else 7.0
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy):
			continue
		var offset: Vector3 = enemy.global_position - player.global_position
		var distance := Vector2(offset.x, offset.z).length()
		var facing := -player.global_transform.basis.z
		if distance <= skill_range and facing.dot(offset.normalized()) > -0.1:
			var remaining := int(enemy.get_meta("hp")) - skill_damage
			if remaining <= 0:
				enemies.erase(enemy)
				enemy.queue_free()
				defeated += 1
				player_xp += 15
				player_gold += 3
			else:
				enemy.set_meta("hp", remaining)
	if player_xp >= player_level * 45:
		player_xp -= player_level * 45
		player_level += 1
		player_hp = player_max_hp
	skill_cooldowns[skill_index] = 8.0 if skill_index == 0 else 14.0
	_update_hud()

func _update_hud() -> void:
	if hud == null:
		return
	hud.text = "%s   |   Seviye %d\nCan: %d/%d   XP: %d   Altın: %d\nGörev: 5 canavar yen   (%d/5)" % [selected_class, player_level, int(player_hp), int(player_max_hp), player_xp, player_gold, mini(defeated, 5)]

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
	save.set_value("hero", "class", selected_class)
	save.save("user://myko3d_save.cfg")

func _load_game() -> void:
	var save := ConfigFile.new()
	if save.load("user://myko3d_save.cfg") != OK:
		return
	selected_class = str(save.get_value("hero", "class", "Savaşçı"))
	_apply_class(selected_class)
	player.position = save.get_value("hero", "position", Vector3.ZERO)
	player_hp = float(save.get_value("hero", "hp", 100.0))
	player_xp = int(save.get_value("hero", "xp", 0))
	player_gold = int(save.get_value("hero", "gold", 0))
	player_level = int(save.get_value("hero", "level", 1))
	defeated = int(save.get_value("hero", "defeated", 0))
