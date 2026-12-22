extends BotAI
class_name OmegaBoss

var phase := 1
var boss_attack_timer := 3.0
var slam_warning: MeshInstance3D
var core_mesh_instance: MeshInstance3D
var slam_windup := 0.0
var core_exposed_timer := 0.0

func configure_boss(player_ref: Node3D, game_ref: Node, hard: bool = false) -> void:
	configure("Elite Bot",16,player_ref,game_ref)
	bot_type = "OMEGA"
	max_health = 2600.0 if hard else 1800.0
	health = max_health
	damage = 36.0 if hard else 28.0
	move_speed = 3.0 if hard else 2.8
	detection_range = 45.0
	attack_range = 5.0
	_build_boss_visual()

func _build_boss_visual() -> void:
	for child in get_children():
		child.queue_free()
	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 2.2
	sphere.height = 4.4
	body.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24,0.28,0.31)
	mat.albedo_texture = null
	mat.roughness = 0.88
	body.material_override = mat
	add_child(body)
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.72
	core_mesh.height = 1.44
	core.mesh = core_mesh
	core_mesh_instance = core
	core.position = Vector3(0,0.1,-1.8)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0,0.16,0.08)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0,0.08,0.02)*2.0
	core.material_override = core_mat
	add_child(core)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 2.0
	collision.shape = shape
	add_child(collision)
	var bar_root := Node3D.new()
	bar_root.position = Vector3(0,3.1,0)
	bar_root.scale.x = 4.0
	add_child(bar_root)
	var bar_back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(1.5,0.12,0.08)
	bar_back.mesh = back_mesh
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.08,0.04,0.04)
	bar_back.material_override = back_mat
	bar_root.add_child(bar_back)
	health_fill = MeshInstance3D.new()
	var boss_fill_mesh := BoxMesh.new()
	boss_fill_mesh.size = Vector3(1.4,0.08,0.1)
	health_fill.mesh = boss_fill_mesh
	health_fill.position.z = -0.06
	var boss_fill_mat := StandardMaterial3D.new()
	boss_fill_mat.albedo_color = Color(0.95,0.12,0.08)
	boss_fill_mat.emission_enabled = true
	boss_fill_mat.emission = Color(0.7,0.02,0.01)
	health_fill.material_override = boss_fill_mat
	bar_root.add_child(health_fill)
	slam_warning = MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 4.5
	ring.bottom_radius = 4.5
	ring.height = 0.06
	slam_warning.mesh = ring
	slam_warning.position.y = -0.85
	var warning_mat := StandardMaterial3D.new()
	warning_mat.albedo_color = Color(1.0,0.08,0.03,0.4)
	warning_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slam_warning.material_override = warning_mat
	slam_warning.visible = false
	add_child(slam_warning)

func _physics_process(delta: float) -> void:
	if is_dead: return
	var hp_ratio := health / max_health
	phase = 1 if hp_ratio > 0.70 else (2 if hp_ratio > 0.35 else 3)
	boss_attack_timer -= delta
	core_exposed_timer = maxf(0.0,core_exposed_timer-delta)
	if is_instance_valid(core_mesh_instance):
		core_mesh_instance.visible = core_exposed_timer > 0.0
	if slam_windup > 0.0:
		slam_windup -= delta
		if slam_windup <= 0.0:
			slam_warning.visible = false
			core_exposed_timer = 5.0
			_perform_boss_attack()
	elif boss_attack_timer <= 0.0 and is_instance_valid(target):
		boss_attack_timer = 4.0 if phase == 1 else (3.0 if phase == 2 else 2.1)
		slam_warning.visible = true
		slam_windup = 0.85
	super._physics_process(delta)

func take_damage(amount: float, knockback: Vector3) -> void:
	var adjusted := amount * (1.75 if core_exposed_timer > 0.0 else 1.0)
	super.take_damage(adjusted,knockback)

func _perform_boss_attack() -> void:
	if not is_instance_valid(target): return
	if owner_game and owner_game.has_method("bot_attack_player"):
		var distance := global_position.distance_to(target.global_position)
		if distance < (10.0 if phase == 1 else 14.0):
			owner_game.bot_attack_player(damage * (1.0 if phase == 1 else 1.25 if phase == 2 else 1.55),"OMEGA ground slam")
			if phase == 3:
				owner_game.bot_attack_player(damage*0.65,"OMEGA second slam")
	if phase >= 2 and owner_game and owner_game.has_method("bot_attack_player"):
		if global_position.distance_to(target.global_position) < 18.0:
			owner_game.bot_attack_player(damage*0.45,"OMEGA fire and ice barrage")
	if phase == 2 and owner_game and owner_game.has_method("_spawn_bot_wave"):
		owner_game._spawn_bot_wave("Runner Bot",2)
	elif phase == 3 and owner_game and owner_game.has_method("_spawn_bot_wave"):
		owner_game._spawn_bot_wave("Elite Bot",2)
