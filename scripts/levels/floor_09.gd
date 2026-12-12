extends LevelBase
## 9층 · 냉장실 — 송풍구 앞 선반
## 목표: 냉기가 뿜어지는 송풍구 앞의 무거운 참치캔을 누름 스위치까지 밀어 뚜껑을 열고 틈으로 내려간다.


func _init() -> void:
	floor_number = 9
	title = "송풍구 앞 선반"
	intro_text = "차가운 바람이 분다… 송풍구 앞에 오래 있으면 얼어붙겠어!"
	spawn_point = Vector3(6.0, 5.0, -4.4)
	cold_rate = 0.6


func _ready() -> void:
	var hole := Rect2(-6.6, 3.0, 1.4, 1.4)
	build_shell(hole)
	add_exit(hole)

	# 출구를 막고 있는 플라스틱 뚜껑 (스위치를 누르면 옆으로 밀려난다)
	var lid := SlidingLid.new().setup(Vector3(1.7, 0.12, 1.7), Color(0.55, 0.7, 0.95), Vector3(1.8, 0, 0))
	lid.position = Vector3(-5.9, 0.06, 3.7)
	add_child(lid)
	label("막힌 틈", Vector3(-5.9, 0.6, 4.7), 0.0, 40)

	# 안쪽 벽 가운데의 냉기 송풍구
	block(0, -D + 0.08, 3.6, 0.16, 1.6, Color(0.55, 0.6, 0.68), 1.4, false)
	for i in 5:
		block(0, -D + 0.18, 3.3, 0.06, 0.08, Color(0.25, 0.28, 0.32), 1.6 + i * 0.28, false)
	label("송풍구", Vector3(0, 3.3, -D + 0.1), 0.0, 48)
	add_temp_zone(Vector3(0, 0.9, -3.0), Vector3(4.6, 1.8, 4.0), -9.0, Color(0.55, 0.8, 1.0, 0.12))
	var wind := CPUParticles3D.new()
	wind.position = Vector3(0, 1.8, -D + 0.3)
	wind.amount = 60
	wind.lifetime = 1.6
	wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind.emission_box_extents = Vector3(1.6, 0.6, 0.1)
	wind.direction = Vector3(0, -0.4, 1)
	wind.spread = 12.0
	wind.gravity = Vector3.ZERO
	wind.initial_velocity_min = 2.0
	wind.initial_velocity_max = 3.0
	var flake := SphereMesh.new()
	flake.radius = 0.03
	flake.height = 0.06
	flake.material = mat(Color(0.9, 0.97, 1.0, 0.8), 0.2, 1.0)
	wind.mesh = flake
	add_child(wind)

	# 무거운 참치캔 — 송풍구 바로 앞 (뒤로 돌아 들어가 밀어야 한다)
	add_pushable(Vector3(0, 0, -3.7), Vector3(1.1, 0.7, 1.1), Color(0.78, 0.8, 0.84), 3.0, true, true, "참치")

	# 누름 스위치
	var plate := PressurePlate.new()
	plate.position = Vector3(0, 0, 2.2)
	add_child(plate)
	plate.toggled.connect(lid.set_open)
	plate.toggled.connect(func(on: bool) -> void:
		if on:
			get_tree().call_group("hud", "show_hint", "덜컥! 어딘가에서 뚜껑이 밀려나는 소리가 났다.")
	)

	# 장애물 / 장식
	cylinder(4.6, 2.6, 0.6, 2.2, Color(0.85, 0.12, 0.1))
	cylinder(4.6, 2.6, 0.3, 0.5, Color(0.95, 0.95, 0.95), 2.2)
	label("케첩", Vector3(4.6, 1.2, 3.21), 0.0, 48, Color(1, 1, 1))
	# 브로콜리
	cylinder(-3.0, -0.6, 0.18, 0.7, Color(0.55, 0.75, 0.4))
	for p in [Vector3(-3.0, 1.0, -0.6), Vector3(-3.35, 0.85, -0.4), Vector3(-2.65, 0.85, -0.8), Vector3(-2.8, 0.9, -0.3), Vector3(-3.2, 0.9, -0.9)]:
		sphere(p, 0.35, Color(0.2, 0.5, 0.22))
	# 당근 (누워 있는 원뿔)
	var carrot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.28
	cm.height = 2.2
	carrot.mesh = cm
	carrot.material_override = mat(Color(0.98, 0.55, 0.15))
	carrot.position = Vector3(3.0, 0.28, -1.0)
	carrot.rotation = Vector3(0, 0.4, PI / 2)
	add_child(carrot)

	add_warm_spot(-5.8, -2.0)
	add_cheese(Vector3(4.0, 0, -0.2))
	add_cheese(Vector3(-3.0, 0, 3.0))

	add_hint(Vector3(0, 0.5, -3.7), Vector3(2.4, 1.0, 1.8), "참치캔은 무겁다. 스위치까지 밀자! Shift로 달리면 냉기를 빨리 빠져나갈 수 있다.")
	add_hint(Vector3(0, 0.5, 2.2), Vector3(2.0, 1.0, 2.0), "누름 스위치다. 생쥐는 너무 가벼워서 안 눌린다… 무거운 게 필요해.")
	add_hint(Vector3(-5.6, 0.5, 3.4), Vector3(2.6, 1.0, 2.6), "틈이 플라스틱 뚜껑에 막혀 있다.")
