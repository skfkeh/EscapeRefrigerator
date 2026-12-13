extends RefCounted
class_name Food
## 냉장고 음식 소품 모음. 모두 기본 도형 + 코드로 그린 텍스처로 만든다.
## 위치 인자는 바닥 중심 (x, z) 와 바닥 높이 y0. 충돌이 있는 소품은 미니맵에도 기록된다.

static var _tex_cache := {}


# ---------------------------------------------------------------- materials / textures

static func mat(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func glass(c := Color(0.92, 0.96, 1.0, 0.28)) -> StandardMaterial3D:
	var m := mat(c, 0.04)
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func tex_mat(tex: Texture2D, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


## 빨강·흰색 깅엄 체크 (잼 병 뚜껑)
static func gingham() -> Texture2D:
	if _tex_cache.has("gingham"):
		return _tex_cache["gingham"]
	var n := 128
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var a := (x / 16) % 2 == 0
			var b := (y / 16) % 2 == 0
			var c := Color(1, 1, 1)
			if a and b:
				c = Color(0.82, 0.12, 0.15)
			elif a or b:
				c = Color(0.95, 0.6, 0.6)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex_cache["gingham"] = t
	return t


## 크림색 띠 + 빨간 사과 그림 (통조림 라벨)
static func apple_label() -> Texture2D:
	if _tex_cache.has("apple"):
		return _tex_cache["apple"]
	var w := 256
	var h := 128
	var img := Image.create(w, h, true, Image.FORMAT_RGB8)
	img.fill(Color(0.97, 0.93, 0.82))
	img.fill_rect(Rect2i(0, 0, w, 14), Color(0.85, 0.2, 0.18))
	img.fill_rect(Rect2i(0, h - 14, w, 14), Color(0.85, 0.2, 0.18))
	for k in 2:
		var cx := 64 + k * 128
		var cy := 70
		for y in h:
			for x in w:
				var dx := (x - cx) / 30.0
				var dy := (y - cy) / 28.0
				var d1 := Vector2(dx + 0.35, dy).length()
				var d2 := Vector2(dx - 0.35, dy).length()
				if min(d1, d2) < 0.8:
					img.set_pixel(x, y, Color(0.86, 0.14, 0.14))
		img.fill_rect(Rect2i(cx - 2, cy - 40, 4, 16), Color(0.45, 0.28, 0.12))
		img.fill_rect(Rect2i(cx + 3, cy - 40, 14, 7), Color(0.3, 0.62, 0.25))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex_cache["apple"] = t
	return t


## 흰 바탕 + 파란 띠와 파란 얼룩 무늬 (우유팩 옆면)
static func milk_print() -> Texture2D:
	if _tex_cache.has("milk"):
		return _tex_cache["milk"]
	var w := 128
	var h := 256
	var img := Image.create(w, h, true, Image.FORMAT_RGB8)
	img.fill(Color(0.97, 0.98, 1.0))
	img.fill_rect(Rect2i(0, h - 40, w, 40), Color(0.3, 0.55, 0.9))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 5:
		var cx := rng.randi_range(20, w - 20)
		var cy := rng.randi_range(50, h - 80)
		var r := rng.randi_range(8, 16)
		for y in range(cy - r, cy + r):
			for x in range(cx - r, cx + r):
				if x >= 0 and x < w and y >= 0 and y < h and Vector2(x - cx, (y - cy) * 1.3).length() < r:
					img.set_pixel(x, y, Color(0.35, 0.6, 0.92))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex_cache["milk"] = t
	return t


# ---------------------------------------------------------------- mesh helpers

static func _mi(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func box_mesh(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func cyl_mesh(rt: float, rb: float, h: float, seg := 32) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	return c


static func sph_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


## 고정 물체 뼈대: StaticBody3D 를 만들고 미니맵에 기록한다.
static func _body(lv: LevelBase, x: float, z: float, y0: float, footprint: Vector2, h: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = Vector3(x, y0, z)
	lv.add_child(b)
	lv.record_map(Rect2(x - footprint.x * 0.5, z - footprint.y * 0.5, footprint.x, footprint.y), y0 + h)
	return b


static func _box_col(b: Node3D, s: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	cs.position = pos
	b.add_child(cs)


static func _cyl_col(b: Node3D, r: float, h: float, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	cs.position = pos
	b.add_child(cs)


static func _sph_col(b: Node3D, r: float, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r
	cs.shape = sh
	cs.position = pos
	b.add_child(cs)


# ---------------------------------------------------------------- foods

## 치즈 쐐기 메시 (구멍 포함) — 수집용 치즈, UI 아이콘에도 쓴다.
static func cheese_wedge_mesh(s := 0.5) -> Node3D:
	var root := Node3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(s, s * 0.62, s * 0.7)
	pm.left_to_right = 0.0
	var m := mat(Color(1.0, 0.8, 0.22), 0.45)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.15)
	m.emission_energy_multiplier = 0.35
	_mi(root, pm, m, Vector3.ZERO)
	var hm := mat(Color(0.9, 0.62, 0.12))
	for p in [Vector3(-0.2, -0.1, 0.36), Vector3(0.05, -0.18, 0.36), Vector3(-0.3, 0.1, -0.36), Vector3(0.1, -0.05, -0.36), Vector3(-0.1, -0.2, -0.36)]:
		_mi(root, sph_mesh(0.07 * s / 0.5), hm, p * s, Vector3.ZERO, Vector3(1, 1, 0.35))
	return root


static func milk_carton(lv: LevelBase, x: float, z: float, s := 1.0, y0 := 0.0) -> StaticBody3D:
	var w := 3.0 * s
	var h := 5.5 * s
	var b := _body(lv, x, z, y0, Vector2(w, w), h + w * 0.5)
	_mi(b, box_mesh(Vector3(w, h, w)), tex_mat(milk_print(), 0.7), Vector3(0, h * 0.5, 0))
	var roof := PrismMesh.new()
	roof.size = Vector3(w, w * 0.5, w)
	_mi(b, roof, mat(Color(0.32, 0.56, 0.92), 0.6), Vector3(0, h + w * 0.25, 0))
	_mi(b, box_mesh(Vector3(w * 0.06, w * 0.25, w)), mat(Color(0.95, 0.96, 1.0)), Vector3(0, h + w * 0.6, 0))
	_box_col(b, Vector3(w, h, w), Vector3(0, h * 0.5, 0))
	return b


static func jam_jar(lv: LevelBase, x: float, z: float, r := 1.4, h := 2.8, jam := Color(0.62, 0.08, 0.1), y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(r * 2, r * 2), h + 0.45)
	_mi(b, cyl_mesh(r * 0.94, r * 0.94, h * 0.9), mat(jam, 0.35), Vector3(0, h * 0.45, 0))
	_mi(b, cyl_mesh(r, r, h), glass(Color(0.95, 0.9, 0.95, 0.25)), Vector3(0, h * 0.5, 0))
	var lid := tex_mat(gingham(), 0.6)
	lid.uv1_scale = Vector3(4, 2, 1)
	_mi(b, cyl_mesh(r * 1.06, r * 1.06, 0.45), lid, Vector3(0, h + 0.22, 0))
	_cyl_col(b, r, h + 0.45, Vector3(0, (h + 0.45) * 0.5, 0))
	return b


static func tomato(lv: LevelBase, pos: Vector3, r := 1.0, collide := true) -> Node3D:
	var b: Node3D = StaticBody3D.new() if collide else Node3D.new()
	b.position = pos
	lv.add_child(b)
	_tomato_visual(b, r)
	if collide:
		_sph_col(b, r * 0.95, Vector3(0, r * 0.9, 0))
		lv.record_map(Rect2(pos.x - r, pos.z - r, r * 2, r * 2), pos.y + r * 1.8)
	return b


static func _tomato_visual(b: Node3D, r: float, centered := false) -> void:
	var cy := 0.0 if centered else r * 0.9
	var tm := mat(Color(0.9, 0.12, 0.08), 0.18)
	tm.clearcoat_enabled = true
	tm.clearcoat = 0.8
	_mi(b, sph_mesh(r), tm, Vector3(0, cy, 0), Vector3.ZERO, Vector3(1, 0.88, 1))
	var gm := mat(Color(0.25, 0.55, 0.2), 0.7)
	for i in 5:
		var a := i * TAU / 5.0
		_mi(b, box_mesh(Vector3(r * 0.5, r * 0.04, r * 0.12)), gm, Vector3(cos(a) * r * 0.22, cy + r * 0.86, sin(a) * r * 0.22), Vector3(0, -a, -0.25))
	_mi(b, cyl_mesh(r * 0.04, r * 0.06, r * 0.3), gm, Vector3(0, cy + r * 0.98, 0))


static func lettuce(lv: LevelBase, x: float, z: float, s := 1.0, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(3.2 * s, 3.2 * s), 2.4 * s)
	var greens := [Color(0.45, 0.72, 0.28), Color(0.58, 0.8, 0.35), Color(0.38, 0.62, 0.25)]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 31 + z * 17)
	for i in 14:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 1.0) * s
		var r := rng.randf_range(0.7, 1.1) * s
		_mi(b, sph_mesh(r), mat(greens[i % 3], 0.75), Vector3(cos(a) * d, r * 0.9 + rng.randf() * 0.6 * s, sin(a) * d), Vector3(0, a, rng.randf_range(-0.4, 0.4)), Vector3(1.0, 0.7, 0.45))
	_cyl_col(b, 1.4 * s, 2.4 * s, Vector3(0, 1.2 * s, 0))
	return b


static func broccoli(lv: LevelBase, x: float, z: float, s := 1.0, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(1.6 * s, 1.6 * s), 1.8 * s)
	_mi(b, cyl_mesh(0.22 * s, 0.3 * s, 1.0 * s), mat(Color(0.6, 0.78, 0.42)), Vector3(0, 0.5 * s, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 13 + z * 7)
	for i in 9:
		var a := i * TAU / 8.0
		var d := 0.0 if i == 8 else 0.5 * s
		_mi(b, sph_mesh(0.45 * s), mat(Color(0.2, 0.48 + rng.randf() * 0.1, 0.2), 1.0), Vector3(cos(a) * d, 1.25 * s + rng.randf() * 0.2 * s, sin(a) * d))
	_cyl_col(b, 0.8 * s, 1.8 * s, Vector3(0, 0.9 * s, 0))
	return b


static func cheese_block(lv: LevelBase, x: float, z: float, sz: Vector3, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(sz.x, sz.z), sz.y)
	_mi(b, box_mesh(sz), mat(Color(1.0, 0.82, 0.3), 0.5), Vector3(0, sz.y * 0.5, 0))
	_cheese_holes(b, sz, Vector3(0, sz.y * 0.5, 0))
	_box_col(b, sz, Vector3(0, sz.y * 0.5, 0))
	return b


static func _cheese_holes(b: Node3D, sz: Vector3, center: Vector3) -> void:
	var hm := mat(Color(0.88, 0.62, 0.15))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sz.x * 100 + sz.z * 10)
	for i in 8:
		var face := i % 4
		var p := Vector3(rng.randf_range(-0.4, 0.4) * sz.x, rng.randf_range(-0.35, 0.35) * sz.y, rng.randf_range(-0.4, 0.4) * sz.z)
		var sc := Vector3(1, 1, 0.3)
		match face:
			0: p.z = sz.z * 0.5
			1: p.z = -sz.z * 0.5
			2:
				p.x = sz.x * 0.5
				sc = Vector3(0.3, 1, 1)
			3:
				p.y = sz.y * 0.5
				sc = Vector3(1, 0.3, 1)
		_mi(b, sph_mesh(minf(sz.x, minf(sz.y, sz.z)) * 0.12), hm, center + p, Vector3.ZERO, sc)


static func egg_carton(lv: LevelBase, x: float, z: float, cols := 3, rows := 2, y0 := 0.0) -> StaticBody3D:
	var w := cols * 1.0 + 0.2
	var d := rows * 1.0 + 0.2
	var b := _body(lv, x, z, y0, Vector2(w, d), 0.5)
	_mi(b, box_mesh(Vector3(w, 0.5, d)), mat(Color(0.84, 0.76, 0.62), 0.9), Vector3(0, 0.25, 0))
	_box_col(b, Vector3(w, 0.5, d), Vector3(0, 0.25, 0))
	var em := mat(Color(0.99, 0.95, 0.88), 0.35)
	for i in cols:
		for j in rows:
			var p := Vector3(-w * 0.5 + 0.6 + i, 0.78, -d * 0.5 + 0.6 + j)
			_mi(b, sph_mesh(0.3), em, p, Vector3.ZERO, Vector3(1, 1.3, 1))
			_sph_col(b, 0.3, p)
	return b


## 투명 반찬통 (뚜껑 + 내용물)
static func tupperware(lv: LevelBase, x: float, z: float, sz: Vector3, lid := Color(0.25, 0.4, 0.8), contents := Color(0.85, 0.45, 0.35), y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(sz.x, sz.z), sz.y + 0.15)
	if contents.a > 0.0:
		var ch := sz.y * 0.6
		_mi(b, box_mesh(Vector3(sz.x * 0.92, ch, sz.z * 0.92)), mat(contents, 0.8), Vector3(0, ch * 0.5 + 0.05, 0))
	_mi(b, box_mesh(sz), glass(Color(0.95, 0.97, 1.0, 0.3)), Vector3(0, sz.y * 0.5, 0))
	_mi(b, box_mesh(Vector3(sz.x + 0.12, 0.15, sz.z + 0.12)), mat(Color(lid.r, lid.g, lid.b, 0.92), 0.3), Vector3(0, sz.y + 0.075, 0))
	_box_col(b, Vector3(sz.x, sz.y + 0.15, sz.z), Vector3(0, (sz.y + 0.15) * 0.5, 0))
	return b


static func bottle(lv: LevelBase, x: float, z: float, r: float, h: float, c: Color, cap := Color(0.95, 0.95, 0.95), y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(r * 2, r * 2), h * 1.3)
	var bm := mat(c, 0.15)
	bm.clearcoat_enabled = true
	_mi(b, cyl_mesh(r, r, h), bm, Vector3(0, h * 0.5, 0))
	_mi(b, cyl_mesh(r * 0.4, r, h * 0.2), bm, Vector3(0, h * 1.1, 0))
	_mi(b, cyl_mesh(r * 0.42, r * 0.42, h * 0.12), mat(cap, 0.4), Vector3(0, h * 1.26, 0))
	_mi(b, cyl_mesh(r * 1.01, r * 1.01, h * 0.35), mat(Color(0.98, 0.96, 0.9), 0.6), Vector3(0, h * 0.45, 0))
	_cyl_col(b, r, h * 1.3, Vector3(0, h * 0.65, 0))
	return b


static func apple_can(lv: LevelBase, x: float, z: float, r := 0.9, h := 1.8, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(r * 2, r * 2), h)
	_mi(b, cyl_mesh(r, r, h * 0.86), tex_mat(apple_label(), 0.5), Vector3(0, h * 0.5, 0))
	var metal := mat(Color(0.78, 0.8, 0.84), 0.25, 0.9)
	_mi(b, cyl_mesh(r * 0.97, r * 0.97, h * 0.07), metal, Vector3(0, h * 0.035, 0))
	_mi(b, cyl_mesh(r * 0.97, r * 0.97, h * 0.07), metal, Vector3(0, h * 0.965, 0))
	_cyl_col(b, r, h, Vector3(0, h * 0.5, 0))
	return b


static func yogurt(lv: LevelBase, x: float, z: float, r := 0.7, h := 1.1, c := Color(0.95, 0.55, 0.65), y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(r * 2, r * 2), h)
	_mi(b, cyl_mesh(r, r * 0.8, h), mat(Color(0.98, 0.97, 0.95), 0.6), Vector3(0, h * 0.5, 0))
	_mi(b, cyl_mesh(r * 1.01, r * 0.9, h * 0.4), mat(c, 0.6), Vector3(0, h * 0.55, 0))
	_mi(b, cyl_mesh(r * 1.02, r * 1.02, 0.04), mat(Color(0.85, 0.86, 0.9), 0.2, 0.9), Vector3(0, h, 0))
	_cyl_col(b, r, h, Vector3(0, h * 0.5, 0))
	return b


static func sausage(lv: LevelBase, pos: Vector3, length := 2.0, r := 0.3, rot_y := 0.0) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	b.rotation.y = rot_y
	lv.add_child(b)
	var m := mat(Color(0.82, 0.38, 0.3), 0.3)
	var cap := CapsuleMesh.new()
	cap.radius = r
	cap.height = length
	_mi(b, cap, m, Vector3(0, r, 0), Vector3(0, 0, PI / 2))
	return b


static func carrot(lv: LevelBase, pos: Vector3, length := 2.4, rot_y := 0.0) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	b.rotation.y = rot_y
	lv.add_child(b)
	_mi(b, cyl_mesh(0.0, 0.3, length), mat(Color(0.98, 0.52, 0.12), 0.6), Vector3(0, 0.3, 0), Vector3(0, 0, PI / 2))
	for i in 3:
		_mi(b, box_mesh(Vector3(0.6, 0.05, 0.1)), mat(Color(0.3, 0.6, 0.25)), Vector3(-length * 0.5 - 0.25, 0.32, (i - 1) * 0.1), Vector3(0, (i - 1) * 0.4, 0))
	return b


static func grapes(lv: LevelBase, pos: Vector3, s := 1.0) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	lv.add_child(b)
	var gm := mat(Color(0.45, 0.2, 0.5), 0.25)
	var n := 0
	for layer in 4:
		var cnt := 5 - layer
		for i in cnt:
			var a := i * TAU / cnt + layer
			var d := (cnt - 1) * 0.12 * s
			_mi(b, sph_mesh(0.22 * s), gm, Vector3(cos(a) * d, (0.22 + layer * 0.3) * s, sin(a) * d))
			n += 1
	_mi(b, cyl_mesh(0.03, 0.04, 0.4 * s), mat(Color(0.4, 0.3, 0.15)), Vector3(0, 1.4 * s, 0))
	return b


static func soda_can(lv: LevelBase, x: float, z: float, c: Color, y0 := 0.0) -> StaticBody3D:
	var r := 0.55
	var h := 1.6
	var b := _body(lv, x, z, y0, Vector2(r * 2, r * 2), h)
	_mi(b, cyl_mesh(r, r, h), mat(c, 0.2, 0.6), Vector3(0, h * 0.5, 0))
	_mi(b, cyl_mesh(r * 0.85, r, 0.1), mat(Color(0.8, 0.82, 0.85), 0.2, 0.9), Vector3(0, h + 0.05, 0))
	_cyl_col(b, r, h, Vector3(0, h * 0.5, 0))
	return b


static func tofu(lv: LevelBase, x: float, z: float, sz: Vector3, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(sz.x, sz.z), sz.y)
	_mi(b, box_mesh(sz), mat(Color(0.97, 0.96, 0.9), 0.85), Vector3(0, sz.y * 0.5, 0))
	_mi(b, box_mesh(Vector3(sz.x + 0.08, 0.06, sz.z + 0.08)), glass(), Vector3(0, sz.y + 0.03, 0))
	_box_col(b, sz, Vector3(0, sz.y * 0.5, 0))
	return b


static func butter_dish(lv: LevelBase, x: float, z: float, sz: Vector3, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(sz.x, sz.z), sz.y)
	_mi(b, box_mesh(sz), mat(Color(0.96, 0.95, 0.98), 0.25), Vector3(0, sz.y * 0.5, 0))
	_mi(b, box_mesh(Vector3(sz.x * 1.08, 0.08, sz.z * 1.08)), mat(Color(0.75, 0.82, 0.95), 0.25), Vector3(0, 0.04, 0))
	_box_col(b, sz, Vector3(0, sz.y * 0.5, 0))
	return b


## 냉동실/송풍구 쪽에 쓰는 얼음 덩어리
static func ice_block(lv: LevelBase, x: float, z: float, sz: Vector3, y0 := 0.0) -> StaticBody3D:
	var b := _body(lv, x, z, y0, Vector2(sz.x, sz.z), sz.y)
	_mi(b, box_mesh(sz), glass(Color(0.8, 0.92, 1.0, 0.55)), Vector3(0, sz.y * 0.5, 0))
	_box_col(b, sz, Vector3(0, sz.y * 0.5, 0))
	return b


# ---------------------------------------------------------------- pushable foods

## (가벼움) 버터 — 들어서 옮길 수 있다
static func push_butter(lv: LevelBase, pos: Vector3, sz := Vector3(1.4, 0.9, 1.0)) -> Pushable:
	var p := lv.add_pushable(pos, sz, Color(0.98, 0.87, 0.45), 2.0, "box", false, true)
	p.carryable = true
	p.add_to_group("carryable")
	_mi(p, box_mesh(sz), mat(Color(0.98, 0.88, 0.5), 0.4), Vector3.ZERO)
	_mi(p, box_mesh(Vector3(sz.x * 0.6, sz.y + 0.01, sz.z + 0.01)), mat(Color(0.92, 0.94, 0.98), 0.6), Vector3(0.0, 0, 0))
	return p


static func push_cheese(lv: LevelBase, pos: Vector3, sz := Vector3(1.3, 1.0, 1.3)) -> Pushable:
	var p := lv.add_pushable(pos, sz, Color.WHITE, 3.0, "box", true, true)
	_mi(p, box_mesh(sz), mat(Color(1.0, 0.82, 0.3), 0.5), Vector3.ZERO)
	_cheese_holes(p, sz, Vector3.ZERO)
	return p


static func push_crackers(lv: LevelBase, pos: Vector3, sz := Vector3(1.5, 1.7, 1.2)) -> Pushable:
	var p := lv.add_pushable(pos, sz, Color.WHITE, 2.5, "box", false, true)
	_mi(p, box_mesh(sz), mat(Color(0.95, 0.45, 0.25), 0.6), Vector3.ZERO)
	_mi(p, box_mesh(Vector3(sz.x + 0.01, sz.y * 0.35, sz.z + 0.01)), mat(Color(0.98, 0.85, 0.55), 0.6), Vector3(0, -sz.y * 0.1, 0))
	return p


static func push_can(lv: LevelBase, pos: Vector3, r := 0.6, h := 0.75) -> Pushable:
	var p := lv.add_pushable(pos, Vector3(r * 2, h, r * 2), Color.WHITE, 3.0, "cyl", true, true)
	_mi(p, cyl_mesh(r, r, h), mat(Color(0.8, 0.82, 0.86), 0.25, 0.85), Vector3.ZERO)
	_mi(p, cyl_mesh(r * 1.01, r * 1.01, h * 0.55), mat(Color(0.2, 0.45, 0.75), 0.5), Vector3.ZERO)
	return p


static func push_tomato(lv: LevelBase, pos: Vector3, r := 0.55) -> Pushable:
	var p := lv.add_pushable(pos, Vector3(r * 2, r * 2, r * 2), Color.WHITE, 2.5, "ball", true, true)
	_tomato_visual(p, r, true)
	return p


static func push_yogurt(lv: LevelBase, pos: Vector3, r := 0.55, h := 0.9) -> Pushable:
	var p := lv.add_pushable(pos, Vector3(r * 2, h, r * 2), Color.WHITE, 3.0, "cyl", true, true)
	_mi(p, cyl_mesh(r, r, h), mat(Color(0.98, 0.97, 0.95), 0.6), Vector3.ZERO)
	_mi(p, cyl_mesh(r * 1.01, r * 1.01, h * 0.4), mat(Color(0.55, 0.75, 0.95), 0.6), Vector3(0, 0.05, 0))
	return p


## (가벼움) 달걀 — 들어서 옮길 수 있다. 달걀 받침(에그컵)에 올리면 스위치가 켜진다.
static func push_egg(lv: LevelBase, pos: Vector3) -> Pushable:
	var sz := Vector3(0.62, 0.82, 0.62)
	var p := lv.add_pushable(pos, sz, Color(0.99, 0.95, 0.86), 1.2, "egg", false, true)
	p.carryable = true
	p.add_to_group("carryable")
	var em := mat(Color(0.99, 0.95, 0.87), 0.3)
	_mi(p, sph_mesh(sz.x * 0.5), em, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3(1, sz.y / sz.x, 1))
	return p


## (가벼움) 작은 치즈 조각 — 들 수 있지만 스위치를 누를 만큼 무겁지는 않다
static func push_small_cheese(lv: LevelBase, pos: Vector3) -> Pushable:
	var sz := Vector3(0.8, 0.6, 0.8)
	var p := lv.add_pushable(pos, sz, Color.WHITE, 1.2, "box", false, true)
	p.carryable = true
	p.add_to_group("carryable")
	_mi(p, box_mesh(sz), mat(Color(1.0, 0.8, 0.28), 0.5), Vector3.ZERO)
	return p


# ---------------------------------------------------------------- maze blocks

static var _mz := {}


## 미로 벽용 메시/재질 캐시 (수백 개를 만들기 때문에 공유한다)
static func _cached(key: String, make: Callable) -> Variant:
	if not _mz.has(key):
		_mz[key] = make.call()
	return _mz[key]


static func _cmat(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	return _cached("m%s/%s/%s" % [c.to_html(), rough, metal], func(): return mat(c, rough, metal))


static func _ccyl(r: float, h: float) -> CylinderMesh:
	return _cached("c%s/%s" % [r, h], func(): return cyl_mesh(r, r, h, 20))


static func _cbox(v: Vector3) -> BoxMesh:
	return _cached("b%s" % v, func(): return box_mesh(v))


static func _csph(r: float) -> SphereMesh:
	return _cached("s%s" % r, func(): return sph_mesh(r))


## 미로 벽 한 칸: 칸 크기 그대로의 상자 충돌체 하나 + 무작위 음식 더미 그림.
## 높이는 늘 2.0 이상 — 버터(0.9)를 밟고 뛰어도(0.9 + 0.97) 넘을 수 없다.
static func maze_block(lv: LevelBase, center: Vector3, cell: float, rng: RandomNumberGenerator) -> StaticBody3D:
	var s := cell * 0.96
	var kind := rng.randi_range(0, 8)
	var h := 2.2
	var b := StaticBody3D.new()
	b.position = center
	b.rotation.y = rng.randi_range(0, 3) * PI * 0.5
	lv.add_child(b)
	match kind:
		0:  # 우유팩
			h = rng.randf_range(3.6, 4.6)
			var w := s * 0.92
			_mi(b, _cbox(Vector3(w, h, w)), _cached("milk_mat", func(): return tex_mat(milk_print(), 0.7)), Vector3(0, h * 0.5, 0))
			var roof: PrismMesh = _cached("roof%s" % w, func():
				var pm := PrismMesh.new()
				pm.size = Vector3(w, w * 0.45, w)
				return pm)
			_mi(b, roof, _cmat(Color(0.32, 0.56, 0.92), 0.6), Vector3(0, h + w * 0.225, 0))
		1:  # 잼 병 넷
			h = 2.3
			var jams := [Color(0.62, 0.08, 0.1), Color(0.95, 0.55, 0.1), Color(0.45, 0.1, 0.4), Color(0.85, 0.25, 0.35)]
			var lid: StandardMaterial3D = _cached("lid", func():
				var m := tex_mat(gingham(), 0.6)
				m.uv1_scale = Vector3(3, 1.5, 1)
				return m)
			for k in 4:
				var p := Vector3((k % 2 - 0.5) * s * 0.5, 0, (k / 2 - 0.5) * s * 0.5)
				_mi(b, _ccyl(s * 0.23, h - 0.3), _cmat(jams[(k + rng.randi()) % 4], 0.3), p + Vector3(0, (h - 0.3) * 0.5, 0))
				_mi(b, _ccyl(s * 0.245, 0.3), lid, p + Vector3(0, h - 0.15, 0))
		2:  # 통조림 탑
			h = 2.4
			var label: StandardMaterial3D = _cached("apple_mat", func(): return tex_mat(apple_label(), 0.5))
			for k in 4:
				var p := Vector3((k % 2 - 0.5) * s * 0.5, 0, (k / 2 - 0.5) * s * 0.5)
				_mi(b, _ccyl(s * 0.24, 1.2), label, p + Vector3(0, 0.6, 0))
				_mi(b, _ccyl(s * 0.24, 1.2), label, p + Vector3(0, 1.8, 0))
		3:  # 반찬통 2단
			h = 2.6
			var lids := [Color(0.25, 0.4, 0.8), Color(0.9, 0.4, 0.45), Color(0.35, 0.7, 0.45), Color(0.95, 0.7, 0.3)]
			var fills := [Color(0.85, 0.45, 0.35), Color(0.6, 0.8, 0.4), Color(0.97, 0.93, 0.85), Color(0.95, 0.75, 0.4)]
			var glass_m: StandardMaterial3D = _cached("tupglass", func(): return glass(Color(0.95, 0.97, 1.0, 0.3)))
			for k in 2:
				var y := k * 1.3
				_mi(b, _cbox(Vector3(s * 0.9, 0.7, s * 0.9)), _cmat(fills[rng.randi() % 4], 0.8), Vector3(0, y + 0.4, 0))
				_mi(b, _cbox(Vector3(s, 1.15, s)), glass_m, Vector3(0, y + 0.575, 0))
				_mi(b, _cbox(Vector3(s + 0.08, 0.15, s + 0.08)), _cmat(lids[rng.randi() % 4], 0.3), Vector3(0, y + 1.22, 0))
		4:  # 치즈 바퀴
			h = 2.0
			_mi(b, _ccyl(s * 0.48, 2.0), _cmat(Color(1.0, 0.8, 0.3), 0.5), Vector3(0, 1.0, 0))
			_mi(b, _ccyl(s * 0.485, 0.25), _cmat(Color(0.85, 0.45, 0.15), 0.5), Vector3(0, 1.88, 0))
			for k in 4:
				var a := k * 1.7 + rng.randf()
				_mi(b, _csph(0.22), _cmat(Color(0.88, 0.62, 0.15)), Vector3(cos(a) * s * 0.47, 0.5 + k * 0.33, sin(a) * s * 0.47), Vector3.ZERO, Vector3(1, 1, 1))
		5:  # 병 셋
			h = 3.4
			var cols := [Color(0.3, 0.6, 0.35, 0.85), Color(0.95, 0.5, 0.2, 0.9), Color(0.6, 0.15, 0.2, 0.9)]
			for k in 3:
				var a := k * TAU / 3.0
				var p := Vector3(cos(a), 0, sin(a)) * s * 0.24
				var c: Color = cols[(k + rng.randi()) % 3]
				_mi(b, _ccyl(s * 0.21, 2.6), _cmat(c, 0.15), p + Vector3(0, 1.3, 0))
				_mi(b, _ccyl(s * 0.1, 0.8), _cmat(c, 0.15), p + Vector3(0, 3.0, 0))
				_mi(b, _ccyl(s * 0.215, 0.8), _cmat(Color(0.98, 0.96, 0.9), 0.6), p + Vector3(0, 1.2, 0))
		6:  # 두부 위 양배추
			h = 2.2
			_mi(b, _cbox(Vector3(s, 1.0, s)), _cmat(Color(0.97, 0.96, 0.9), 0.85), Vector3(0, 0.5, 0))
			_mi(b, _csph(s * 0.45), _cmat(Color(0.55, 0.8, 0.4), 0.7), Vector3(0, 1.0 + s * 0.4, 0), Vector3.ZERO, Vector3(1, 0.85, 1))
			h = 1.0 + s * 0.78
		7:  # 음료 캔 피라미드
			h = 3.2
			var cans := [Color(0.85, 0.15, 0.15), Color(0.15, 0.45, 0.85), Color(0.2, 0.7, 0.35), Color(0.95, 0.75, 0.2)]
			for k in 4:
				var p := Vector3((k % 2 - 0.5) * s * 0.5, 0.8, (k / 2 - 0.5) * s * 0.5)
				_mi(b, _ccyl(s * 0.22, 1.6), _cmat(cans[(k + rng.randi()) % 4], 0.2, 0.6), p)
			_mi(b, _ccyl(s * 0.22, 1.6), _cmat(cans[rng.randi() % 4], 0.2, 0.6), Vector3(0, 2.4, 0))
		_:  # 달걀판 탑 (포장된 달걀은 꺼낼 수 없다)
			h = 2.1
			var carton := _cmat(Color(0.84, 0.76, 0.62), 0.9)
			var egg := _cmat(Color(0.99, 0.95, 0.88), 0.35)
			_mi(b, _cbox(Vector3(s, 1.6, s)), _cmat(Color(0.75, 0.62, 0.45), 0.9), Vector3(0, 0.8, 0))
			_mi(b, _cbox(Vector3(s, 0.3, s)), carton, Vector3(0, 1.75, 0))
			for k in 4:
				var p := Vector3((k % 2 - 0.5) * s * 0.5, 2.0, (k / 2 - 0.5) * s * 0.5)
				_mi(b, _csph(0.32), egg, p, Vector3.ZERO, Vector3(1, 1.25, 1))
	h = maxf(h, 2.0)
	# 미로 소품은 수백 개라 멀리 있는 것은 그리지 않는다 (카메라 기준 55 이상)
	for c in b.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			mi.visibility_range_end = 55.0
			mi.visibility_range_end_margin = 6.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_box_col(b, Vector3(cell, h, cell), Vector3(0, h * 0.5, 0))
	lv.record_map(Rect2(center.x - cell * 0.5, center.z - cell * 0.5, cell, cell), h)
	return b
