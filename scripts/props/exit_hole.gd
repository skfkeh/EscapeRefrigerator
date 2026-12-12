extends Area3D
class_name ExitHole
## 아래층으로 내려가는 틈. 플레이어가 빠지면 다음 층으로 이동한다.

var size := Vector3.ONE


func setup(p_size: Vector3) -> ExitHole:
	size = p_size
	return self


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_enter)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, 3.0, size.z)
	mi.mesh = bm
	mi.position.y = -1.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.03, 0.06)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	mi.material_override = m
	add_child(mi)

	# 출구를 알려 주는 은은한 빛줄기
	var beam := CPUParticles3D.new()
	beam.amount = 24
	beam.lifetime = 1.8
	beam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	beam.emission_box_extents = Vector3(size.x * 0.4, 0.05, size.z * 0.4)
	beam.direction = Vector3.UP
	beam.spread = 5.0
	beam.gravity = Vector3.ZERO
	beam.initial_velocity_min = 0.6
	beam.initial_velocity_max = 1.0
	var dot := SphereMesh.new()
	dot.radius = 0.04
	dot.height = 0.08
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.7, 0.9, 1.0)
	dot.material = dm
	beam.mesh = dot
	beam.position.y = 0.6
	add_child(beam)


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer:
		get_tree().call_group("game", "on_floor_exit")
