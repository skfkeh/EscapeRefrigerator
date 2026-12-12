extends CanvasLayer
class_name Hud
## 화면 UI: 층 이름, 체온/기력 게이지, 힌트, 가운데 메시지, 페이드, 타이틀 화면.

var player: MousePlayer

var _floor_label: Label
var _zone_label: Label
var _warmth_bar: ProgressBar
var _warmth_fill: StyleBoxFlat
var _stamina_bar: ProgressBar
var _hint_panel: PanelContainer
var _hint_label: Label
var _hint_time := 0.0
var _center_label: Label
var _center_time := 0.0
var _fade: ColorRect
var _title: Control

const COLD := Color(0.35, 0.65, 1.0)
const WARM := Color(1.0, 0.6, 0.25)


func _ready() -> void:
	add_to_group("hud")
	layer = 10

	# 왼쪽 위: 층 정보 + 게이지
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.1, 0.18, 0.55), 12))
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	_floor_label = _label(v, "", 30, Color.WHITE)
	_zone_label = _label(v, "", 16, Color(0.75, 0.88, 1.0))
	_warmth_bar = _bar(v, "체온")
	_warmth_fill = _warmth_bar.get_theme_stylebox("fill") as StyleBoxFlat
	_stamina_bar = _bar(v, "기력")
	(_stamina_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.55, 0.85, 0.45)

	# 오른쪽 아래: 조작법
	var help := Label.new()
	help.text = "WASD 이동 · Shift 달리기 · Space 점프 · 마우스/Q E 카메라 · R 층 다시 시작 · Esc 커서"
	help.add_theme_font_size_override("font_size", 13)
	help.add_theme_color_override("font_color", Color(0.1, 0.15, 0.25, 0.75))
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.position -= Vector2(16, 10)
	add_child(help)

	# 아래 가운데: 힌트
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.88), 14))
	_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_panel.offset_bottom = -48
	_hint_panel.modulate.a = 0.0
	add_child(_hint_panel)
	_hint_label = _label(_hint_panel, "", 20, Color(0.12, 0.16, 0.28))

	# 가운데 메시지
	_center_label = Label.new()
	_center_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_label.add_theme_font_size_override("font_size", 46)
	_center_label.add_theme_color_override("font_color", Color.WHITE)
	_center_label.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.2))
	_center_label.add_theme_constant_override("outline_size", 10)
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center_label)

	# 페이드
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.04, 0.08, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	_build_title()


func _build_title() -> void:
	_title = ColorRect.new()
	(_title as ColorRect).color = Color(0.05, 0.12, 0.22, 0.82)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	var t := _label(v, "냉장고 탈출", 72, Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := _label(v, "천장에서 떨어진 작은 생쥐, 10층 냉장실에서 1층 환풍구까지", 22, Color(0.75, 0.88, 1.0))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	v.add_child(gap)
	var k := _label(v, "클릭 또는 Enter 로 시작", 26, Color(1.0, 0.85, 0.45))
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := _label(v, "WASD 이동   Shift 달리기   Space 점프   마우스 카메라\n물건에 몸을 대고 걸으면 밀 수 있다 · 체온이 0이 되면 기절한다", 16, Color(0.8, 0.85, 0.92))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func hide_title() -> void:
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_title.hide)


func set_floor(n: int, title: String) -> void:
	_floor_label.text = "%d층 · %s" % [n, LevelBase.zone_name(n)]
	_zone_label.text = title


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


func _process(delta: float) -> void:
	if player:
		_warmth_bar.value = player.warmth
		_stamina_bar.value = player.stamina
		_warmth_fill.bg_color = COLD.lerp(WARM, player.warmth / 100.0)

	_hint_time -= delta
	_hint_panel.modulate.a = move_toward(_hint_panel.modulate.a, 1.0 if _hint_time > 0.0 else 0.0, delta * 4.0)
	_center_time -= delta
	if _center_time <= 0.0:
		_center_label.modulate.a = move_toward(_center_label.modulate.a, 0.0, delta * 2.0)


# ---------------------------------------------------------------- widgets

func _box(c: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _bar(parent: Control, caption: String) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := _label(row, caption, 15, Color(0.9, 0.94, 1.0))
	l.custom_minimum_size = Vector2(36, 0)
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(200, 14)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.show_percentage = false
	b.max_value = 100.0
	b.value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.18)
	bg.set_corner_radius_all(7)
	var fill := StyleBoxFlat.new()
	fill.bg_color = WARM
	fill.set_corner_radius_all(7)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	row.add_child(b)
	return b
