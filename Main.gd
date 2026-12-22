extends Node3D

class MiniMap extends Control:
	var target: Node3D
	var map_range := 120.0
	var region_points: Array[Vector2] = [
		Vector2(0,0), Vector2(-32,-16), Vector2(32,-17), Vector2(-32,32),
		Vector2(32,32), Vector2(0,-48), Vector2(-66,0), Vector2(66,0),
		Vector2(0,66), Vector2(0,-76), Vector2(-132,-35), Vector2(132,-35),
		Vector2(-118,112), Vector2(120,120), Vector2(0,145), Vector2(0,-145)
	]
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var bounds := Rect2(Vector2.ZERO, size)
		draw_rect(bounds, Color(0.025,0.055,0.052,0.90), true)
		draw_rect(bounds, Color(0.62,0.82,0.58,0.95), false, 2.0)
		var center := size * 0.5
		for offset in [-0.25,0.0,0.25]:
			draw_line(Vector2(size.x * (0.5 + offset),8),Vector2(size.x * (0.5 + offset),size.y - 8),Color(0.35,0.48,0.40,0.32),1.0)
			draw_line(Vector2(8,size.y * (0.5 + offset)),Vector2(size.x - 8,size.y * (0.5 + offset)),Color(0.35,0.48,0.40,0.32),1.0)
		if not is_instance_valid(target):
			return
		var scale_factor := (size.x - 24.0) / (map_range * 2.0)
		for point in region_points:
			var relative := Vector2(point.x - target.global_position.x / 3.16227766, point.y - target.global_position.z / 3.16227766)
			if relative.length() <= map_range:
				var marker := center + Vector2(relative.x,relative.y) * scale_factor
				draw_circle(marker,3.0,Color(0.68,0.83,0.57,0.9))
		draw_circle(center,5.0,Color(1.0,0.82,0.30))
		draw_line(center + Vector2(0,-9),center + Vector2(0,9),Color(1.0,0.9,0.65),2.0)
		draw_line(center + Vector2(-9,0),center + Vector2(9,0),Color(1.0,0.9,0.65),2.0)
		var font := get_theme_default_font()
		if font:
			draw_string(font,Vector2(9,17),"LOCAL MAP",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(0.9,0.95,0.82))
			draw_string(font,Vector2(size.x - 18,18),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(0.9,0.95,0.82))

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
var block_held := false
var block_started_at := -10.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector3.ZERO
var dash_iframes := 0.0
var guard_stun_timer := 0.0
var locked_bot: BotAI
var ultimate_meter := 0.0
var ultimate_bar: ProgressBar
var combo_label: Label
var combo_count := 0
var combo_idle_timer := 0.0
var best_combo := 0
var combo_reward_tier := 0
var big_map_open := false
var energy := 100.0
var energy_label: Label
var inventory_label: Label
var status_label: Label
var form_label: Label
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_value := Vector2.ZERO
var ingredients: Array[Dictionary] = [
	{"name":"Feather","form":"Wings","color":Color(0.68,0.88,1.0),"power":"Air"},
	{"name":"Fang","form":"Beast","color":Color(0.72,0.56,0.38),"power":"Beast"},
	{"name":"Fin","form":"Fin/Tail","color":Color(0.25,0.72,0.9),"power":"Water"},
	{"name":"Horn","form":"Horn","color":Color(0.78,0.7,0.5),"power":"Earth"},
	{"name":"Eye","form":"Eye","color":Color(0.78,0.82,0.95),"power":"Focus"},
	{"name":"Shell","form":"Shell","color":Color(0.82,0.68,0.42),"power":"Armor"},
	{"name":"Slime","form":"Slime","color":Color(0.35,0.9,0.48),"power":"Slime"},
	{"name":"Mushroom","form":"Mushroom","color":Color(0.68,0.35,0.82),"power":"Poison"},
	{"name":"Rock","form":"Rock","color":Color(0.58,0.48,0.36),"power":"Earth"},
	{"name":"Ice Crystal","form":"Ice Crystal","color":Color(0.3,0.82,1.0),"power":"Ice"},
	{"name":"Lightning Shard","form":"Lightning Shard","color":Color(1.0,0.88,0.2),"power":"Electric"},
	{"name":"Volcano Core","form":"Volcano Core","color":Color(1.0,0.27,0.08),"power":"Fire"},
	{"name":"Big Feather","form":"Wings","color":Color(0.95,0.82,0.32),"power":"Air"}
]
var collected_data: Array[Dictionary] = []
var active_form := "Wanderer"
var active_power := "None"
var active_color := Color(0.92,0.72,0.38)
var move_speed := 6.0
var jump_strength := 7.0
var max_jumps := 1
var jump_count := 0
var world_time := 0.0
var camera_yaw := 0.0
var camera_pitch := 0.48
var camera_drag_active := false
var camera_last_touch := Vector2.ZERO
var power_effect: Node3D
var power_effect_timer := 0.0
var player_body_mesh: MeshInstance3D
var form_details_root: Node3D
var walk_phase := 0.0
var animation_time := 0.0
var texture_seed := 17
var surface_texture_cache: Dictionary = {}
var loading_layer: CanvasLayer
var loading_progress: ProgressBar
var loading_status: Label
var gameplay_layer: CanvasLayer
var menu_layer: CanvasLayer
var menu_content: VBoxContainer
var game_started := false
var world_initialized := false
var selected_skin := "Meadow"
var selected_skin_color := Color(0.92,0.72,0.38)
var camera_sensitivity := 0.006
var graphics_glow := true
var world_environment: Environment
var sun_light: DirectionalLight3D
var day_cycle := 0.0
var fireflies: Array[MeshInstance3D] = []
var quest_label: Label
var recipes_discovered: Array[String] = []
var pause_menu_open := false
var minimap_enabled := true
var minimap_control: MiniMap
var resume_from_pause := false
var sprint_held := false
var sprint_exhausted := false
var stamina := 100.0
var max_stamina := 100.0
var stamina_regen_delay := 0.0
var health := 100.0
var max_health := 100.0
var strength := 0
var speed_stat := 0
var power_stat := 0
var vitality := 0
var stamina_stat := 0
var defense := 0
var stat_points := 0
var player_level := 1
var player_xp := 0
var xp_to_next := 100
var coins := 0
var energy_max := 100.0
var punch_combo := 0
var punch_combo_timer := 0.0
var punch_cooldown := 0.0
var punch_held := false
var punch_requested := false
var inventory_open := false
var stats_open := false
var overlay_resume_game := false
var inventory_counts: Dictionary = {}
var current_power: Dictionary = {}
var bots: Array[BotAI] = []
var mission_index := 0
var mission_kills := 0
var mission_wave := 0
var mission_start_position := Vector3(0,1,5)
var mission_active := false
var mission_brewed := false
var mission_collected_counts: Dictionary = {}
var mission_completed: Array[int] = []
var hard_mode := false
var mission_label: Label
var bars_label: Label
var health_bar: ProgressBar
var stamina_bar: ProgressBar
var energy_bar: ProgressBar
var xp_bar: ProgressBar
var inventory_panel: Control
var stat_panel: Control
var power_form_piece: MeshInstance3D
var cauldron_world_position := Vector3(0,0,-4) * 3.16227766

func _ready() -> void:
	# The title menu is the first screen. Do not create or wait for any world
	# geometry, textures, bots, or loading sequence during application startup.
	var startup_splash := get_node_or_null("StartupSplash")
	if is_instance_valid(startup_splash):
		startup_splash.queue_free()
	_build_menu()


func _show_loading_screen() -> void:
	# The splash is authored in Main.tscn so it is visible before gameplay scripts run.
	loading_layer = get_node_or_null("StartupSplash") as CanvasLayer
	if is_instance_valid(loading_layer):
		loading_status = loading_layer.get_node_or_null("LoadingStatus") as Label
		loading_progress = loading_layer.get_node_or_null("LoadingProgress") as ProgressBar


func _set_loading_step(progress: float, message: String) -> void:
	if is_instance_valid(loading_progress):
		loading_progress.value = progress
	if is_instance_valid(loading_status):
		loading_status.text = message
	await get_tree().process_frame


func _startup_sequence() -> void:
	# Show the title screen before loading the large 3D world. This keeps
	# low-memory Android devices from appearing frozen during first launch.
	await get_tree().process_frame
	await _set_loading_step(55.0,"Preparing the title screen...")
	_build_menu()
	await _set_loading_step(100.0,"Ready. Tap PLAY to load the world.")
	await get_tree().create_timer(0.25).timeout
	if is_instance_valid(loading_layer):
		loading_layer.queue_free()
	loading_layer = null


func _load_world_for_play() -> void:
	if world_initialized:
		return
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 100
	add_child(loading_layer)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.012,0.022,0.025,1.0)
	loading_layer.add_child(backdrop)
	var title := Label.new()
	title.text = "BREWBOUND"
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.position.y = 190.0
	title.size = Vector2(600,70)
	title.position.x = -300.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",42)
	title.add_theme_color_override("font_color",Color(0.91,0.96,0.75))
	loading_layer.add_child(title)
	loading_status = Label.new()
	loading_status.text = "Loading the world..."
	loading_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	loading_status.position = Vector2(-300,285)
	loading_status.size = Vector2(600,40)
	loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_status.add_theme_font_size_override("font_size",18)
	loading_status.add_theme_color_override("font_color",Color(0.75,0.85,0.77))
	loading_layer.add_child(loading_status)
	loading_progress = ProgressBar.new()
	loading_progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	loading_progress.position = Vector2(-220,340)
	loading_progress.size = Vector2(440,18)
	loading_progress.show_percentage = false
	loading_layer.add_child(loading_progress)
	menu_layer.visible = false
	await get_tree().process_frame
	loading_status.text = "Building the world..."
	loading_progress.value = 12.0
	await get_tree().process_frame
	_build_world()
	loading_status.text = "Preparing your adventurer..."
	loading_progress.value = 48.0
	await get_tree().process_frame
	_build_player()
	loading_status.text = "Loading touch controls..."
	loading_progress.value = 70.0
	await get_tree().process_frame
	_build_ui()
	loading_status.text = "Loading saved progress..."
	loading_progress.value = 90.0
	await get_tree().process_frame
	_load_progress()
	_update_hud()
	world_initialized = true
	loading_progress.value = 100.0
	loading_status.text = "Ready!"
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(loading_layer):
		loading_layer.queue_free()
	loading_layer = null
	loading_status = null
	loading_progress = null
	menu_layer.visible = true


func _make_surface_texture(base: Color, variation: float, frequency: float) -> Texture2D:
	# Cache repeated materials and use a mobile-friendly texture resolution.
	var cache_key := "%s|%.3f|%.3f" % [base.to_html(true),variation,frequency]
	if surface_texture_cache.has(cache_key):
		return surface_texture_cache[cache_key] as Texture2D
	var noise := FastNoiseLite.new()
	noise.seed = texture_seed
	texture_seed += 31
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045 * frequency
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.52
	var texture_size := 32 if OS.has_feature("lite") else 64
	var image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGBA8)
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = texture_seed + 991
	detail_noise.frequency = 0.19 * frequency
	detail_noise.fractal_octaves = 2
	for y in range(texture_size):
		for x in range(texture_size):
			var n := noise.get_noise_2d(float(x), float(y))
			var detail := detail_noise.get_noise_2d(float(x), float(y)) * 0.22
			var shade := 1.0 + n * variation + detail * variation
			var fleck := 0.88 if ((x * 13 + y * 7) % 47) < 2 else 1.0
			image.set_pixel(x, y, Color(
				clampf(base.r * shade * fleck, 0.0, 1.0),
				clampf(base.g * shade * fleck, 0.0, 1.0),
				clampf(base.b * shade * fleck, 0.0, 1.0),
				base.a
			))
	var generated := ImageTexture.create_from_image(image)
	surface_texture_cache[cache_key] = generated
	return generated

