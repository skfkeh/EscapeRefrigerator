extends LevelBase
## 9층 · 냉장실 — 송풍구 앞 선반 (오른쪽 → 왼쪽으로 진행, 10층 출구 바로 아래에서 시작)
##  A 착지·요구르트 문 : 무거운 요구르트를 스위치에 올려 반찬통 문 열기
##  B 송풍구 바람길    : 주기적으로 부는 바람이 앞쪽 낭떠러지로 밀어낸다. 얼음 벽 부수기
##  C 두 스위치 문     : 냉기 속 참치캔 + 랩 우리 속 토마토 → 스위치 두 개
##  D 서랍 발판        : 움직이는 뚜껑 발판으로 넓은 틈 건너기
##  E 잼 길과 얼음 뚜껑 : 잼 웅덩이 사이로 치즈 블록 운반 → 문 → 얼음 뚜껑을 깨고 출구로


func _init() -> void:
	floor_number = 9
	title = "송풍구 앞 선반"
	intro_text = "차가운 바람 소리가 들린다… 이번엔 왼쪽 끝, 문 쪽 구석으로 가야 해!"
	spawn_point = Vector3(67, 8, -10)
	cold_rate = 0.55
	ambient_color = Color(0.86, 0.86, 0.95)


func _ready() -> void:
	var wind_pit := Rect2(16, 4, 30, 8)
	var drawer_pit := Rect2(-34, -D, 16, D * 2)
	var exit := Rect2(-70, 9, 3, 3)
	var holes: Array[Rect2] = [wind_pit, drawer_pit, exit]
	build_shell(holes)
	add_exit(exit)
	_zone_a()
	_zone_b()
	_zone_c()
	_zone_d()
	_zone_e()


func _gate(x: float, color: Color, lid: Color, required: int) -> Mover:
	Food.tupperware(self, x, -7, Vector3(1.6, 2.4, 10.0), lid, color)
	Food.tupperware(self, x, 7, Vector3(1.6, 2.4, 10.0), lid, color)
	var door := Mover.new().setup(Vector3(0.3, 2.5, 4.0), Color(lid.r, lid.g, lid.b, 0.85), Vector3(0, 2.7, 0), Vector3.ZERO, Vector3(0, 1.25, 0), required)
	door.position = Vector3(x, 0, 0)
	add_child(door)
	record_map(Rect2(x - 0.15, -2, 0.3, 4), 2.5)
	door.opened.connect(func() -> void:
		get_tree().call_group("hud", "show_hint", "덜컥! 문이 열렸다."))
	return door


func _vent(x: float) -> void:
	block(x, -D + 0.1, 4.0, 0.2, 1.8, Color(0.6, 0.64, 0.72), 1.8, false)
	for i in 6:
		block(x, -D + 0.22, 3.7, 0.06, 0.08, Color(0.25, 0.28, 0.32), 1.95 + i * 0.27, false)


# A ─ 착지·요구르트 문 [46, 70]
func _zone_a() -> void:
	Food.lettuce(self, 68, 8.5, 1.2)
	Food.apple_can(self, 60, -10)
	Food.egg_carton(self, 64, 3, 3, 2)
	Food.tomato(self, Vector3(66, 0, 10.2), 0.9)
	add_warm_spot(64, -6)
	cheese_line(Vector3(62, 0, -3), Vector3(52, 0, -3), 4)

	var door := _gate(48, Color(0.95, 0.6, 0.45), Color(0.35, 0.6, 0.9), 1)
	var plate := add_plate(54, 7)
	plate.toggled.connect(door.on_input)
	Food.push_yogurt(self, Vector3(60, 0, 3.5))
	add_mold(Vector3(56, 0, -7), Vector3(56, 0, 2))
	add_hint(Vector3(51, 0.5, 0), Vector3(4, 1, 8), "반찬통 문이 닫혀 있다. 스위치에 무거운 요구르트를 올려 보자.")
	add_checkpoint(44, -4)


