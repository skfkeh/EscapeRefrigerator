extends CanvasLayer
class_name Hud
## 컨셉 이미지 스타일 UI
##  왼쪽 위: 생쥐 초상화(실시간 3D) + 체온 링 + 하트
##  오른쪽 위: 치즈 카운터, 미니맵
##  오른쪽 아래: 버튼 안내 (A 점프 / B 공격), 아래 가운데: 말풍선 힌트

var player: MousePlayer
var level: LevelBase

var _portrait: PortraitRing
var _hearts: HeartRow
var _floor_label: Label
var _cheese_label: Label
var _map: MiniMap
var _btn_jump: Label
var _btn_attack: Label
var _key_jump: Label
var _key_attack: Label
var _key_carry: Label
var _btn_carry: Label
var _hint_panel: PanelContainer
var _hint_label: Label
var _hint_time := 0.0
var _center_label: Label
var _center_time := 0.0
var _fade: ColorRect
var _title: Control
var _gamepad := false
var _last_cheese := -1
var _cheese_pop := 0.0

const INK := Color(0.2, 0.17, 0.28)
const PANEL := Color(0.18, 0.15, 0.26, 0.55)


func _ready() -> void:
	add_to_group("hud")
	layer = 10

	# ── 왼쪽 위: 초상화 + 하트
	_portrait = PortraitRing.new()
	_portrait.position = Vector2(22, 18)
	_portrait.size = Vector2(124, 124)
	add_child(_portrait)

	_hearts = HeartRow.new()
	_hearts.position = Vector2(158, 34)
	_hearts.size = Vector2(170, 48)
	add_child(_hearts)

	_floor_label = _label(self, "", 20, Color.WHITE)
	_floor_label.position = Vector2(162, 88)
	_outline(_floor_label, 6)

	# ── 오른쪽 위: 미니맵 + 치즈 카운터
	_map = MiniMap.new()
	_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_map.offset_left = -232
	_map.offset_right = -22
	_map.offset_top = 22
	_map.offset_bottom = 182
	add_child(_map)

	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _box(PANEL, 28, 14, 6))
	pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pill.offset_right = -250
	pill.offset_top = 32
	pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)
	var icon := CheeseIcon.new()
	icon.custom_minimum_size = Vector2(46, 40)
	row.add_child(icon)
	_cheese_label = _label(row, "× 0", 30, Color.WHITE)

	# ── 오른쪽 아래: 버튼 안내
	var btns := VBoxContainer.new()
	btns.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btns.offset_right = -24
	btns.offset_bottom = -24
	btns.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btns.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btns.add_theme_constant_override("separation", 10)
	add_child(btns)
	var j := _button_pill(btns, "A", "점프")
	_key_jump = j[0]
	_btn_jump = j[1]
	var a := _button_pill(btns, "B", "공격")
	_key_attack = a[0]
	_btn_attack = a[1]
	var c := _button_pill(btns, "Y", "들기")
	_key_carry = c[0]
	_btn_carry = c[1]

	# ── 아래 가운데: 힌트 말풍선
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", _box(Color(1, 0.98, 0.96, 0.93), 22, 22, 12))
	_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_panel.offset_bottom = -40
	_hint_panel.modulate.a = 0.0
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_panel)
	_hint_label = _label(_hint_panel, "", 22, INK)

	# ── 가운데 큰 글씨
	_center_label = Label.new()
	_center_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_label.add_theme_font_size_override("font_size", 56)
	_center_label.add_theme_color_override("font_color", Color.WHITE)
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline(_center_label, 14)
	add_child(_center_label)

	_fade = ColorRect.new()
	_fade.color = Color(0.08, 0.05, 0.1, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	_build_title()


func _build_title() -> void:
	_title = Control.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title)
	var bg := ColorRect.new()
	bg.color = Color(0.25, 0.16, 0.3, 0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	var t := _label(v, "냉장고 탈출", 104, Color(1.0, 0.92, 0.6))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(t, 22, Color(0.45, 0.2, 0.25))
	var s := _label(v, "천장에서 떨어진 작은 생쥐의 대모험", 28, Color.WHITE)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(s, 8)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 40)
	v.add_child(gap)
	var k := _label(v, "클릭 또는 Enter 로 시작", 32, Color(1.0, 0.85, 0.45))
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(k, 8)
	var tw := create_tween().set_loops()
	tw.tween_property(k, "modulate:a", 0.35, 0.8)
	tw.tween_property(k, "modulate:a", 1.0, 0.8)
	var h := _label(v, "WASD 이동 · Shift 달리기 · Space 점프 · 클릭 꼬리치기 · E 들기/놓기 · 마우스 카메라 · R 층 다시 시작", 18, Color(0.95, 0.92, 1.0))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(h, 6)


