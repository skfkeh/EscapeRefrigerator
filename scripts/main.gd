extends Node3D
## 게임 진행 관리: 입력 설정, 조명/환경, 층 불러오기와 층 이동.

## 층 번호 → 레벨 스크립트. 새 층을 만들면 여기에 추가한다.
const FLOORS := {
	10: "res://scripts/levels/floor_10.gd",
	9: "res://scripts/levels/floor_09.gd",
}
const START_FLOOR := 10

var current_floor := START_FLOOR
var level: LevelBase
var player: MousePlayer
var cam: CameraRig
var hud: Hud
var env: Environment
var started := false
var transitioning := false
var cheese_at_floor_start := 0


func _ready() -> void:
	add_to_group("game")
	_setup_input()
	_setup_environment()

	hud = Hud.new()
	add_child(hud)

	player = MousePlayer.new()
	add_child(player)
	hud.player = player

	cam = CameraRig.new()
	cam.target = player
	add_child(cam)
	player.camera_rig = cam

	load_floor(current_floor)


func _unhandled_input(event: InputEvent) -> void:
	if not started:
		if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.is_pressed()):
			_start_game()
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("reset_floor") and not transitioning:
		player.cheese = cheese_at_floor_start
		load_floor(current_floor)
		player.controls_enabled = true
		hud.show_hint("층을 처음부터 다시 시작한다.")


func _start_game() -> void:
	started = true
	hud.hide_title()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.controls_enabled = true
	hud.show_center("10층 · 냉장실\n%s" % level.title, 2.2)
	hud.show_hint(level.intro_text, 6.0)


func load_floor(n: int) -> void:
	if level:
		level.queue_free()
		remove_child(level)
		level = null
	if not FLOORS.has(n):
		hud.set_level(null, n)
		hud.show_center("%d층부터는 아직 만드는 중!\n모은 치즈: %d개\n데모를 플레이해 줘서 고마워요." % [n, player.cheese], 9999.0)
		player.controls_enabled = false
		return
	var script: GDScript = load(FLOORS[n])
	level = script.new()
	add_child(level)
	player.cold_rate = level.cold_rate
	player.place_at(level.spawn_point)
	player.hp = MousePlayer.MAX_HP
	cheese_at_floor_start = player.cheese
	cam.snap_to_target()
	env.ambient_light_color = level.ambient_color
	hud.set_level(level, n)


## ExitHole 이 호출한다.
func on_floor_exit() -> void:
	if transitioning:
		return
	transitioning = true
	player.controls_enabled = false
	await hud.fade_to(1.0, 0.7).finished
	current_floor -= 1
	load_floor(current_floor)
	var playable := level != null
	await hud.fade_to(0.0, 0.7).finished
	if playable:
		hud.show_center("%d층 · %s\n%s" % [current_floor, LevelBase.zone_name(current_floor), level.title], 2.2)
		hud.show_hint(level.intro_text, 6.0)
		player.controls_enabled = true
	transitioning = false


func _setup_environment() -> void:
	# 컨셉 이미지처럼 따뜻한 냉장고 불빛 + 라벤더빛 그림자
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.85, 0.74, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.84, 0.9)
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.ssao_enabled = true
	env.ssao_intensity = 1.4
	env.ssr_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.82, 0.8)
	env.fog_density = 0.0018
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 20, 0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _setup_input() -> void:
	_bind("move_forward", [KEY_W, KEY_UP])
	_bind("move_back", [KEY_S, KEY_DOWN])
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("jump", [KEY_SPACE])
	_bind("run", [KEY_SHIFT])
	_bind("cam_left", [KEY_Q])
	_bind("cam_right", [KEY_C])
	_bind("interact", [KEY_E, KEY_K])
	_bind("reset_floor", [KEY_R])
	_bind("attack", [KEY_J, KEY_F])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)
	# 게임패드
	_bind_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_bind_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_bind_joy_axis("cam_left", JOY_AXIS_RIGHT_X, -1.0)
	_bind_joy_axis("cam_right", JOY_AXIS_RIGHT_X, 1.0)
	_bind_joy_button("jump", JOY_BUTTON_A)
	_bind_joy_button("run", JOY_BUTTON_RIGHT_SHOULDER)
	_bind_joy_button("attack", JOY_BUTTON_B)
	_bind_joy_button("attack", JOY_BUTTON_X)
	_bind_joy_button("interact", JOY_BUTTON_Y)
	_bind_joy_button("reset_floor", JOY_BUTTON_BACK)


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)


func _bind(action: String, keys: Array) -> void:
	_ensure(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


func _bind_joy_axis(action: String, axis: JoyAxis, value: float) -> void:
	_ensure(action)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)


func _bind_joy_button(action: String, button: JoyButton) -> void:
	_ensure(action)
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
