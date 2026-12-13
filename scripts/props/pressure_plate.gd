extends Area3D
class_name PressurePlate
## 무거운 물체(heavy 그룹)가 올라가면 켜지는 누름 스위치. 생쥐는 너무 가벼워서 안 눌린다.

signal toggled(on: bool)

var radius := 0.7
## 이 그룹의 물체만 스위치를 누른다. "egg" 면 달걀 받침(에그컵) 모양이 된다.
var accept := "heavy"
var _count := 0
var _cap: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = 0.5
	cs.shape = sh
	cs.position.y = 0.25
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	if accept == "egg":
		_build_cup()
		return

	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = radius + 0.1
	bm.bottom_radius = radius + 0.15
	bm.height = 0.05
	base.mesh = bm
	base.position.y = 0.025
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.3, 0.32, 0.36)
	base.material_override = bmat
	add_child(base)

	_cap = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.08
	_cap.mesh = cm
	_cap.position.y = 0.09
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.9, 0.25, 0.25)
	_mat.emission_enabled = true
	_mat.emission = Color(0.9, 0.2, 0.2)
	_mat.emission_energy_multiplier = 0.3
	_cap.material_override = _mat
	add_child(_cap)


func is_on() -> bool:
	return _count > 0


func _on_enter(body: Node3D) -> void:
	if body.is_in_group(accept):
		if accept == "egg" and body is Pushable:
			_seat_egg.call_deferred(body)
		_count += 1
		if _count == 1:
			_set_visual(true)
			toggled.emit(true)


func _on_exit(body: Node3D) -> void:
	if body.is_in_group(accept):
		_count = maxi(0, _count - 1)
		if _count == 0:
			_set_visual(false)
			toggled.emit(false)


## 달걀이 받침에 쏙 들어가 고정된다 (다시 들 수 없음)
func _seat_egg(egg: Pushable) -> void:
	if not is_instance_valid(egg):
		return
	egg.carryable = false
	egg.remove_from_group("carryable")
	egg.remove_from_group("pushable")
	egg.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	egg.freeze = true
	egg.global_position = global_position + Vector3(0, egg.half_height() + 0.12, 0)
	egg.global_rotation = Vector3.ZERO


## 달걀 받침: 낮은 링 모양 컵 + 가운데 불빛
func _build_cup() -> void:
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = radius
	bm.bottom_radius = radius * 0.7
	bm.height = 0.22
	base.mesh = bm
	base.position.y = 0.11
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.96, 0.62, 0.3)
	bmat.roughness = 0.35
	base.material_override = bmat
	add_child(base)
	_cap = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.55
	cm.bottom_radius = radius * 0.55
	cm.height = 0.04
	_cap.mesh = cm
	_cap.position.y = 0.21
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.9, 0.25, 0.25)
	_mat.emission_enabled = true
	_mat.emission = Color(0.9, 0.2, 0.2)
	_mat.emission_energy_multiplier = 0.5
	_cap.material_override = _mat
	add_child(_cap)


func _set_visual(on: bool) -> void:
	if accept == "egg":
		var c2 := Color(0.3, 0.85, 0.4) if on else Color(0.9, 0.25, 0.25)
		_mat.albedo_color = c2
		_mat.emission = c2
		return
	_cap.position.y = 0.06 if on else 0.09
	var c := Color(0.3, 0.85, 0.4) if on else Color(0.9, 0.25, 0.25)
	_mat.albedo_color = c
	_mat.emission = c
