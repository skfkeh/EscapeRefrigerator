extends Area3D
class_name Cheese
## 먹으면 체온과 기력을 회복하는 치즈 조각.

var amount := 35.0
var _t := 0.0
var _visual: Node3D


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.45
	cs.shape = sh
	cs.position.y = 0.3
	add_child(cs)
	body_entered.connect(_on_enter)

	_visual = Node3D.new()
	_visual.position.y = 0.3
	add_child(_visual)
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.45, 0.3, 0.32)
	pm.left_to_right = 0.0
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.82, 0.25)
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = Color(1.0, 0.75, 0.2)
	m.emission_energy_multiplier = 0.25
	mi.material_override = m
	_visual.add_child(mi)
	var hole_mat := StandardMaterial3D.new()
	hole_mat.albedo_color = Color(0.88, 0.66, 0.15)
	for p in [Vector3(-0.1, -0.05, 0.16), Vector3(0.05, -0.1, 0.16), Vector3(-0.15, 0.05, -0.16)]:
		var h := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.04
		sm.height = 0.08
		h.mesh = sm
		h.material_override = hole_mat
		h.position = p
		h.scale = Vector3(1, 1, 0.3)
		_visual.add_child(h)


func _process(delta: float) -> void:
	_t += delta
	_visual.rotation.y += delta * 1.6
	_visual.position.y = 0.3 + sin(_t * 2.5) * 0.06


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer:
		(body as MousePlayer).eat(amount)
		get_tree().call_group("hud", "show_hint", "치즈 냠냠! 체온과 기력이 회복됐다.")
		queue_free()
