extends CharacterBody3D
class_name BotAI

var bot_type := "Brawler Bot"
var max_health := 50.0
var health := 50.0
var damage := 8.0
var move_speed := 3.2
var detection_range := 18.0
var attack_range := 2.0
var attack_cooldown := 1.5
var attack_timer := 0.0
var patrol_origin := Vector3.ZERO
var patrol_phase := 0.0
var target: Node3D
var owner_game: Node
var health_fill: MeshInstance3D
var knockback_velocity := Vector3.ZERO
var is_dead := false
var stun_timer := 0.0

func configure(kind: String, mission_number: int, player_ref: Node3D, game_ref: Node) -> void:
	bot_type = kind
	target = player_ref
	owner_game = game_ref
	var scale_factor := 1.0 + maxf(0, mission_number - 1) * 0.12
	match kind:
		"Runner Bot":
			max_health = 30.0
			damage = 5.0
			move_speed = 5.0
			attack_range = 1.6
		"Tank Bot":
			max_health = 145.0
			damage = 17.0
			move_speed = 1.8
			attack_range = 2.4
		"Brawler Bot":
			max_health = 65.0
			damage = 9.0
			move_speed = 3.0
		"Shooter Bot":
			max_health = 48.0
			damage = 7.0
			move_speed = 2.8
			attack_range = 10.0
		"Elite Bot":
			max_health = 190.0
			damage = 22.0
			move_speed = 4.0
			attack_range = 2.8
	max_health *= scale_factor
	damage *= scale_factor
	health = max_health
	patrol_origin = global_position
	_build_visual()

func _build_visual() -> void:
	var mesh := MeshInstance3D.new()
	var body := SphereMesh.new()
	body.radius = 0.62 if bot_type != "Tank Bot" else 0.9
	body.height = body.radius * 2.0
	mesh.mesh = body
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78,0.24,0.18) if bot_type == "Elite Bot" else Color(0.34,0.43,0.48)
	mat.albedo_texture = null
	mat.roughness = 0.7
	mesh.material_override = mat
	add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = body.radius
	collision.shape = shape
	add_child(collision)
	var bar_root := Node3D.new()
	bar_root.position.y = 1.35
	add_child(bar_root)
	var back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(1.35,0.13,0.08)
	back.mesh = back_mesh
	back.position.z = 0.02
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.12,0.08,0.07)
	back.material_override = back_mat
	bar_root.add_child(back)
	health_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(1.28,0.09,0.09)
	health_fill.mesh = fill_mesh
	health_fill.position.z = -0.04
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.25,0.9,0.34)
	health_fill.material_override = fill_mat
	bar_root.add_child(health_fill)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	if stun_timer>0.0:
		stun_timer=maxf(0.0,stun_timer-delta)
		velocity=Vector3.ZERO
		move_and_slide()
		return
	var desired := Vector3.ZERO
	if is_instance_valid(target) and global_position.distance_to(target.global_position) <= detection_range:
		var offset: Vector3 = target.global_position - global_position
		offset.y = 0.0
		if offset.length() > attack_range * 0.85:
			desired = offset.normalized() * move_speed
		elif attack_timer <= 0.0:
			attack_timer = attack_cooldown
			if bot_type == "Shooter Bot":
				_shoot_projectile()
			elif owner_game and owner_game.has_method("bot_attack_player"):
				owner_game.bot_attack_player(damage, bot_type)
	else:
		patrol_phase += delta * 0.7
		var patrol_point := patrol_origin + Vector3(cos(patrol_phase) * 4.0,0,sin(patrol_phase) * 4.0)
		var offset := patrol_point - global_position
		if offset.length() > 0.7:
			desired = offset.normalized() * move_speed * 0.45
	velocity.x = desired.x + knockback_velocity.x
	velocity.z = desired.z + knockback_velocity.z
	knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, 16.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	if is_instance_valid(target) and desired.length() > 0.1:
		look_at(Vector3(target.global_position.x,global_position.y,target.global_position.z),Vector3.UP)
	if is_instance_valid(health_fill):
		health_fill.scale.x = maxf(0.02,health / max_health)
		health_fill.position.x = -(1.28 - 1.28 * health / max_health) * 0.5

func _shoot_projectile() -> void:
	if not is_instance_valid(target) or not is_instance_valid(owner_game): return
	var projectile := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.22
	orb.height = 0.44
	projectile.mesh = orb
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0,0.42,0.18)
	material.emission_enabled = true
	material.emission = Color(1.0,0.16,0.04)*1.6
	projectile.material_override = material
	owner_game.add_child(projectile)
	projectile.global_position = global_position + Vector3(0,0.9,0)
	var destination := target.global_position + Vector3(0,0.8,0)
	var tween := owner_game.create_tween()
	tween.tween_property(projectile,"global_position",destination,0.45)
	tween.tween_callback(func():
		if is_instance_valid(target) and target.global_position.distance_to(destination) < 2.2:
			owner_game.bot_attack_player(damage,bot_type)
		projectile.queue_free()
	)

func take_damage(amount: float, knockback: Vector3) -> void:
	if is_dead:
		return
	health = maxf(0.0,health - amount)
	knockback_velocity += knockback
	if health <= 0.0:
		is_dead = true
		if owner_game and owner_game.has_method("on_bot_defeated"):
			owner_game.on_bot_defeated(bot_type,global_position)
		queue_free()
