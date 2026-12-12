extends Area3D
class_name StickyZone
## 쏟아진 잼 웅덩이: 안에서는 느려지고 점프가 낮아진다.

var radius := 1.0


func setup(p_radius: float) -> StickyZone:
	radius = p_radius
	return self


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = 0.6
	cs.shape = sh
	cs.position.y = 0.3
	add_child(cs)
	body_entered.connect(func(b: Node3D) -> void:
		if b is MousePlayer: (b as MousePlayer).sticky_count += 1)
	body_exited.connect(func(b: Node3D) -> void:
		if b is MousePlayer: (b as MousePlayer).sticky_count = maxi(0, (b as MousePlayer).sticky_count - 1))

	# 윤기 나는 잼 웅덩이 (불규칙한 원 몇 개)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.03, 0.09)
	m.roughness = 0.05
	m.metallic_specular = 1.0
	for i in 4:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var r := radius * (1.0 if i == 0 else randf_range(0.35, 0.6))
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = 0.03
		mi.mesh = cm
		mi.material_override = m
		var a := randf() * TAU
		mi.position = Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else radius * 0.7) + Vector3(0, 0.016, 0)
		add_child(mi)
