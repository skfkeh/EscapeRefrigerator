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

	# 아래로 이어지는 어두운 구멍
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, 3.0, size.z)
	mi.mesh = bm
	mi.position.y = -1.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.04, 0.06)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	mi.material_override = m
	add_child(mi)


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer:
		get_tree().call_group("game", "on_floor_exit")