func hide_title() -> void:
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_title.hide)


func set_level(lv: LevelBase, n: int) -> void:
	level = lv
	_map.level = lv
	if lv:
		_floor_label.text = "%d층 · %s" % [n, LevelBase.zone_name(n)]
	else:
		_floor_label.text = "%d층" % n


func show_hint(text: String, duration := 4.5) -> void:
	_hint_label.text = text
	_hint_time = duration


func show_center(text: String, duration := 2.0) -> void:
	_center_label.text = text
	_center_time = duration
	_center_label.modulate.a = 1.0


func fade_to(alpha: float, time := 0.6) -> Tween:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, time)
	return tw


func _input(event: InputEvent) -> void:
	var pad := _gamepad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if pad != _gamepad:
		_gamepad = pad
		_key_jump.text = "A" if pad else "Space"
		_key_attack.text = "B" if pad else "클릭"
		_key_carry.text = "Y" if pad else "E"


func _process(delta: float) -> void:
	if player:
		_portrait.warmth = player.warmth / 100.0
		_portrait.stamina = player.stamina / 100.0
		_portrait.hurt = player.hp < MousePlayer.MAX_HP and player._invuln > 0.0
		_portrait.mood = _mood()
		_hearts.hp = player.hp
		_hearts.max_hp = MousePlayer.MAX_HP
		_map.player = player
		_btn_carry.text = "내려놓기" if player.carrying else "들기"
		if player.cheese != _last_cheese:
			if _last_cheese >= 0 and player.cheese > _last_cheese:
				_cheese_pop = 1.0
			_last_cheese = player.cheese
			_cheese_label.text = "× %d" % player.cheese
	_cheese_pop = move_toward(_cheese_pop, 0.0, delta * 4.0)
	_cheese_label.scale = Vector2.ONE * (1.0 + 0.3 * _cheese_pop)
	_cheese_label.pivot_offset = _cheese_label.size * 0.5

	_hint_time -= delta
	_hint_panel.modulate.a = move_toward(_hint_panel.modulate.a, 1.0 if _hint_time > 0.0 else 0.0, delta * 4.0)
	_center_time -= delta
	if _center_time <= 0.0:
		_center_label.modulate.a = move_toward(_center_label.modulate.a, 0.0, delta * 2.0)


## 상황에 맞는 표정 고르기 (우선순위 순)
func _mood() -> String:
	var now := Time.get_ticks_msec()
	if player.fainted:
		return "sleep"
	if player._invuln > 0.0 and player.hp < MousePlayer.MAX_HP:
		return "surprised"
	if now - player.last_eat_ms < 900:
		return "cheese"
	if now - player.last_attack_ms < 500:
		return "angry"
	if player.warmth < 30.0:
		return "worried"
	if player.hp == 1:
		return "grumpy"
	if player.stamina < 25.0:
		return "worried"
	return "normal"


# ---------------------------------------------------------------- helpers

