extends CharacterBody3D
class_name MousePlayer
## 플레이어 생쥐: 이동·달리기·점프·밀기·꼬리 치기 공격, 하트/체온/기력/치즈.

const WALK_SPEED := 3.4
const RUN_SPEED := 6.0
const JUMP_VELOCITY := 5.4   # 최대 점프 높이 ≈ 0.97
const GRAVITY := 15.0
const PUSH_FORCE := 26.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15
const ATTACK_RANGE := 1.25
const ATTACK_COOLDOWN := 0.45
const MAX_HP := 3
const FALL_Y := -2.5
const STEP_HEIGHT := 0.32   # 이 높이 이하의 턱은 걸어서 올라간다
const CARRY_REACH := 1.0     # 이 거리 안의 가벼운 물건을 들 수 있다
const CARRY_SPEED := 0.8     # 들고 있을 때 이동 속도 배율

signal hp_changed(hp: int)

var camera_rig: CameraRig
var model: MouseSprite
var controls_enabled := false

var hp := MAX_HP
var warmth := 100.0    # 체온: 0이 되면 하트 1개를 잃는다
var stamina := 100.0   # 기력: 달리기
var cheese := 0        # 모은 치즈 수
var cold_rate := 0.5
var checkpoint := Vector3.ZERO

var temp_zones: Array[TempZone] = []
var wind_zones: Array[WindZone] = []
var sticky_count := 0

var _move_vel := Vector3.ZERO
var _knock := Vector3.ZERO
var _coyote := 0.0
var _jump_buffer := 0.0
var _attack_cd := 0.0
var _invuln := 0.0
var _busy := false
var last_attack_ms := -100000
var last_eat_ms := -100000
var fainted := false
var _shape: CollisionShape3D
var _ghost_frames := 0
var carrying: Pushable = null
var _lift := 0.0


func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 0.9
	shape.shape = cap
	shape.position.y = 0.45
	add_child(shape)
	_shape = shape

	model = MouseSprite.new()
	add_child(model)

	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50.0)


func _physics_process(delta: float) -> void:
	if _ghost_frames > 0:
		_ghost_frames -= 1
		if _ghost_frames == 0:
			_shape.disabled = false
		return
	var active := controls_enabled and not _busy
	var input := Vector2.ZERO
	if active:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw := camera_rig.yaw if camera_rig else 0.0
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)

	var sticky := sticky_count > 0
	var running := active and Input.is_action_pressed("run") and stamina > 1.0 and dir.length() > 0.1 and not sticky
	if running:
		stamina = maxf(0.0, stamina - 22.0 * delta)
	else:
		stamina = minf(100.0, stamina + 16.0 * delta)
	var speed := RUN_SPEED if running else WALK_SPEED
	if carrying:
		speed *= CARRY_SPEED
	if sticky:
		speed *= 0.4
	var target := dir * speed
	var accel := 22.0 if is_on_floor() else 9.0
	_move_vel.x = move_toward(_move_vel.x, target.x, accel * delta)
	_move_vel.z = move_toward(_move_vel.z, target.z, accel * delta)

	# 바람
	var wind := Vector3.ZERO
	for w in wind_zones:
		if is_instance_valid(w) and w.active:
			wind += w.push
	_knock = _knock.move_toward(Vector3.ZERO, 14.0 * delta)
	velocity.x = _move_vel.x + wind.x + _knock.x
	velocity.z = _move_vel.z + wind.z + _knock.z

	# 점프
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
		velocity.y = JUMP_VELOCITY * (0.7 if sticky else 1.0) * (0.85 if carrying else 1.0)
		_jump_buffer = 0.0
		_coyote = 0.0
		model.on_jump()

	# 공격
	_attack_cd -= delta
	if active and Input.is_action_just_pressed("attack") and _attack_cd <= 0.0 and not carrying:
		_attack()

	# 들기 / 내려놓기
	if active and Input.is_action_just_pressed("interact"):
		if carrying:
			drop()
		else:
			pick_up()

	move_and_slide()
	var pushing := _push_bodies(delta)
	if not pushing and dir.length() > 0.1 and is_on_floor() and is_on_wall():
		_try_step(dir.normalized())

	# 카메라가 항상 등 뒤에 고정: 생쥐는 늘 카메라 정면을 바라본다 (A/D 는 옆걸음)
	model.rotation.y = yaw
	_update_carry(delta)

	# 체온
	var rate := -cold_rate
	for z in temp_zones:
		if is_instance_valid(z):
			rate += z.rate
	warmth = clampf(warmth + rate * delta, 0.0, 100.0)
	if warmth <= 0.0 and not _busy:
		warmth = 55.0
		get_tree().call_group("hud", "show_hint", "너무 추워! 하트를 하나 잃었다. 따뜻한 빛을 찾자.")
		damage(1, Vector3.ZERO)

	# 낙하
	if global_position.y < FALL_Y and not _busy:
		_fall()

	_invuln -= delta
	model.visible = _invuln <= 0.0 or fmod(_invuln, 0.16) > 0.08
	model.speed_ratio = Vector2(_move_vel.x, _move_vel.z).length() / RUN_SPEED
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
				continue
			var d := -Vector3(n.x, 0.0, n.z).normalized()
			(body as RigidBody3D).apply_central_impulse(d * PUSH_FORCE * delta)
			pushed = true
	return pushed


