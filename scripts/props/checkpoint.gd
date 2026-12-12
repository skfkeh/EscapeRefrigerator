extends Area3D
class_name Checkpoint
## 병뚜껑 위 이쑤시개 깃발. 닿으면 부활 지점이 되고 하트가 가득 찬다.

var _flag_mat: StandardMaterial3D
var _reached := false
var _flag: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.2
	sh.height = 2.0
	cs.shape = sh
	cs.position.y = 1.0
	add_child(cs)
	body_entered.connect(_on_enter)

	# 병뚜껑
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.52
	cm.height = 0.18
	cm.radial_segments = 24
	cap.mesh = cm
	cap.position.y = 0.09
	var capm := StandardMaterial3D.new()
	capm.albedo_color = Color(0.85, 0.2, 0.25)
	capm.metallic = 0.6
	capm.roughness = 0.3
	cap.material_override = capm
	add_child(cap)
	# 이쑤시개
	var stick := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.02
	sm.bottom_radius = 0.025
	sm.height = 1.6
	stick.mesh = sm
	stick.position.y = 0.95
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(0.9, 0.78, 0.55)
	stick.material_override = stm
	add_child(stick)
	# 깃발
	_flag = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.6, 0.38, 0.02)
	_flag.mesh = fm
	_flag.position = Vector3(0.32, 1.52, 0)
	_flag_mat = StandardMaterial3D.new()
	_flag_mat.albedo_color = Color(0.85, 0.85, 0.88)
	_flag.material_override = _flag_mat
	add_child(_flag)


func _process(delta: float) -> void:
	_t += delta
	_flag.rotation.y = sin(_t * 3.0) * 0.15


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer:
		var p := body as MousePlayer
		p.checkpoint = global_position + Vector3(0, 0.3, 0)
		p.heal(MousePlayer.MAX_HP)
		if not _reached:
			_reached = true
			_flag_mat.albedo_color = Color(1.0, 0.8, 0.25)
			_flag_mat.emission_enabled = true
			_flag_mat.emission = Color(1.0, 0.7, 0.2)
			_flag_mat.emission_energy_multiplier = 0.6
			get_tree().call_group("hud", "show_hint", "체크포인트! 하트가 가득 찼다.", 2.5)
