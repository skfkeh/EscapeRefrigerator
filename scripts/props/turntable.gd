extends AnimatableBody3D
class_name Turntable
## 천천히 도는 회전 접시. 위에 올린 발판 블록도 함께 돈다.

var radius := 4.0
var speed := 0.35   # rad/s
var color := Color(0.95, 0.93, 0.9)


func setup(p_radius: float, p_speed: float) -> Turntable:
	radius = p_radius
	speed = p_speed
	return self


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 0.97
	cm.height = 0.3
	cm.radial_segments = 48
	mi.mesh = cm
	mi.position.y = 0.15
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.2
	mi.material_override = m
	add_child(mi)
	# 접시 테두리 무늬
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.12
	tm.outer_radius = radius
	rim.mesh = tm
	rim.position.y = 0.3
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.35, 0.55, 0.85)
	rim.material_override = rm
	add_child(rim)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = 0.3
	cs.shape = sh
	cs.position.y = 0.15
	add_child(cs)


## 접시 위에 함께 도는 블록을 얹는다 (pos 는 접시 기준 좌표, 바닥 y=0.3).
func add_block(pos: Vector3, sz: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos + Vector3(0, 0.3 + sz.y * 0.5, 0)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	mi.material_override = m
	add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	cs.position = mi.position
	add_child(cs)


func _physics_process(delta: float) -> void:
	rotation.y += speed * delta
