extends Node3D
class_name MouseModel
## 캐릭터 시트를 기준으로 기본 도형만으로 조립한 생쥐 모델.
## 회색 털, 밝은 배, 크고 둥근 분홍 귀, 분홍 코·손·발·꼬리, 큰 검은 눈.
## 모델의 정면은 -Z 방향이다.

const FUR := Color(0.44, 0.46, 0.55)
const FUR_DARK := Color(0.37, 0.39, 0.47)
const BELLY := Color(0.87, 0.86, 0.84)
const PINK := Color(0.96, 0.66, 0.58)
const PINK_IN := Color(0.94, 0.58, 0.53)
const PUPIL := Color(0.08, 0.05, 0.05)

## 0 = 정지, 1 = 전력 질주
var speed_ratio := 0.0
var grounded := true
var shivering := false
var pushing := false

var _t := 0.0
var _blink_timer := 2.5
var _blink_left := 0.0
var _squash := 0.0
var _spin := 0.0

var _root: Node3D
var _head: Node3D
var _ears: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _tail: Array[Node3D] = []


func _ready() -> void:
	_build()


func on_jump() -> void:
	_squash = 1.0


## 꼬리 치기 공격: 한 바퀴 빙글
func spin() -> void:
	_spin = 1.0


# ---------------------------------------------------------------- build

func _mat(c: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _sphere(parent: Node3D, r: float, c: Color, pos: Vector3, scl := Vector3.ONE, rough := 0.85) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	mi.mesh = s
	mi.material_override = _mat(c, rough)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _cylinder(parent: Node3D, r_top: float, r_bottom: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = h
	cm.radial_segments = 20
	mi.mesh = cm
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _build() -> void:
	_root = Node3D.new()
	add_child(_root)

	# 몸통 (서양배 모양) + 밝은 배
	_sphere(_root, 0.30, FUR, Vector3(0, 0.36, 0.02), Vector3(1.0, 1.25, 0.95))
	_sphere(_root, 0.26, BELLY, Vector3(0, 0.33, -0.09), Vector3(0.82, 1.1, 0.8))

	# 엉덩이/허벅지
	for sx in [-1.0, 1.0]:
		_sphere(_root, 0.13, FUR, Vector3(0.15 * sx, 0.14, 0.03), Vector3(1.0, 0.9, 1.2))

	# 발 (분홍)
	for sx in [-1.0, 1.0]:
		var foot := Node3D.new()
		foot.position = Vector3(0.12 * sx, 0.03, -0.07)
		_root.add_child(foot)
		_sphere(foot, 0.07, PINK, Vector3.ZERO, Vector3(0.9, 0.45, 1.6))
		_feet.append(foot)

	# 팔 + 분홍 손 (가슴 앞에 모은 자세)
	for sx in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.14 * sx, 0.52, -0.16)
		_root.add_child(arm)
		_cylinder(arm, 0.035, 0.045, 0.16, FUR, Vector3(0, -0.04, -0.03), Vector3(-0.9, 0, 0.3 * sx))
		_sphere(arm, 0.042, PINK, Vector3(-0.03 * sx, -0.08, -0.1))
		_arms.append(arm)

	# 머리
	_head = Node3D.new()
	_head.position = Vector3(0, 0.78, -0.02)
	_root.add_child(_head)
	_sphere(_head, 0.22, FUR, Vector3.ZERO, Vector3(1.05, 0.95, 1.0))
	_sphere(_head, 0.13, FUR, Vector3(0, -0.04, -0.17), Vector3(0.9, 0.75, 1.1))       # 주둥이
	_sphere(_head, 0.10, BELLY, Vector3(0, -0.09, -0.18), Vector3(0.85, 0.55, 1.0))    # 밝은 턱
	_sphere(_head, 0.045, PINK, Vector3(0, -0.02, -0.31), Vector3(1.15, 0.9, 1.0), 0.35)  # 코

	# 큰 눈
	for sx in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(0.088 * sx, 0.055, -0.185)
		eye.rotation.y = -0.35 * sx
		_head.add_child(eye)
		_sphere(eye, 0.072, Color.WHITE, Vector3.ZERO, Vector3(0.9, 1.15, 0.75), 0.3)
		_sphere(eye, 0.05, PUPIL, Vector3(0.0, -0.008, -0.034), Vector3(0.9, 1.1, 0.6), 0.15)
		var hl := _sphere(eye, 0.015, Color.WHITE, Vector3(0.016 * sx, 0.024, -0.062))
		(hl.material_override as StandardMaterial3D).emission_enabled = true
		(hl.material_override as StandardMaterial3D).emission = Color.WHITE
		_eyes.append(eye)

	# 둥글고 커다란 귀
	for sx in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.13 * sx, 0.13, 0.03)
		pivot.rotation = Vector3(0, -0.3 * sx, 0)
		_head.add_child(pivot)
		_cylinder(pivot, 0.2, 0.2, 0.035, FUR, Vector3(0.13 * sx, 0.14, 0), Vector3(PI / 2, 0, 0))
		_cylinder(pivot, 0.16, 0.16, 0.012, PINK_IN, Vector3(0.13 * sx, 0.14, -0.02), Vector3(PI / 2, 0, 0))
		_ears.append(pivot)

	# 정수리 털 뭉치
	for i in 3:
		var a := (i - 1) * 0.45
		_cylinder(_head, 0.0, 0.035, 0.1, FUR_DARK, Vector3(sin(a) * 0.05, 0.22, 0.02 + i * 0.02), Vector3(-0.3, 0, -a))

	# 수염
	var wmat := _mat(Color(0.96, 0.96, 0.98), 0.4)
	for sx in [-1.0, 1.0]:
		for i in 3:
			var w := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.004, 0.004)
			w.mesh = bm
			w.material_override = wmat
			w.position = Vector3(0.2 * sx, -0.05 + (i - 1) * 0.02, -0.22)
			w.rotation = Vector3(0, 0.25 * sx, (i - 1) * 0.18 * sx)
			_head.add_child(w)

	# 꼬리: 마디를 이어 붙여 사인파로 흔든다
	var parent: Node3D = _root
	var seg_len := 0.075
	for i in 13:
		var seg := Node3D.new()
		seg.position = Vector3(0, 0.12, 0.27) if i == 0 else Vector3(0, 0, seg_len)
		parent.add_child(seg)
		var r := lerpf(0.03, 0.01, i / 12.0)
		_cylinder(seg, r * 0.9, r, seg_len * 1.1, PINK, Vector3(0, 0, seg_len * 0.5), Vector3(PI / 2, 0, 0))
		_tail.append(seg)
		parent = seg


