extends Node3D
class_name LevelBase
## 모든 층의 공통 기반: 냉장고 내부 벽·천장·유리 선반을 만들고, 소품 배치용 도우미를 제공한다.
## 좌표계: 내부 x ∈ [-W, W], z ∈ [-D, D] (z = -D 가 안쪽 벽, z = +D 가 문 쪽), 선반 윗면 y = 0.

const W := 7.0
const D := 5.0
const H := 7.0

var floor_number := 10
var title := ""
var intro_text := ""
var spawn_point := Vector3(0, 3, 0)
var cold_rate := 0.5
## 냉장실 / 냉동실 / 환풍시설 분위기
var wall_color := Color(0.93, 0.95, 0.97)
var shelf_color := Color(0.78, 0.9, 0.95, 0.72)
var ambient_color := Color(0.85, 0.92, 0.98)


static func zone_name(n: int) -> String:
	if n >= 4:
		return "냉장실"
	if n >= 2:
		return "냉동실"
	return "환풍시설"


# ---------------------------------------------------------------- helpers

func mat(c: Color, rough := 0.6, emissive := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissive
	return m


## 바닥 높이 y0 위에 놓인 고정 상자. (cx, cz) 는 중심, (sx, sz) 는 크기, h 는 높이.
func block(cx: float, cz: float, sx: float, sz: float, h: float, color: Color, y0 := 0.0, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = Vector3(cx, y0 + h * 0.5, cz)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, h, sz)
	mi.mesh = bm
	mi.material_override = mat(color)
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(sx, h, sz)
		cs.shape = sh
		root.add_child(cs)
	add_child(root)
	return root


func cylinder(cx: float, cz: float, r: float, h: float, color: Color, y0 := 0.0, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = Vector3(cx, y0 + h * 0.5, cz)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 32
	mi.mesh = cm
	mi.material_override = mat(color, 0.25)
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		root.add_child(cs)
	add_child(root)
	return root


func sphere(pos: Vector3, r: float, color: Color, scl := Vector3.ONE, collide := false) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = pos
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.scale = scl
	mi.material_override = mat(color, 0.5)
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r * minf(scl.x, minf(scl.y, scl.z))
		cs.shape = sh
		root.add_child(cs)
	add_child(root)
	return root


func label(text: String, pos: Vector3, rot_y := 0.0, size := 64, color := Color(0.15, 0.2, 0.35)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 0
	l.modulate = color
	l.position = pos
	l.rotation.y = rot_y
	l.double_sided = false
	add_child(l)
	return l


func add_pushable(pos: Vector3, size: Vector3, color: Color, mass := 2.0, cylinder_shape := false, heavy := false, text := "") -> Pushable:
	var p := Pushable.new().setup(size, color, mass, cylinder_shape, heavy, text)
	p.position = pos + Vector3(0, size.y * 0.5 + 0.01, 0)
	add_child(p)
	return p


func add_cheese(pos: Vector3) -> Cheese:
	var c := Cheese.new()
	c.position = pos
	add_child(c)
	return c


func add_hint(pos: Vector3, size: Vector3, text: String) -> HintZone:
	var h := HintZone.new().setup(size, text)
	h.position = pos
	add_child(h)
	return h


func add_temp_zone(pos: Vector3, size: Vector3, rate: float, tint := Color(1, 1, 1, 0)) -> TempZone:
	var z := TempZone.new().setup(size, rate, tint)
	z.position = pos
	add_child(z)
	return z


## 전구 아래 따뜻한 자리 (체온 회복)
func add_warm_spot(cx: float, cz: float) -> void:
	add_temp_zone(Vector3(cx, 0.8, cz), Vector3(2.0, 1.6, 2.0), 7.0, Color(1.0, 0.8, 0.35, 0.12))
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	disc.mesh = cm
	var m := mat(Color(1.0, 0.85, 0.45, 0.5), 0.5, 1.2)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = m
	disc.position = Vector3(cx, 0.015, cz)
	add_child(disc)


func add_exit(hole: Rect2) -> ExitHole:
	var e := ExitHole.new().setup(Vector3(hole.size.x, 0.8, hole.size.y))
	e.position = Vector3(hole.position.x + hole.size.x * 0.5, -0.5, hole.position.y + hole.size.y * 0.5)
	add_child(e)
	return e


# ---------------------------------------------------------------- shell

## 냉장고 한 칸: 벽, 천장, 구멍 하나가 뚫린 유리 선반, 전구, 아래층이 비쳐 보이는 바닥.
func build_shell(hole: Rect2) -> void:
	var wall := wall_color
	# 안쪽 벽 / 좌우 벽 / 문 안쪽 / 천장
	block(0, -D - 0.25, W * 2 + 1, 0.5, H + 6, wall, -6)
	block(-W - 0.25, 0, 0.5, D * 2 + 1, H + 6, wall, -6)
	block(W + 0.25, 0, 0.5, D * 2 + 1, H + 6, wall, -6)
	block(0, D + 0.25, W * 2 + 1, 0.5, H + 6, wall.darkened(0.04), -6)
	block(0, 0, W * 2 + 1, D * 2 + 1, 0.4, wall.darkened(0.06), H)

	# 벽의 선반 레일 (장식)
	for sx in [-1.0, 1.0]:
		for y in [0.0, -4.0]:
			block((W - 0.1) * sx, 0, 0.2, D * 2, 0.15, wall.darkened(0.12), y - 0.25, false)
	for i in 6:
		block(0, -D + 0.02, W * 2, 0.04, 0.06, wall.darkened(0.08), 1.0 + i * 1.0, false)

	# 유리 선반 (구멍 주위를 네 조각으로)
	var x0 := hole.position.x
	var x1 := hole.position.x + hole.size.x
	var z0 := hole.position.y
	var z1 := hole.position.y + hole.size.y
	var t := 0.2
	_shelf_piece(-W, x0, -D, D, t)
	_shelf_piece(x1, W, -D, D, t)
	_shelf_piece(x0, x1, -D, z0, t)
	_shelf_piece(x0, x1, z1, D, t)
	# 선반 앞 테두리
	block(0, D - 0.05, W * 2, 0.1, 0.12, Color(0.95, 0.96, 0.98), -0.1, false)

	# 아래층이 유리 너머로 보이도록
	block(0, 0, W * 2, D * 2, 0.2, wall.darkened(0.15), -4.4, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = floor_number * 97
	var palette := [Color(0.95, 0.5, 0.4), Color(0.6, 0.8, 0.5), Color(0.98, 0.85, 0.5), Color(0.6, 0.7, 0.9), Color(0.95, 0.95, 0.9)]
	for i in 7:
		var sx := rng.randf_range(0.8, 2.0)
		block(rng.randf_range(-W + 1, W - 1), rng.randf_range(-D + 1, D - 1), sx, sx * rng.randf_range(0.6, 1.2), rng.randf_range(0.6, 2.4), (palette[i % palette.size()] as Color).darkened(0.35), -4.2, false)

	# 냉장고 전구 (왼쪽 벽 위)
	var bulb_pos := Vector3(-W + 0.35, 5.6, -2.0)
	sphere(bulb_pos, 0.3, Color(1.0, 0.95, 0.75), Vector3(1, 1, 1.4))
	(get_child(get_child_count() - 1).get_child(0) as MeshInstance3D).material_override = mat(Color(1.0, 0.93, 0.7), 0.3, 4.0)
	block(-W + 0.12, -2.0, 0.25, 1.2, 0.9, Color(0.85, 0.88, 0.92, 0.6), 5.15, false)
	var light := OmniLight3D.new()
	light.position = bulb_pos + Vector3(0.4, 0, 0)
	light.light_color = Color(1.0, 0.92, 0.75)
	light.light_energy = 2.2
	light.omni_range = 14.0
	light.shadow_enabled = true
	add_child(light)


func _shelf_piece(xa: float, xb: float, za: float, zb: float, t: float) -> void:
	if xb - xa < 0.01 or zb - za < 0.01:
		return
	var b := block((xa + xb) * 0.5, (za + zb) * 0.5, xb - xa, zb - za, t, shelf_color, -t)
	var mi := b.get_child(0) as MeshInstance3D
	var m := mi.material_override as StandardMaterial3D
	m.roughness = 0.08
	m.metallic_specular = 0.9