func _build_world() -> void:
	# First playable world: The Verdant Basin, a connected island with natural progression gates.
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62,0.72,0.82)
	environment.ambient_light_energy = 0.9
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.55,0.68,0.67)
	environment.fog_density = 0.0018
	environment.glow_enabled = true
	environment.glow_intensity = 0.45
	world_environment = environment
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun_light = sun
	add_child(sun)

	# Large continuous ground gives the player room to explore between regions.
	_add_ground(Vector3(0,-0.5,0), Vector3(360,1,360), Color(0.20,0.39,0.24), "Basin grass")
	# Region clearings and landmarks are arranged around the starting cauldron.
	_add_region_patch(Vector3(0,0.015,0), Vector2(30,28), Color(0.25,0.46,0.27), "Greenheart Meadow")
	_add_region_patch(Vector3(-32,0.02,-16), Vector2(34,38), Color(0.13,0.32,0.18), "Whisperwood")
	_add_region_patch(Vector3(32,0.025,-17), Vector2(36,38), Color(0.27,0.43,0.43), "Crystal Creek")
	_add_region_patch(Vector3(-32,0.03,32), Vector2(36,34), Color(0.28,0.36,0.22), "Murkfen Marsh")
	_add_region_patch(Vector3(32,0.035,32), Vector2(38,36), Color(0.42,0.29,0.18), "Ember Ridge")
	_add_region_patch(Vector3(0,0.04,-48), Vector2(42,22), Color(0.39,0.43,0.48), "Skyglass Cliffs")
	# New outer frontier zones expand the world beyond the starting basin.
	_add_region_patch(Vector3(-66,0.045,0), Vector2(30,34), Color(0.22,0.39,0.31), "Sunken Gardens")
	_add_region_patch(Vector3(66,0.05,0), Vector2(34,32), Color(0.38,0.25,0.17), "Ashen Hollow")
	_add_region_patch(Vector3(0,0.055,66), Vector2(38,32), Color(0.29,0.35,0.48), "Windscar Plateau")
	_add_region_patch(Vector3(0,0.06,-76), Vector2(38,28), Color(0.28,0.38,0.27), "Moonlit Grove")
	_add_region_patch(Vector3(-132,0.07,-35), Vector2(52,58), Color(0.18,0.34,0.27), "Mossveil Wilds")
	_add_region_patch(Vector3(132,0.075,-35), Vector2(58,54), Color(0.35,0.22,0.16), "Scorchglass Expanse")
	_add_region_patch(Vector3(-118,0.08,112), Vector2(58,54), Color(0.22,0.33,0.38), "Tideworn Coast")
	_add_region_patch(Vector3(120,0.085,120), Vector2(62,58), Color(0.31,0.34,0.20), "Thornwild Basin")
	_add_region_patch(Vector3(0,0.09,145), Vector2(70,56), Color(0.30,0.36,0.50), "Stormwatch Reach")
	_add_region_patch(Vector3(0,0.095,-145), Vector2(66,58), Color(0.23,0.31,0.26), "Ancient Hollow")

	# Curving paths connect the safe starting meadow to the first resource regions.
	_add_path(Vector3(0,0.06,0), Vector3(-28,0.06,-13), 4.2)
	_add_path(Vector3(0,0.065,0), Vector3(29,0.065,-15), 4.2)
	_add_path(Vector3(0,0.07,0), Vector3(-28,0.07,27), 4.2)
	_add_path(Vector3(0,0.075,0), Vector3(28,0.075,27), 4.2)
	_add_path(Vector3(0,0.08,-3), Vector3(0,0.08,-48), 4.0)
	_add_path(Vector3(-4,0.08,0), Vector3(-66,0.08,0), 4.6)
	_add_path(Vector3(4,0.08,0), Vector3(66,0.08,0), 4.6)
	_add_path(Vector3(0,0.08,4), Vector3(0,0.08,66), 4.6)
	_add_path(Vector3(0,0.08,-5), Vector3(0,0.08,-76), 4.6)
	_add_path(Vector3(-66,0.08,0), Vector3(-132,0.08,-35), 5.0)
	_add_path(Vector3(66,0.08,0), Vector3(132,0.08,-35), 5.0)
	_add_path(Vector3(-32,0.08,32), Vector3(-118,0.08,112), 5.0)
	_add_path(Vector3(32,0.08,32), Vector3(120,0.08,120), 5.0)
	_add_path(Vector3(0,0.08,66), Vector3(0,0.08,145), 5.0)
	_add_path(Vector3(0,0.08,-76), Vector3(0,0.08,-145), 5.0)

	# Water features and natural obstacles make the regions feel distinct.
	_add_water(Vector3(31,0.16,-15), Vector2(12,20), Color(0.12,0.48,0.60,0.82))
	_add_water(Vector3(-29,0.13,29), Vector2(15,12), Color(0.20,0.43,0.34,0.86))
	_add_rock_cluster(Vector3(27,0,34), 5, Color(0.34,0.29,0.25))
	_add_rock_cluster(Vector3(-40,0,-22), 4, Color(0.28,0.32,0.27))
	_add_rock_cluster(Vector3(0,0,-55), 6, Color(0.43,0.46,0.50))
	_add_rock_cluster(Vector3(72,0,8), 8, Color(0.34,0.25,0.20))
	_add_rock_cluster(Vector3(-72,0,-8), 7, Color(0.24,0.34,0.29))
	_add_rock_cluster(Vector3(8,0,76), 7, Color(0.35,0.39,0.48))
	_add_rock_cluster(Vector3(-145,0,-45), 12, Color(0.28,0.36,0.31))
	_add_rock_cluster(Vector3(145,0,-45), 13, Color(0.39,0.25,0.18))
	_add_rock_cluster(Vector3(-130,0,120), 11, Color(0.26,0.38,0.43))
	_add_rock_cluster(Vector3(132,0,132), 12, Color(0.32,0.35,0.20))
	_add_rock_cluster(Vector3(0,0,158), 14, Color(0.35,0.39,0.49))

	# Starting cauldron and nearby starter ingredients.
	_add_cauldron(Vector3(0,0,-4))
	# A couple of discoverable starter finds; most ingredients require mining.
	_spawn_ingredient(Vector3(-2,0.8,-2), ingredients[0])
	_spawn_ingredient(Vector3(2,0.8,-2), ingredients[5])

	# Resource clusters: each region has ingredients that hint at later forms/powers.
	for i in range(5):
		_spawn_mining_node(Vector3(-30 + randf_range(-7,7),0.75,-15 + randf_range(-9,9)), ingredients[i % 5])
		_spawn_mining_node(Vector3(29 + randf_range(-7,7),0.75,-15 + randf_range(-9,9)), ingredients[(i+1) % 5])
		_spawn_mining_node(Vector3(-28 + randf_range(-7,7),0.75,27 + randf_range(-7,7)), ingredients[(i+2) % 5])
		_spawn_mining_node(Vector3(28 + randf_range(-7,7),0.75,27 + randf_range(-7,7)), ingredients[(i+3) % 5])
	for i in range(5):
		_spawn_mining_node(Vector3(-132 + randf_range(-12,12),0.8,-35 + randf_range(-14,14)), ingredients[(i+2) % 5])
		_spawn_mining_node(Vector3(132 + randf_range(-12,12),0.8,-35 + randf_range(-14,14)), ingredients[(i+3) % 5])
		_spawn_mining_node(Vector3(-118 + randf_range(-12,12),0.8,112 + randf_range(-12,12)), ingredients[(i+4) % 5])
		_spawn_mining_node(Vector3(120 + randf_range(-12,12),0.8,120 + randf_range(-12,12)), ingredients[i % 5])
		_spawn_mining_node(Vector3(randf_range(-20,20),0.8,145 + randf_range(-10,10)), ingredients[(i+1) % 5])
		_spawn_mining_node(Vector3(randf_range(-20,20),0.8,-145 + randf_range(-10,10)), ingredients[(i+2) % 5])

	for pos in [Vector3(-9,0,-15), Vector3(-16,0,-6), Vector3(-37,0,-12), Vector3(-35,0,-28), Vector3(18,0,-26), Vector3(39,0,-23), Vector3(41,0,-7), Vector3(-39,0,17), Vector3(-17,0,38), Vector3(14,0,38), Vector3(39,0,37), Vector3(-10,0,-53), Vector3(11,0,-53), Vector3(-70,0,-12), Vector3(-60,0,12), Vector3(60,0,-13), Vector3(72,0,15), Vector3(-13,0,64), Vector3(15,0,68), Vector3(-14,0,-77), Vector3(14,0,-77), Vector3(-145,0,-45), Vector3(-120,0,-22), Vector3(-138,0,-60), Vector3(145,0,-45), Vector3(120,0,-22), Vector3(138,0,-60), Vector3(-130,0,120), Vector3(-110,0,130), Vector3(132,0,132), Vector3(110,0,118), Vector3(-24,0,148), Vector3(24,0,150), Vector3(-25,0,-145), Vector3(25,0,-145)]:
		_add_tree(pos)

	# Locked routes are visual landmarks, not hard level barriers yet.
	_add_gate(Vector3(0,0,-34), "SKYGLASS PASS", Color(0.55,0.75,0.88))
	_add_gate(Vector3(28,0,12), "EMBER RIDGE", Color(1.0,0.38,0.15))
	_add_gate(Vector3(-28,0,12), "MURKFEN", Color(0.38,0.72,0.48))
	_add_region_sign(Vector3(0,0,-13), "GREENHEART MEADOW  •  SAFE START")
	_add_region_sign(Vector3(-29,0,-4), "WHISPERWOOD  •  FEATHERS & MOSS")
	_add_region_sign(Vector3(29,0,-4), "CRYSTAL CREEK  •  FINDS & FLOW")
	_add_region_sign(Vector3(-28,0,15), "MURKFEN MARSH  •  SLIME & SHELL")
	_add_region_sign(Vector3(28,0,15), "EMBER RIDGE  •  DANGEROUS")
	_add_region_sign(Vector3(0,0,-36), "SKYGLASS CLIFFS  •  NEEDS STRONG FLIGHT")
	_add_region_sign(Vector3(-66,0,-17), "SUNKEN GARDENS  •  HIDDEN SPRINGS")
	_add_region_sign(Vector3(66,0,-17), "ASHEN HOLLOW  •  OLD FORGE")
	_add_region_sign(Vector3(0,0,48), "WINDSCAR PLATEAU  •  HIGH WINDS")
	_add_region_sign(Vector3(0,0,-61), "MOONLIT GROVE  •  LOST TRAILS")
	_add_region_sign(Vector3(-132,0,-58), "MOSSVEIL WILDS  •  RARE MOSS")
	_add_region_sign(Vector3(132,0,-58), "SCORCHGLASS EXPANSE  •  RARE EMBERS")
	_add_region_sign(Vector3(-118,0,84), "TIDEWORN COAST  •  SHELL DEPOSITS")
	_add_region_sign(Vector3(120,0,92), "THORNWILD BASIN  •  WILD GROWTH")
	_add_region_sign(Vector3(0,0,112), "STORMWATCH REACH  •  HIGH ALTITUDE")
	_add_region_sign(Vector3(0,0,-112), "ANCIENT HOLLOW  •  DEEP RESOURCES")
	_add_flower_patch(Vector3(-12,0.08,7), 28, Color(0.95,0.65,0.82))
	_add_flower_patch(Vector3(13,0.08,9), 24, Color(0.95,0.82,0.42))
	_add_flower_patch(Vector3(-132,0.08,-35), 36, Color(0.58,0.88,0.66))
	_add_flower_patch(Vector3(132,0.08,-35), 36, Color(1.0,0.48,0.24))
	_add_fireflies()
	# Scale the complete world assembly to create roughly ten times the explorable area.
	var world_root := Node3D.new()
	world_root.name = "ExpandedWorld"
	add_child(world_root)
	for world_node in get_children():
		if world_node != world_root:
			remove_child(world_node)
			world_root.add_child(world_node)
	world_root.scale = Vector3.ONE * 3.16227766