func _box(c: Color, radius: int, mx := 16, my := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	sb.anti_aliasing = true
	return sb


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _outline(l: Label, size: int, c := Color(0.25, 0.15, 0.3, 0.85)) -> void:
	l.add_theme_color_override("font_outline_color", c)
	l.add_theme_constant_override("outline_size", size)


func _button_pill(parent: Control, key: String, action: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(PANEL, 26, 8, 6))
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	parent.add_child(p)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var kp := PanelContainer.new()
	var ks := _box(Color(0.98, 0.97, 1.0), 20, 10, 2)
	kp.add_theme_stylebox_override("panel", ks)
	kp.custom_minimum_size = Vector2(40, 40)
	r.add_child(kp)
	var kl := _label(kp, key, 22, INK)
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var al := _label(r, action, 24, Color.WHITE)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(6, 0)
	r.add_child(pad)
	kl.text = {"A": "Space", "B": "클릭", "Y": "E"}.get(key, key)
	return [kl, al]


# ================================================================ widgets

## 캐릭터 시트의 얼굴 그림 + 체온 링 + 기력 링. 상황에 따라 표정이 바뀐다.
class PortraitRing extends Control:
	const FACES := {
		"normal": preload("res://assets/character/front_face.png"),
		"happy": preload("res://assets/character/happy.png"),
		"laugh": preload("res://assets/character/laugh.png"),
		"surprised": preload("res://assets/character/surprised.png"),
		"angry": preload("res://assets/character/angry.png"),
		"worried": preload("res://assets/character/worried.png"),
		"grumpy": preload("res://assets/character/grumpy.png"),
		"sleep": preload("res://assets/character/sleep.png"),
		"cheese": preload("res://assets/character/cheese.png"),
	}
	var warmth := 1.0
	var stamina := 1.0
	var hurt := false
	var mood := "normal"
	var _tex: TextureRect
	var _mask: CircleMask
	var _shown := ""
	var _pop := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 동그란 창 안에만 얼굴이 보이도록 원형 마스크 안에 얼굴 그림을 넣는다
		_mask = CircleMask.new()
		_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_mask)
		_tex = TextureRect.new()
		_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mask.add_child(_tex)

	func _process(delta: float) -> void:
		if mood != _shown:
			_shown = mood
			_tex.texture = FACES.get(mood, FACES["normal"])
			_pop = 1.0
		_pop = move_toward(_pop, 0.0, delta * 5.0)
		var inset := 12.0
		_mask.position = Vector2(inset, inset)
		_mask.size = size - Vector2(inset, inset) * 2.0
		var k := 1.0 + 0.08 * _pop
		_tex.size = _mask.size * 1.05 * k
		_tex.position = (_mask.size - _tex.size) * 0.5 + Vector2(0, 4)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c + Vector2(0, 3), r, Color(0.2, 0.1, 0.2, 0.25))
		draw_circle(c, r, Color(0.96, 0.88, 0.8))
		draw_circle(c, r - 12.0, Color(0.98, 0.9, 0.86) if not hurt else Color(1.0, 0.62, 0.58))
		var warm_c := Color(0.35, 0.65, 1.0).lerp(Color(1.0, 0.55, 0.2), warmth)
		draw_arc(c, r - 6.0, 0, TAU, 64, Color(0.45, 0.38, 0.5, 0.45), 8.0, true)
		draw_arc(c, r - 6.0, -PI / 2, -PI / 2 + TAU * warmth, 64, warm_c, 8.0, true)
		if stamina < 0.995:
			draw_arc(c, r + 7.0, -PI / 2, -PI / 2 + TAU * stamina, 64, Color(0.55, 0.9, 0.45, 0.95), 5.0, true)


## 원형 마스크 (자식은 이 원 안에만 그려진다)
class CircleMask extends Control:
	func _draw() -> void:
		draw_circle(size * 0.5, size.x * 0.5, Color.WHITE)


