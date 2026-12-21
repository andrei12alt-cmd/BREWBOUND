extends Node3D

const WORLD_SIZE := 42.0
var player: CharacterBody3D
var camera: Camera3D
var inventory: Array[String] = []
var nearby_ingredient: Area3D
var move_vector := Vector2.ZERO
var jump_requested := false
var collect_requested := false
var brew_requested := false
var attack_requested := false
var energy := 100.0
var energy_label: Label
var inventory_label: Label
var status_label: Label
var form_label: Label
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_value := Vector2.ZERO
var ingredients: Array[Dictionary] = [
	{"name":"Moss", "form":"Sproutling", "color":Color(0.28,0.82,0.38), "power":"Vine lash"},
	{"name":"Feather", "form":"Skyling", "color":Color(0.45,0.78,1.0), "power":"Gust burst"},
	{"name":"Ember", "form":"Cinder beast", "color":Color(1.0,0.34,0.12), "power":"Fire burst"},
	{"name":"Shell", "form":"Shellback", "color":Color(0.88,0.72,0.34), "power":"Armor bash"},
	{"name":"Frost crystal", "form":"Frostling", "color":Color(0.38,0.88,1.0), "power":"Ice wave"}
]
var collected_data: Array[Dictionary] = []
var active_form := "Wanderer"
var active_power := "None"
var active_color := Color(0.92,0.72,0.38)
var world_time := 0.0

func _ready() -> void:
	_build_world()
	_build_player()
	_build_ui()
	_update_hud()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62,0.72,0.82)
	environment.ambient_light_energy = 0.8
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(WORLD_SIZE, 1.0, WORLD_SIZE)
	ground_mesh.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.18,0.34,0.22)
	ground_mesh.material_override = grass
	ground.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(WORLD_SIZE, 1.0, WORLD_SIZE)
	ground_shape.shape = box
	ground.add_child(ground_shape)
	ground.position.y = -0.5
	add_child(ground)

	for i in range(14):
		var x := randf_range(-18.0,18.0)
		var z := randf_range(-18.0,18.0)
		if Vector2(x,z).length() < 5.0:
			x += 8.0
		_spawn_ingredient(Vector3(x,0.8,z), ingredients[i % ingredients.size()])

	_add_tree(Vector3(-8,0,-5))
	_add_tree(Vector3(9,0,-11))
	_add_tree(Vector3(14,0,8))
	_add_cauldron(Vector3(0,0,-4))

func _add_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.38
	trunk_mesh.height = 2.6
	trunk.mesh = trunk_mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.28,0.17,0.10)
	trunk.material_override = bark
	trunk.position = pos + Vector3(0,1.3,0)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.45
	crown_mesh.height = 2.7
	crown.mesh = crown_mesh
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.12,0.42,0.20)
	crown.material_override = leaves
	crown.position = pos + Vector3(0,3.0,0)
	add_child(crown)

func _add_cauldron(pos: Vector3) -> void:
	var pot := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 0.72
	mesh.height = 0.9
	pot.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12,0.15,0.18)
	pot.material_override = mat
	pot.position = pos + Vector3(0,0.45,0)
	add_child(pot)
	var glow := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.38
	orb.height = 0.76
	glow.mesh = orb
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(0.25,0.85,0.75)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(0.08,0.45,0.35)
	glow.material_override = glow_mat
	glow.position = pos + Vector3(0,1.05,0)
	add_child(glow)

func _spawn_ingredient(pos: Vector3, data: Dictionary) -> void:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("ingredient", data)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.84
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.color
	mat.emission_enabled = true
	mat.emission = data.color * 0.22
	mesh_instance.material_override = mat
	area.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.4
	shape.shape = sphere
	area.add_child(shape)
	area.body_entered.connect(_on_ingredient_body_entered.bind(area))
	area.body_exited.connect(_on_ingredient_body_exited.bind(area))
	add_child(area)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0,1,5)
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.8
	body_mesh.mesh = capsule
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = active_color
	body_mesh.material_override = body_mat
	body_mesh.name = "Body"
	player.add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.48
	capsule_shape.height = 1.8
	collision.shape = capsule_shape
	player.add_child(collision)
	add_child(player)

	camera = Camera3D.new()
	camera.position = Vector3(0,5.8,9.0)
	camera.rotation_degrees = Vector3(-24,0,0)
	camera.current = true
	player.add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025,0.045,0.055,0.78)
	panel.position = Vector2(16,14)
	panel.size = Vector2(420,116)
	layer.add_child(panel)

	form_label = _make_label(layer, "BREWBOUND  |  " + active_form, Vector2(30,22), 22)
	inventory_label = _make_label(layer, "Satchel: empty", Vector2(30,56), 17)
	energy_label = _make_label(layer, "Energy: 100", Vector2(30,84), 17)
	status_label = _make_label(layer, "Explore and collect glowing ingredients.", Vector2(460,24), 18)

	_make_button(layer, "▲", Vector2(112,560), Vector2(76,70), _move_up_press, _move_up_release)
	_make_button(layer, "▼", Vector2(112,640), Vector2(76,64), _move_down_press, _move_down_release)
	_make_button(layer, "◀", Vector2(30,640), Vector2(76,64), _move_left_press, _move_left_release)
	_make_button(layer, "▶", Vector2(194,640), Vector2(76,64), _move_right_press, _move_right_release)
	_make_button(layer, "JUMP", Vector2(1060,610), Vector2(150,76), _jump_press)
	_make_button(layer, "COLLECT", Vector2(900,520), Vector2(150,70), _collect_press)
	_make_button(layer, "BREW", Vector2(1060,520), Vector2(150,70), _brew_press)
	_make_button(layer, "POWER", Vector2(900,610), Vector2(150,76), _power_press)

