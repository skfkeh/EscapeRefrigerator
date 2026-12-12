extends AnimatableBody3D
class_name MovingPlatform
## a ↔ b 사이를 계속 오가는 발판 (반찬통 뚜껑, 서랍 등).

var size := Vector3.ONE
var color := Color.WHITE
var a := Vector3.ZERO
var b := Vector3.ZERO
var period := 6.0
var phase := 0.0
var _t := 0.0


func setup(p_size: Vector3, p_color: Color, p_a: Vector3, p_b: Vector3, p_period := 6.0, p_phase := 0.0) -> MovingPlatform:
	size = p_size
	color = p_color
	a = p_a
	b = p_b
	period = p_period
	phase = p_phase
	return self


func _ready() -> void:
	position = a
	_t = phase * period
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.3
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)


func _physics_process(delta: float) -> void:
	_t += delta
	var k := 0.5 - 0.5 * cos(_t / period * TAU)
	position = a.lerp(b, k)
