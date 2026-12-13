extends LevelBase
## 9층 · 냉장실 — 송풍구 앞 선반 (오른쪽 → 왼쪽으로 진행, 10층 출구 바로 아래 안쪽 구석에서 시작)
##  A 착지·요구르트 문 : 미로를 지나 무거운 요구르트(밀기)를 스위치에 → 반찬통 문
##  B 송풍구 바람길    : 주기적인 바람이 앞쪽 낭떠러지로 밀어낸다. 얼음 벽 부수고 미로로
##  C 두 스위치 문     : 냉기 속 참치캔 + 랩 우리 속 토마토 → 스위치 두 개
##  D 서랍 발판        : 움직이는 뚜껑 발판으로 넓은 틈 건너기
##  E 잼 미로와 얼음 뚜껑 : 치즈 블록 → 문 → 미로 끝 구석의 얼음 뚜껑을 깨고 출구로

const WIND_PIT := Rect2(17, 28, 29.2, 12)
const DRAWER_PIT := Rect2(-34, -40, 16, 80)
const EXIT := Rect2(-70, -40, 3, 3)


func _init() -> void:
	floor_number = 9
	title = "송풍구 앞 선반"
	intro_text = "차가운 바람 소리가 들린다… 이번엔 왼쪽 끝, 안쪽 구석으로 가야 해!"
	spawn_point = Vector3(66, 8, -34)
	cold_rate = 0.55
	ambient_color = Color(0.86, 0.86, 0.95)


func _ready() -> void:
	var holes: Array[Rect2] = [WIND_PIT, DRAWER_PIT, EXIT]
	build_shell(holes)
	add_exit(EXIT)
	barrier(48, [[18.0, 24.0]])
	barrier(16, [[-36.0, -30.0]])
	barrier(-12, [[30.0, 34.0]])
	barrier(-54, [[-6.0, 0.0]])
	_zone_a()
	_zone_b()
	_zone_c()
	_zone_d()
	_zone_e()


## z 위치에 x0~x1 을 막는 높은 반찬통 벽
func _wall_z(z: float, x0: float, x1: float, height := 3.0) -> void:
	var x := x0
	while x1 - x > 0.05:
		var seg := minf(8.0, x1 - x)
		Food.tupperware(self, x + seg * 0.5, z, Vector3(seg, height - 0.15, 1.2), Color(0.6, 0.64, 0.72), Color(0.8, 0.9, 1.0))
		x += seg


## 송풍구 (벽에 붙은 환풍기 그림)
func _vent(x: float, z: float) -> void:
	block(x, z, 4.0, 0.25, 1.8, Color(0.6, 0.64, 0.72), 0.6, false)
	for i in 6:
		block(x, z + 0.16, 3.7, 0.06, 0.08, Color(0.25, 0.28, 0.32), 0.75 + i * 0.27, false)


# A ─ 착지·요구르트 문 [48, 70]
func _zone_a() -> void:
	var spawn_plaza := Rect2(58.5, -39.5, 11.5, 12)
	var gate_plaza := Rect2(48.8, 13, 11, 16)
	var cells := maze(Rect2(48.8, -40, 21.2, 80), [spawn_plaza, gate_plaza], 2001)
	add_warm_spot(64, -38)
	Food.egg_carton(self, 68, -29.5, 3, 2)
	add_cheese(Vector3(68, 1.1, -29.5))
	add_hint(Vector3(64, 0.5, -34), Vector3(10, 1, 10), "여기도 미로다! 앞쪽(미니맵 아래)으로 내려가 문을 찾자.")

	var door := add_gate_door(48, 18, 24, Color(0.35, 0.6, 0.9), 1)
	var plate := add_plate(53, 26)
	plate.toggled.connect(door.on_input)
	refs["door_a"] = door
	refs["plate_a"] = plate
	refs["yogurt_a"] = Food.push_yogurt(self, Vector3(57, 0, 17))
	add_hint(Vector3(53, 0.5, 21), Vector3(6, 1, 14), "반찬통 문이 닫혀 있다. 요구르트는 무거워서 못 든다. 밀어서 스위치에 올리자!")
	add_warm_spot(57.5, 27)
	maze_cheese(cells, 7, 61)
	maze_molds(cells, 3, 62)