## 하트 (가득/빈)
class HeartRow extends Control:
	var hp := 3
	var max_hp := 3
	var _shown := 3
	var _bump := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if hp != _shown:
			_bump = 1.0
			_shown = hp
		_bump = move_toward(_bump, 0.0, delta * 3.0)
		queue_redraw()

	func _heart(center: Vector2, s: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 48:
			var t := i / 48.0 * TAU
			var x := 16.0 * pow(sin(t), 3)
			var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
			pts.append(center + Vector2(x, y) * s)
		return pts

	func _draw() -> void:
		for i in max_hp:
			var center := Vector2(26 + i * 52, 24)
			var s := 1.3
			if i == hp - 1 or i == hp:
				s *= 1.0 + 0.25 * _bump
			draw_colored_polygon(_heart(center + Vector2(0, 3), s * 1.08), Color(0.3, 0.1, 0.15, 0.35))
			draw_colored_polygon(_heart(center, s * 1.12), Color(1, 1, 1))
			if i < hp:
				draw_colored_polygon(_heart(center, s), Color(0.9, 0.16, 0.2))
				draw_circle(center + Vector2(-8, -8) * s / 1.3, 4.0, Color(1, 0.75, 0.75, 0.9))
			else:
				draw_colored_polygon(_heart(center, s), Color(0.55, 0.5, 0.58))


## 치즈 아이콘 (2D)
class CheeseIcon extends Control:
	func _draw() -> void:
		var o := Vector2(4, 6)
		var tri := PackedVector2Array([o + Vector2(0, 28), o + Vector2(38, 28), o + Vector2(38, 4)])
		var top := PackedVector2Array([o + Vector2(0, 28), o + Vector2(38, 4), o + Vector2(30, 0), o + Vector2(-4, 22)])
		draw_colored_polygon(top, Color(1.0, 0.9, 0.45))
		draw_colored_polygon(tri, Color(1.0, 0.76, 0.2))
		draw_circle(o + Vector2(26, 20), 3.5, Color(0.88, 0.58, 0.12))
		draw_circle(o + Vector2(33, 13), 2.5, Color(0.88, 0.58, 0.12))
		draw_circle(o + Vector2(14, 15), 2.5, Color(0.95, 0.75, 0.25))


## 미니맵: 플레이어 주변을 위에서 본 모습 (위쪽 = 냉장고 안쪽 벽)
class MiniMap extends Control:
	var level: LevelBase
	var player: MousePlayer
	const SCALE := 3.2

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _to_screen(p: Vector2, center: Vector2) -> Vector2:
		return size * 0.5 + (p - center) * SCALE

	func _rect(r: Rect2, center: Vector2) -> Rect2:
		return Rect2(_to_screen(r.position, center), r.size * SCALE)

	func _draw() -> void:
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.2, 0.17, 0.28, 0.6)
		bg.set_corner_radius_all(24)
		draw_style_box(bg, Rect2(Vector2.ZERO, size))
		if level == null or player == null:
			return
		var center := Vector2(player.global_position.x, player.global_position.z)
		var shelf := Rect2(-LevelBase.W, -LevelBase.D, LevelBase.W * 2, LevelBase.D * 2)
		draw_rect(_rect(shelf, center), Color(0.82, 0.8, 0.88, 0.85))
		for h in level.map_holes:
			draw_rect(_rect(h, center), Color(0.15, 0.12, 0.2, 0.9))
		for e in level.map_rects:
			var r: Rect2 = e[0]
			var top: float = e[1]
			if top < 0.25:
				continue
			var shade := clampf(1.0 - top / 4.0, 0.25, 0.85)
			draw_rect(_rect(r, center), Color(shade, shade * 0.97, shade * 1.05, 0.95))
		if level.map_exit.size.x > 0.0:
			var er := _rect(level.map_exit, center)
			draw_rect(er.grow(2), Color(0.5, 0.85, 1.0, 0.5 + 0.4 * sin(Time.get_ticks_msec() * 0.006)))
		for cp in level.map_checkpoints:
			draw_circle(_to_screen(cp, center), 3.5, Color(1.0, 0.82, 0.3))
		for m in level.get_tree().get_nodes_in_group("enemy"):
			var mp := (m as Node3D).global_position
			draw_circle(_to_screen(Vector2(mp.x, mp.z), center), 3.0, Color(0.45, 0.75, 0.35))
		# 플레이어 화살표
		var yaw := player.model.rotation.y
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(-fwd.y, fwd.x)
		var p := size * 0.5
		var arrow := PackedVector2Array([p + fwd * 10, p - fwd * 6 + side * 7, p - fwd * 2, p - fwd * 6 - side * 7])
		draw_colored_polygon(arrow, Color(1.0, 0.85, 0.2))
		draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.4, 0.25, 0.1), 1.5, true)