func _add_ground(pos: Vector3, dimensions: Vector3, tint: Color, label: String) -> void:
	var body := StaticBody3D.new()
	body.name = label
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = dimensions
	mesh.mesh = shape_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = _make_surface_texture(tint, 0.22, 1.0)
	material.roughness = 0.92
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	body.position = pos
	add_child(body)

func _add_region_patch(pos: Vector3, dimensions: Vector2, tint: Color, label: String) -> void:
	var patch := MeshInstance3D.new()
	patch.name = label
	var mesh := BoxMesh.new()
	mesh.size = Vector3(dimensions.x,0.08,dimensions.y)
	patch.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = _make_surface_texture(tint, 0.28, 1.7)
	material.roughness = 0.95
	patch.material_override = material
	patch.position = pos
	add_child(patch)

func _add_path(from_pos: Vector3, to_pos: Vector3, width: float) -> void:
	var midpoint := (from_pos + to_pos) * 0.5
	var path := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width,0.035,from_pos.distance_to(to_pos))
	path.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.52,0.42,0.27)
	material.albedo_texture = _make_surface_texture(Color(0.52,0.42,0.27), 0.18, 1.2)
	material.roughness = 1.0
	path.material_override = material
	path.position = midpoint
	path.look_at(to_pos, Vector3.UP)
	path.rotation.x = 0.0
	add_child(path)

func _add_water(pos: Vector3, dimensions: Vector2, tint: Color) -> void:
	var water := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(dimensions.x,0.12,dimensions.y)
	water.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = _make_surface_texture(Color(tint.r,tint.g,tint.b,1.0),0.08,2.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.12
	material.roughness = 0.22
	water.material_override = material
	water.position = pos
	add_child(water)

func _add_rock_cluster(center: Vector3, count: int, tint: Color) -> void:
	for i in range(count):
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = randf_range(0.8,1.8)
		mesh.height = mesh.radius * 1.35
		rock.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.albedo_texture = _make_surface_texture(tint, 0.34, 2.2)
		material.roughness = 0.96
		rock.material_override = material
		rock.position = center + Vector3(randf_range(-4,4),mesh.radius * 0.45,randf_range(-4,4))
		rock.scale = Vector3(1.2,0.8,1.0)
		add_child(rock)

func _add_gate(pos: Vector3, label: String, tint: Color) -> void:
	for side in [-1.0,1.0]:
		var pillar := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.32
		mesh.bottom_radius = 0.48
		mesh.height = 3.8
		pillar.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.emission_enabled = true
		material.emission = tint * 0.18
		pillar.material_override = material
		pillar.position = pos + Vector3(side * 2.4,1.9,0)
		add_child(pillar)
	var lintel := MeshInstance3D.new()
	var lintel_mesh := BoxMesh.new()
	lintel_mesh.size = Vector3(5.2,0.45,0.65)
	lintel.mesh = lintel_mesh
	lintel.position = pos + Vector3(0,3.65,0)
	lintel.material_override = StandardMaterial3D.new()
	lintel.material_override.albedo_color = tint
	add_child(lintel)
	_add_region_sign(pos + Vector3(0,4.3,0), label)

func _add_region_sign(pos: Vector3, caption: String) -> void:
	var sign := Label3D.new()
	sign.text = caption
	sign.font_size = 34
	sign.pixel_size = 0.012
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.96,0.91,0.72)
	sign.outline_size = 8
	sign.position = pos + Vector3(0,2.2,0)
	add_child(sign)

func _add_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.38
	trunk_mesh.height = 2.6
	trunk.mesh = trunk_mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.28,0.17,0.10)
	bark.albedo_texture = _make_surface_texture(Color(0.28,0.17,0.10), 0.38, 2.8)
	bark.roughness = 1.0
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
	leaves.albedo_texture = _make_surface_texture(Color(0.12,0.42,0.20), 0.32, 2.0)
	leaves.roughness = 0.88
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
	mat.albedo_texture = _make_surface_texture(Color(0.12,0.15,0.18), 0.20, 2.4)
	mat.metallic = 0.48
	mat.roughness = 0.38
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

func _spawn_ingredient(pos: Vector3, data: Dictionary, auto_pickup: bool = false) -> void:
	var area := Area3D.new()
	area.set_meta("auto_pickup",auto_pickup)
	area.position = pos
	area.set_meta("ingredient", data)
	area.set_meta("floating_find", true)
	area.set_meta("base_y", pos.y)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.84
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.color
	mat.albedo_texture = _make_surface_texture(data.color, 0.14, 3.0)
	mat.roughness = 0.42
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

func _spawn_mining_node(pos: Vector3, data: Dictionary) -> void:
	var node := Area3D.new()
	node.name = data.name + " Deposit"
	node.position = pos
	node.set_meta("ingredient", data)
	node.set_meta("mineable", true)
	node.set_meta("hits_left", 3)
	var rock := MeshInstance3D.new()
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.95
	rock_mesh.height = 1.45
	rock.mesh = rock_mesh
	rock.scale = Vector3(1.15,0.82,1.0)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.24,0.27,0.25).lerp(data.color,0.28)
	rock_mat.albedo_texture = _make_surface_texture(rock_mat.albedo_color,0.38,2.8)
	rock_mat.roughness = 0.94
	rock.material_override = rock_mat
	node.add_child(rock)
	var crystal := MeshInstance3D.new()
	var crystal_mesh := PrismMesh.new()
	crystal_mesh.size = Vector3(0.48,0.8,0.42)
	crystal.mesh = crystal_mesh
	crystal.position = Vector3(0,0.72,0)
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = data.color
	crystal_mat.emission_enabled = true
	crystal_mat.emission = data.color * 0.5
	crystal.material_override = crystal_mat
	node.add_child(crystal)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.0
	shape.shape = sphere
	node.add_child(shape)
	node.body_entered.connect(_on_ingredient_body_entered.bind(node))
	node.body_exited.connect(_on_ingredient_body_exited.bind(node))
	add_child(node)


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
	body_mat.albedo_color = active_color.lerp(selected_skin_color, 0.72)
	body_mesh.material_override = body_mat
	body_mesh.name = "Body"
	player_body_mesh = body_mesh
	player.add_child(body_mesh)
	form_details_root = Node3D.new()
	form_details_root.name = "FormDetails"
	player.add_child(form_details_root)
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
	gameplay_layer = layer
	layer.visible = false
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025,0.045,0.055,0.82)
	panel.position = Vector2(16,14)
	panel.size = Vector2(420,190)
	layer.add_child(panel)

	form_label = _make_label(layer, "BREWBOUND  |  " + active_form, Vector2(30,22), 22)
	inventory_label = _make_label(layer, "Satchel: empty", Vector2(30,56), 17)
	energy_label = _make_label(layer, "Energy: 100", Vector2(30,84), 17)
	bars_label = _make_label(layer,"HP 100  ST 100  EN 100  XP 0/100",Vector2(30,112),15)
	health_bar = _make_hud_bar(layer,Vector2(30,139),Color(0.88,0.24,0.2))
	stamina_bar = _make_hud_bar(layer,Vector2(30,151),Color(0.26,0.82,0.38))
	energy_bar = _make_hud_bar(layer,Vector2(30,163),Color(0.25,0.62,0.95))
	xp_bar = _make_hud_bar(layer,Vector2(30,175),Color(0.85,0.72,0.28))
	status_label = _make_label(layer, "Explore and collect glowing ingredients.", Vector2(460,24), 18)
	quest_label = _make_label(layer, "QUEST: Gather two ingredients", Vector2(460,54), 16)
	_make_button(layer, "Ⅱ", Vector2(1160,22), Vector2(58,52), _pause_game)
	minimap_control = MiniMap.new()
	minimap_control.name = "WorldMinimap"
	minimap_control.position = Vector2(1050,92)
	minimap_control.size = Vector2(190,190)
	minimap_control.target = player
	minimap_control.visible = minimap_enabled
	minimap_control.gui_input.connect(func(event: InputEvent):
		if event is InputEventScreenTouch and event.pressed:
			_show_big_map()
	)
	layer.add_child(minimap_control)
	ultimate_bar = _make_hud_bar(layer,Vector2(460,86),Color(0.76,0.35,1.0))
	ultimate_bar.size = Vector2(280,10)
	combo_label = _make_label(layer,"",Vector2(460,105),22)

	_make_button(layer, "▲", Vector2(112,560), Vector2(76,70), _move_up_press, _move_up_release)
	_make_button(layer, "▼", Vector2(112,640), Vector2(76,64), _move_down_press, _move_down_release)
	_make_button(layer, "◀", Vector2(30,640), Vector2(76,64), _move_left_press, _move_left_release)
	_make_button(layer, "▶", Vector2(194,640), Vector2(76,64), _move_right_press, _move_right_release)
	_make_button(layer, "JUMP", Vector2(1060,610), Vector2(150,76), _jump_press)
	_make_button(layer, "INTERACT", Vector2(900,520), Vector2(150,70), _interact_action)
	_make_button(layer, "BREW", Vector2(1060,520), Vector2(150,70), _brew_press)
	_make_button(layer, "POWER", Vector2(900,610), Vector2(150,76), _power_press)
	_make_button(layer, "PUNCH", Vector2(900,700), Vector2(150,66), func(): punch_requested = true)
	_make_button(layer, "SPRINT", Vector2(1060,700), Vector2(150,66), func(): sprint_held = true, func(): sprint_held = false)
	_make_button(layer, "DASH", Vector2(760,700), Vector2(126,66), _dash)
	_make_button(layer, "BLOCK", Vector2(760,620), Vector2(126,66), _block_press, _block_release)
	_make_button(layer, "LOCK", Vector2(760,540), Vector2(126,66), _toggle_lock)
	_make_button(layer, "ULTIMATE", Vector2(760,460), Vector2(126,66), _use_ultimate)
	_make_button(layer, "JOURNAL", Vector2(900,305), Vector2(150,54), _show_journal)
	_make_button(layer, "INVENTORY", Vector2(900,445), Vector2(150,60), _toggle_inventory)
	_make_button(layer, "STATS", Vector2(1060,445), Vector2(150,60), _toggle_stats)
	_make_button(layer, "1 • HP", Vector2(900,375), Vector2(100,54), func(): _use_hotbar(0))
	_make_button(layer, "2 • EN", Vector2(1008,375), Vector2(100,54), func(): _use_hotbar(1))

func _on_ingredient_body_entered(body: Node3D, area: Area3D) -> void:
	if body == player:
		nearby_ingredient = area
		if bool(area.get_meta("auto_pickup",false)):
			call_deferred("_collect_nearby")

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
func _interact_action() -> void:
	if nearby_ingredient != null: _collect_nearby()
	elif player.global_position.distance_to(cauldron_world_position) <= 9.0: _show_brew_menu()
	else: status_label.text = "Nothing to interact with nearby."
