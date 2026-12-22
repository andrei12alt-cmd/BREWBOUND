extends BotAI
class_name OmegaBoss

var phase := 1
var boss_attack_timer := 3.0
var slam_warning: MeshInstance3D

func configure_boss(player_ref: Node3D, game_ref: Node) -> void:
	configure("Elite Bot",16,player_ref,game_ref)
	bot_type = "OMEGA"
	max_health = 1800.0
	health = max_health
	damage = 28.0
	move_speed = 2.8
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
	if boss_attack_timer <= 0.0 and is_instance_valid(target):
		boss_attack_timer = 4.0 if phase == 1 else (3.0 if phase == 2 else 2.1)
		_perform_boss_attack()
	super._physics_process(delta)

func _perform_boss_attack() -> void:
	if not is_instance_valid(target): return
	if owner_game and owner_game.has_method("bot_attack_player"):
		var distance := global_position.distance_to(target.global_position)
		if distance < (10.0 if phase == 1 else 14.0):
			owner_game.bot_attack_player(damage * (1.0 if phase == 1 else 1.25 if phase == 2 else 1.55),"OMEGA slam")
	if phase >= 2 and owner_game and owner_game.has_method("bot_attack_player"):
		if global_position.distance_to(target.global_position) < 18.0:
			owner_game.bot_attack_player(damage*0.45,"OMEGA elemental barrage")
	if phase == 3 and owner_game and owner_game.has_method("_spawn_bot_wave"):
		owner_game._spawn_bot_wave("Elite Bot",2)
