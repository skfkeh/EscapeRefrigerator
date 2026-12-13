extends LevelBase
## 10층 · 냉장실 — 유리 선반 꼭대기 (왼쪽 → 오른쪽으로 진행, 선반 140 × 80)
## 구역 사이는 높은 반찬통 벽으로 막혀 있고, 그 사이를 음식 더미 미로가 채운다.
##  A 착지·버터 계단   : 미로 속 버터를 들고 와서 낮은 반찬통 벽의 발판으로
##  B 달걀 받침 문     : 미로 곳곳의 달걀 두 개를 들어다 달걀 받침에 → 문이 열린다
##  C 갈라진 유리      : 치즈 블록 + 토마토(무거워서 밀기만)로 스위치 두 개 → 뒤집개 다리
##  D 회전 접시        : 잼 웅덩이 미로를 지나 회전 접시 발판에서 타이밍 점프
##  E 출구 계단        : 크래커 상자(밀기) + 버터(들기)로 계단을 쌓아 구석 틈으로

const PIT := Rect2(-4, -40, 5, 80)
const EXIT := Rect2(66.5, -40, 3.5, 1.6)


func _init() -> void:
	floor_number = 10
	title = "유리 선반 꼭대기"
	intro_text = "천장 틈으로 떨어졌다… 여긴 냉장고 안이야! 음식 더미 미로를 지나 선반 오른쪽 안쪽 구석의 틈을 찾자."
	spawn_point = Vector3(-64, 8, 30)
	cold_rate = 0.4


func _ready() -> void:
	var holes: Array[Rect2] = [PIT, EXIT]
	build_shell(holes)
	add_exit(EXIT)
	# 구역 경계 벽 (문 위치가 지그재그라 미로를 가로질러야 한다)
	barrier(-48, [[-34.0, -26.0]])
	barrier(-20, [[26.0, 32.0]])
	barrier(35, [[22.0, 34.0]])
	_zone_a()
	_zone_b()
	_zone_c()
	_zone_d()
	_zone_e()


# A ─ 착지·버터 계단 [-70, -48]
func _zone_a() -> void:
	var spawn_plaza := Rect2(-69, 22, 12, 16)
	var butter_plaza := Rect2(-64, -8, 7, 7)
	var gate_plaza := Rect2(-57, -37, 8.5, 14)
	var cells := maze(Rect2(-70, -40, 21, 80), [spawn_plaza, butter_plaza, gate_plaza], 1001)

	block(-64, 30, 1.6, 0.3, 0.05, Color(0.1, 0.08, 0.1), H - 0.03, false)  # 천장 틈
	add_warm_spot(-63, 26)
	Food.lettuce(self, -67.5, 36.5, 1.1)
	Food.egg_carton(self, -60, 36.5, 3, 2)
	add_cheese(Vector3(-60, 1.1, 36.5))
	cheese_line(Vector3(-64, 0, 27), Vector3(-59, 0, 23), 3)
	add_hint(Vector3(-63, 0.5, 30), Vector3(10, 1, 14), "음식 더미가 미로처럼 쌓여 있다! 오른쪽 안쪽(미니맵 위쪽)으로 길을 찾아 보자.")

	# 버터: 미로 한가운데 작은 빈터
	var butter := Food.push_butter(self, Vector3(-60.5, 0, -4.5))
	refs["butter_a"] = butter
	add_hint(Vector3(-60.5, 0.5, -4.5), Vector3(6, 1, 6), "버터다! 가벼워서 E(Y)로 들 수 있다. 쓸모가 있을 것 같은데…")
	add_cheese(Vector3(-62.5, 0, -6.5))

	# 문 쪽 빈터: 낮은 반찬통 벽 (1.65) — 버터를 내려놓고 발판으로
	add_low_wall(-48, -34, -26)
	add_hint(Vector3(-52, 0.5, -30), Vector3(6, 1, 12), "반찬통 벽이 높다. 미로 속 버터를 들고 와 벽 앞에 내려놓고(E) 밟고 올라가자!")
	add_cheese(Vector3(-48, 1.65, -30))
	add_mold(Vector3(-55, 0, -24.5), Vector3(-51, 0, -24.5))
	refs["gate_a"] = Vector3(-48, 0, -30)

	maze_cheese(cells, 7, 11)
	maze_molds(cells, 3, 12)