# B ─ 송풍구 바람길 [16, 46]  (앞쪽 z 4~12 는 낭떠러지)
func _zone_b() -> void:
	var phases := [0.0, 1.8, 3.4]
	var xs := [39.0, 30.0, 21.0]
	for i in 3:
		var x: float = xs[i]
		_vent(x)
		var w := add_wind(Vector3(x, 0.8, -4), Vector3(5.5, 1.6, 16), Vector3(0, 0, 4.2), 5.0, 2.6)
		w._t = phases[i]
		add_temp_zone(Vector3(x, 0.8, -8), Vector3(5.5, 1.6, 8), -5.0, Color(0.6, 0.85, 1.0, 0.08))
	# 낭떠러지 가장자리의 버팀목 (바람을 버틸 수 있는 곳)
	Food.soda_can(self, 41.5, 3.3, Color(0.85, 0.2, 0.2))
	Food.apple_can(self, 33.5, 3.0, 0.8, 1.6)
	Food.soda_can(self, 27.0, 3.3, Color(0.2, 0.5, 0.85))
	Food.yogurt(self, 18.5, 3.2)
	Food.milk_carton(self, 34.5, -10, 0.8)
	Food.tofu(self, 25.5, -10, Vector3(2.0, 1.2, 1.6))
	# 길을 막은 얇은 얼음 벽
	add_breakable(24, -4, Vector3(0.4, 2.6, 16.0), Color(0.8, 0.92, 1.0, 0.55), 2)
	cheese_line(Vector3(43, 0, -9), Vector3(17, 0, -9), 7)
	add_hint(Vector3(44, 0.5, -4), Vector3(3, 1, 16), "송풍구 바람이 앞쪽 낭떠러지로 밀어낸다! 바람이 멎을 때 움직이고, 캔 뒤에서 버티자.")
	add_hint(Vector3(26, 0.5, -4), Vector3(2.5, 1, 16), "얼음 벽이다. 꼬리치기로 깨자!")
	add_warm_spot(14, -8)
	add_checkpoint(12, -3)


# C ─ 두 스위치 문 [-12, 16]
func _zone_c() -> void:
	_vent(3)
	add_temp_zone(Vector3(3, 0.8, -9), Vector3(5, 1.6, 6), -8.0, Color(0.6, 0.85, 1.0, 0.1))
	Food.push_can(self, Vector3(3, 0, -10))
	var p1 := add_plate(0, 6)

	# 랩으로 둘러싼 우리 안의 토마토
	var pen := Color(0.92, 0.96, 1.0, 0.35)
	block(9.3, 5.95, 3.6, 0.3, 2.0, pen)
	block(9.3, 9.65, 3.6, 0.3, 2.0, pen)
	block(11.0, 7.8, 0.3, 3.4, 2.0, pen)
	add_breakable(7.6, 7.8, Vector3(0.3, 2.0, 3.4), Color(0.92, 0.96, 1.0, 0.45), 2)
	Food.jam_jar(self, 9.5, 11.2, 0.7, 1.6)
	Food.bottle(self, 12.4, 8, 0.7, 2.6, Color(0.3, 0.6, 0.25))
	Food.push_tomato(self, Vector3(9.4, 0, 7.6))
	var p2 := add_plate(-6, -6)

	var door := _gate(-12, Color(0.6, 0.8, 0.45), Color(0.9, 0.4, 0.45), 2)
	p1.toggled.connect(door.on_input)
	p2.toggled.connect(door.on_input)

	add_mold(Vector3(6, 0, -3), Vector3(-2, 0, -3))
	add_mold(Vector3(-5, 0, 2), Vector3(-5, 0, 10))
	add_mold(Vector3(12, 0, 0), Vector3(12, 0, -8))
	Food.broccoli(self, -8, -10)
	Food.carrot(self, Vector3(-2, 0, 10.5), 2.4, 0.1)
	Food.grapes(self, Vector3(14, 0, 10.5))
	add_hint(Vector3(-9, 0.5, 0), Vector3(3, 1, 8), "스위치 두 개를 모두 눌러야 문이 열린다. 참치캔과… 랩 속의 토마토!")
	add_hint(Vector3(3, 0.5, -7), Vector3(4, 1, 4), "송풍구 앞은 엄청 춥다! 참치캔을 빨리 밀어내자.")
	add_cheese(Vector3(8.4, 0, 8.8))