# B ─ 송풍구 바람길 [16, 48] (앞쪽 z 28~40 은 낭떠러지)
func _zone_b() -> void:
	var wind_plaza := Rect2(17, 11, 30.2, 17)
	var landing := Rect2(17, -38, 8.5, 11)
	var cells := maze(Rect2(16.8, -40, 30.4, 68), [wind_plaza, landing], 2002)
	add_checkpoint(45, 21)
	refs["cp_b"] = Vector3(45, 0, 21)

	# 송풍구가 달린 벽: 바람길 뒤쪽을 막아 바람길을 꼭 지나가게 한다
	_wall_z(10.2, 26.5, 47.2)
	var phases := [0.0, 1.8, 3.4]
	var xs := [41.0, 34.0, 28.5]
	for i in 3:
		var x: float = xs[i]
		_vent(x, 10.9)
		var w := add_wind(Vector3(x, 0.8, 19.5), Vector3(5.5, 1.6, 17), Vector3(0, 0, 4.2), 5.0, 2.6)
		w._t = phases[i]
		add_temp_zone(Vector3(x, 0.8, 15), Vector3(5.5, 1.6, 8), -5.0, Color(0.6, 0.85, 1.0, 0.08))
	refs["wind_1"] = Vector3(41, 0, 19.5)
	# 낭떠러지 가장자리의 버팀목 (바람을 버틸 수 있는 곳)
	Food.soda_can(self, 44.5, 26.6, Color(0.85, 0.2, 0.2))
	Food.apple_can(self, 37.5, 26.4, 0.8, 1.6)
	Food.soda_can(self, 31.2, 26.6, Color(0.2, 0.5, 0.85))
	Food.yogurt(self, 25.5, 26.5)
	# 길을 막은 얇은 얼음 벽
	add_breakable(26, 19, Vector3(0.4, 2.6, 17.0), Color(0.8, 0.92, 1.0, 0.55), 2)
	cheese_line(Vector3(44, 0, 13), Vector3(28, 0, 13), 5)
	add_hint(Vector3(46, 0.5, 21), Vector3(2.5, 1, 14), "송풍구 바람이 앞쪽 낭떠러지로 밀어낸다! 바람이 멎을 때 움직이고, 캔 뒤에서 버티자.")
	add_hint(Vector3(28, 0.5, 19), Vector3(2.5, 1, 16), "얼음 벽이다. 꼬리치기로 깨자!")
	add_warm_spot(21, 18)

	# 다음 구역으로 가는 얼음 문 (안쪽 구석)
	add_breakable(16, -33, Vector3(1.0, 2.8, 6.0), Color(0.8, 0.92, 1.0, 0.55), 2)
	add_checkpoint(21, -33)
	refs["cp_b2"] = Vector3(21, 0, -33)
	add_hint(Vector3(20, 0.5, -33), Vector3(5, 1, 8), "얼음으로 막힌 문! 꼬리치기로 깨자.")
	maze_cheese(cells, 8, 63)
	maze_molds(cells, 4, 64)


# C ─ 두 스위치 문 [-12, 16]
func _zone_c() -> void:
	var landing := Rect2(7, -38.5, 8.6, 11)
	var plaza := Rect2(-11, 15, 24.5, 24.5)
	var cells := maze(Rect2(-11.2, -40, 27, 80), [landing, plaza], 2003)
	add_checkpoint(11, -33)
	refs["cp_c"] = Vector3(11, 0, -33)
	add_warm_spot(11, -38)

	# 냉기 구석의 참치캔
	_vent(8, 15.4)
	add_temp_zone(Vector3(8, 0.8, 18), Vector3(6, 1.6, 6), -8.0, Color(0.6, 0.85, 1.0, 0.1))
	refs["can_c"] = Food.push_can(self, Vector3(8, 0, 17.5))
	var p1 := add_plate(-2, 22)

	# 랩으로 둘러싼 우리 안의 토마토
	var pen := Color(0.92, 0.96, 1.0, 0.35)
	block(8.3, 31.15, 3.6, 0.3, 2.0, pen)
	block(8.3, 34.85, 3.6, 0.3, 2.0, pen)
	block(10.0, 33.0, 0.3, 3.4, 2.0, pen)
	add_breakable(6.6, 33.0, Vector3(0.3, 2.0, 3.4), Color(0.92, 0.96, 1.0, 0.45), 2)
	Food.jam_jar(self, 8.5, 36.4, 0.7, 1.6)
	Food.bottle(self, 11.4, 33, 0.7, 2.6, Color(0.3, 0.6, 0.25))
	refs["tomato_c"] = Food.push_tomato(self, Vector3(8.4, 0, 32.8))
	var p2 := add_plate(-6, 34)

	var door := add_gate_door(-12, 30, 34, Color(0.9, 0.4, 0.45), 2)
	p1.toggled.connect(door.on_input)
	p2.toggled.connect(door.on_input)
	refs["door_c"] = door
	refs["plate_c1"] = p1
	refs["plate_c2"] = p2

	add_mold(Vector3(4, 0, 26), Vector3(-4, 0, 26))
	add_mold(Vector3(-8, 0, 18), Vector3(-8, 0, 28))
	Food.broccoli(self, -9, 38)
	Food.carrot(self, Vector3(0, 0, 38.5), 2.4, 0.1)
	add_hint(Vector3(-9, 0.5, 32), Vector3(3, 1, 8), "스위치 두 개를 모두 눌러야 문이 열린다. 참치캔과… 랩 속의 토마토!")
	add_hint(Vector3(8, 0.5, 18), Vector3(5, 1, 5), "송풍구 앞은 엄청 춥다! 참치캔(밀기)을 빨리 밀어내자.")
	add_cheese(Vector3(7.4, 0, 34))
	maze_cheese(cells, 9, 65)
	maze_molds(cells, 4, 66)