# B ─ 달걀 받침 문 [-47, -20]
func _zone_b() -> void:
	var landing := Rect2(-47, -37, 7, 14)
	var egg1 := Rect2(-44, -8, 6, 6)
	var egg2 := Rect2(-35, 8, 6, 6)
	var cups := Rect2(-31, 21, 10.5, 16)
	var cells := maze(Rect2(-47, -40, 26.5, 80), [landing, egg1, egg2, cups], 1002)

	add_checkpoint(-44, -30)
	refs["cp_b"] = Vector3(-44, 0, -30)
	add_warm_spot(-44, -36)
	add_hint(Vector3(-44, 0.5, -30), Vector3(6, 1, 12), "이번엔 문이 닫혀 있다는데… 미로 어딘가에 달걀이 있대!")

	var e1 := Food.push_egg(self, Vector3(-41, 0, -5))
	var e2 := Food.push_egg(self, Vector3(-32, 0, 11))
	refs["egg_1"] = e1
	refs["egg_2"] = e2
	Food.egg_carton(self, -42.6, -7, 1, 2)
	add_breakable(-33.5, 12.5, Vector3(1.4, 1.0, 1.4), Color(0.95, 0.6, 0.3), 1)  # 크래커 상자
	add_cheese(Vector3(-33.5, 0, 12.5))

	# 달걀 받침 두 개 → 문
	var door := add_gate_door(-20, 26, 32, Color(0.95, 0.75, 0.3), 2)
	var c1 := add_egg_cup(-25, 24.5)
	var c2 := add_egg_cup(-25, 33.5)
	c1.toggled.connect(door.on_input)
	c2.toggled.connect(door.on_input)
	refs["door_b"] = door
	refs["cup_1"] = c1
	refs["cup_2"] = c2
	add_hint(Vector3(-25, 0.5, 29), Vector3(8, 1, 14), "달걀 받침이 두 개! 미로 속 달걀을 하나씩 들어다 올려놓자.")
	add_warm_spot(-29, 29)

	maze_cheese(cells, 8, 21)
	maze_molds(cells, 4, 22)


# C ─ 갈라진 유리와 뒤집개 다리 [-19, -4] + [1, 14]
func _zone_c() -> void:
	var landing := Rect2(-19, 22, 9, 16)
	var bridge_plaza := Rect2(-17.5, -38, 13.5, 20)
	var cells := maze(Rect2(-19, -40, 14.6, 80), [landing, bridge_plaza], 1003)
	add_checkpoint(-15, 29)
	refs["cp_c"] = Vector3(-15, 0, 29)

	# 다리: 세워져 있던 나무 뒤집개가 스위치 두 개가 모두 눌리면 쓰러져 다리가 된다
	var bz := -28.0
	var bridge := Mover.new().setup(Vector3(PIT.size.x + 1.0, 0.18, 3.2), Color(0.78, 0.6, 0.4),
		Vector3.ZERO, Vector3(0, 0, -PI / 2), Vector3((PIT.size.x + 1.0) * 0.5, 0.09, 0), 2)
	bridge.position = Vector3(PIT.position.x - 0.3, -0.18, bz)
	bridge.rotation = Vector3(0, 0, PI / 2)
	bridge.duration = 1.2
	add_child(bridge)
	refs["bridge"] = bridge
	bridge.opened.connect(func() -> void:
		get_tree().call_group("hud", "show_hint", "쿵! 뒤집개가 쓰러져 다리가 됐다!"))

	var p1 := add_plate(-10, -34)
	var p2 := add_plate(-10, -22)
	p1.toggled.connect(bridge.on_input)
	p2.toggled.connect(bridge.on_input)
	refs["plate_c1"] = p1
	refs["plate_c2"] = p2
	refs["cheese_c"] = Food.push_cheese(self, Vector3(-14, 0, -30))
	Food.butter_dish(self, -14, -21.5, Vector3(2.4, 1.0, 2.4))
	refs["tomato_c"] = Food.push_tomato(self, Vector3(-14, 1.0, -21.5))
	Food.grapes(self, Vector3(-16.5, 0, -37))
	add_warm_spot(-16, -36)
	add_hint(Vector3(-6.5, 0.5, -28), Vector3(3, 1, 20), "유리가 갈라졌다! 너무 넓어서 못 뛰어넘겠어… 저 스위치 두 개는 뭘까?")
	add_hint(Vector3(-11, 0.5, -28), Vector3(4, 1, 14), "치즈 블록과 토마토는 너무 무거워서 못 든다. 몸으로 밀어 스위치에 올리자!")
	maze_cheese(cells, 5, 31)
	maze_molds(cells, 2, 32)


