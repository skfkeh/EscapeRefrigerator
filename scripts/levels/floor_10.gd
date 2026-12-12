extends LevelBase
## 10층 · 냉장실 — 유리 선반 꼭대기 (왼쪽 → 오른쪽으로 진행)
##  A 착지·튜토리얼   : 곰팡이 첫 만남, 버터를 밀어 반찬통 벽 넘기
##  B 우유팩 골목     : 비닐 랩 벽을 꼬리치기로 찢기, 크래커 상자 속 치즈
##  C 갈라진 유리     : 치즈 블록 + 토마토로 스위치 두 개 → 뒤집개 다리
##  D 회전 접시       : 잼 웅덩이를 피해 회전 접시 위 발판에서 타이밍 점프
##  E 출구 계단       : 크래커 상자와 버터로 계단을 쌓아 구석 틈으로


func _init() -> void:
	floor_number = 10
	title = "유리 선반 꼭대기"
	intro_text = "천장 틈으로 떨어졌다… 여긴 냉장고 안이야! 선반 오른쪽 끝 구석의 틈을 찾아 내려가자."
	spawn_point = Vector3(-64, 8, 3)
	cold_rate = 0.4


func _ready() -> void:
	var pit := Rect2(-4, -D, 5, D * 2)
	var exit := Rect2(66.5, -D, 3.5, 1.6)
	var holes: Array[Rect2] = [pit, exit]
	build_shell(holes)
	add_exit(exit)
	_zone_a()
	_zone_b()
	_zone_c(pit)
	_zone_d()
	_zone_e()


# A ─ 착지·튜토리얼 [-70, -46]
func _zone_a() -> void:
	block(-64, 3, 1.6, 0.3, 0.05, Color(0.1, 0.08, 0.1), H - 0.03, false)  # 천장 틈
	Food.lettuce(self, -66, -8.5, 1.3)
	Food.lettuce(self, -61.5, -10, 1.0)
	Food.jam_jar(self, -58, -5, 1.4, 2.8)
	Food.tomato(self, Vector3(-67, 0, 8.5), 1.3)
	Food.tomato(self, Vector3(-64.2, 0, 10), 1.0)
	Food.egg_carton(self, -60, 7.5, 3, 2)
	Food.grapes(self, Vector3(-55, 0, 10.5))
	add_warm_spot(-63, -2.5)
	cheese_line(Vector3(-62, 0, 2), Vector3(-55, 0, 2), 5)
	add_cheese(Vector3(-60, 1.1, 7.5))

	add_mold(Vector3(-52, 0, -1), Vector3(-52, 0, 6))
	add_hint(Vector3(-55, 0.5, 2), Vector3(3, 1, 10), "곰팡이다! 닿으면 아파. 클릭(B)으로 꼬리치기 공격!")

	# 반찬통 벽 (높이 1.65) — 버터를 붙여 발판으로
	for z in [-8.0, 0.0, 8.0]:
		Food.tupperware(self, -48, z, Vector3(2.4, 1.5, 8.0), Color(0.3, 0.55, 0.85), Color(0.9, 0.55, 0.4))
	Food.push_butter(self, Vector3(-54, 0, -7))
	add_hint(Vector3(-51, 0.5, -6), Vector3(4, 1, 6), "반찬통이 높다. 노란 버터를 밀어 벽에 붙이고 발판으로 쓰자!")
	add_cheese(Vector3(-48, 1.65, -8))
	add_checkpoint(-44, 0)