# D ─ 서랍 발판 [-34, -12] (선반이 없는 넓은 틈)
func _zone_d() -> void:
	add_checkpoint(-15, 32)
	refs["cp_d"] = Vector3(-15, 0, 32)
	add_warm_spot(-15, 37)
	Food.soda_can(self, -16, 22, Color(0.95, 0.7, 0.2))
	Food.tofu(self, -15, 15, Vector3(2.0, 1.2, 1.6))
	# 가운데 섬: 아래층에서 솟은 두부 상자 기둥
	block(-26, 32, 3.0, 3.0, 4.2, Color(0.97, 0.96, 0.9), -4.2)
	record_map(Rect2(-27.5, 30.5, 3, 3), 0.0)
	var lid_c := Color(0.35, 0.6, 0.9, 0.92)
	add_platform(Vector3(3.0, 0.3, 3.0), lid_c, Vector3(-20, -0.15, 32), Vector3(-23, -0.15, 32), 5.0, 0.0)
	add_platform(Vector3(3.0, 0.3, 3.0), lid_c, Vector3(-29, -0.15, 32), Vector3(-32.5, -0.15, 32), 5.0, 0.5)
	add_cheese(Vector3(-26, 0, 32))
	add_hint(Vector3(-17, 0.5, 32), Vector3(2, 1, 10), "움직이는 반찬통 뚜껑 발판! 타이밍을 맞춰 건너자.")


# E ─ 잼 미로와 얼음 뚜껑 [-70, -34]
func _zone_e() -> void:
	var landing := Rect2(-44, 25, 10, 14)
	var door_plaza := Rect2(-53.2, -13, 10, 16)
	var cells1 := maze(Rect2(-53.2, -40, 19.2, 80), [landing, door_plaza], 2004)
	add_checkpoint(-37, 32)
	refs["cp_e"] = Vector3(-37, 0, 32)
	add_warm_spot(-38, 37)
	scatter(cells1, 8, 67, func(c: Vector3) -> void: add_jam_puddle(c.x, c.z, 1.3))

	var door := add_gate_door(-54, -6, 0, Color(0.95, 0.75, 0.3), 1)
	var plate := add_plate(-50, -10)
	plate.toggled.connect(door.on_input)
	refs["door_e"] = door
	refs["plate_e"] = plate
	refs["cheese_e"] = Food.push_cheese(self, Vector3(-46, 0, 0))
	add_jam_puddle(-47, -6, 1.5)
	add_hint(Vector3(-48, 0.5, -5), Vector3(8, 1, 14), "치즈 블록(밀기)을 스위치까지! 잼 웅덩이에 빠지지 않게 조심.")
	maze_cheese(cells1, 7, 68)
	maze_molds(cells1, 3, 69)

	var e2_landing := Rect2(-62, -12, 7.5, 16)
	var exit_plaza := Rect2(-70, -40, 11, 10)
	var cells2 := maze(Rect2(-70, -40, 15.2, 80), [e2_landing, exit_plaza], 2005)
	add_checkpoint(-58, -3)
	refs["cp_e2"] = Vector3(-58, 0, -3)
	# 출구를 덮은 얼음 뚜껑
	add_breakable(-68.5, -38.5, Vector3(3.2, 0.25, 3.2), Color(0.8, 0.92, 1.0, 0.6), 3)
	add_cheese(Vector3(-64, 0, -36))
	add_hint(Vector3(-66, 0.5, -36), Vector3(6, 1, 6), "얼음 뚜껑 아래에 틈이 있다! 꼬리치기로 깨고 뛰어들자.")
	add_warm_spot(-62, -32)
	maze_cheese(cells2, 6, 70)
	maze_molds(cells2, 3, 71)
