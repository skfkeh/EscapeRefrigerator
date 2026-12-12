extends Node3D
class_name LevelBase
## 모든 층의 공통 기반: 냉장고 한 칸(벽·천장·유리 선반·조명)을 만들고 소품/퍼즐 배치 도우미를 제공한다.
## 좌표계: 내부 x ∈ [-W, W] (가로 140), z ∈ [-D, D] (z = -D 안쪽 벽, z = +D 문 쪽), 선반 윗면 y = 0.

const W := 70.0
const D := 12.0
const H := 9.0

var floor_number := 10
var title := ""
var intro_text := ""
var spawn_point := Vector3(0, 3, 0)
var cold_rate := 0.5
var wall_color := Color(0.9, 0.84, 0.88)
var shelf_color := Color(0.78, 0.88, 0.98, 0.32)
var ambient_color := Color(0.85, 0.74, 0.88)
var light_color := Color(1.0, 0.86, 0.66)

## 미니맵 데이터: [Rect2, 윗면 높이]
var map_rects: Array = []
## 선반이 없는 곳 (구멍, 낭떠러지)
var map_holes: Array[Rect2] = []
var map_exit := Rect2()
var map_checkpoints: Array[Vector2] = []


static func zone_name(n: int) -> String:
	if n >= 4:
		return "냉장실"
	if n >= 2:
		return "냉동실"
	return "환풍시설"


func record_map(r: Rect2, top: float) -> void:
	map_rects.append([r, top])


# ---------------------------------------------------------------- basic helpers

func mat(c: Color, rough := 0.6, emissive := 0.0) -> StandardMaterial3D:
	var m := Food.mat(c, rough)
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissive
	return m


