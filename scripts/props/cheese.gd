extends Area3D
class_name Cheese
## 반짝이는 치즈 조각: 먹으면 치즈 +1, 체온 회복.

var warm := 15.0
var _t := 0.0
var _visual: Node3D


func _ready() -> void:
	monitorable = false
	_t = randf() * 6.0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	cs.shape = sh
	cs.position.y = 0.4
	add_child(cs)
	body_entered.connect(_on_enter)

	_visual = Node3D.new()
	_visual.position.y = 0.4
	add_child(_visual)
	_visual.add_child(Food.cheese_wedge_mesh(0.5))

	var sparkle := CPUParticles3D.new()
	sparkle.amount = 10
	sparkle.lifetime = 1.2
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 0.45
	sparkle.gravity = Vector3(0, 0.4, 0)
	sparkle.initial_velocity_min = 0.0
	sparkle.initial_velocity_max = 0.1
	sparkle.scale_amount_min = 0.5
	sparkle.scale_amount_max = 1.0
	var star := SphereMesh.new()
	star.radius = 0.03
	star.height = 0.06
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.95, 0.6)
	star.material = m
	sparkle.mesh = star
	sparkle.position.y = 0.4
	add_child(sparkle)

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.85, 0.4)
	glow.light_energy = 0.6
	glow.omni_range = 1.6
	glow.position.y = 0.5
	add_child(glow)


func _process(delta: float) -> void:
	_t += delta
	_visual.rotation.y += delta * 1.6
	_visual.position.y = 0.4 + sin(_t * 2.5) * 0.07


func _on_enter(body: Node3D) -> void:
	if body is MousePlayer:
		(body as MousePlayer).eat(warm)
		queue_free()