func _brew_press() -> void: brew_requested = true
func _power_press() -> void: attack_requested = true

func _dash() -> void:
	if dash_cooldown > 0.0 or dash_timer > 0.0 or stamina < 20.0 or guard_stun_timer > 0.0: return
	var v := move_vector.limit_length(1.0)
	var d := Vector3(v.x,0,v.y).rotated(Vector3.UP,camera_yaw)
	if locked_bot != null and is_instance_valid(locked_bot):
		var toward := (locked_bot.global_position-player.global_position)
		toward.y = 0.0
		d = -toward.normalized() if v.length() < 0.1 else (-toward.normalized()*v.y + toward.normalized().cross(Vector3.UP)*v.x)
	if d.length() < 0.1: d = player.global_transform.basis.z
	dash_direction = d.normalized()
	dash_timer = 0.28
	dash_iframes = 0.35
	dash_cooldown = 0.6
	stamina -= 20.0
	stamina_regen_delay = 1.0
	punch_requested = false
	punch_combo = 0
	_spawn_combat_burst(Color(0.55,0.9,1.0),1.3)

func _block_press() -> void:
	if dash_timer <= 0.0 and guard_stun_timer <= 0.0:
		if not block_held: block_started_at = world_time
		block_held = true
		status_label.text = "BLOCK"
func _block_release() -> void: block_held = false

func _toggle_lock() -> void:
	if locked_bot != null and is_instance_valid(locked_bot):
		var targets := _visible_lock_targets()
		if targets.size() > 1:
			locked_bot = targets[(targets.find(locked_bot)+1)%targets.size()]
		else: locked_bot = null
	else:
		var targets := _visible_lock_targets()
		if not targets.is_empty(): locked_bot = targets[0]
	status_label.text = "LOCKED: "+locked_bot.bot_type if is_instance_valid(locked_bot) else "LOCK OFF"

func _visible_lock_targets() -> Array:
	var found: Array = []
	for bot in bots:
		if is_instance_valid(bot) and not bot.is_dead and player.global_position.distance_to(bot.global_position) <= 20.0: found.append(bot)
	found.sort_custom(func(a: BotAI,b: BotAI): return player.global_position.distance_to(a.global_position) < player.global_position.distance_to(b.global_position))
	return found

func _add_combo() -> void:
	combo_count += 1
	best_combo = maxi(best_combo,combo_count)
	combo_idle_timer = 3.0
	var tier := 0
	if combo_count >= 100: tier=4
	elif combo_count >= 50: tier=3
	elif combo_count >= 25: tier=2
	elif combo_count >= 10: tier=1
	if tier > combo_reward_tier:
		var bonus := [0,10,25,50,100][tier]
		player_xp += int(round(25.0*float(bonus)/100.0))
		coins += bonus
		if tier >= 3: stamina=minf(max_stamina,stamina+max_stamina*0.25)
		if tier >= 4: health=minf(max_health,health+max_health*0.25)
		combo_reward_tier=tier
		_check_level_up()

func _spawn_combat_burst(tint: Color, radius: float) -> void:
	var fx := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius=0.55
	sphere.height=1.1
	fx.mesh=sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color(tint.r,tint.g,tint.b,0.65)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled=true
	mat.emission=tint
	fx.material_override=mat
	fx.position=player.global_position+Vector3.UP
	add_child(fx)
	var tw:=create_tween()
	tw.tween_property(fx,"scale",Vector3.ONE*radius*3.0,0.28)
	tw.parallel().tween_property(fx,"modulate:a",0.0,0.28)
	tw.tween_callback(fx.queue_free)

func _use_ultimate() -> void:
	if ultimate_meter < 100.0:
		status_label.text="ULTIMATE NOT READY"
		return
	ultimate_meter=0.0
	var element:=str(current_power.get("element","Impact"))
	var tint:=Color(0.85,0.9,1.0)
	match element:
		"Fire": tint=Color(1.0,0.22,0.04)
		"Ice": tint=Color(0.25,0.82,1.0)
		"Electric": tint=Color(1.0,0.9,0.18)
		"Poison": tint=Color(0.55,0.9,0.22)
		"Earth": tint=Color(0.58,0.43,0.27)
		"Slime": tint=Color(0.3,1.0,0.42)
		"Air": tint=Color(0.7,0.94,1.0)
	_spawn_combat_burst(tint,3.0)
	for bot in bots.duplicate():
		if is_instance_valid(bot) and not bot.is_dead and player.global_position.distance_to(bot.global_position)<=13.0:
			var push:Vector3=(bot.global_position-player.global_position).normalized()
			bot.take_damage(45.0+float(power_stat*8),push*22.0+Vector3.UP*8.0)
			_add_combo()
			if element=="Ice": bot.stun_timer=3.0
			elif element=="Rock" or element=="Earth": bot.stun_timer=1.8
	status_label.text=element+" ULTIMATE!"

func _show_big_map() -> void:
	if big_map_open: return
	big_map_open=true
	game_started=false
	_clear_menu()
	_menu_title("WORLD MAP","Hub • Mission regions • Current objective")
	var info:=Label.new()
	info.text="HUB: Greenheart Meadow\nMISSION: "+str(mission_index+1)+"\nCAULDRON: Central hub\nObjective: follow the mission tracker"
	info.custom_minimum_size=Vector2(360,180)
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	menu_content.add_child(info)
	_menu_button("CLOSE MAP",func():
		big_map_open=false
		menu_layer.visible=false
		gameplay_layer.visible=true
		game_started=true
	)
	menu_layer.visible=true


func _apply_power_color() -> void:
	var body := player.get_node_or_null("Body") as MeshInstance3D
	if body == null: return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = active_color
	mat.albedo_texture = _make_surface_texture(active_color,0.18,2.2)
	mat.emission_enabled = true
	mat.emission = active_color * 0.18
	body.material_override = mat

func _spawn_bot_wave(kind: String, amount: int) -> void:
	for existing in bots.duplicate():
		if not is_instance_valid(existing) or existing.is_dead:
			bots.erase(existing)
	if bots.size() >= 20: return
	for i in range(mini(amount,20-bots.size())):
		var bot: BotAI
		if kind == "OMEGA":
			bot = OmegaBoss.new()
			bot.name = "OMEGA_Guardian"
			bot.position = player.global_position + Vector3(0,1,-16)
			add_child(bot)
			(bot as OmegaBoss).configure_boss(player,self,hard_mode)
		else:
			bot = BotAI.new()
			bot.name = kind.replace(" ","") + str(i+1)
			bot.position = player.global_position + Vector3(randf_range(-12,12),1,randf_range(-12,12))
			add_child(bot)
			bot.configure("Brawler Bot" if kind == "Training Bot" else kind,mission_index+1+(10 if hard_mode else 0),player,self)
		bots.append(bot)

func _punch() -> void:
	if punch_cooldown > 0.0 or dash_timer > 0.0 or block_held or guard_stun_timer > 0.0: return
	punch_cooldown = 0.32
	punch_combo = (punch_combo % 4) + 1 if punch_combo_timer > 0.0 else 1
	punch_combo_timer = 0.85
	var damage := 10.0 + float(strength * 2)
	var knock := 7.0
	if punch_combo == 4:
		damage *= 1.5
		knock = 16.0
	player.velocity += -player.global_transform.basis.z * 2.0
	var hit_count := 0
	for bot in bots.duplicate():
		if is_instance_valid(bot) and player.global_position.distance_to(bot.global_position) < 3.0:
			var toward := bot.global_position - player.global_position
			if toward.dot(-player.global_transform.basis.z) > 0.15:
				bot.take_damage(damage,-player.global_transform.basis.z * knock + Vector3.UP * 2.0)
				_add_combo()
				ultimate_meter=minf(100.0,ultimate_meter+2.0)
				var damage_text := Label3D.new()
				damage_text.text = str(int(damage))
				damage_text.position = bot.global_position + Vector3(0,1.8,0)
				damage_text.font_size = 48
				damage_text.modulate = Color(1.0,0.82,0.3)
				add_child(damage_text)
				var fade := create_tween()
				fade.tween_property(damage_text,"position",damage_text.position+Vector3(0,1.2,0),0.65)
				fade.parallel().tween_property(damage_text,"modulate:a",0.0,0.65)
				fade.tween_callback(damage_text.queue_free)
				hit_count += 1
	status_label.text = "Punch combo " + str(punch_combo) + "  •  " + str(int(damage)) + " damage" if hit_count > 0 else "Punch combo " + str(punch_combo)

func bot_attack_player(amount: float, kind: String) -> void:
	if dash_iframes > 0.0:
		status_label.text="DODGE!"
		return
	if block_held and guard_stun_timer<=0.0:
		if world_time-block_started_at<=0.25:
			status_label.text="PARRY!"
			_spawn_combat_burst(Color(1.0,0.9,0.35),1.5)
			_add_combo()
			ultimate_meter=minf(100.0,ultimate_meter+10.0)
			for enemy in bots:
				if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position)<4.5: enemy.stun_timer=2.0
			return
		stamina=maxf(0.0,stamina-amount*0.8)
		health=maxf(0.0,health-amount*0.30)
		combo_count=0
		combo_reward_tier=0
		if stamina<=0.0:
			block_held=false
			guard_stun_timer=1.5
			status_label.text="GUARD BREAK"
		else: status_label.text="BLOCK"
		return
	var reduced := clampf(float(defense) * 0.01,0.0,0.60)
	health = maxf(0.0,health - amount * (1.0-reduced))
	ultimate_meter=minf(100.0,ultimate_meter+3.0)
	combo_count=0
	combo_reward_tier=0
	status_label.text = kind + " hit you!"
	if health <= 0.0:
		health = max_health
		player.global_position = mission_start_position
		player.velocity = Vector3.ZERO
		status_label.text = "You were knocked out. Respawned at mission start."

func on_bot_defeated(kind: String, drop_position: Vector3) -> void:
	player_xp += 25 if kind != "Elite Bot" else 100
	coins += randi_range(2,8)
	mission_kills += 1
	if mission_active and mission_index == 11:
		call_deferred("_advance_arena_wave")
	if randf() < 0.12:
		var potion := "Health Potion" if randf() < 0.5 else "Energy Potion"
		inventory_counts[potion] = int(inventory_counts.get(potion,0))+1
	if kind == "OMEGA":
		mission_active = false
		mission_completed.append(15)
		_save_progress()
		_clear_menu()
		game_started = false
		gameplay_layer.visible = false
		menu_layer.visible = true
		_menu_title("GAME COMPLETE","OMEGA has fallen. The First Cauldron is safe.")
		_menu_button("REPLAY MISSIONS • HARD MODE",_start_hard_mode)
		_menu_button("RETURN TO TITLE",_show_main_menu)
	var should_drop := randf() < 0.55
	var drop: Dictionary = ingredients.pick_random()
	if mission_active:
		var mission_data: Dictionary = MissionCatalog.MISSIONS[mission_index]
		var needed: Dictionary = mission_data.get("collect",{})
		for required_name in needed.keys():
			if int(mission_collected_counts.get(required_name,0)) < int(needed[required_name]):
				should_drop = true
				for candidate in ingredients:
					if str(candidate.name) == str(required_name):
						drop = candidate
						break
				break
	if should_drop:
		_spawn_ingredient(drop_position + Vector3(0,0.5,0),drop,true)
	_check_level_up()
	_check_mission_progress()
	_save_progress()

func _check_level_up() -> void:
	while player_xp >= xp_to_next:
		player_xp -= xp_to_next
		player_level += 1
		stat_points += 3
		xp_to_next = int(round(float(xp_to_next) * 1.28))
		status_label.text = "LEVEL UP! Level " + str(player_level) + " • +3 stat points"
	_save_progress()