func _try_step(d: Vector3) -> void:
	var up := Vector3.UP * STEP_HEIGHT
	if test_move(global_transform, up):
		return
	var raised := global_transform.translated(up)
	if test_move(raised, d * 0.25):
		return
	global_position += up + d * 0.12


# ---------------------------------------------------------------- 들기

func _forward() -> Vector3:
	var yaw := camera_rig.yaw if camera_rig else 0.0
	return Vector3(0, 0, -1).rotated(Vector3.UP, yaw)


## 가장 가까운 가벼운 물건을 머리 위로 든다. 무거운 것만 있으면 안내만 한다.
func pick_up() -> bool:
	var here := global_position
	var best: Pushable = null
	var best_d := INF
	var heavy_near := false
	for n in get_tree().get_nodes_in_group("pushable"):
		var p := n as Pushable
		if p == null or p.carried:
			continue
		var d := Vector2(p.global_position.x - here.x, p.global_position.z - here.z).length()
		var reach := CARRY_REACH + maxf(p.size.x, p.size.z) * 0.5
		var dy := p.global_position.y - here.y
		if d > reach or dy < -0.2 or dy > 1.2:
			continue
		if not p.carryable:
			heavy_near = true
			continue
		if d < best_d:
			best_d = d
			best = p
	if best == null:
		if heavy_near:
			get_tree().call_group("hud", "show_hint", "끙… 너무 무거워서 들 수 없다. 몸으로 밀어 보자!")
		return false
	carrying = best
	best.set_carried(true)
	_lift = 0.0
	return true


## 앞쪽 빈자리에 내려놓는다. 자리가 없으면 거절.
func drop() -> bool:
	if carrying == null:
		return false
	var p := carrying
	var shape := p.first_shape()
	var ext := maxf(p.size.x, p.size.z) * 0.5
	var fwd := _forward()
	var space := get_world_3d().direct_space_state
	for dist in [0.5 + ext, 0.3 + ext]:
		var spot: Vector3 = global_position + fwd * dist
		spot.y = global_position.y + p.half_height() + 0.04
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis(), spot)
		q.exclude = [get_rid(), p.get_rid()]
		if space.intersect_shape(q, 1).is_empty():
			p.global_position = spot
			p.global_rotation = Vector3.ZERO
			p.set_carried(false)
			carrying = null
			return true
	get_tree().call_group("hud", "show_hint", "놓을 자리가 없다. 조금 비켜서 내려놓자.")
	return false


