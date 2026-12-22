extends Node3D

const MAX_SPEED := 78.0
const TURBO_SPEED := 102.0
const ACCEL := 38.0
const BRAKE := 66.0
const COAST_DRAG := 13.0
const STEER_SPEED := 17.5

var cam: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var env: Environment

var road_mgr: RoadManager
var car: PlayerCar
var traffic: TrafficManager
var audio: AudioSynth

# HUD Controls
var hud_panel: Control
var time_label: Label
var stage_label: Label
var score_label: Label
var speed_label: Label
var boost_bar: ProgressBar
var banner_label: Label
var fork_label: Label
var countdown_label: Label
var mute_btn: Button
var overlay_panel: CenterContainer
var overlay_title: Label
var overlay_sub: Label
var start_btn: Button

# Game State: "menu" | "countdown" | "playing" | "gameover"
var game_state := "menu"
var countdown_timer := 0.0
var last_count_step := -1

var dist := 0.0
var speed := 0.0
var lateral_offset := 0.0
var time_left := 60.0
var score := 0.0
var boost_fuel := 100.0
var stage_idx := 0
var next_checkpoint := RoadManager.STAGE_LENGTH
var trauma := 0.0
var shake_t := 0.0
var elapsed := 0.0
var banner_timer := 0.0


func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_hud()


func _setup_environment() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22, -25, 0)
	sun.light_color = Color(1.0, 0.68, 0.45)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	add_child(sun)

	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = RoadManager.STAGES[0]["sky_top"]
	sky_mat.sky_horizon_color = RoadManager.STAGES[0]["horizon"]
	sky_mat.ground_bottom_color = Color(0.08, 0.04, 0.12)
	sky_mat.ground_horizon_color = RoadManager.STAGES[0]["horizon"]

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.25
	env.fog_enabled = true
	env.fog_light_color = RoadManager.STAGES[0]["horizon"]
	env.fog_density = 0.0028

	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 62.0
	cam.far = 650.0
	cam.position = Vector3(0, 3.6, 8.5)
	add_child(cam)


func _setup_world() -> void:
	road_mgr = RoadManager.new()
	add_child(road_mgr)

	car = PlayerCar.new()
	add_child(car)

	traffic = TrafficManager.new()
	add_child(traffic)

	audio = AudioSynth.new()
	add_child(audio)


func _setup_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	hud_panel = Control.new()
	hud_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_panel.visible = false
	canvas.add_child(hud_panel)

	time_label = _make_label(hud_panel, Vector2(24, 20), "TIME: 60.0", 28, Color(1.0, 0.84, 0.32))
	stage_label = _make_label(hud_panel, Vector2(24, 58), "STAGE 1 · COASTLINE", 20, Color(0.18, 0.95, 1.0))
	score_label = _make_label(hud_panel, Vector2(24, 88), "SCORE: 0", 22, Color.WHITE)

	mute_btn = Button.new()
	mute_btn.text = "AUDIO: ON [M]"
	mute_btn.position = Vector2(1110, 20)
	mute_btn.size = Vector2(146, 36)
	mute_btn.pressed.connect(_toggle_mute)
	hud_panel.add_child(mute_btn)

	speed_label = _make_label(hud_panel, Vector2(24, 650), "0 KM/H", 36, Color.WHITE)
	boost_bar = ProgressBar.new()
	boost_bar.position = Vector2(24, 616)
	boost_bar.size = Vector2(240, 22)
	boost_bar.max_value = 100.0
	boost_bar.value = 100.0
	boost_bar.show_percentage = false
	hud_panel.add_child(boost_bar)

	banner_label = _make_label(hud_panel, Vector2(440, 110), "", 30, Color(1.0, 0.25, 0.6))
	banner_label.visible = false

	fork_label = _make_label(hud_panel, Vector2(310, 62), "", 22, Color(1.0, 0.88, 0.35))
	fork_label.visible = false

	countdown_label = _make_label(hud_panel, Vector2(580, 250), "3", 86, Color(1.0, 0.4, 0.25))
	countdown_label.visible = false

	# Start / Game Over Overlay
	overlay_panel = CenterContainer.new()
	overlay_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(overlay_panel)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(460, 0)
	vbox.add_theme_constant_override("separation", 14)
	overlay_panel.add_child(vbox)

	overlay_title = Label.new()
	overlay_title.text = "SUNSET DRIVE"
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_size_override("font_size", 46)
	overlay_title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.3))
	vbox.add_child(overlay_title)

	overlay_sub = Label.new()
	overlay_sub.text = "WASD / Arrows to drive • Space for Turbo • M Mute • R Restart\nChoose Left or Right at checkpoints to pick your next stage!"
	overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_sub.add_theme_font_size_override("font_size", 17)
	vbox.add_child(overlay_sub)

	start_btn = Button.new()
	start_btn.text = "START DRIVE"
	start_btn.custom_minimum_size = Vector2(220, 52)
	start_btn.pressed.connect(_start_game)
	vbox.add_child(start_btn)