# B ─ 우유팩 골목 [-46, -18]
func _zone_b() -> void:
	Food.milk_carton(self, -40, -8.5)
	Food.apple_can(self, -38, 6)
	Food.yogurt(self, -36, 9.5)
	Food.yogurt(self, -34.5, 10.8, 0.6, 1.0, Color(0.6, 0.75, 0.95))
	Food.sausage(self, Vector3(-42, 0, 4), 2.2, 0.32, 0.6)
	add_mold(Vector3(-42, 0, -2), Vector3(-35, 0, -2))

	# 랩 벽: 높은 반찬통 사이를 비닐 랩이 막고 있다
	Food.tupperware(self, -30, -8, Vector3(2.4, 2.5, 8.0), Color(0.85, 0.35, 0.4), Color(0.55, 0.75, 0.4))
	Food.tupperware(self, -30, 6, Vector3(2.4, 2.5, 12.0), Color(0.85, 0.35, 0.4), Color(0.95, 0.8, 0.45))
	add_breakable(-30, -2, Vector3(0.3, 2.6, 4.0))
	Food.bottle(self, -32.6, 3.5, 0.9, 3.0, Color(1.0, 0.6, 0.15, 0.85))
	Food.bottle(self, -32.6, 8.5, 0.8, 2.8, Color(0.85, 0.12, 0.1))
	Food.soda_can(self, -32.4, -6, Color(0.2, 0.6, 0.35))
	add_hint(Vector3(-33, 0.5, -2), Vector3(3, 1, 5), "비닐 랩이 길을 막고 있다. 꼬리치기로 찢어 보자!")

	add_mold(Vector3(-26, 0, -6), Vector3(-22, 0, 4))
	add_warm_spot(-24, -9)
	# 크래커 상자를 부수면 치즈가 나온다
	add_breakable(-21, 8, Vector3(1.4, 1.0, 1.4), Color(0.95, 0.6, 0.3), 1)
	add_cheese(Vector3(-21, 0, 8))
	Food.egg_carton(self, -25, 9.5, 2, 2)
	add_cheese(Vector3(-25, 1.1, 9.5))
	add_checkpoint(-18, -3)


# C ─ 갈라진 유리와 뒤집개 다리 [-18, 14]
func _zone_c(pit: Rect2) -> void:
	# 다리: 세워져 있던 나무 뒤집개가 스위치 두 개가 모두 눌리면 쓰러져 다리가 된다
	var bridge := Mover.new().setup(Vector3(pit.size.x + 1.0, 0.18, 3.2), Color(0.78, 0.6, 0.4),
		Vector3.ZERO, Vector3(0, 0, -PI / 2), Vector3((pit.size.x + 1.0) * 0.5, 0.09, 0), 2)
	bridge.position = Vector3(pit.position.x - 0.3, -0.18, 0)
	bridge.rotation = Vector3(0, 0, PI / 2)
	bridge.duration = 1.2
	add_child(bridge)
	bridge.opened.connect(func() -> void:
		get_tree().call_group("hud", "show_hint", "쿵! 뒤집개가 쓰러져 다리가 됐다!"))

	var p1 := add_plate(-10, -6)
	var p2 := add_plate(-10, 6)
	p1.toggled.connect(bridge.on_input)
	p2.toggled.connect(bridge.on_input)

	# 스위치 1용: 무거운 치즈 블록
	Food.push_cheese(self, Vector3(-14, 0, -2))
	# 스위치 2용: 버터 접시 위의 토마토 (밀어서 떨어뜨린 뒤 굴린다)
	Food.butter_dish(self, -14, 9, Vector3(2.4, 1.0, 2.4))
	Food.push_tomato(self, Vector3(-14, 1.0, 9))
	Food.egg_carton(self, -16.6, 9, 1, 2)

	Food.broccoli(self, -8, -10)
	Food.grapes(self, Vector3(-12, 0, -10.5))
	Food.sausage(self, Vector3(-7, 0, 10), 2.0, 0.3, -0.3)
	add_warm_spot(-15, -9)
	add_hint(Vector3(-6.5, 0.5, 0), Vector3(3, 1, 24), "유리가 갈라졌다! 너무 넓어서 못 뛰어넘겠어… 저 스위치 두 개는 뭘까?")
	add_hint(Vector3(-10, 0.5, 0), Vector3(3, 1, 16), "스위치는 무거운 걸 올려야 눌린다. 치즈 블록과 토마토!")

	add_checkpoint(4, -3)
	add_mold(Vector3(8, 0, -6), Vector3(8, 0, 6))
	Food.apple_can(self, 10, -9.5)
	cheese_line(Vector3(4, 0, 4), Vector3(12, 0, 4), 4)