func _on_ingredient_body_entered(body: Node3D, area: Area3D) -> void:
	if body == player:
		nearby_ingredient = area

func _on_ingredient_body_exited(body: Node3D, area: Area3D) -> void:
	if body == player and nearby_ingredient == area:
		nearby_ingredient = null

func _move_up_press() -> void: move_vector.y = -1.0
func _move_up_release() -> void:
	if move_vector.y < 0.0: move_vector.y = 0.0
func _move_down_press() -> void: move_vector.y = 1.0
func _move_down_release() -> void:
	if move_vector.y > 0.0: move_vector.y = 0.0
func _move_left_press() -> void: move_vector.x = -1.0
func _move_left_release() -> void:
	if move_vector.x < 0.0: move_vector.x = 0.0
func _move_right_press() -> void: move_vector.x = 1.0
func _move_right_release() -> void:
	if move_vector.x > 0.0: move_vector.x = 0.0
func _jump_press() -> void: jump_requested = true
func _collect_press() -> void: collect_requested = true
func _brew_press() -> void: brew_requested = true
func _power_press() -> void: attack_requested = true

func _make_label(parent: Node, value: String, pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.94,0.97,0.91))
	parent.add_child(label)
	return label

func _make_button(parent: Node, caption: String, pos: Vector2, dimensions: Vector2, down: Callable, up: Callable = Callable()) -> void:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(1,1,1))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.10,0.22,0.24,0.9)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.20,0.48,0.42,0.95)))
	button.button_down.connect(down)
	if up.is_valid():
		button.button_up.connect(up)
	parent.add_child(button)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(14)
	style.set_border_width_all(2)
	style.border_color = Color(0.55,0.78,0.68,0.85)
	return style

func _physics_process(delta: float) -> void:
	world_time += delta
	var input_vector := move_vector
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_vector.y += 1.0
	input_vector = input_vector.limit_length(1.0)
	var direction := Vector3(input_vector.x,0,input_vector.y)
	player.velocity.x = direction.x * 6.0
	player.velocity.z = direction.z * 6.0
	if jump_requested or Input.is_key_pressed(KEY_SPACE):
		if player.is_on_floor():
			player.velocity.y = 7.0
		jump_requested = false
	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	player.move_and_slide()
	camera.position = Vector3(0,5.8,9.0)
	camera.look_at(player.global_position + Vector3(0,0.8,0))
	if collect_requested:
		_collect_nearby()
		collect_requested = false
	if brew_requested:
		_brew()
		brew_requested = false
	if attack_requested:
		_use_power()
		attack_requested = false
	energy = minf(100.0, energy + delta * 2.0)
	energy_label.text = "Energy: " + str(int(energy))
	if Input.is_key_pressed(KEY_E):
		_collect_nearby()

func _collect_nearby() -> void:
	if nearby_ingredient == null or not is_instance_valid(nearby_ingredient):
		status_label.text = "Move close to a glowing ingredient first."
		return
	var data: Dictionary = nearby_ingredient.get_meta("ingredient")
	if inventory.size() >= 8:
		status_label.text = "Satchel full! Brew to make room."
		return
	inventory.append(data.name)
	collected_data.append(data)
	nearby_ingredient.queue_free()
	nearby_ingredient = null
	status_label.text = "Collected " + data.name + "."
	_update_hud()

func _brew() -> void:
	if inventory.size() < 2:
		status_label.text = "You need two ingredients to brew."
		return
	var first: Dictionary = collected_data[0]
	var second: Dictionary = collected_data[1]
	active_form = first.form
	active_power = second.power
	active_color = first.color
	var body_mesh := player.get_node("Body") as MeshInstance3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = active_color
	mat.emission_enabled = true
	mat.emission = active_color * 0.12
	body_mesh.material_override = mat
	inventory.remove_at(0)
	inventory.remove_at(0)
	collected_data.remove_at(0)
	collected_data.remove_at(0)
	energy = 100.0
	status_label.text = "Brewed " + active_form + " with " + active_power + "!"
	_update_hud()

func _use_power() -> void:
	if active_power == "None":
		status_label.text = "Brew a potion first."
		return
	if energy < 18.0:
		status_label.text = "Not enough energy. Wait to recharge."
		return
	energy -= 18.0
	status_label.text = active_power + " activated!"

func _update_hud() -> void:
	form_label.text = "BREWBOUND  |  " + active_form
	inventory_label.text = "Satchel: " + (", ".join(PackedStringArray(inventory)) if not inventory.is_empty() else "empty")
