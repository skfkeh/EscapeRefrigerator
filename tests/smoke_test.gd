extends SceneTree
## 헤드리스 스모크 테스트: 두 층의 핵심 장치를 실제 물리로 굴려 본다.
## 실행: godot --headless --path . -s res://tests/smoke_test.gd

var main: Node
var p: MousePlayer
var failures := 0


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, msg: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + msg)
	if not cond:
		failures += 1


func _find(type_name: String, near: Vector3, max_d := 9999.0) -> Node3D:
	var best: Node3D = null
	var bd := max_d
	for c in main.level.get_children():
		if c.get_script() and (c.get_script() as Script).get_global_name() == type_name:
			var d := (c as Node3D).global_position.distance_to(near)
			if d < bd:
				bd = d
				best = c
	return best


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


## 카메라 yaw: 정면(앞으로 걷기)이 +X 가 되려면 -PI/2, -X 는 PI/2, +Z 는 PI
func _face(yaw: float) -> void:
	main.cam.yaw = yaw


func _run() -> void:
	await _frames(5)
	main._start_game()
	p = main.player

	print("── 10층")
	await _frames(150)
	_check(p.is_on_floor() and absf(p.global_position.y) < 0.1, "천장에서 떨어져 선반 위에 착지 (y=%.2f)" % p.global_position.y)
	_check(main.level.map_rects.size() > 30, "미니맵 데이터 기록 (%d개)" % main.level.map_rects.size())

	# 치즈 줍기 → 카운터 증가
	var c0 := p.cheese
	p.place_at(Vector3(-62, 0.05, 2))
	await _frames(20)
	_check(p.cheese == c0 + 1, "치즈를 주우면 카운터 +1 (%d → %d)" % [c0, p.cheese])

	# 점프 높이
	p.place_at(Vector3(-56, 0.05, 0.5))
	await _frames(10)
	await _tap("jump")
	var peak := 0.0
	for i in 60:
		await physics_frame
		peak = maxf(peak, p.global_position.y)
	_check(peak > 0.9 and peak < 1.5, "점프 최고 높이 %.2f" % peak)

	# 꼬리치기로 곰팡이 처치
	var mold := _find("Mold", Vector3(-52, 0, 2))
	p.place_at(mold.global_position + Vector3(-0.9, 0.05, 0))
	await _frames(4)
	await _tap("attack")
	await _frames(35)
	p.global_position = mold.global_position + Vector3(-0.9, 0.05, 0) if is_instance_valid(mold) else p.global_position
	await _tap("attack")
	await _frames(40)
	_check(not is_instance_valid(mold), "곰팡이를 꼬리치기 두 번으로 처치")

	# 버터 밀기 → 반찬통 벽에 붙이기 → 올라타서 넘기
	var butter := _find("Pushable", Vector3(-54, 0.5, -7))
	p.place_at(Vector3(butter.global_position.x - 1.3, 0.05, butter.global_position.z))
	p.hp = 3
	_face(-PI / 2)
	await _hold("move_forward", 200)
	_check(butter.global_position.x > -50.5, "버터를 반찬통 벽까지 밀었다 (x=%.2f)" % butter.global_position.x)
	p.place_at(butter.global_position + Vector3(-0.2, 0.5, 0))
	await _frames(15)
	Input.action_press("move_forward")
	await _tap("jump")
	await _frames(50)
	Input.action_release("move_forward")
	_check(p.global_position.y > 1.5 and p.global_position.y < 2.0 and p.global_position.x > -49.3, "버터에서 반찬통 뚜껑 위로 점프 (x=%.1f y=%.2f)" % [p.global_position.x, p.global_position.y])

	# 랩 벽 부수기
	var wrap := _find("Breakable", Vector3(-30, 1, -2))
	p.place_at(Vector3(-31.0, 0.05, -2))
	await _frames(4)
	await _tap("attack")
	await _frames(35)
	await _tap("attack")
	await _frames(10)
	_check(not is_instance_valid(wrap), "비닐 랩 벽을 꼬리치기로 찢었다")

	# 갈라진 유리: 스위치 두 개 → 다리
	var bridge := _find("Mover", Vector3(-4.3, 0, 0))
	var cheese_block := _find("Pushable", Vector3(-14, 0.5, -2))
	var tomato := _find("Pushable", Vector3(-14, 1.5, 9))
	_check(not bridge.is_open(), "다리는 처음엔 세워져 있다")
	cheese_block.global_position = Vector3(-10, 0.6, -6)
	await _frames(30)
	_check(not bridge.is_open(), "스위치 하나만으로는 안 열린다")
	tomato.global_position = Vector3(-10, 0.7, 6)
	tomato.linear_velocity = Vector3.ZERO
	await _frames(100)
	_check(bridge.is_open(), "스위치 두 개를 누르면 다리가 쓰러진다")
	p.place_at(Vector3(-6.5, 0.05, 0))
	_face(-PI / 2)
	await _hold("move_forward", 150)
	_check(p.global_position.x > 1.2 and p.global_position.y > -0.2, "다리로 틈을 건넜다 (x=%.1f)" % p.global_position.x)

	# 회전 접시: 위에 서 있으면 함께 돈다
	p.place_at(Vector3(31.0, 0.5, 0))
	await _frames(20)
	var before := p.global_position
	await _frames(90)
	_check(p.global_position.distance_to(before) > 0.5 and p.global_position.y > 0.2, "회전 접시를 타고 이동 (%.2f)" % p.global_position.distance_to(before))

	# 잼 웅덩이: 느려진다
	p.place_at(Vector3(19.5, 0.05, -6.5))
	await _frames(5)
	_face(-PI / 2)
	var sx := p.global_position.x
	await _hold("move_forward", 30)
	var sticky_d := p.global_position.x - sx
	p.place_at(Vector3(12, 0.05, -3))
	await _frames(5)
	sx = p.global_position.x
	await _hold("move_forward", 30)
	var normal_d := p.global_position.x - sx
	_check(sticky_d < normal_d * 0.6, "잼 웅덩이 안에서 느려짐 (%.2f vs %.2f)" % [sticky_d, normal_d])

	# 출구 계단: 크래커(1.7) 위로는 바로 못 오르고, 버터(0.9) → 크래커 → 벽(2.45)은 가능
	var crackers := _find("Pushable", Vector3(55, 1, -1))
	crackers.global_position = Vector3(61.5, 0.9, -4.2)
	var butter2 := _find("Pushable", Vector3(51, 0.5, 4))
	butter2.global_position = Vector3(61.5, 0.5, -2.6)
	await _frames(30)
	p.place_at(Vector3(61.5, 1.0, -2.6))
	await _frames(15)
	_face(0.0)
	Input.action_press("move_forward")
	await _tap("jump")
	await _frames(45)
	await _tap("jump")
	await _frames(45)
	Input.action_release("move_forward")
	_check(p.global_position.y > 2.3, "버터 → 크래커 → 반찬통 벽 위로 올라감 (y=%.2f)" % p.global_position.y)

	# 출구로
	var c_before := p.cheese
	p.place_at(Vector3(68, 1.0, -11.2))
	await _frames(160)
	_check(main.current_floor == 9, "구석 틈에 빠져 9층으로 (현재 %d층)" % main.current_floor)
	_check(p.cheese >= c_before, "치즈 수는 층을 넘어가도 유지 (%d개)" % p.cheese)

	print("── 9층")
	await _frames(90)
	_check(p.is_on_floor(), "9층 착지")

	# 요구르트 → 스위치 → 문
	var door_a := _find("Mover", Vector3(48, 0, 0))
	var yogurt := _find("Pushable", Vector3(60, 0.5, 3.5))
	yogurt.global_position = Vector3(54, 0.6, 7)
	await _frames(80)
	_check(door_a.is_open(), "요구르트를 스위치에 올리면 문이 열린다")

	# 바람: 앞쪽 낭떠러지로 밀린다
	var wind := _find("WindZone", Vector3(39, 0.8, -4))
	while not wind.active:
		await physics_frame
	p.place_at(Vector3(39, 0.05, -7))
	await _frames(40)
	_check(p.global_position.z > -6.0, "송풍구 바람에 밀려남 (z=%.2f)" % p.global_position.z)

	# 낭떠러지에 떨어지면 하트 -1, 체크포인트로
	p.hp = 3
	p.place_at(Vector3(30, 0.5, 8))
	p.checkpoint = Vector3(36, 0.3, -9)
	await _frames(90)
	_check(p.hp == 2 and p.global_position.distance_to(Vector3(36, 0.3, -9)) < 1.5, "낭떠러지 추락 → 하트 %d개, 체크포인트로 복귀" % p.hp)

	# 두 스위치 문
	var door_c := _find("Mover", Vector3(-12, 0, 0))
	var can := _find("Pushable", Vector3(3, 0.5, -10))
	var tomato9 := _find("Pushable", Vector3(9.4, 0.5, 7.6))
	can.global_position = Vector3(0, 0.5, 6)
	tomato9.global_position = Vector3(-6, 0.7, -6)
	tomato9.linear_velocity = Vector3.ZERO
	await _frames(100)
	_check(door_c.is_open(), "참치캔 + 토마토로 두 스위치 문 열림")

	# 움직이는 발판이 플레이어를 태운다
	var plat := _find("MovingPlatform", Vector3(-21, 0, 0))
	p.place_at(plat.global_position + Vector3(0, 0.4, 0))
	await _frames(10)
	var on_plat := p.global_position
	await _frames(60)
	_check(p.global_position.y > -0.3 and absf(p.global_position.x - on_plat.x) > 0.3, "움직이는 발판을 타고 이동 (Δx=%.2f)" % (p.global_position.x - on_plat.x))

	# 얼음 뚜껑을 깨고 출구로 → 데모 끝
	var ice := _find("Breakable", Vector3(-68.5, 0.1, 10.5))
	p.place_at(Vector3(-66.0, 0.05, 10.5))
	await _frames(4)
	for i in 3:
		await _tap("attack")
		await _frames(35)
	_check(not is_instance_valid(ice), "얼음 뚜껑을 깼다")
	p.place_at(Vector3(-68.5, 0.5, 10.5))
	await _frames(160)
	_check(main.current_floor == 8 and main.level == null, "9층 출구 → 데모 종료 화면")

	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures else 0)
