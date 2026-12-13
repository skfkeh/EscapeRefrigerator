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


## 미로가 실제로 걸어서 이어져 있는지: 0.5 간격 격자에서 생쥐 몸통 크기의 구가
## 고정 물체(StaticBody/AnimatableBody)와 겹치지 않고 구멍 위가 아닌 칸만 따라 BFS.
func _reachable(a: Vector3, b: Vector3) -> bool:
	var lv: LevelBase = main.level
	var space := (main.level as Node3D).get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.26
	q.shape = sph
	q.exclude = [p.get_rid()]
	var step := 0.5
	var nx := int(LevelBase.W * 2 / step)
	var nz := int(LevelBase.D * 2 / step)
	var to_cell := func(v: Vector3) -> Vector2i:
		return Vector2i(int((v.x + LevelBase.W) / step), int((v.z + LevelBase.D) / step))
	var free_cache := {}
	var is_free := func(c: Vector2i) -> bool:
		if free_cache.has(c):
			return free_cache[c]
		var x := -LevelBase.W + (c.x + 0.5) * step
		var z := -LevelBase.D + (c.y + 0.5) * step
		var ok := true
		for h in lv.map_holes:
			if (h as Rect2).has_point(Vector2(x, z)):
				ok = false
		if ok:
			q.transform = Transform3D(Basis(), Vector3(x, 0.45, z))
			for r in space.intersect_shape(q, 8):
				var col: Object = r["collider"]
				if col is StaticBody3D or col is AnimatableBody3D:
					ok = false
					break
		free_cache[c] = ok
		return ok
	var start: Vector2i = to_cell.call(a)
	var goal: Vector2i = to_cell.call(b)
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == goal:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= nx or n.y >= nz or seen.has(n):
				continue
			seen[n] = true
			if is_free.call(n):
				queue.append(n)
	return false


func _paths(pairs: Array) -> void:
	for pr in pairs:
		var ok := _reachable(pr[1], pr[2])
		_check(ok, "미로 길 이어짐: %s" % pr[0])


