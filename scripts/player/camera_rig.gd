extends Node3D
class_name CameraRig
## 등 뒤 고정 카메라. 마우스 좌우(또는 Q/E, 오른쪽 스틱)로 생쥐와 함께 방향을 돌리고,
## 위아래는 좁은 범위에서만 움직여 항상 생쥐의 뒷모습이 보이게 한다. 휠로 거리 조절.

var target: Node3D
var _carry_lift := 0.0
var yaw := 0.0
var pitch := -0.38
var sensitivity := 0.004
var arm: SpringArm3D
var cam: Camera3D


func _ready() -> void:
	top_level = true
	arm = SpringArm3D.new()
	arm.spring_length = 4.8
	arm.margin = 0.15
	var s := SphereShape3D.new()
	s.radius = 0.2
	arm.shape = s
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.05
	arm.add_child(cam)
	cam.current = true
	if target is CollisionObject3D:
		arm.add_excluded_object((target as CollisionObject3D).get_rid())


func snap_to_target() -> void:
	if target:
		global_position = target.global_position + Vector3(0, 0.8, 0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		yaw -= m.relative.x * sensitivity
		pitch = clampf(pitch - m.relative.y * sensitivity, -0.85, -0.08)
	elif event is InputEventMouseButton and event.is_pressed():
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP:
			arm.spring_length = maxf(2.5, arm.spring_length - 0.3)
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			arm.spring_length = minf(9.0, arm.spring_length + 0.3)


func _process(delta: float) -> void:
	# 키보드로도 카메라 회전 (Q / E)
	yaw += (Input.get_action_strength("cam_left") - Input.get_action_strength("cam_right")) * 2.2 * delta
	if target:
		# 물건을 들고 있으면 머리 위 물건 너머로 보이도록 살짝 높인다
		var lift_goal := 0.6 if target.get("carrying") else 0.0
		_carry_lift = move_toward(_carry_lift, lift_goal, delta * 2.0)
		var goal := target.global_position + Vector3(0, 0.9 + _carry_lift, 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-12.0 * delta))
	rotation = Vector3(pitch, yaw, 0.0)
