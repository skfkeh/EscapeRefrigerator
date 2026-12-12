extends RigidBody3D
class_name Pushable
## 생쥐가 몸으로 밀 수 있는 물체. kind: "box" | "cyl" | "ball"
## box/cyl 은 회전을 잠가 미끄러지고, ball(토마토 등)은 굴러간다.

var size := Vector3.ONE
var color := Color.WHITE
var kind := "box"
var heavy := false
var custom_visual := false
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


func _physics_process(_delta: float) -> void:
	var h := Vector2(linear_velocity.x, linear_velocity.z)
	if h.length() > MAX_SPEED:
		h = h.normalized() * MAX_SPEED
		linear_velocity = Vector3(h.x, linear_velocity.y, h.y)
	if global_position.y < -6.0:
		# 아래로 떨어진 퍼즐 물체는 처음 자리로 되돌린다
		global_position = get_meta("home", Vector3(0, 2, 0))
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
