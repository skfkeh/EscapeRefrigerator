extends Node3D
class_name MouseSprite
## 캐릭터 시트의 '뒷모습' 그림을 그대로 쓰는 생쥐. 카메라가 항상 뒤에 있으므로 늘 등이 보인다.
## 그림 한 장을 통통 튀기기·기울이기·늘이기로 움직여 생동감을 준다.
## 플레이어가 쓰는 속성: speed_ratio, grounded, shivering, pushing, on_jump(), spin()

const BACK := preload("res://assets/character/back.png")
const HEIGHT := 1.15   # 귀 끝까지 높이 (월드 단위)

var speed_ratio := 0.0
var grounded := true
var shivering := false
var pushing := false

var _sprite: Sprite3D
var _shadow: MeshInstance3D
var _swoosh: MeshInstance3D
var _swoosh_mat: StandardMaterial3D
var _t := 0.0
var _squash := 0.0
var _spin := 0.0
var _land := 0.0
var _was_grounded := true


func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.texture = BACK
	_sprite.pixel_size = HEIGHT / BACK.get_height()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED  # 몸 전체가 카메라 방향으로 돌아가므로 필요 없음
	_sprite.shaded = false
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sprite.centered = true
	_sprite.offset = Vector2(0, BACK.get_height() * 0.5)
	_sprite.modulate = Color(1.0, 0.97, 0.96)
	add_child(_sprite)

	# 발밑 그림자
	_shadow = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.3
	cm.height = 0.005
	_shadow.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.2, 0.1, 0.2, 0.35)
	_shadow.material_override = sm
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position.y = 0.01
	_shadow.scale = Vector3(1.0, 1.0, 0.75)
	add_child(_shadow)

	# 꼬리치기 궤적
	_swoosh = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.75
	tm.outer_radius = 0.95
	tm.rings = 32
	_swoosh.mesh = tm
	_swoosh_mat = StandardMaterial3D.new()
	_swoosh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_swoosh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_swoosh_mat.albedo_color = Color(1.0, 0.85, 0.8, 0.0)
	_swoosh.material_override = _swoosh_mat
	_swoosh.position.y = 0.3
	_swoosh.scale = Vector3(1, 0.2, 1)
	_swoosh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_swoosh)


func on_jump() -> void:
	_squash = 1.0


func spin() -> void:
	_spin = 1.0


func _process(delta: float) -> void:
	_t += delta
	var s := clampf(speed_ratio, 0.0, 1.0)
	var moving := s > 0.05

	if grounded and not _was_grounded:
		_land = 1.0
	_was_grounded = grounded
	_land = move_toward(_land, 0.0, delta * 5.0)
	_squash = move_toward(_squash, 0.0, delta * 3.0)

	# 통통 걷기: 위아래 + 좌우로 살짝 흔들림
	var freq := lerpf(7.0, 15.0, s)
	var bob := 0.0
	var sway := 0.0
	if grounded and moving:
		bob = absf(sin(_t * freq)) * 0.06 * (0.6 + s)
		sway = sin(_t * freq) * 0.08 * (0.5 + s)
	elif grounded:
		bob = sin(_t * 2.2) * 0.008
	_sprite.position.y = bob
	_sprite.rotation.z = lerpf(_sprite.rotation.z, sway, 12.0 * delta)
	_sprite.position.x = sin(_t * 70.0) * 0.012 if shivering else 0.0

	# 늘이기/찌그러뜨리기: 점프 때 길쭉, 착지 때 납작, 밀 때 웅크림
	var sy := 1.0 + 0.16 * _squash - 0.18 * _land
	if pushing:
		sy *= 0.9
	if not grounded and _squash <= 0.0:
		sy *= 1.04
	var sx := 1.0 / sqrt(maxf(sy, 0.5))

	# 꼬리치기: 그림을 좌우로 뒤집으며 한 바퀴 도는 것처럼
	if _spin > 0.0:
		_spin = maxf(0.0, _spin - delta * 3.2)
		sx *= cos((1.0 - _spin) * TAU)
		var k := _spin
		_swoosh_mat.albedo_color.a = 0.55 * k
		_swoosh.scale = Vector3(1.0 + (1.0 - k) * 0.5, 0.2, 1.0 + (1.0 - k) * 0.5)
		_swoosh.rotation.y += delta * 18.0
	else:
		_swoosh_mat.albedo_color.a = 0.0
	if absf(sx) < 0.08:
		sx = 0.08 * signf(sx if sx != 0.0 else 1.0)
	_sprite.scale = Vector3(sx, sy, 1.0)

	# 그림자는 바로 아래 바닥에 붙이고, 높이 뜰수록 작게
	var from := global_position + Vector3(0, 0.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -8, 0))
	var body := get_parent() as CollisionObject3D
	if body:
		q.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		_shadow.visible = false
	else:
		_shadow.visible = true
		var h: float = global_position.y - (hit["position"] as Vector3).y
		_shadow.global_position = (hit["position"] as Vector3) + Vector3(0, 0.012, 0)
		var k := clampf(1.0 - h * 0.25, 0.35, 1.0)
		_shadow.scale = Vector3(k, 1.0, 0.75 * k)