# D ─ 서랍 발판 [-34, -18]  (선반이 없는 넓은 틈)
func _zone_d() -> void:
	add_checkpoint(-15, -4)
	add_warm_spot(-15, 4)
	# 가운데 섬: 아래층에서 솟은 두부 상자 기둥
	block(-26, 0, 3.0, 3.0, 4.2, Color(0.97, 0.96, 0.9), -4.2)
	record_map(Rect2(-27.5, -1.5, 3, 3), 0.0)
	var lid_c := Color(0.35, 0.6, 0.9, 0.92)
	add_platform(Vector3(3.0, 0.3, 3.0), lid_c, Vector3(-20, -0.15, 0), Vector3(-23, -0.15, 0), 5.0, 0.0)
	add_platform(Vector3(3.0, 0.3, 3.0), lid_c, Vector3(-29, -0.15, 0), Vector3(-32.5, -0.15, 0), 5.0, 0.5)
	add_cheese(Vector3(-26, 0, 0))
	add_hint(Vector3(-17, 0.5, 0), Vector3(2, 1, 10), "움직이는 반찬통 뚜껑 발판! 타이밍을 맞춰 건너자.")


# E ─ 잼 길과 얼음 뚜껑 [-70, -34]
func _zone_e() -> void:
	add_checkpoint(-37, -2)
	Food.lettuce(self, -66, -8.5, 1.3)
	Food.broccoli(self, -61, -10)
	Food.jam_jar(self, -42, -9, 1.4, 2.8)
	add_jam_puddle(-44, -4.5, 2.0)
	add_jam_puddle(-47, 3, 1.8)
	add_jam_puddle(-41, 7, 1.5)
	add_jam_puddle(-51, -1, 1.4)
	Food.push_cheese(self, Vector3(-40, 0, 1))
	add_mold(Vector3(-46, 0, -8), Vector3(-46, 0, 0))
	add_mold(Vector3(-58, 0, 2), Vector3(-58, 0, 10))
	add_mold(Vector3(-64, 0, -2), Vector3(-60, 0, 6))
	add_warm_spot(-38, 8)

	# 낮은 두부 벽 + 문
	var door := Mover.new().setup(Vector3(0.3, 2.5, 4.0), Color(0.95, 0.75, 0.3, 0.85), Vector3(0, 2.7, 0), Vector3.ZERO, Vector3(0, 1.25, 0), 1)
	door.position = Vector3(-54, 0, 6)
	add_child(door)
	Food.tupperware(self, -54, -3, Vector3(1.6, 2.4, 14.0), Color(0.95, 0.75, 0.3), Color(0.97, 0.96, 0.9))
	Food.tupperware(self, -54, 10, Vector3(1.6, 2.4, 4.0), Color(0.95, 0.75, 0.3), Color(0.97, 0.96, 0.9))
	record_map(Rect2(-54.15, 4, 0.3, 4), 2.5)
	var plate := add_plate(-50, -7)
	plate.toggled.connect(door.on_input)
	door.opened.connect(func() -> void:
		get_tree().call_group("hud", "show_hint", "문이 열렸다! 출구가 가깝다."))
	add_hint(Vector3(-48, 0.5, 0), Vector3(4, 1, 20), "치즈 블록을 스위치까지! 잼 웅덩이에 빠지지 않게 조심.")

	# 출구를 덮은 얼음 뚜껑
	add_breakable(-68.5, 10.5, Vector3(3.2, 0.25, 3.2), Color(0.8, 0.92, 1.0, 0.6), 3)
	add_cheese(Vector3(-64, 0, 10))
	add_hint(Vector3(-66, 0.5, 9), Vector3(6, 1, 5), "얼음 뚜껑 아래에 틈이 있다! 꼬리치기로 깨고 뛰어들자.")