func _show_brew_menu() -> void:
	overlay_resume_game = game_started
	game_started = false
	_clear_menu()
	menu_layer.visible = true
	gameplay_layer.visible = false
	_menu_title("CAULDRON","First ingredient = form • second ingredient = element")
	_menu_button("BREW FIRST TWO ITEMS",func(): _close_overlay(); _brew())
	_menu_button("INVENTORY",_show_inventory)
	_menu_button("BACK",_close_overlay)

func _toggle_inventory() -> void:
	inventory_open = not inventory_open
	if inventory_open: _show_inventory()
	else: _close_overlay()

func _show_inventory() -> void:
	if not menu_layer.visible:
		overlay_resume_game = game_started
	game_started = false
	_clear_menu()
	menu_layer.visible = true
	gameplay_layer.visible = false
	_menu_title("INVENTORY","20 slots • tap an item to select/use")
	var counts := {}
	for item in inventory: counts[item] = int(counts.get(item,0)) + 1
	for item in counts.keys():
		_menu_button(str(item)+"  x"+str(counts[item]),func(): status_label.text = "Selected "+str(item))
	_menu_button("HEALTH POTION  •  "+str(int(inventory_counts.get("Health Potion",0))),func(): _consume_potion("Health Potion"))
	_menu_button("ENERGY POTION  •  "+str(int(inventory_counts.get("Energy Potion",0))),func(): _consume_potion("Energy Potion"))
	_menu_button("BACK",_close_overlay)

func _toggle_stats() -> void:
	stats_open = not stats_open
	if stats_open: _show_stats()
	else: _close_overlay()

func _show_stats() -> void:
	if not menu_layer.visible:
		overlay_resume_game = game_started
	game_started = false
	gameplay_layer.visible = false
	menu_layer.visible = true
	_clear_menu()
	_menu_title("PLAYER STATS","Level "+str(player_level)+" • XP "+str(player_xp)+"/"+str(xp_to_next)+" • Points "+str(stat_points))
	for stat_name in ["Strength","Speed","Power","Vitality","Stamina","Defense"]:
		var key := stat_name.to_lower()
		var property := "speed_stat" if key == "speed" else ("stamina_stat" if key == "stamina" else key)
		var value := int(get(property))
		_menu_button(stat_name+"  "+str(value)+"   +",func(): _spend_stat(property))
	_menu_button("BACK",_close_overlay)

func _spend_stat(key: String) -> void:
	if stat_points <= 0: return
	set(key,int(get(key))+1)
	stat_points -= 1
	max_health = 100.0 + vitality * 15.0
	max_stamina = 100.0 + stamina_stat * 12.0
	energy_max = 100.0 + power_stat * 12.0
	health = minf(health,max_health)
	stamina = minf(stamina,max_stamina)
	energy = minf(energy,energy_max)
	_save_progress()
	_show_stats()
	_update_hud()

func _consume_potion(item: String) -> void:
	var count := int(inventory_counts.get(item,0))
	if count <= 0: return
	inventory_counts[item] = count-1
	if item == "Health Potion": health = minf(max_health,health+50.0)
	else: energy = minf(energy_max,energy+50.0)
	_save_progress()
	_show_inventory()
	_update_hud()

func _use_hotbar(index: int) -> void:
	if index == 0: _consume_potion("Health Potion")
	elif index == 1: _consume_potion("Energy Potion")

func _close_overlay() -> void:
	inventory_open = false
	stats_open = false
	game_started = overlay_resume_game
	menu_layer.visible = not overlay_resume_game
	gameplay_layer.visible = overlay_resume_game
	if not overlay_resume_game:
		if pause_menu_open: _show_pause_menu()
		else: _show_main_menu()

func _arena_alive_count() -> int:
	var alive := 0
	for bot in bots:
		if is_instance_valid(bot) and not bot.is_dead:
			alive += 1
	return alive

func _advance_arena_wave() -> void:
	if not mission_active or mission_index != 11: return
	var alive := 0
	for bot in bots:
		if is_instance_valid(bot) and not bot.is_dead:
			alive += 1
	if alive > 0: return
	if mission_wave >= 5:
		mission_kills = 5
		_check_mission_progress()
		return
	mission_wave += 1
	match mission_wave:
		2: _spawn_bot_wave("Runner Bot",4)
		3: _spawn_bot_wave("Tank Bot",3)
		4: _spawn_bot_wave("Shooter Bot",4)
		5: _spawn_bot_wave("Elite Bot",2)
	status_label.text = "ARENA WAVE "+str(mission_wave)+"/5"

func _check_mission_progress() -> void:
	if not mission_active: return
	var mission: Dictionary = MissionCatalog.MISSIONS[mission_index]
	var requirements: Dictionary = mission.get("collect",{})
	var items_done := true
	for item in requirements.keys():
		if int(mission_collected_counts.get(item,0)) < int(requirements[item]):
			items_done = false
	var power_done := not bool(mission.get("requires_power",false)) or not current_power.is_empty()
	var kill_done := mission_kills >= int(mission.target)
	if mission_index == 11:
		kill_done = mission_wave >= 5 and _arena_alive_count() == 0
	if kill_done and items_done and power_done:
		mission_active = false
		if not mission_completed.has(mission_index):
			mission_completed.append(mission_index)
		player_xp += int(mission.reward_xp)
		coins += int(mission.coins)
		for item in mission.items.keys():
			for n in range(int(mission.items[item])):
				inventory.append(str(item))
		_check_level_up()
		_save_progress()
		game_started = false
		gameplay_layer.visible = false
		menu_layer.visible = true
		_clear_menu()
		_menu_title("MISSION COMPLETE",str(mission.name)+"  •  +"+str(mission.reward_xp)+" XP  •  +"+str(mission.coins)+" Coins")
		_menu_title("BEST COMBO  x"+str(best_combo))
		_menu_button("NEXT MISSION",_show_missions)
		_menu_button("REPLAY MISSION",_start_mission.bind(mission_index))
		_menu_button("RETURN TO TITLE",_show_main_menu)
		_update_hud()

func _start_hard_mode() -> void:
	hard_mode = true
	mission_completed.clear()
	mission_index = 0
	_show_missions()
	status_label.text = "Hard mode unlocked: enemies grow stronger on replay."

func _show_missions() -> void:
	_clear_menu()
	_menu_title("MISSION SELECT","Complete missions in order to unlock the next")
	for i in range(MissionCatalog.MISSIONS.size()):
		var m: Dictionary = MissionCatalog.MISSIONS[i]
		var unlocked := i == 0 or mission_completed.has(i-1)
		_menu_button(("✓ " if mission_completed.has(i) else "")+str(i+1)+". "+str(m.name)+( "" if unlocked else "  • LOCKED"),_start_mission.bind(i))
	_menu_button("BACK",_show_main_menu)

func _start_mission(index: int) -> void:
	if index > 0 and not mission_completed.has(index-1): return
	if not world_initialized:
		await _load_world_for_play()
	mission_index = index
	mission_start_position = player.global_position
	mission_kills = 0
	mission_brewed = false
	mission_collected_counts.clear()
	mission_active = true
	game_started = true
	menu_layer.visible = false
	gameplay_layer.visible = true
	for bot in bots:
		if is_instance_valid(bot): bot.queue_free()
	bots.clear()
	var mission: Dictionary = MissionCatalog.MISSIONS[index]
	if index == 11:
		mission_wave = 1
		_spawn_bot_wave("Brawler Bot",3)
	else:
		var spawn_amount := 1 if str(mission.kind) == "OMEGA" else int(mission.target)+1
		_spawn_bot_wave(str(mission.kind),spawn_amount)
	status_label.text = "MISSION "+str(index+1)+": "+str(mission.name)
	_update_quest()

func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save","level",player_level)
	cfg.set_value("save","xp",player_xp)
	cfg.set_value("save","xp_to_next",xp_to_next)
	cfg.set_value("save","stat_points",stat_points)
	cfg.set_value("save","stats",{"strength":strength,"speed":speed_stat,"power":power_stat,"vitality":vitality,"stamina":stamina_stat,"defense":defense})
	cfg.set_value("save","inventory",inventory)
	cfg.set_value("save","inventory_counts",inventory_counts)
	cfg.set_value("save","coins",coins)
	cfg.set_value("save","health",health)
	cfg.set_value("save","energy",energy)
	cfg.set_value("save","stamina",stamina)
	cfg.set_value("save","current_power",current_power)
	cfg.set_value("save","unlocked_mission",mission_completed.size())
	cfg.set_value("save","completed",mission_completed)
	cfg.set_value("save","hard_mode",hard_mode)
	cfg.save("user://brewbound_save.cfg")

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://brewbound_save.cfg") != OK: return
	player_level = int(cfg.get_value("save","level",1))
	player_xp = int(cfg.get_value("save","xp",0))
	xp_to_next = int(cfg.get_value("save","xp_to_next",100))
	stat_points = int(cfg.get_value("save","stat_points",0))
	var stats: Dictionary = cfg.get_value("save","stats",{})
	strength = int(stats.get("strength",0)); speed_stat = int(stats.get("speed",0)); power_stat = int(stats.get("power",0))
	vitality = int(stats.get("vitality",0)); stamina_stat = int(stats.get("stamina",0)); defense = int(stats.get("defense",0))
	inventory.clear()
	var saved_inventory: Array = cfg.get_value("save","inventory",[])
	for item in saved_inventory:
		inventory.append(str(item))
	inventory_counts = cfg.get_value("save","inventory_counts",{})
	coins = int(cfg.get_value("save","coins",0))
	health = float(cfg.get_value("save","health",100.0))
	energy = float(cfg.get_value("save","energy",100.0))
	stamina = float(cfg.get_value("save","stamina",100.0))
	current_power = cfg.get_value("save","current_power",{})
	mission_completed.clear()
	hard_mode = bool(cfg.get_value("save","hard_mode",false))
	var saved_completed: Array = cfg.get_value("save","completed",[])
	for mission_id in saved_completed:
		mission_completed.append(int(mission_id))
	if not current_power.is_empty():
		active_form = str(current_power.get("form","Wanderer"))
		active_power = str(current_power.get("power_name","None"))
		active_color = current_power.get("color",Color.WHITE)
		_apply_power_color()
		_rebuild_form_appearance()

func _make_hud_bar(parent: Node, pos: Vector2, tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = Vector2(385,8)
	bar.min_value = 0
	bar.max_value = 100
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.set_corner_radius_all(3)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.08,0.12,0.12,0.95)
	background.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill",fill)
	bar.add_theme_stylebox_override("background",background)
	parent.add_child(bar)
	return bar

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

func _unhandled_input(event: InputEvent) -> void:
	if not game_started:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.45:
				joystick_touch = event.index
				joystick_origin = event.position
				joystick_value = Vector2.ZERO
			else:
				camera_drag_active = true
				camera_last_touch = event.position
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_value = Vector2.ZERO
				move_vector = Vector2.ZERO
			if camera_drag_active:
				camera_drag_active = false
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			joystick_value = ((event.position - joystick_origin) / 70.0).limit_length(1.0)
			move_vector = joystick_value
		elif camera_drag_active:
			var drag_delta: Vector2 = event.position - camera_last_touch
			camera_yaw -= drag_delta.x * camera_sensitivity
			camera_pitch = clampf(camera_pitch + drag_delta.y * camera_sensitivity * 0.67, 0.12, 1.05)
			camera_last_touch = event.position
	
