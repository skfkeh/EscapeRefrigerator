extends RigidBody3D
class_name Pushable
## 생쥐가 몸으로 밀 수 있는 물체 (버터, 참치캔 등). 회전은 잠가서 상자처럼 미끄러진다.

var size := Vector3.ONE
var color := Color.WHITE
var is_cylinder := false
var heavy := false
var label_text := ""
const MAX_SPEED := 2.4


func setup(p_size: Vector3, p_color: Color, p_mass := 2.0, p_cylinder := false, p_heavy := false, p_label := "") -> Pushable:
	size = p_size
	color = p_color
	mass = p_mass
	is_cylinder = p_cylinder
	heavy = p_heavy
	label_text = p_label
	return self


func _ready() -> void:
	add_to_group("pushable")
	if heavy:
		add_to_group("heavy")
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	linear_damp = 4.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.15
	physics_material_override = pm

	var mi := MeshInstance3D.new()
	var cs := CollisionShape3D.new()
	if is_cylinder:
		var cm := CylinderMesh.new()
		cm.top_radius = size.x * 0.5
		cm.bottom_radius = size.x * 0.5
		cm.height = size.y
		mi.mesh = cm
		var sh := CylinderShape3D.new()
		sh.radius = size.x * 0.5
		sh.height = size.y
		cs.shape = sh
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.35 if is_cylinder else 0.6
	mat.metallic = 0.6 if is_cylinder else 0.0
	mi.material_override = mat
	add_child(mi)
	add_child(cs)

	if label_text != "":
		for side in [1.0, -1.0]:
			var l := Label3D.new()
			l.text = label_text
			l.font_size = 48
			l.outline_size = 0
			l.modulate = Color(0.25, 0.18, 0.1)
			l.position = Vector3(0, 0, (size.z * 0.5 + 0.01) * side)
			l.rotation.y = 0.0 if side > 0 else PI
			l.double_sided = false
			add_child(l)


func _physics_process(_delta: float) -> void:
	var h := Vector2(linear_velocity.x, linear_velocity.z)
	if h.length() > MAX_SPEED:
		h = h.normalized() * MAX_SPEED
		linear_velocity = Vector3(h.x, linear_velocity.y, h.y)
