extends Area3D
class_name TempZone
## 체온에 영향을 주는 구역. rate > 0 이면 따뜻함(전구 열기), < 0 이면 냉기(송풍구).

var rate := 0.0
var size := Vector3.ONE
var tint := Color(1, 1, 1, 0)
var _mat: StandardMaterial3D
var _t := 0.0


func setup(p_size: Vector3, p_rate: float, p_tint := Color(1, 1, 1, 0)) -> TempZone:
	size = p_size
	rate = p_rate
	tint = p_tint
	return self


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	if tint.a > 0.0:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = tint
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.no_depth_test = false
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _process(delta: float) -> void:
	if _mat:
		_t += delta
		_mat.albedo_color.a = tint.a * (0.7 + 0.3 * sin(_t * 3.0))


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer:
		(body as MousePlayer).enter_zone(self)


func _on_exit(body: Node3D) -> void:
	if body is MousePlayer:
		(body as MousePlayer).exit_zone(self)