func _physics_process(delta: float) -> void:
	world_time += delta
	_animate_world(delta)
	day_cycle = fposmod(day_cycle + delta * 0.012, TAU)
	if is_instance_valid(sun_light):
		sun_light.rotation_degrees = Vector3(-25.0 - sin(day_cycle) * 42.0, -25.0 + cos(day_cycle) * 28.0, 0.0)
		sun_light.light_energy = 0.72 + (sin(day_cycle) + 1.0) * 0.38
	if world_environment != null:
		world_environment.ambient_light_energy = 0.48 + (sin(day_cycle) + 1.0) * 0.25
	if not game_started:
		return
	var input_vector := move_vector.limit_length(1.0)
	var direction := Vector3(input_vector.x,0,input_vector.y).rotated(Vector3.UP, camera_yaw)
	dash_cooldown=maxf(0.0,dash_cooldown-delta)
	dash_timer=maxf(0.0,dash_timer-delta)
	dash_iframes=maxf(0.0,dash_iframes-delta)
	guard_stun_timer=maxf(0.0,guard_stun_timer-delta)
	combo_idle_timer=maxf(0.0,combo_idle_timer-delta)
	if combo_idle_timer<=0.0:
		combo_count=0
		combo_reward_tier=0
	if locked_bot!=null and (not is_instance_valid(locked_bot) or locked_bot.is_dead or player.global_position.distance_to(locked_bot.global_position)>25.0): locked_bot=null
	var sprinting := sprint_held and not sprint_exhausted and not block_held and dash_timer<=0.0 and guard_stun_timer<=0.0
	if sprinting and stamina > 0.0 and input_vector.length() > 0.05:
		stamina = maxf(0.0,stamina - delta * (22.0 + stamina_stat * 1.5))
		stamina_regen_delay = 1.0
	else:
		stamina_regen_delay = maxf(0.0,stamina_regen_delay - delta)
		if stamina_regen_delay <= 0.0:
			stamina = minf(max_stamina,stamina + delta * (18.0 + stamina_stat * 2.0))
	if stamina <= 0.0:
		sprint_exhausted = true
		sprinting = false
	if sprint_exhausted and stamina >= max_stamina * 0.25:
		sprint_exhausted = false
	if camera:
		camera.fov = lerpf(camera.fov,86.0 if sprinting else 75.0,delta * 5.0)
	var walk_speed := 6.0 + speed_stat * 0.25
	var actual_speed := walk_speed * (1.6 if sprinting else 1.0)
	if block_held: actual_speed*=0.32
	if guard_stun_timer>0.0: actual_speed=0.0
	if dash_timer>0.0:
		player.velocity.x=dash_direction.x*19.0
		player.velocity.z=dash_direction.z*19.0
	else:
		player.velocity.x=direction.x*actual_speed
		player.velocity.z=direction.z*actual_speed
	if locked_bot!=null and is_instance_valid(locked_bot):
		player.look_at(Vector3(locked_bot.global_position.x,player.global_position.y,locked_bot.global_position.z),Vector3.UP)
	if player.is_on_floor():
		jump_count = 0
	if jump_requested:
		if jump_count < max_jumps:
			player.velocity.y = jump_strength
			jump_count += 1
		jump_requested = false
	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	player.move_and_slide()
	_animate_player(delta)
	var camera_distance := 10.5
	var camera_offset := Vector3(sin(camera_yaw) * cos(camera_pitch) * camera_distance, sin(camera_pitch) * camera_distance, cos(camera_yaw) * cos(camera_pitch) * camera_distance)
	camera.global_position = player.global_position + camera_offset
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
	if punch_requested:
		_punch()
		punch_requested = false
	punch_combo_timer = maxf(0.0,punch_combo_timer - delta)
	punch_cooldown = maxf(0.0,punch_cooldown - delta)
	if punch_combo_timer <= 0.0:
		punch_combo = 0
	_update_power_effect(delta)
	energy = minf(energy_max,energy + delta * 3.0)
	_update_hud()
	if dash_timer>0.0: sprint_held=false
	if locked_bot!=null and is_instance_valid(locked_bot):
		status_label.text="LOCK • "+locked_bot.bot_type+" • "+str(int(locked_bot.health))

func _collect_nearby() -> void:
	if nearby_ingredient == null or not is_instance_valid(nearby_ingredient):
		status_label.text = "Move close to a glowing ingredient first."
		return
	var data: Dictionary = nearby_ingredient.get_meta("ingredient")
	if bool(nearby_ingredient.get_meta("mineable", false)):
		var hits_left := int(nearby_ingredient.get_meta("hits_left", 3)) - 1
		nearby_ingredient.set_meta("hits_left", hits_left)
		if hits_left > 0:
			nearby_ingredient.scale *= 0.91
			status_label.text = "Mining " + data.name + " deposit... " + str(hits_left) + " strikes left."
			return
	if inventory.size() >= 20:
		status_label.text = "Satchel full! Brew to make room."
		return
	inventory.append(data.name)
	collected_data.append(data)
	if mission_active:
		mission_collected_counts[data.name] = int(mission_collected_counts.get(data.name,0))+1
	_save_progress()
	_check_mission_progress()
	nearby_ingredient.queue_free()
	nearby_ingredient = null
	status_label.text = "Collected " + data.name + "."
	_update_quest()
	_update_hud()

func _brew() -> void:
	if player.global_position.distance_to(cauldron_world_position) > 9.0:
		status_label.text = "Find the cauldron before brewing."
		return
	if inventory.size() < 2:
		status_label.text = "You need two ingredients to brew."
		return
	var first_name := inventory[0]
	var second_name := inventory[1]
	var result := BrewPower.brew(first_name,second_name)
	if result.is_empty():
		status_label.text = "First slot needs a form ingredient; second needs an element ingredient."
		return
	current_power = result
	mission_brewed = true
	active_form = str(result.form)
	active_power = str(result.power_name)
	active_color = result.color
	var recipe_name := first_name + " + " + second_name + " → " + active_power
	if not recipes_discovered.has(recipe_name):
		recipes_discovered.append(recipe_name)
	_apply_form_movement()
	_apply_power_color()
	_rebuild_form_appearance()
	inventory.remove_at(0)
	inventory.remove_at(0)
	if collected_data.size() >= 2:
		collected_data.remove_at(0)
		collected_data.remove_at(0)
	energy = energy_max
	status_label.text = "New power equipped: " + active_power + ". Your previous brew was replaced."
	_save_progress()
	_update_hud()



func _add_form_piece(mesh: Mesh, piece_position: Vector3, piece_scale: Vector3, tint: Color, piece_rotation: Vector3 = Vector3.ZERO) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = piece_position
	piece.scale = piece_scale
	piece.rotation = piece_rotation
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.62
	material.metallic = 0.08
	material.emission_enabled = true
	material.emission = tint * 0.10
	piece.material_override = material
	form_details_root.add_child(piece)


func _rebuild_form_appearance() -> void:
	if not is_instance_valid(form_details_root):
		return
	for child in form_details_root.get_children():
		child.queue_free()
	var accent := active_color.lightened(0.18)
	var dark := active_color.darkened(0.28)
	match active_form:
		"Sproutling":
			# Leaf ears and a pair of small vine fronds.
			var leaf := SphereMesh.new()
			leaf.radius = 0.42
			leaf.height = 0.9
			_add_form_piece(leaf, Vector3(-0.43,0.72,0), Vector3(0.48,1.0,0.20), accent, Vector3(0,0,-0.55))
			_add_form_piece(leaf, Vector3(0.43,0.72,0), Vector3(0.48,1.0,0.20), accent, Vector3(0,0,0.55))
			var bud := SphereMesh.new()
			bud.radius = 0.28
			bud.height = 0.5
			_add_form_piece(bud, Vector3(0,1.0,-0.34), Vector3(1.0,1.2,0.8), Color(0.95,0.72,0.22))
		"Skyling":
			# Broad feather-like wings give the air form a wider silhouette.
			var wing := BoxMesh.new()
			wing.size = Vector3(1.15,0.22,0.72)
			_add_form_piece(wing, Vector3(-0.83,0.22,0), Vector3(1.0,1.0,1.0), accent, Vector3(0,0,-0.28))
			_add_form_piece(wing, Vector3(0.83,0.22,0), Vector3(1.0,1.0,1.0), accent, Vector3(0,0,0.28))
			var feather := SphereMesh.new()
			feather.radius = 0.34
			feather.height = 0.7
			_add_form_piece(feather, Vector3(0,0.83,-0.08), Vector3(0.65,1.25,0.65), Color(0.85,0.94,1.0))
		"Cinder beast":
			# Two swept horns and glowing shoulder spikes.
			var horn := CylinderMesh.new()
			horn.top_radius = 0.02
			horn.bottom_radius = 0.20
			horn.height = 0.85
			_add_form_piece(horn, Vector3(-0.34,0.93,-0.04), Vector3.ONE, Color(0.30,0.13,0.09), Vector3(0,0,-0.38))
			_add_form_piece(horn, Vector3(0.34,0.93,-0.04), Vector3.ONE, Color(0.30,0.13,0.09), Vector3(0,0,0.38))
			var spike := SphereMesh.new()
			spike.radius = 0.34
			spike.height = 0.62
			_add_form_piece(spike, Vector3(-0.48,0.18,0.18), Vector3(0.75,1.0,0.75), accent)
			_add_form_piece(spike, Vector3(0.48,0.18,0.18), Vector3(0.75,1.0,0.75), accent)
		"Shellback":
			# A raised armored shell and visible side plates.
			var shell := SphereMesh.new()
			shell.radius = 0.78
			shell.height = 1.25
			_add_form_piece(shell, Vector3(0,0.12,0.34), Vector3(1.28,0.92,0.68), dark)
			var plate := BoxMesh.new()
			plate.size = Vector3(0.42,0.48,0.52)
			for side in [-1.0,1.0]:
				_add_form_piece(plate, Vector3(side * 0.48,-0.28,0.10), Vector3.ONE, accent, Vector3(0,0,side * 0.18))
		"Frostling":
			# Crystal shards rise from the shoulders and crown.
			var crystal := PrismMesh.new()
			crystal.size = Vector3(0.48,0.95,0.42)
			_add_form_piece(crystal, Vector3(-0.48,0.58,0.05), Vector3.ONE, Color(0.78,0.96,1.0), Vector3(0,0,-0.22))
			_add_form_piece(crystal, Vector3(0.48,0.58,0.05), Vector3.ONE, Color(0.78,0.96,1.0), Vector3(0,0,0.22))
			_add_form_piece(crystal, Vector3(0,1.0,-0.12), Vector3(0.75,0.85,0.75), accent)
		"Eye":
			var eye := SphereMesh.new()
			eye.radius = 0.28
			eye.height = 0.56
			_add_form_piece(eye,Vector3(0,1.0,-0.45),Vector3(1.2,0.8,0.45),accent)
		"Beast":
			var fang := CylinderMesh.new()
			fang.top_radius = 0.02
			fang.bottom_radius = 0.18
			fang.height = 0.6
			_add_form_piece(fang,Vector3(-0.3,0.65,-0.42),Vector3.ONE,accent)
			_add_form_piece(fang,Vector3(0.3,0.65,-0.42),Vector3.ONE,accent)
		"Fin/Tail":
			var tail := PrismMesh.new()
			tail.size = Vector3(0.65,0.9,0.35)
			_add_form_piece(tail,Vector3(0,0.0,0.65),Vector3(1.0,1.2,1.6),accent)
		"Horn":
			var horn_piece := CylinderMesh.new()
			horn_piece.top_radius = 0.02
			horn_piece.bottom_radius = 0.2
			horn_piece.height = 0.95
			_add_form_piece(horn_piece,Vector3(0,1.0,-0.1),Vector3.ONE,accent)
		"Shell":
			var shell_piece := SphereMesh.new()
			shell_piece.radius = 0.75
			shell_piece.height = 1.0
			_add_form_piece(shell_piece,Vector3(0,0.15,0.45),Vector3(1.2,0.9,0.5),accent)
		"Wings":
			var wing_piece := BoxMesh.new()
			wing_piece.size = Vector3(1.25,0.18,0.62)
			_add_form_piece(wing_piece,Vector3(-0.8,0.25,0),Vector3.ONE,accent)
			_add_form_piece(wing_piece,Vector3(0.8,0.25,0),Vector3.ONE,accent)

