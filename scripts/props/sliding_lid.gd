extends AnimatableBody3D
class_name SlidingLid
## 스위치와 연결된 뚜껑/문. 열리면 open_offset 만큼 미끄러진다.

var size := Vector3.ONE
var color := Color.WHITE
var open_offset := Vector3.ZERO
var _closed_pos := Vector3.ZERO
var _tween: Tween


func setup(p_size: Vector3, p_color: Color, p_open_offset: Vector3) -> SlidingLid:
	size = p_size
	color = p_color
	open_offset = p_open_offset
	return self


func _ready() -> void:
	_closed_pos = position
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.4
	mi.material_override = m
	add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)


func set_open(on: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", _closed_pos + (open_offset if on else Vector3.ZERO), 0.7)