# D ─ 회전 접시 [14, 42]
func _zone_d() -> void:
	Food.jam_jar(self, 17, -9, 1.3, 2.6, Color(0.55, 0.05, 0.25))
	add_jam_puddle(19.5, -6.5, 1.8)
	add_jam_puddle(21, 4, 1.6)
	add_jam_puddle(25, -8.5, 1.3)
	add_jam_puddle(24, 9, 1.4)
	add_mold(Vector3(19, 0, -3), Vector3(23, 0, 7))
	add_hint(Vector3(19, 0.5, 0), Vector3(3, 1, 20), "끈적한 잼 웅덩이! 빠지면 느려지고 점프도 낮아진다.")

	var tt := Turntable.new().setup(5.0, 0.45)
	tt.position = Vector3(28.5, 0, 0)
	add_child(tt)
	tt.add_block(Vector3(4.2, 0, 0), Vector3(1.0, 0.7, 1.0), Color(0.98, 0.85, 0.45))
	tt.add_block(Vector3(-4.2, 0, 0), Vector3(1.0, 0.7, 1.0), Color(0.98, 0.85, 0.45))
	record_map(Rect2(23.5, -5, 10, 10), 0.3)

	# 높은 두부 상자 벽 (1.65) — 회전 접시 위 발판이 가까이 왔을 때 뛰어오른다
	for z in [-8.0, 0.0, 8.0]:
		Food.tupperware(self, 34.8, z, Vector3(1.6, 1.5, 8.0), Color(0.95, 0.75, 0.3), Color(0.97, 0.96, 0.9))
	add_cheese(Vector3(34.8, 1.65, 0))
	add_hint(Vector3(28.5, 1.0, 0), Vector3(9, 1.5, 9), "회전 접시! 노란 발판이 벽 가까이 왔을 때 뛰어오르자.")

	add_checkpoint(38, 9)
	add_mold(Vector3(39, 0, -7), Vector3(41, 0, 4))
	Food.carrot(self, Vector3(39, 0, -10), 2.6, 0.2)


# E ─ 출구 계단 [42, 70]
func _zone_e() -> void:
	Food.apple_can(self, 46, -9.5, 1.1, 2.2)
	Food.soda_can(self, 48.5, -10.5, Color(0.85, 0.15, 0.2))
	Food.soda_can(self, 49.8, -10.2, Color(0.2, 0.45, 0.85))
	Food.yogurt(self, 52, 10)
	Food.sausage(self, Vector3(57, 0, 10.5), 2.4, 0.32, 0.2)
	Food.lettuce(self, 67, 9, 1.2)
	add_warm_spot(58, 7)

	# 출구를 둘러싼 높은 반찬통 (2.45)
	Food.tupperware(self, 66, -6.4, Vector3(8.0, 2.3, 1.2), Color(0.35, 0.7, 0.5), Color(0.9, 0.5, 0.35))
	Food.tupperware(self, 61.4, -9.5, Vector3(1.2, 2.3, 5.0), Color(0.35, 0.7, 0.5), Color(0.6, 0.8, 0.45))
	# 계단 재료
	Food.push_crackers(self, Vector3(55, 0, -1))
	Food.push_butter(self, Vector3(51, 0, 4))
	add_mold(Vector3(54, 0, 4), Vector3(60, 0, 0))
	add_mold(Vector3(62, 0, -3), Vector3(68, 0, -3))
	add_cheese(Vector3(66, 2.45, -6.4))
	add_cheese(Vector3(64, 0, -10))
	add_hint(Vector3(60, 0.5, -3), Vector3(6, 1, 3), "반찬통이 너무 높다… 크래커 상자와 버터로 계단을 만들자!")
	add_hint(Vector3(66, 0.5, -9.5), Vector3(7, 1, 5), "구석에 선반과 벽 사이 틈이 있다! 뛰어들자.")
