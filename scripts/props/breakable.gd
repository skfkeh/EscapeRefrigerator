extends StaticBody3D
class_name Breakable
## 꼬리 치기로 부술 수 있는 벽 (비닐 랩, 얇은 얼음, 크래커).

var size := Vector3.ONE
var color := Color(0.9, 0.95, 1.0, 0.4)
var hp := 2
var _mesh: MeshInstance3D
var _shake := 0.0


func setup(p_size: Vector3, p_color: Color, p_hp := 2) -> Breakable:
	size = p_size
	color = p_color
	hp = p_hp
	return self


func _ready() -> void:
	add_to_group("hittable")
	set_meta("hit_radius", maxf(size.x, size.z) * 0.5)
	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	_mesh.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.05
	m.metallic_specular = 1.0
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh.material_override = m
	add_child(_mesh)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)


func take_hit(_from: Vector3) -> void:
	hp -= 1
	_shake = 0.25
	if hp <= 0:
		_shatter()


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake -= delta
		_mesh.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05
	else:
		_mesh.position = Vector3.ZERO


func _shatter() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 40
	p.lifetime = 1.0
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = size * 0.5
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.12, 0.02)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = m
	p.mesh = bm
	p.position = global_position
	get_parent().add_child(p)
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)
	get_tree().call_group("hud", "show_hint", "와장창! 길이 열렸다.", 2.0)
	queue_free()