func _update_carry(delta: float) -> void:
	if carrying == null:
		return
	if not is_instance_valid(carrying):
		carrying = null
		return
	_lift = minf(1.0, _lift + delta * 6.0)
	var top := global_position + Vector3(0, 1.15 + carrying.half_height(), 0)
	carrying.global_position = carrying.global_position.lerp(top, _lift)
	carrying.global_rotation = Vector3(0, camera_rig.yaw if camera_rig else 0.0, 0)


## 들고 있던 물건을 그 자리(발 앞)에 떨어뜨린다 (넘어지거나 순간이동할 때)
func _release_carry() -> void:
	if carrying and is_instance_valid(carrying):
		var p := carrying
		p.global_position = p.get_meta("home", p.global_position)
		p.set_carried(false)
	carrying = null


func _attack() -> void:
	_attack_cd = ATTACK_COOLDOWN
	last_attack_ms = Time.get_ticks_msec()
	model.spin()
	var here := global_position
	for n in get_tree().get_nodes_in_group("hittable"):
		var t := n as Node3D
		if t == null or not t.is_inside_tree():
			continue
		var p := t.global_position
		var reach := ATTACK_RANGE + (t.get_meta("hit_radius", 0.0) as float)
		if Vector2(p.x - here.x, p.z - here.z).length() <= reach and absf(p.y - here.y) < 1.4:
			t.call("take_hit", here)


func damage(amount: int, from_dir: Vector3) -> void:
	if _invuln > 0.0 or _busy:
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp)
	_invuln = 1.3
	if from_dir.length() > 0.01:
		_knock = Vector3(from_dir.x, 0, from_dir.z).normalized() * 7.0
		velocity.y = 3.5
	if hp <= 0:
		_knocked_out()


func _fall() -> void:
	hp = maxi(0, hp - 1)
	hp_changed.emit(hp)
	if hp <= 0:
		_knocked_out()
	else:
		get_tree().call_group("hud", "show_hint", "으악, 떨어졌다! 체크포인트로 돌아간다.")
		respawn()
		_invuln = 1.0


func _knocked_out() -> void:
	_busy = true
	fainted = true
	get_tree().call_group("hud", "show_center", "기절했다…", 1.6)
	await get_tree().create_timer(1.6).timeout
	hp = MAX_HP
	hp_changed.emit(hp)
	warmth = maxf(warmth, 70.0)
	respawn()
	get_tree().call_group("hud", "show_hint", "다시 도전! 마지막 체크포인트에서 시작한다.")
	_busy = false
	fainted = false
	_invuln = 1.0


func eat(warm: float, count := 1) -> void:
	last_eat_ms = Time.get_ticks_msec()
	warmth = minf(100.0, warmth + warm)
	stamina = 100.0
	cheese += count


func heal(n: int) -> void:
	hp = mini(MAX_HP, hp + n)
	hp_changed.emit(hp)


func enter_zone(z: Node) -> void:
	if z is TempZone and not temp_zones.has(z):
		temp_zones.append(z)
	elif z is WindZone and not wind_zones.has(z):
		wind_zones.append(z)


func exit_zone(z: Node) -> void:
	if z is TempZone:
		temp_zones.erase(z)
	elif z is WindZone:
		wind_zones.erase(z)


## 순간이동: 물리 엔진이 이동을 '빠른 충돌'로 보고 주변 물체를 튕겨내지 않도록
## 두 프레임 동안 충돌을 끈 채로 옮긴다.
func _teleport(pos: Vector3) -> void:
	_release_carry()
	_shape.disabled = true
	_ghost_frames = 2
	global_position = pos


func place_at(pos: Vector3) -> void:
	_teleport(pos)
	checkpoint = pos
	velocity = Vector3.ZERO
	_move_vel = Vector3.ZERO
	_knock = Vector3.ZERO
	temp_zones.clear()
	wind_zones.clear()
	sticky_count = 0


func respawn() -> void:
	_teleport(checkpoint)
	velocity = Vector3.ZERO
	_move_vel = Vector3.ZERO
	_knock = Vector3.ZERO