# ---------------------------------------------------------------- animate

func _process(delta: float) -> void:
	_t += delta
	var s := clampf(speed_ratio, 0.0, 1.0)
	var moving := s > 0.05
	var freq := lerpf(6.0, 15.0, s)

	# 몸 출렁임 / 앞으로 기울기
	var bob := 0.0
	if grounded and moving:
		bob = absf(sin(_t * freq)) * 0.05 * (0.6 + s)
	elif grounded:
		bob = sin(_t * 2.2) * 0.008
	_root.position.y = bob
	var lean := -0.4 * s if grounded else -0.12
	if pushing:
		lean = -0.45
	_root.rotation.x = lerpf(_root.rotation.x, lean, 8.0 * delta)
	_root.position.x = sin(_t * 70.0) * 0.01 if shivering else 0.0

	# 꼬리 치기 회전
	if _spin > 0.0:
		_spin = maxf(0.0, _spin - delta * 3.2)
		_root.rotation.y = (1.0 - _spin) * TAU
	else:
		_root.rotation.y = 0.0

	# 점프 시 늘어남
	_squash = move_toward(_squash, 0.0, delta * 3.0)
	var st := 1.0 + 0.18 * _squash
	_root.scale = Vector3(1.0 / sqrt(st), st, 1.0 / sqrt(st))

	# 발 교차
	for i in _feet.size():
		var ph := _t * freq + i * PI
		var foot := _feet[i]
		if grounded and moving:
			foot.position.z = -0.07 + sin(ph) * 0.1 * (0.5 + s)
			foot.position.y = 0.03 + maxf(0.0, cos(ph)) * 0.06
		else:
			foot.position.z = lerpf(foot.position.z, 0.05 if not grounded else -0.07, 10.0 * delta)
			foot.position.y = lerpf(foot.position.y, 0.03, 10.0 * delta)

	# 팔: 밀 때는 앞으로 뻗고, 공중에서는 벌린다
	for i in _arms.size():
		var sx := -1.0 if i == 0 else 1.0
		var target := Vector3.ZERO
		if pushing:
			target = Vector3(-1.1, 0, 0)
		elif not grounded:
			target = Vector3(-0.5, 0, -0.9 * sx)
		elif moving:
			target = Vector3(sin(_t * freq + i * PI) * 0.4, 0, 0)
		_arms[i].rotation = _arms[i].rotation.lerp(target, 10.0 * delta)

	# 귀: 살랑살랑, 달릴 때는 뒤로 젖힘
	for i in _ears.size():
		var sx := -1.0 if i == 0 else 1.0
		_ears[i].rotation.z = sin(_t * 3.0 + i) * 0.05 * sx
		_ears[i].rotation.x = lerpf(_ears[i].rotation.x, 0.45 * s, 6.0 * delta)

	# 머리 끄덕임
	_head.rotation.x = sin(_t * 1.7) * 0.04 + (0.25 * s if grounded else -0.1)

	# 꼬리
	for i in _tail.size():
		var seg := _tail[i]
		seg.rotation.y = sin(_t * (3.0 + 5.0 * s) - i * 0.55) * (0.1 + 0.08 * s)
		seg.rotation.x = -0.11 if not moving else 0.04 * sin(_t * freq - i * 0.4)

	# 눈 깜빡임
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_left = 0.12
		_blink_timer = randf_range(2.0, 5.0)
	var ey := 0.1 if _blink_left > 0.0 else 1.0
	_blink_left -= delta
	for eye in _eyes:
		eye.scale.y = ey