# D ─ 회전 접시 [1, 34]
func _zone_d() -> void:
	var landing := Rect2(1.2, -37, 7, 16)
	var tt_plaza := Rect2(20.5, 17, 13.8, 22)
	var cells := maze(Rect2(1.2, -40, 33, 80), [landing, tt_plaza], 1004)
	add_checkpoint(4, -29)
	refs["cp_d"] = Vector3(4, 0, -29)
	add_warm_spot(4, -36)

	# 미로 곳곳의 잼 웅덩이
	scatter(cells, 9, 41, func(c: Vector3) -> void: add_jam_puddle(c.x, c.z, 1.3))
	add_hint(Vector3(4.5, 0.5, -24), Vector3(6, 1, 4), "끈적한 잼 웅덩이를 조심! 빠지면 느려지고 점프도 낮아진다.")

	var tt := Turntable.new().setup(5.0, 0.45)
	tt.position = Vector3(28.5, 0, 28)
	add_child(tt)
	tt.add_block(Vector3(4.2, 0, 0), Vector3(1.0, 0.7, 1.0), Color(0.98, 0.85, 0.45))
	tt.add_block(Vector3(-4.2, 0, 0), Vector3(1.0, 0.7, 1.0), Color(0.98, 0.85, 0.45))
	record_map(Rect2(23.5, 23, 10, 10), 0.3)
	refs["turntable"] = tt

	# 높은 두부 상자 벽 (1.65) — 회전 접시 위 발판이 가까이 왔을 때 뛰어오른다
	add_low_wall(34.8 - 0.0, 22, 34, Color(0.95, 0.75, 0.3), 1.6)
	add_cheese(Vector3(35, 1.65, 28))
	add_hint(Vector3(28.5, 1.0, 28), Vector3(9, 1.5, 9), "회전 접시! 노란 발판이 벽 가까이 왔을 때 뛰어오르자.")
	maze_cheese(cells, 9, 42)
	maze_molds(cells, 4, 43)


# E ─ 출구 계단 [36, 70]
func _zone_e() -> void:
	var landing := Rect2(36.5, 20, 8, 16)
	var exit_plaza := Rect2(49, -40, 21, 15)
	var cells := maze(Rect2(36.2, -40, 33.8, 80), [landing, exit_plaza], 1005)
	add_checkpoint(39, 28)
	refs["cp_e"] = Vector3(39, 0, 28)
	add_warm_spot(40, 34)

	# 출구를 둘러싼 높은 반찬통 (2.45)
	Food.tupperware(self, 66, -34.4, Vector3(8.0, 2.3, 1.2), Color(0.35, 0.7, 0.5), Color(0.9, 0.5, 0.35))
	Food.tupperware(self, 61.4, -37.5, Vector3(1.2, 2.3, 5.0), Color(0.35, 0.7, 0.5), Color(0.6, 0.8, 0.45))
	# 계단 재료
	refs["crackers_e"] = Food.push_crackers(self, Vector3(56, 0, -30))
	refs["butter_e"] = Food.push_butter(self, Vector3(52, 0, -36))
	add_warm_spot(52, -28)
	add_mold(Vector3(54, 0, -33), Vector3(60, 0, -28))
	add_cheese(Vector3(66, 2.45, -34.4))
	add_cheese(Vector3(64, 0, -38))
	add_hint(Vector3(58, 0.5, -31), Vector3(6, 1, 5), "반찬통이 너무 높다… 크래커 상자(밀기)와 버터(들기)로 계단을 만들자!")
	add_hint(Vector3(66, 0.5, -37.5), Vector3(7, 1, 5), "구석에 선반과 벽 사이 틈이 있다! 뛰어들자.")
	maze_cheese(cells, 9, 51)
	maze_molds(cells, 4, 52)