## 바닥 높이 y0 위에 놓인 상자. (cx, cz) 중심, (sx, sz) 크기, h 높이.
func block(cx: float, cz: float, sx: float, sz: float, h: float, color: Color, y0 := 0.0, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = Vector3(cx, y0 + h * 0.5, cz)
	var mi := MeshInstance3D.new()
	mi.mesh = Food.box_mesh(Vector3(sx, h, sz))
	mi.material_override = mat(color)
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(sx, h, sz)
		cs.shape = sh
		root.add_child(cs)
		if y0 > -0.5 and y0 < 4.0:
			record_map(Rect2(cx - sx * 0.5, cz - sz * 0.5, sx, sz), y0 + h)
	add_child(root)
	return root


func add_pushable(pos: Vector3, size: Vector3, color: Color, mass := 2.0, kind := "box", heavy := false, custom_visual := false) -> Pushable:
	var p := Pushable.new().setup(size, color, mass, kind, heavy, custom_visual)
	p.position = pos + Vector3(0, size.y * 0.5 + 0.02, 0)
	p.set_meta("home", p.position)
	add_child(p)
	return p


func add_cheese(pos: Vector3) -> Cheese:
	var c := Cheese.new()
	c.position = pos
	add_child(c)
	return c


## 치즈를 a 에서 b 까지 n 개 일렬로 (길 안내용)
func cheese_line(a: Vector3, b: Vector3, n: int) -> void:
	for i in n:
		add_cheese(a.lerp(b, float(i) / maxf(1.0, n - 1.0)))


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


func add_wind(pos: Vector3, size: Vector3, push: Vector3, period := 0.0, on_time := 0.0) -> WindZone:
	var w := WindZone.new().setup(size, push, period, on_time)
	w.position = pos
	add_child(w)
	return w


func add_jam_puddle(x: float, z: float, r: float) -> StickyZone:
	var s := StickyZone.new().setup(r)
	s.position = Vector3(x, 0, z)
	add_child(s)
	return s


func add_mold(a: Vector3, b: Vector3, speed := 1.3) -> Mold:
	var m := Mold.new().setup(a, b, speed)
	add_child(m)
	return m


func add_breakable(x: float, z: float, size: Vector3, color := Color(0.92, 0.96, 1.0, 0.45), hp := 2, y0 := 0.0) -> Breakable:
	var b := Breakable.new().setup(size, color, hp)
	b.position = Vector3(x, y0 + size.y * 0.5, z)
	add_child(b)
	record_map(Rect2(x - size.x * 0.5, z - size.z * 0.5, size.x, size.z), y0 + size.y)
	return b


func add_plate(x: float, z: float) -> PressurePlate:
	var p := PressurePlate.new()
	p.position = Vector3(x, 0, z)
	add_child(p)
	return p


func add_checkpoint(x: float, z: float, y0 := 0.0) -> Checkpoint:
	var c := Checkpoint.new()
	c.position = Vector3(x, y0, z)
	add_child(c)
	map_checkpoints.append(Vector2(x, z))
	return c


func add_platform(size: Vector3, color: Color, a: Vector3, b: Vector3, period := 6.0, phase := 0.0) -> MovingPlatform:
	var p := MovingPlatform.new().setup(size, color, a, b, period, phase)
	add_child(p)
	return p


## 전구 아래 따뜻한 자리 (체온 회복)
func add_warm_spot(cx: float, cz: float, r := 1.4) -> void:
	add_temp_zone(Vector3(cx, 0.8, cz), Vector3(r * 2, 1.6, r * 2), 8.0)
	var disc := MeshInstance3D.new()
	disc.mesh = Food.cyl_mesh(r, r, 0.02, 40)
	var m := mat(Color(1.0, 0.82, 0.45, 0.45), 0.5, 1.5)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = m
	disc.position = Vector3(cx, 0.012, cz)
	add_child(disc)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 1.4
	l.omni_range = r * 2.5
	l.position = Vector3(cx, 1.2, cz)
	add_child(l)


func add_exit(hole: Rect2) -> ExitHole:
	var e := ExitHole.new().setup(Vector3(hole.size.x, 0.8, hole.size.y))
	e.position = Vector3(hole.position.x + hole.size.x * 0.5, -0.5, hole.position.y + hole.size.y * 0.5)
	add_child(e)
	map_exit = hole
	return e


# ---------------------------------------------------------------- shell

## 냉장고 한 칸 전체: holes 는 선반에 뚫린 구멍/낭떠러지(Rect2, x-z 평면).
func build_shell(holes: Array[Rect2]) -> void:
	map_holes = holes
	var wall := wall_color
	var back_z := -D - 0.25
	block(0, back_z, W * 2 + 1, 0.5, H + 6, wall, -6)
	block(-W - 0.25, 0, 0.5, D * 2 + 1, H + 6, wall, -6)
	block(W + 0.25, 0, 0.5, D * 2 + 1, H + 6, wall, -6)
	block(0, D + 0.25, W * 2 + 1, 0.5, H + 6, wall.darkened(0.03), -6)
	block(0, 0, W * 2 + 1, D * 2 + 1, 0.4, wall.darkened(0.05), H)

	# 안쪽 벽의 가로 홈 (플라스틱 질감)
	for i in 7:
		block(0, -D + 0.03, W * 2, 0.06, 0.08, wall.darkened(0.06), 1.0 + i * 1.1, false)
	# 옆벽 선반 레일
	for sx in [-1.0, 1.0]:
		for y in [0.0, -4.0, H - 1.0]:
			block((W - 0.12) * sx, 0, 0.24, D * 2, 0.18, wall.darkened(0.1), y - 0.3, false)

	# 유리 선반: 전체 사각형에서 구멍들을 빼고 남은 조각들
	var pieces: Array[Rect2] = [Rect2(-W, -D, W * 2, D * 2)]
	for h in holes:
		pieces = _subtract(pieces, h)
	for r in pieces:
		_shelf_piece(r)
	# 선반 앞 테두리 (반투명 프로스트)
	block(0, D - 0.08, W * 2, 0.16, 0.16, Color(0.98, 0.98, 1.0, 0.8), -0.16, false)

	# 아래층이 유리 너머로 흐릿하게 보이도록
	block(0, 0, W * 2, D * 2, 0.2, wall.darkened(0.2), -4.4, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = floor_number * 97
	var palette := [Color(0.9, 0.45, 0.35), Color(0.55, 0.75, 0.45), Color(0.98, 0.85, 0.5), Color(0.6, 0.7, 0.9), Color(0.95, 0.95, 0.9)]
	for i in 28:
		var sx := rng.randf_range(1.2, 3.5)
		block(rng.randf_range(-W + 2, W - 2), rng.randf_range(-D + 2, D - 2), sx, sx * rng.randf_range(0.6, 1.2), rng.randf_range(0.8, 3.0), (palette[i % palette.size()] as Color).darkened(0.3), -4.2, false)

	# 천장 조명 줄 (따뜻한 빛) — 그림자는 몇 개만
	var n := 7
	for i in n:
		var x := -W + (i + 0.5) * (W * 2 / n)
		block(x, -D + 2.0, 6.0, 0.8, 0.1, Color(1.0, 0.95, 0.85), H - 0.1, false)
		var strip := get_child(get_child_count() - 1).get_child(0) as MeshInstance3D
		strip.material_override = mat(Color(1.0, 0.92, 0.75), 0.3, 3.0)
		var l := OmniLight3D.new()
		l.position = Vector3(x, H - 1.0, -D + 3.0)
		l.light_color = light_color
		l.light_energy = 1.3
		l.omni_range = 17.0
		l.omni_attenuation = 0.8
		l.shadow_enabled = i % 2 == 0
		add_child(l)


func _shelf_piece(r: Rect2) -> void:
	if r.size.x < 0.01 or r.size.y < 0.01:
		return
	var t := 0.24
	var b := block(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5, r.size.x, r.size.y, t, shelf_color, -t)
	var mi := b.get_child(0) as MeshInstance3D
	var m := mi.material_override as StandardMaterial3D
	m.roughness = 0.06
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 0.4
	# 조각 테두리 (유리 단면)
	for e in [[r.position.y, 0], [r.end.y, 0], [r.position.x, 1], [r.end.x, 1]]:
		var along_x: bool = e[1] == 0
		if along_x:
			block(r.position.x + r.size.x * 0.5, e[0], r.size.x, 0.06, 0.05, Color(0.85, 0.95, 1.0, 0.9), 0.0, false)
		else:
			block(e[0], r.position.y + r.size.y * 0.5, 0.06, r.size.y, 0.05, Color(0.85, 0.95, 1.0, 0.9), 0.0, false)


## 사각형 목록에서 hole 을 빼서 최대 4조각으로 나눈다.
static func _subtract(rects: Array[Rect2], hole: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in rects:
		if not r.intersects(hole):
			out.append(r)
			continue
		var i := r.intersection(hole)
		if i.position.x > r.position.x:
			out.append(Rect2(r.position.x, r.position.y, i.position.x - r.position.x, r.size.y))
		if i.end.x < r.end.x:
			out.append(Rect2(i.end.x, r.position.y, r.end.x - i.end.x, r.size.y))
		if i.position.y > r.position.y:
			out.append(Rect2(i.position.x, r.position.y, i.size.x, i.position.y - r.position.y))
		if i.end.y < r.end.y:
			out.append(Rect2(i.position.x, i.end.y, i.size.x, r.end.y - i.end.y))
	return out