func _apply_form_movement() -> void:
	# The first ingredient determines the form and its traversal feel.
	move_speed = 6.0
	jump_strength = 7.0
	max_jumps = 1
	match active_form:
		"Sproutling":
			move_speed = 6.2
			jump_strength = 7.2
		"Skyling":
			move_speed = 7.0
			jump_strength = 7.5
			max_jumps = 2
		"Cinder beast":
			move_speed = 7.6
			jump_strength = 8.0
		"Shellback":
			move_speed = 4.7
			jump_strength = 6.2
		"Frostling":
			move_speed = 6.6
			jump_strength = 7.4
	jump_count = 0
	_update_hud()

func _form_description() -> String:
	match active_form:
		"Sproutling": return "balanced movement"
		"Skyling": return "double jump unlocked"
		"Cinder beast": return "fast and powerful leaps"
		"Shellback": return "heavy, steady movement"
		"Frostling": return "swift movement"
	return "wandering"

func _use_power() -> void:
	if current_power.is_empty() or active_power == "None":
		status_label.text = "You have no power. Brew two ingredients at the cauldron first."
		return
	if energy < 18.0:
		status_label.text = "Not enough energy. Wait to recharge."
		return
	energy -= 18.0
	var power_damage := (22.0 + float(power_stat * 4)) * float(current_power.get("strength",1.0))
	for bot in bots.duplicate():
		if is_instance_valid(bot) and player.global_position.distance_to(bot.global_position) <= 7.0:
			var push := (bot.global_position-player.global_position).normalized()
			bot.take_damage(power_damage,push*12.0+Vector3.UP*3.0)
			_add_combo()
			ultimate_meter=minf(100.0,ultimate_meter+4.0)
	if is_instance_valid(power_effect):
		power_effect.queue_free()
	var effect_color: Color = current_power.get("color",active_color)
	match active_power:
		"Fire burst":
			effect_color = Color(1.0, 0.22, 0.035)
		"Ice wave":
			effect_color = Color(0.25, 0.82, 1.0)
		"Gust burst":
			effect_color = Color(0.72, 0.94, 1.0)
		"Vine lash":
			effect_color = Color(0.20, 1.0, 0.32)
		"Armor bash":
			effect_color = Color(1.0, 0.72, 0.24)

	# A dedicated effect root keeps every animated piece in world space.
	power_effect = Node3D.new()
	power_effect.name = "PowerBurst"
	power_effect.global_position = player.global_position + Vector3(0, 0.9, 0)
	add_child(power_effect)

	var burst_material := StandardMaterial3D.new()
	burst_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_material.albedo_color = Color(effect_color.r, effect_color.g, effect_color.b, 0.92)
	burst_material.emission_enabled = true
	burst_material.emission = effect_color * 1.8
	burst_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	burst_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Bright expanding core.
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.72
	core_mesh.height = 1.44
	core.mesh = core_mesh
	core.material_override = burst_material
	core.name = "BurstCore"
	power_effect.add_child(core)

	# Three expanding energy rings make the burst readable from the chase camera.
	for ring_index in range(3):
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.72 + ring_index * 0.18
		ring_mesh.outer_radius = 0.92 + ring_index * 0.18
		ring.mesh = ring_mesh
		ring.material_override = burst_material.duplicate()
		ring.position.y = -0.48 + ring_index * 0.48
		ring.rotation.x = deg_to_rad(90.0 if ring_index != 1 else 0.0)
		power_effect.add_child(ring)

	var flash := OmniLight3D.new()
	flash.light_color = effect_color
	flash.light_energy = 3.0
	flash.omni_range = 8.0
	power_effect.add_child(flash)
	power_effect_timer = 0.9
	status_label.text = active_power + " unleashed!"
	_update_quest()

func _animate_world(delta: float) -> void:
	animation_time += delta
	_update_fireflies(delta)
	for node in get_children():
		if node is Area3D and is_instance_valid(node):
			if bool(node.get_meta("floating_find", false)):
				node.position.y = float(node.get_meta("base_y",0.8)) + sin(animation_time * 2.2 + node.position.x) * 0.16
				node.rotation.y += delta * 0.75
			elif bool(node.get_meta("mineable", false)):
				for part in node.get_children():
					if part is MeshInstance3D and part.mesh is PrismMesh:
						part.rotation.y += delta * 0.8
						part.position.y = 0.72 + sin(animation_time * 2.0 + node.position.z) * 0.08


func _animate_player(delta: float) -> void:
	if not is_instance_valid(player_body_mesh):
		return
	var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	if player.is_on_floor() and horizontal_speed > 0.15:
		walk_phase += delta * (8.0 + horizontal_speed * 0.7)
		player_body_mesh.position.y = 0.10 + absf(sin(walk_phase * 2.0)) * 0.12
		player_body_mesh.scale.y = 1.0 + absf(sin(walk_phase * 2.0)) * 0.10
		player_body_mesh.scale.x = 1.0 - absf(sin(walk_phase * 2.0)) * 0.045
		player_body_mesh.rotation.z = sin(walk_phase) * 0.075
		if is_instance_valid(form_details_root):
			form_details_root.rotation.z = sin(walk_phase) * 0.09
			form_details_root.position.y = player_body_mesh.position.y
	else:
		player_body_mesh.position.y = lerpf(player_body_mesh.position.y, 0.0, minf(1.0, delta * 8.0))
		player_body_mesh.scale = player_body_mesh.scale.lerp(Vector3.ONE, minf(1.0,delta * 8.0))
		if is_instance_valid(form_details_root):
			form_details_root.rotation.z = lerpf(form_details_root.rotation.z,0.0,minf(1.0,delta * 8.0))
			form_details_root.position.y = player_body_mesh.position.y
		player_body_mesh.rotation.z = lerpf(player_body_mesh.rotation.z, 0.0, minf(1.0, delta * 8.0))
	if not player.is_on_floor():
		player_body_mesh.rotation.x = lerpf(player_body_mesh.rotation.x, -0.16, minf(1.0, delta * 7.0))
		player_body_mesh.scale.y = lerpf(player_body_mesh.scale.y,0.88,minf(1.0,delta * 6.0))
	else:
		player_body_mesh.rotation.x = lerpf(player_body_mesh.rotation.x, 0.0, minf(1.0, delta * 9.0))
		player_body_mesh.scale.y = lerpf(player_body_mesh.scale.y,1.0,minf(1.0,delta * 9.0))

func _update_power_effect(delta: float) -> void:
	if power_effect_timer <= 0.0 or not is_instance_valid(power_effect):
		return
	power_effect_timer = maxf(0.0, power_effect_timer - delta)
	var progress := 1.0 - power_effect_timer / 0.9
	power_effect.global_position = player.global_position + Vector3(0, 0.9, 0)
	var burst_size := lerpf(0.35, 3.4, progress)
	power_effect.scale = Vector3.ONE * burst_size
	power_effect.rotation.y += delta * 3.5
	for child in power_effect.get_children():
		if child is MeshInstance3D:
			var material := child.material_override as StandardMaterial3D
			if material != null:
				var tint := material.albedo_color
				tint.a = 0.92 * (1.0 - progress)
				material.albedo_color = tint
		elif child is OmniLight3D:
			child.light_energy = 3.0 * (1.0 - progress)
	if power_effect_timer <= 0.0:
		power_effect.queue_free()
		power_effect = null

func _update_hud() -> void:
	form_label.text = "BREWBOUND  |  " + (active_power if not current_power.is_empty() else "NO POWER") + "  •  Lv." + str(player_level)
	inventory_label.text = "Satchel: " + str(inventory.size()) + "/20  •  Coins " + str(coins)
	if is_instance_valid(energy_label):
		energy_label.text = "Energy " + str(int(energy)) + "/" + str(int(energy_max))
	if is_instance_valid(bars_label):
		bars_label.text = "HP " + str(int(health)) + "/" + str(int(max_health)) + "    ST " + str(int(stamina)) + "/" + str(int(max_stamina)) + "    EN " + str(int(energy)) + "/" + str(int(energy_max)) + "    XP " + str(player_xp) + "/" + str(xp_to_next)
	if is_instance_valid(health_bar): health_bar.value = health / max_health * 100.0
	if is_instance_valid(ultimate_bar): ultimate_bar.value = ultimate_meter
	if is_instance_valid(combo_label):
		combo_label.text = ("COMBO  x"+str(combo_count)) if combo_count>1 else ""
		combo_label.add_theme_color_override("font_color",Color(1.0,0.86,0.32) if combo_count<25 else (Color(1.0,0.48,0.18) if combo_count<50 else Color(0.9,0.28,0.95)))
	if is_instance_valid(stamina_bar): stamina_bar.value = stamina / max_stamina * 100.0
	if is_instance_valid(energy_bar): energy_bar.value = energy / energy_max * 100.0
	if is_instance_valid(xp_bar): xp_bar.value = float(player_xp) / float(xp_to_next) * 100.0
	_update_quest()


func _build_menu() -> void:
	_load_settings()
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 200
	add_child(menu_layer)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.018,0.045,0.045,0.96)
	menu_layer.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	panel.add_theme_stylebox_override("panel", _menu_panel_style())
	center.add_child(panel)
	menu_content = VBoxContainer.new()
	menu_content.add_theme_constant_override("separation", 12)
	panel.add_child(menu_content)
	_show_main_menu()

func _menu_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035,0.085,0.078,0.97)
	style.border_color = Color(0.55,0.76,0.48,0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(22)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	return style

func _clear_menu() -> void:
	for child in menu_content.get_children():
		child.queue_free()

func _menu_title(caption: String, subtitle: String = "") -> void:
	var title := Label.new()
	title.text = caption
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.85,0.94,0.68))
	menu_content.add_child(title)
	if subtitle != "":
		var note := Label.new()
		note.text = subtitle
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 15)
		note.add_theme_color_override("font_color", Color(0.75,0.83,0.77))
		menu_content.add_child(note)

func _menu_button(caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(340, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color(0.96,0.98,0.91))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.10,0.25,0.20,0.98)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.17,0.38,0.27,1.0)))
	button.pressed.connect(action)
	menu_content.add_child(button)

func _show_main_menu() -> void:
	_clear_menu()
	_menu_title("BREWBOUND", "A WILDERNESS OF WONDERS")
	_menu_button("PLAY", _start_game)
	_menu_button("MISSIONS", _show_missions)
	_menu_button("CHOOSE SKIN  •  " + selected_skin, _show_skins)
	_menu_button("RECIPE JOURNAL", _show_journal)
	_menu_button("OPTIONS", _show_options)
	_menu_button("HOW TO PLAY", _show_how_to_play)
	_menu_button("CREDITS", _show_credits)

func _start_game() -> void:
	if not world_initialized:
		await _load_world_for_play()
	game_started = true
	menu_layer.visible = false
	gameplay_layer.visible = true
	status_label.text = "No powers yet. Train, collect ingredients, and brew at a cauldron."
	if bots.is_empty():
		_spawn_bot_wave("Training Bot",5)
	_save_progress()