func _make_label(parent: Node, pos: Vector2, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			_toggle_mute()
		elif event.keycode == KEY_R and (game_state == "playing" or game_state == "gameover"):
			_start_game()


func _toggle_mute() -> void:
	var is_muted := audio.toggle_mute()
	mute_btn.text = "AUDIO: OFF [M]" if is_muted else "AUDIO: ON [M]"


func _start_game() -> void:
	game_state = "countdown"
	countdown_timer = 3.0
	last_count_step = -1

	dist = 0.0
	speed = 0.0
	lateral_offset = 0.0
	time_left = 60.0
	score = 0.0
	boost_fuel = 100.0
	stage_idx = 0
	next_checkpoint = RoadManager.STAGE_LENGTH
	trauma = 0.0
	banner_timer = 0.0
	traffic.reset_traffic(0.0)
	_apply_stage_theme(0)

	overlay_panel.visible = false
	hud_panel.visible = true
	fork_label.visible = false
	banner_label.visible = false
	countdown_label.visible = true


func _end_game() -> void:
	game_state = "gameover"
	audio.set_engine(0.0, false)
	hud_panel.visible = false
	overlay_panel.visible = true
	overlay_title.text = "TIME UP!"
	overlay_sub.text = "Score: %d  |  Distance: %.2f km\nPress DRIVE AGAIN or [R] for another run!" % [int(score), dist / 1000.0]
	start_btn.text = "DRIVE AGAIN"


func _apply_stage_theme(idx: int) -> void:
	var st: Dictionary = RoadManager.STAGES[idx % RoadManager.STAGES.size()]
	sky_mat.sky_top_color = st["sky_top"]
	sky_mat.sky_horizon_color = st["horizon"]
	sky_mat.ground_horizon_color = st["horizon"]
	env.fog_light_color = st["horizon"]
	stage_label.text = "STAGE %d · %s" % [idx + 1, st["name"]]


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	elapsed += dt

	if game_state == "countdown":
		countdown_timer -= dt
		var step := int(ceil(countdown_timer))
		if step != last_count_step and step >= 1:
			last_count_step = step
			countdown_label.text = str(step)
			audio.play_countdown(false)
		if countdown_timer <= 0.0:
			game_state = "playing"
			speed = 24.0
			countdown_label.text = "GO!"
			audio.play_countdown(true)
			_show_banner("GO!", 0.9)
			countdown_label.visible = false
		car.set_visuals(0.0, false, false, 0.0, dt)
		audio.set_engine(0.15, true)

	elif game_state == "playing":
		time_left -= dt
		if time_left <= 0.0:
			time_left = 0.0
			_end_game()
			return

		var gas := Input.is_action_pressed("accelerate")
		var braking := Input.is_action_pressed("brake")
		var steer := Input.get_axis("steer_left", "steer_right")
		var using_turbo := Input.is_action_pressed("turbo") and boost_fuel > 1.0 and speed > 15.0

		if using_turbo:
			boost_fuel = maxf(0.0, boost_fuel - 34.0 * dt)
		else:
			boost_fuel = minf(100.0, boost_fuel + 9.0 * dt)

		var top := TURBO_SPEED if using_turbo else MAX_SPEED
		if gas or using_turbo:
			speed += (ACCEL * 1.75 if using_turbo else ACCEL) * dt
		elif braking:
			speed -= BRAKE * dt
		else:
			speed -= COAST_DRAG * dt

		var half_road := RoadManager.ROAD_WIDTH * 0.5 - 1.1
		if abs(lateral_offset) > half_road and speed > 30.0:
			speed -= 42.0 * dt
			trauma = minf(1.0, trauma + 0.35 * dt)

		speed = clampf(speed, 0.0, top)
		dist += speed * dt
		score += speed * dt * 1.4

		var speed_factor := clampf(speed / 28.0, 0.25, 1.15)
		lateral_offset = clampf(
			lateral_offset + steer * STEER_SPEED * speed_factor * dt,
			-RoadManager.ROAD_WIDTH * 0.5 - 1.8,
			RoadManager.ROAD_WIDTH * 0.5 + 1.8
		)

		car.set_visuals(steer, braking, using_turbo, speed, dt)
		audio.set_engine(speed / TURBO_SPEED, true)

		var res := traffic.step(dt, dist, lateral_offset, speed)
		if res["hit"]:
			speed *= 0.38
			trauma = minf(1.0, trauma + 0.75)
			audio.play_crash()
		if res["near_miss"]:
			score += 250.0
			boost_fuel = minf(100.0, boost_fuel + 15.0)
			_show_banner("NEAR MISS! +250", 1.1)
			audio.play_near_miss()

		# Out Run Fork Choice preview in last 250m before checkpoint
		var dist_to_cp := next_checkpoint - dist
		if dist_to_cp > 0.0 and dist_to_cp < 250.0:
			var left_st: String = RoadManager.STAGES[(stage_idx + 1) % RoadManager.STAGES.size()]["name"]
			var right_st: String = RoadManager.STAGES[(stage_idx + 2) % RoadManager.STAGES.size()]["name"]
			fork_label.text = "◀ LEFT: %s   |   RIGHT: %s ▶" % [left_st, right_st]
			fork_label.visible = true
		else:
			fork_label.visible = false

		if dist >= next_checkpoint:
			var took_right := lateral_offset >= 0.0
			stage_idx += 2 if took_right else 1
			next_checkpoint += RoadManager.STAGE_LENGTH
			time_left += 15.0
			score += 1000.0
			_apply_stage_theme(stage_idx)
			_show_banner("CHECKPOINT! +15s", 2.0)
			audio.play_checkpoint()

		if banner_timer > 0.0:
			banner_timer -= dt
			if banner_timer <= 0.0:
				banner_label.visible = false

		time_label.text = "TIME: %.1f" % time_left
		score_label.text = "SCORE: %d" % int(score)
		speed_label.text = "%d KM/H" % int(round(speed * 2.6))
		boost_bar.value = boost_fuel

		var target_fov := 74.0 if using_turbo else 60.0 + (speed / MAX_SPEED) * 8.0
		cam.fov = lerpf(cam.fov, target_fov, 6.0 * dt)
	else:
		dist += 18.0 * dt
		speed = 18.0
		car.set_visuals(0.0, false, false, speed, dt)
		traffic.step(dt, dist, 99.0, 18.0)
		audio.set_engine(0.0, false)

	# Position car on road
	var r0 := RoadManager.sample_road_at(dist)
	var r1 := RoadManager.sample_road_at(dist + 6.0)
	car.position = Vector3(r0.x + lateral_offset, r0.y, -dist)
	car.rotation.y = atan2(-(r1.x - r0.x), 6.0)
	car.rotation.x = atan2(r1.y - r0.y, 6.0)

	road_mgr.update_road(dist, stage_idx, elapsed)

	# Camera follow + trauma shake
	trauma = maxf(0.0, trauma - 1.6 * dt)
	shake_t += dt * 32.0
	var shake := trauma * trauma * 0.45
	var sx := sin(shake_t * 1.7) * shake
	var sy := sin(shake_t * 2.3) * shake

	cam.position.x = lerpf(cam.position.x, r0.x + lateral_offset * 0.72 + sx, 10.0 * dt)
	cam.position.y = lerpf(cam.position.y, r0.y + 3.4 + sy, 10.0 * dt)
	cam.position.z = -dist + 8.4
	cam.look_at(Vector3(r1.x + lateral_offset * 0.45, r1.y + 1.3, -dist - 14.0), Vector3.UP)


func _show_banner(msg: String, duration: float) -> void:
	banner_label.text = msg
	banner_label.visible = true
	banner_timer = duration
