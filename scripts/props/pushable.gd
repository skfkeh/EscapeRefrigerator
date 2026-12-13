extends RigidBody3D
class_name Pushable
## 움직일 수 있는 음식. kind: "box" | "cyl" | "ball" | "egg"
## 무게 등급
##  - carryable (가벼움: 달걀·버터·작은 치즈) — E 로 머리 위에 들고 옮길 수 있다. 밀기도 된다.
##  - 그 밖의 Pushable (중간: 치즈 덩어리·참치캔·요거트·토마토) — 들 수는 없고 몸으로 밀기만.
##  - 큰 통·우유팩·잼 병 같은 고정 소품(StaticBody)은 너무 무거워 꿈쩍도 안 한다.
## box/cyl/egg 는 회전을 잠가 미끄러지고, ball(토마토 등)은 굴러간다.

var size := Vector3.ONE
var color := Color.WHITE
var kind := "box"
var heavy := false
var custom_visual := false
var carryable := false
var carried := false
const MAX_SPEED := 2.6


func setup(p_size: Vector3, p_color: Color, p_mass := 2.0, p_kind := "box", p_heavy := false, p_custom_visual := false) -> Pushable:
	size = p_size
	color = p_color
	mass = p_mass
	kind = p_kind
	heavy = p_heavy
	custom_visual = p_custom_visual
	return self


func _ready() -> void:
	add_to_group("pushable")
	if heavy:
		add_to_group("heavy")
	if carryable:
		add_to_group("carryable")
	if kind == "egg":
		add_to_group("egg")
	var pm := PhysicsMaterial.new()
	if kind == "ball":
		linear_damp = 1.2
		angular_damp = 2.5
		pm.friction = 0.8
	else:
		axis_lock_angular_x = true
		axis_lock_angular_y = true
		axis_lock_angular_z = true
		linear_damp = 4.0
		pm.friction = 0.15
	physics_material_override = pm

	var cs := CollisionShape3D.new()
	var mesh: Mesh
	match kind:
		"cyl":
			var sh := CylinderShape3D.new()
			sh.radius = size.x * 0.5
			sh.height = size.y
			cs.shape = sh
			var cm := CylinderMesh.new()
			cm.top_radius = size.x * 0.5
			cm.bottom_radius = size.x * 0.5
			cm.height = size.y
			mesh = cm
		"egg":
			var sh := CapsuleShape3D.new()
			sh.radius = size.x * 0.5
			sh.height = size.y
			cs.shape = sh
			var em := SphereMesh.new()
			em.radius = size.x * 0.5
			em.height = size.y
			mesh = em
		"ball":
			var sh := SphereShape3D.new()
			sh.radius = size.x * 0.5
			cs.shape = sh
			var sm := SphereMesh.new()
			sm.radius = size.x * 0.5
			sm.height = size.x
			mesh = sm
		_:
			var sh := BoxShape3D.new()
			sh.size = size
			cs.shape = sh
			var bm := BoxMesh.new()
			bm.size = size
			mesh = bm
	add_child(cs)
	if not custom_visual:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.5
		mi.material_override = mat
		add_child(mi)


## 생쥐가 들고 있을 때는 물리를 끄고(충돌 없음) 생쥐가 직접 위치를 옮긴다.
func set_carried(on: bool) -> void:
	carried = on
	if on:
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
		set_meta("layer", collision_layer)
		set_meta("mask", collision_mask)
		collision_layer = 0
		collision_mask = 0
		linear_velocity = Vector3.ZERO
	else:
		collision_layer = get_meta("layer", 1)
		collision_mask = get_meta("mask", 1)
		freeze = false
		linear_velocity = Vector3.ZERO
		sleeping = false


## 바닥에 놓았을 때 몸통 중심까지의 높이
func half_height() -> float:
	return size.x * 0.5 if kind == "ball" else size.y * 0.5


func first_shape() -> Shape3D:
	for c in get_children():
		if c is CollisionShape3D:
			return (c as CollisionShape3D).shape
	return null


func _physics_process(_delta: float) -> void:
	if carried:
		return
	var h := Vector2(linear_velocity.x, linear_velocity.z)
	if h.length() > MAX_SPEED:
		h = h.normalized() * MAX_SPEED
		linear_velocity = Vector3(h.x, linear_velocity.y, h.y)
	if global_position.y < -6.0:
		# 아래로 떨어진 퍼즐 물체는 처음 자리로 되돌린다
		global_position = get_meta("home", Vector3(0, 2, 0))
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
