extends CharacterBody3D
class_name MousePlayer
## 플레이어 생쥐: 이동, 달리기, 점프, 물건 밀기, 체온/기력 관리.

const WALK_SPEED := 3.2
const RUN_SPEED := 5.6
const JUMP_VELOCITY := 5.4   # 최대 점프 높이 ≈ 0.97
const GRAVITY := 15.0
const PUSH_FORCE := 26.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15

var camera_rig: CameraRig
var model: MouseModel
var controls_enabled := false

var warmth := 100.0    # 체온 (0이 되면 기절)
var stamina := 100.0   # 기력 (달리기에 사용)
var cold_rate := 0.5   # 층마다 초당 떨어지는 체온
var checkpoint := Vector3.ZERO
var temp_zones: Array[TempZone] = []

var _coyote := 0.0
var _jump_buffer := 0.0
var _fainted := false


func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 0.9
	shape.shape = cap
	shape.position.y = 0.45
	add_child(shape)

	model = MouseModel.new()
	add_child(model)

	floor_snap_length = 0.2
	floor_max_angle = deg_to_rad(50.0)


func _physics_process(delta: float) -> void:
	var active := controls_enabled and not _fainted
	var input := Vector2.ZERO
	if active:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw := camera_rig.yaw if camera_rig else 0.0
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)

	# 달리기 + 기력
	var running := active and Input.is_action_pressed("run") and stamina > 1.0 and dir.length() > 0.1
	if running:
		stamina = maxf(0.0, stamina - 24.0 * delta)
	else:
		stamina = minf(100.0, stamina + 16.0 * delta)
	var target := dir * (RUN_SPEED if running else WALK_SPEED)
	var accel := 20.0 if is_on_floor() else 8.0
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	# 점프 (코요테 타임 + 입력 버퍼)
	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta
	if active and Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER
	else:
		_jump_buffer -= delta
	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		model.on_jump()

	move_and_slide()
	var pushing := _push_bodies(delta)

	# 바라보는 방향
	if dir.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)

	# 체온
	var rate := -cold_rate
	for z in temp_zones:
		if is_instance_valid(z):
			rate += z.rate
	warmth = clampf(warmth + rate * delta, 0.0, 100.0)
	if warmth <= 0.0 and not _fainted:
		_faint()

	if global_position.y < -12.0:
		respawn("앗, 떨어졌다!")

	model.speed_ratio = Vector2(velocity.x, velocity.z).length() / RUN_SPEED
	model.grounded = is_on_floor()
	model.shivering = warmth < 30.0
	model.pushing = pushing


func _push_bodies(delta: float) -> bool:
	var pushed := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider()
		if body is RigidBody3D and (body as Node).is_in_group("pushable"):
			var n := c.get_normal()
			if absf(n.y) > 0.5:
				continue  # 위에 올라탄 경우는 밀지 않는다
			var dir := -Vector3(n.x, 0.0, n.z).normalized()
			(body as RigidBody3D).apply_central_impulse(dir * PUSH_FORCE * delta)
			pushed = true
	return pushed


func eat(amount: float) -> void:
	warmth = minf(100.0, warmth + amount)
	stamina = 100.0


func enter_zone(z: TempZone) -> void:
	if not temp_zones.has(z):
		temp_zones.append(z)


func exit_zone(z: TempZone) -> void:
	temp_zones.erase(z)


func place_at(pos: Vector3) -> void:
	global_position = pos
	checkpoint = pos
	velocity = Vector3.ZERO
	temp_zones.clear()


func respawn(msg := "") -> void:
	global_position = checkpoint
	velocity = Vector3.ZERO
	if msg != "":
		get_tree().call_group("hud", "show_hint", msg)


func _faint() -> void:
	_fainted = true
	get_tree().call_group("hud", "show_center", "몸이 얼어붙었다…", 1.6)
	await get_tree().create_timer(1.6).timeout
	warmth = 70.0
	respawn("정신을 차렸다. 따뜻한 곳과 치즈를 찾자!")
	_fainted = false
