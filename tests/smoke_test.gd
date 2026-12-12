extends SceneTree
## 헤드리스 스모크 테스트: 두 층의 퍼즐 흐름을 실제 물리로 굴려 본다.
## 실행: godot --headless --path . -s res://tests/smoke_test.gd

var main: Node
var failures := 0


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, msg: String) -> void:
	print(("  ok  " if cond else "  FAIL ") + msg)
	if not cond:
		failures += 1


func _run() -> void:
	await _frames(5)
	main._start_game()
	var p: MousePlayer = main.player

	# --- 10층: 떨어져서 선반 위에 착지
	await _frames(120)
	_check(p.is_on_floor() and absf(p.global_position.y) < 0.1, "10층: 천장에서 떨어져 선반 위에 착지 (y=%.2f)" % p.global_position.y)

	# 체온은 서서히 떨어진다
	_check(p.warmth < 100.0, "체온이 서서히 떨어짐 (%.1f)" % p.warmth)

	# 점프 높이: 반찬통(1.5)은 못 넘고 버터(0.9)는 넘는다
	p.place_at(Vector3(-1.0, 0.05, 0.5))
	await _frames(10)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	var peak := 0.0
	for i in 60:
		await physics_frame
		peak = maxf(peak, p.global_position.y)
	_check(peak > 0.9 and peak < 1.5, "점프 최고 높이 %.2f (0.9 < h < 1.5)" % peak)

	# 버터 밀기: 버터 남쪽에 서서 -Z(카메라 정면)로 걷는다
	var butter: Pushable = null
	for c in main.level.get_children():
		if c is Pushable:
			butter = c
	var start_z := butter.global_position.z
	p.place_at(Vector3(butter.global_position.x, 0.05, butter.global_position.z + 0.9))
	main.cam.yaw = 0.0
	Input.action_press("move_forward")
	await _frames(150)
	Input.action_release("move_forward")
	_check(butter.global_position.z < start_z - 1.0, "버터를 밀었다 (z %.2f → %.2f)" % [start_z, butter.global_position.z])
	_check(butter.global_position.z > -0.3, "버터가 반찬통 앞에서 멈춤 (z=%.2f)" % butter.global_position.z)

	# 버터 위 → 반찬통 뚜껑 위로 점프 가능해야 한다
	p.place_at(butter.global_position + Vector3(0, 0.5, 0))
	await _frames(20)
	_check(p.is_on_floor() and p.global_position.y > 0.85, "버터 위에 올라섬 (y=%.2f)" % p.global_position.y)

	# 출구 틈으로 떨어지면 9층으로
	p.place_at(Vector3(6.0, 1.0, -4.6))
	await _frames(150)
	_check(main.current_floor == 9, "틈에 빠져 9층으로 이동 (현재 %d층)" % main.current_floor)

	# --- 9층: 참치캔을 스위치까지 밀면 뚜껑이 열린다
	await _frames(90)
	var can: Pushable = null
	var plate: PressurePlate = null
	var lid: SlidingLid = null
	for c in main.level.get_children():
		if c is Pushable: can = c
		elif c is PressurePlate: plate = c
		elif c is SlidingLid: lid = c
	_check(can != null and plate != null and lid != null, "9층 퍼즐 구성 요소 존재")
	var lid_x := lid.position.x

	# 냉기 구역에서 체온이 빠르게 떨어진다
	p.place_at(Vector3(0, 0.05, -4.6))
	main.cam.yaw = PI   # 카메라를 돌려 정면이 +Z (스위치 쪽)
	var w0 := p.warmth
	Input.action_press("move_forward")
	await _frames(60)
	_check(p.warmth < w0 - 3.0, "송풍구 냉기로 체온 급감 (%.1f → %.1f)" % [w0, p.warmth])
	for i in 600:
		await physics_frame
		if plate.is_on():
			break
	Input.action_release("move_forward")
	await _frames(30)
	_check(plate.is_on(), "참치캔이 스위치 위 (캔 z=%.2f)" % can.global_position.z)
	_check(lid.position.x > lid_x + 1.0, "뚜껑이 밀려남 (x %.2f → %.2f)" % [lid_x, lid.position.x])

	# 출구로 → 8층(아직 없음)이면 데모 종료 처리
	p.place_at(Vector3(-5.9, 0.6, 3.7))
	await _frames(150)
	_check(main.current_floor == 8 and main.level == null, "9층 출구 → 데모 종료 화면")

	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures else 0)
