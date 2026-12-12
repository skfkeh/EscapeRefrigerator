extends Area3D
class_name HintZone
## 플레이어가 들어오면 화면 아래에 힌트를 띄운다.

var text := ""
var size := Vector3.ONE
var once := true
var _shown := false


func setup(p_size: Vector3, p_text: String, p_once := true) -> HintZone:
	size = p_size
	text = p_text
	once = p_once
	return self


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_enter)


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer and not (once and _shown):
		_shown = true
		get_tree().call_group("hud", "show_hint", text)
