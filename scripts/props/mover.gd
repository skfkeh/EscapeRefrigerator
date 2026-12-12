extends AnimatableBody3D
class_name Mover
## 스위치에 연결되는 움직이는 구조물 (문, 뚜껑, 다리).
## 원점이 회전축이고, 상자 모양은 shape_offset 만큼 떨어져 있다.
## required 개의 입력(누름 스위치)이 모두 켜지면 open_offset / open_rotation 으로 이동한다.

var size := Vector3.ONE
var color := Color.WHITE
var shape_offset := Vector3.ZERO
var open_offset := Vector3.ZERO
var open_rotation := Vector3.ZERO
var required := 1
var duration := 0.8
var alpha := 1.0
var _inputs := 0
var _closed_pos := Vector3.ZERO
var _closed_rot := Vector3.ZERO
var _open := false
var _tween: Tween

signal opened


func setup(p_size: Vector3, p_color: Color, p_open_offset := Vector3.ZERO, p_open_rotation := Vector3.ZERO, p_shape_offset := Vector3.ZERO, p_required := 1) -> Mover:
	size = p_size
	color = p_color
	open_offset = p_open_offset
	open_rotation = p_open_rotation
	shape_offset = p_shape_offset
	required = p_required
	return self


func _ready() -> void:
	_closed_pos = position
	_closed_rot = rotation
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = shape_offset
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.35
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = shape_offset
	add_child(cs)


func on_input(on: bool) -> void:
	_inputs = maxi(0, _inputs + (1 if on else -1))
	set_open(_inputs >= required)


func set_open(on: bool) -> void:
	if on == _open:
		return
	_open = on
	if on:
		opened.emit()
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK if on else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", _closed_pos + (open_offset if on else Vector3.ZERO), duration)
	_tween.tween_property(self, "rotation", _closed_rot + (open_rotation if on else Vector3.ZERO), duration)


func is_open() -> bool:
	return _open