func _run() -> void:
	await _frames(5)
	main._start_game()
	p = main.player
	var R: Dictionary

	print("── 10층")
	await _frames(150)
	R = main.level.refs
	_check(p.is_on_floor() and absf(p.global_position.y) < 0.1, "천장에서 떨어져 선반 위에 착지 (y=%.2f)" % p.global_position.y)
	var statics := 0
	for c in main.level.get_children():
		if c is StaticBody3D:
			statics += 1
	_check(statics > 400, "음식 더미 미로 (고정 물체 %d개)" % statics)
	_check(main.level.map_rects.size() > 400, "미니맵 데이터 기록 (%d개)" % main.level.map_rects.size())
	_paths([
		["스폰 → 버터", Vector3(-64, 0, 30), Vector3(-60.5, 0, -2.5)],
		["스폰 → A 문", Vector3(-64, 0, 30), Vector3(-50.5, 0, -30)],
		["B 착지 → 달걀1", Vector3(-44, 0, -30), Vector3(-41, 0, -6.5)],
		["B 착지 → 달걀2", Vector3(-44, 0, -30), Vector3(-32, 0, 9.5)],
		["B 착지 → 달걀 받침", Vector3(-44, 0, -30), Vector3(-26, 0, 29)],
		["C 착지 → 다리 광장", Vector3(-15, 0, 29), Vector3(-8, 0, -28)],
		["D 착지 → 회전 접시", Vector3(4, 0, -29), Vector3(22, 0, 19.5)],
		["E 착지 → 출구 광장", Vector3(39, 0, 28), Vector3(55, 0, -30)],
	])

	# 치즈 줍기 → 카운터 증가
	var c0 := p.cheese
	p.place_at(Vector3(-64, 0.05, 27))
	await _frames(20)
	_check(p.cheese == c0 + 1, "치즈를 주우면 카운터 +1 (%d → %d)" % [c0, p.cheese])

	# 점프 높이
	p.place_at(Vector3(-66, 0.05, 32))
	await _frames(10)
	await _tap("jump")
	var peak := 0.0
	for i in 60:
		await physics_frame
		peak = maxf(peak, p.global_position.y)
	_check(peak > 0.9 and peak < 1.5, "점프 최고 높이 %.2f" % peak)

	# 꼬리치기로 곰팡이 처치
	var mold := _find("Mold", Vector3(-55, 0, -24.5))
	p.place_at(mold.global_position + Vector3(-0.9, 0.05, 0))
	await _frames(4)
	await _tap("attack")
	await _frames(35)
	p.global_position = mold.global_position + Vector3(-0.9, 0.05, 0) if is_instance_valid(mold) else p.global_position
	await _tap("attack")
	await _frames(40)
	_check(not is_instance_valid(mold), "곰팡이를 꼬리치기 두 번으로 처치")

	# 무게 등급: 버터는 들 수 있다
	var butter: Pushable = R["butter_a"]
	p.place_at(butter.global_position + Vector3(-1.2, -0.4, 0))
	await _frames(10)
	_face(-PI / 2)
	await _tap("interact")
	await _frames(20)
	_check(p.carrying == butter and butter.global_position.y > p.global_position.y + 1.0, "버터를 머리 위로 들었다 (y=%.2f)" % butter.global_position.y)
	var bx := p.global_position.x
	await _hold("move_back", 40)
	_check(butter.global_position.distance_to(p.global_position) < 2.0 and p.global_position.x < bx - 0.5, "버터를 든 채로 걷기")
	await _tap("interact")
	await _frames(30)
	_check(p.carrying == null and butter.global_position.y < 0.6 and butter.global_position.x > p.global_position.x + 0.5, "버터를 앞에 내려놓음 (x=%.2f y=%.2f)" % [butter.global_position.x, butter.global_position.y])

	# 버터 발판으로 낮은 반찬통 벽(1.65) 넘기
	butter.global_position = Vector3(-50.0, 0.5, -30)
	butter.linear_velocity = Vector3.ZERO
	await _frames(20)
	p.place_at(butter.global_position + Vector3(-0.2, 0.5, 0))
	await _frames(15)
	_face(-PI / 2)
	Input.action_press("move_forward")
	await _tap("jump")
	await _frames(50)
	Input.action_release("move_forward")
	_check(p.global_position.y > 1.5 and p.global_position.y < 2.0 and p.global_position.x > -49.3, "버터에서 반찬통 뚜껑 위로 점프 (x=%.1f y=%.2f)" % [p.global_position.x, p.global_position.y])

	# 무거운 치즈 블록은 들 수 없다
	var heavy: Pushable = R["cheese_c"]
	p.place_at(heavy.global_position + Vector3(-1.2, -0.5, 0))
	await _frames(8)
	await _tap("interact")
	await _frames(5)
	_check(p.carrying == null, "치즈 블록은 너무 무거워서 못 든다")

	# 달걀 받침 문: 달걀을 들어다 받침 위에 내려놓기
	var door_b: Mover = R["door_b"]
	var cup1: Node3D = R["cup_1"]
	var cup2: Node3D = R["cup_2"]
	var egg1: Pushable = R["egg_1"]
	var egg2: Pushable = R["egg_2"]
	_check(not door_b.is_open(), "달걀 문은 처음엔 닫혀 있다")
	p.place_at(egg1.global_position + Vector3(-1.0, -0.4, 0))
	await _frames(10)
	_face(-PI / 2)
	await _tap("interact")
	await _frames(10)
	_check(p.carrying == egg1, "달걀을 들었다")
	p.global_position = cup1.global_position + Vector3(-0.85, 0.05, 0)
	await _frames(10)
	await _tap("interact")
	await _frames(30)
	_check(p.carrying == null and (cup1 as PressurePlate).is_on(), "달걀을 받침에 올렸다")
	_check(not egg1.carryable, "받침에 들어간 달걀은 고정된다")
	_check(not door_b.is_open(), "달걀 하나로는 안 열린다")
	egg2.global_position = cup2.global_position + Vector3(0, 0.6, 0)
	egg2.linear_velocity = Vector3.ZERO
	await _frames(80)
	_check(door_b.is_open(), "달걀 두 개 → 문이 열린다")

	# 갈라진 유리: 스위치 두 개 → 다리
	var bridge: Mover = R["bridge"]
	var cheese_block: Pushable = R["cheese_c"]
	var tomato: Pushable = R["tomato_c"]
	var pl1: Node3D = R["plate_c1"]
	var pl2: Node3D = R["plate_c2"]
	_check(not bridge.is_open(), "다리는 처음엔 세워져 있다")
	cheese_block.global_position = pl1.global_position + Vector3(0, 0.6, 0)
	await _frames(30)
	_check(not bridge.is_open(), "스위치 하나만으로는 안 열린다")
	tomato.global_position = pl2.global_position + Vector3(0, 0.7, 0)
	tomato.linear_velocity = Vector3.ZERO
	await _frames(100)
	_check(bridge.is_open(), "스위치 두 개를 누르면 다리가 쓰러진다")
	p.place_at(Vector3(-6.5, 0.05, -28))
	_face(-PI / 2)
	await _hold("move_forward", 150)
	_check(p.global_position.x > 1.2 and p.global_position.y > -0.2, "다리로 틈을 건넜다 (x=%.1f)" % p.global_position.x)

	# 회전 접시: 위에 서 있으면 함께 돈다
	p.place_at(Vector3(31.0, 0.5, 28))
	await _frames(20)
	var before := p.global_position
	await _frames(90)
	_check(p.global_position.distance_to(before) > 0.5 and p.global_position.y > 0.2, "회전 접시를 타고 이동 (%.2f)" % p.global_position.distance_to(before))

	# 잼 웅덩이: 느려진다
	var jam := _find("StickyZone", Vector3(4, 0, -29))
	p.place_at(jam.global_position + Vector3(-0.6, 0.05, 0))
	await _frames(5)
	_face(-PI / 2)
	var sx := p.global_position.x
	await _hold("move_forward", 30)
	var sticky_d := p.global_position.x - sx
	p.place_at(Vector3(2.5, 0.05, -31))
	await _frames(5)
	sx = p.global_position.x
	await _hold("move_forward", 30)
	var normal_d := p.global_position.x - sx
	_check(sticky_d < normal_d * 0.6, "잼 웅덩이 안에서 느려짐 (%.2f vs %.2f)" % [sticky_d, normal_d])

	# 출구 계단: 버터(0.9) → 크래커(1.7) → 벽(2.45)
	var crackers: Pushable = R["crackers_e"]
	crackers.global_position = Vector3(61.5, 0.9, -32.2)
	var butter2: Pushable = R["butter_e"]
	butter2.global_position = Vector3(61.5, 0.5, -30.6)
	await _frames(30)
	p.place_at(Vector3(61.5, 1.0, -30.6))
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
	p.place_at(Vector3(68, 1.0, -39.2))
	await _frames(160)
	_check(main.current_floor == 9, "구석 틈에 빠져 9층으로 (현재 %d층)" % main.current_floor)
	_check(p.cheese >= c_before, "치즈 수는 층을 넘어가도 유지 (%d개)" % p.cheese)

	print("── 9층")
	await _frames(90)
	R = main.level.refs
	_check(p.is_on_floor(), "9층 착지")
	_paths([
		["스폰 → 요구르트 문", Vector3(66, 0, -34), Vector3(53, 0, 21)],
		["바람길 → 얼음 문", Vector3(21, 0, 18), Vector3(21, 0, -33)],
		["C 착지 → 스위치 광장", Vector3(11, 0, -33), Vector3(0, 0, 26)],
		["E 착지 → 치즈 문", Vector3(-37, 0, 32), Vector3(-48, 0, -5)],
		["E2 착지 → 출구", Vector3(-58, 0, -3), Vector3(-64, 0, -36)],
	])

	# 요구르트 → 스위치 → 문
	var door_a: Mover = R["door_a"]
	var yogurt: Pushable = R["yogurt_a"]
	yogurt.global_position = (R["plate_a"] as Node3D).global_position + Vector3(0, 0.6, 0)
	await _frames(80)
	_check(door_a.is_open(), "요구르트를 스위치에 올리면 문이 열린다")

	# 바람: 앞쪽 낭떠러지로 밀린다
	var wind := _find("WindZone", R["wind_1"])
	while not wind.active:
		await physics_frame
	p.place_at(Vector3(41, 0.05, 15))
	await _frames(40)
	_check(p.global_position.z > 16.0, "송풍구 바람에 밀려남 (z=%.2f)" % p.global_position.z)

	# 낭떠러지에 떨어지면 하트 -1, 체크포인트로
	p.hp = 3
	p.place_at(Vector3(30, 0.5, 34))
	p.checkpoint = Vector3(36, 0.3, 13)
	await _frames(90)
	_check(p.hp == 2 and p.global_position.distance_to(Vector3(36, 0.3, 13)) < 1.5, "낭떠러지 추락 → 하트 %d개, 체크포인트로 복귀" % p.hp)

	# 두 스위치 문
	var door_c: Mover = R["door_c"]
	var can: Pushable = R["can_c"]
	var tomato9: Pushable = R["tomato_c"]
	can.global_position = (R["plate_c1"] as Node3D).global_position + Vector3(0, 0.5, 0)
	tomato9.global_position = (R["plate_c2"] as Node3D).global_position + Vector3(0, 0.7, 0)
	tomato9.linear_velocity = Vector3.ZERO
	await _frames(100)
	_check(door_c.is_open(), "참치캔 + 토마토로 두 스위치 문 열림")

	# 움직이는 발판이 플레이어를 태운다
	var plat := _find("MovingPlatform", Vector3(-21, 0, 32))
	p.place_at(plat.global_position + Vector3(0, 0.4, 0))
	await _frames(10)
	var on_plat := p.global_position
	await _frames(60)
	_check(p.global_position.y > -0.3 and absf(p.global_position.x - on_plat.x) > 0.3, "움직이는 발판을 타고 이동 (Δx=%.2f)" % (p.global_position.x - on_plat.x))

	# 치즈 블록 → 문
	var door_e: Mover = R["door_e"]
	var cheese_e: Pushable = R["cheese_e"]
	cheese_e.global_position = (R["plate_e"] as Node3D).global_position + Vector3(0, 0.6, 0)
	await _frames(80)
	_check(door_e.is_open(), "치즈 블록으로 E 구역 문 열림")

	# 얼음 뚜껑을 깨고 출구로 → 데모 끝
	var ice := _find("Breakable", Vector3(-68.5, 0.1, -38.5))
	p.place_at(Vector3(-66.0, 0.05, -38.5))
	await _frames(4)
	for i in 3:
		await _tap("attack")
		await _frames(35)
	_check(not is_instance_valid(ice), "얼음 뚜껑을 깼다")
	p.place_at(Vector3(-68.5, 0.5, -38.5))
	await _frames(160)
	_check(main.current_floor == 8 and main.level == null, "9층 출구 → 데모 종료 화면")

	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures else 0)