func _show_skins() -> void:
	_clear_menu()
	_menu_title("SKIN COLLECTION", "Choose your adventurer's appearance")
	var skins := [{"name":"Meadow","color":Color(0.92,0.72,0.38)},{"name":"Forest","color":Color(0.30,0.78,0.39)},{"name":"Ocean","color":Color(0.25,0.62,0.95)},{"name":"Lavender","color":Color(0.68,0.43,0.91)},{"name":"Sunset","color":Color(0.98,0.38,0.20)},{"name":"Frost","color":Color(0.58,0.88,0.98)}]
	for skin in skins:
		var skin_button := Button.new()
		skin_button.text = ("✓  " if selected_skin == skin.name else "") + skin.name
		skin_button.custom_minimum_size = Vector2(340,46)
		skin_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		skin_button.add_theme_font_size_override("font_size",18)
		skin_button.add_theme_color_override("font_color",Color(0.96,0.98,0.91))
		skin_button.add_theme_stylebox_override("normal",_button_style(skin.color.darkened(0.48)))
		skin_button.pressed.connect(_select_skin.bind(skin.name,skin.color))
		menu_content.add_child(skin_button)
	_menu_button("BACK", _show_main_menu)

func _select_skin(skin_name: String, tint: Color) -> void:
	selected_skin = skin_name
	selected_skin_color = tint
	_save_settings()
	if is_instance_valid(player_body_mesh):
		var material := StandardMaterial3D.new()
		material.albedo_color = active_color.lerp(tint, 0.72)
		material.albedo_texture = _make_surface_texture(material.albedo_color, 0.18, 2.2)
		material.roughness = 0.55
		player_body_mesh.material_override = material
	_show_skins()

func _show_options() -> void:
	_clear_menu()
	_menu_title("OPTIONS", "Adjust your adventure")
	var sensitivity_label := Label.new()
	sensitivity_label.text = "Camera sensitivity"
	sensitivity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sensitivity_label.add_theme_color_override("font_color",Color(0.9,0.94,0.87))
	menu_content.add_child(sensitivity_label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(320,32)
	slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slider.min_value = 0.002
	slider.max_value = 0.012
	slider.step = 0.001
	slider.value = camera_sensitivity
	slider.value_changed.connect(func(value: float):
		camera_sensitivity = value
		_save_settings()
	)
	menu_content.add_child(slider)
	var minimap_toggle := CheckButton.new()
	minimap_toggle.text = "Show world minimap"
	minimap_toggle.button_pressed = minimap_enabled
	minimap_toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	minimap_toggle.toggled.connect(func(enabled: bool):
		minimap_enabled = enabled
		if is_instance_valid(minimap_control):
			minimap_control.visible = enabled
		_save_settings()
	)
	menu_content.add_child(minimap_toggle)
	var glow_toggle := CheckButton.new()
	glow_toggle.text = "World glow effects"
	glow_toggle.button_pressed = graphics_glow
	glow_toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glow_toggle.toggled.connect(func(enabled: bool):
		graphics_glow = enabled
		if world_environment != null:
			world_environment.glow_enabled = enabled
		_save_settings()
	)
	menu_content.add_child(glow_toggle)
	_menu_button("BACK", _show_pause_menu if pause_menu_open else _show_main_menu)

func _show_how_to_play() -> void:
	_clear_menu()
	_menu_title("HOW TO PLAY", "Your first steps in the wild")
	var guide := Label.new()
	guide.text = "MOVE  •  Use the on-screen arrows\nJUMP  •  Cross rocks and uneven ground\nCOLLECT  •  Gather glowing finds\nMINE  •  Strike crystal deposits three times\nBREW  •  Combine your first two ingredients\nPOWER  •  Unleash your brewed ability\n\nYour first ingredient chooses your creature form.\nYour second ingredient chooses its power."
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.add_theme_font_size_override("font_size",16)
	guide.add_theme_color_override("font_color",Color(0.88,0.93,0.86))
	menu_content.add_child(guide)
	_menu_button("BACK", _show_main_menu)

func _show_credits() -> void:
	_clear_menu()
	_menu_title("CREDITS", "BREWBOUND")
	var credits := Label.new()
	credits.text = "A cozy wilderness adventure\nBuilt with Godot\n\nExplore the unknown.\nMake every brew your own."
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_size_override("font_size",18)
	credits.add_theme_color_override("font_color",Color(0.88,0.93,0.86))
	menu_content.add_child(credits)
	_menu_button("BACK", _show_main_menu)


func _add_flower_patch(center: Vector3, count: int, tint: Color) -> void:
	for i in range(count):
		var flower := MeshInstance3D.new()
		var petal := SphereMesh.new()
		petal.radius = randf_range(0.10,0.18)
		petal.height = petal.radius * 1.4
		flower.mesh = petal
		var material := StandardMaterial3D.new()
		material.albedo_color = tint.lerp(Color(1.0,0.92,0.72),randf_range(0.0,0.35))
		material.albedo_texture = _make_surface_texture(material.albedo_color,0.12,3.0)
		material.roughness = 0.72
		material.emission_enabled = true
		material.emission = material.albedo_color * 0.08
		flower.material_override = material
		flower.position = center + Vector3(randf_range(-9.0,9.0),randf_range(0.12,0.35),randf_range(-8.0,8.0))
		flower.scale = Vector3(1.0,randf_range(0.8,1.8),1.0)
		add_child(flower)

func _add_fireflies() -> void:
	for i in range(18):
		var firefly := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.075
		mesh.height = 0.15
		firefly.mesh = mesh
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.72,1.0,0.48)
		material.emission_enabled = true
		material.emission = Color(0.48,1.0,0.22) * 1.8
		firefly.material_override = material
		firefly.position = Vector3(randf_range(-18,18),randf_range(0.8,3.0),randf_range(-18,18))
		firefly.set_meta("firefly_phase",randf_range(0.0,TAU))
		firefly.set_meta("firefly_origin",firefly.position)
		fireflies.append(firefly)
		add_child(firefly)

func _update_fireflies(delta: float) -> void:
	for i in range(fireflies.size()):
		var fly := fireflies[i]
		if is_instance_valid(fly):
			var phase := float(fly.get_meta("firefly_phase",0.0))
			var origin: Vector3 = fly.get_meta("firefly_origin",Vector3.ZERO)
			fly.position = origin + Vector3(cos(animation_time * 0.7 + phase) * 0.65,sin(animation_time * 1.6 + phase) * 0.38,sin(animation_time * 0.8 + phase) * 0.65)

func _update_quest() -> void:
	if not is_instance_valid(quest_label):
		return
	if mission_active:
		var m: Dictionary = MissionCatalog.MISSIONS[mission_index]
		quest_label.text = "MISSION "+str(mission_index+1)+": "+str(m.name)+"  •  "+(str(mission_wave)+"/5 waves" if mission_index == 11 else str(mission_kills)+"/"+str(m.target))
	elif active_form == "Wanderer":
		quest_label.text = "QUEST: No powers. Gather form + element ingredients (" + str(inventory.size()) + "/2)"
	elif active_power == "None":
		quest_label.text = "QUEST: Brew your first creature"
	else:
		quest_label.text = "QUEST: Discover more recipes  (" + str(recipes_discovered.size()) + " found)"

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("player","skin",selected_skin)
	config.set_value("player","skin_color",selected_skin_color)
	config.set_value("options","camera_sensitivity",camera_sensitivity)
	config.set_value("options","graphics_glow",graphics_glow)
	config.set_value("options","minimap_enabled",minimap_enabled)
	config.set_value("progress","recipes",recipes_discovered)
	config.save("user://brewbound.cfg")

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://brewbound.cfg") != OK:
		return
	selected_skin = str(config.get_value("player","skin","Meadow"))
	selected_skin_color = config.get_value("player","skin_color",Color(0.92,0.72,0.38))
	camera_sensitivity = float(config.get_value("options","camera_sensitivity",0.006))
	graphics_glow = bool(config.get_value("options","graphics_glow",true))
	minimap_enabled = bool(config.get_value("options","minimap_enabled",true))
	var saved_recipes: Array = config.get_value("progress","recipes",[])
	recipes_discovered.clear()
	for recipe in saved_recipes:
		recipes_discovered.append(str(recipe))
	if is_instance_valid(player_body_mesh):
		var skin_material := StandardMaterial3D.new()
		skin_material.albedo_color = active_color.lerp(selected_skin_color,0.72)
		skin_material.albedo_texture = _make_surface_texture(skin_material.albedo_color,0.18,2.2)
		skin_material.roughness = 0.55
		player_body_mesh.material_override = skin_material
	if world_environment != null:
		world_environment.glow_enabled = graphics_glow
	if is_instance_valid(minimap_control):
		minimap_control.visible = minimap_enabled

func _pause_game() -> void:
	if not game_started:
		return
	resume_from_pause = true
	game_started = false
	gameplay_layer.visible = false
	menu_layer.visible = true
	pause_menu_open = true
	_show_pause_menu()

func _show_pause_menu() -> void:
	_clear_menu()
	_menu_title("PAUSED", "Take a breather, adventurer")
	_menu_button("RESUME", _resume_game)
	_menu_button("RECIPE JOURNAL", _show_journal)
	_menu_button("SKINS", _show_skins)
	_menu_button("OPTIONS", _show_options)
	_menu_button("RESET SAVE", _confirm_reset_save)
	_menu_button("MAIN MENU", _return_to_title)

func _resume_game() -> void:
	game_started = true
	pause_menu_open = false
	resume_from_pause = false
	menu_layer.visible = false
	gameplay_layer.visible = true

func _confirm_reset_save() -> void:
	_clear_menu()
	_menu_title("RESET SAVE?","This clears your level, stats, inventory, coins, power and mission progress.")
	_menu_button("YES, RESET EVERYTHING",_reset_save)
	_menu_button("CANCEL",_show_pause_menu)

func _reset_save() -> void:
	var cfg := ConfigFile.new()
	cfg.save("user://brewbound_save.cfg")
	player_level = 1
	player_xp = 0
	xp_to_next = 100
	stat_points = 0
	strength = 0; speed_stat = 0; power_stat = 0; vitality = 0; stamina_stat = 0; defense = 0
	inventory.clear(); inventory_counts.clear(); coins = 0
	current_power.clear(); active_form = "Wanderer"; active_power = "None"
	active_color = selected_skin_color
	mission_completed.clear(); mission_active = false; hard_mode = false
	health = 100.0; max_health = 100.0; stamina = 100.0; max_stamina = 100.0; energy = 100.0; energy_max = 100.0
	_apply_power_color()
	_rebuild_form_appearance()
	_save_progress()
	_show_pause_menu()
	_update_hud()

func _return_to_title() -> void:
	game_started = false
	pause_menu_open = false
	gameplay_layer.visible = false
	menu_layer.visible = true
	_show_main_menu()

func _show_journal() -> void:
	_clear_menu()
	_menu_title("RECIPE JOURNAL", str(recipes_discovered.size()) + " discovered recipes")
	var journal := Label.new()
	if recipes_discovered.is_empty():
		journal.text = "Your journal is waiting for its first brew.\\nCollect two ingredients and visit the cauldron."
	else:
		journal.text = "\\n".join(PackedStringArray(recipes_discovered))
	journal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal.add_theme_font_size_override("font_size",15)
	journal.add_theme_color_override("font_color",Color(0.88,0.93,0.86))
	menu_content.add_child(journal)
	_menu_button("BACK", _show_pause_menu if pause_menu_open else _show_main_menu)
