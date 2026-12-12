extends Area3D
class_name WindZone
## 송풍구 바람: 안에 있는 동안 플레이어를 push 방향으로 민다.
## period > 0 이면 on_time 동안 불고 나머지는 쉰다 (타이밍 퍼즐).

var size := Vector3.ONE
var push := Vector3.ZERO
var period := 0.0
var on_time := 0.0
var active := true
var _t := 0.0
var _particles: CPUParticles3D


func setup(p_size: Vector3, p_push: Vector3, p_period := 0.0, p_on_time := 0.0) -> WindZone:
	size = p_size
	push = p_push
	period = p_period
	on_time = p_on_time
	return self


func _ready() -> void:
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)
	body_entered.connect(func(b: Node3D) -> void:
		if b is MousePlayer: (b as MousePlayer).enter_zone(self))
	body_exited.connect(func(b: Node3D) -> void:
		if b is MousePlayer: (b as MousePlayer).exit_zone(self))

	_particles = CPUParticles3D.new()
	_particles.amount = int(clampf(size.x * size.z * 0.6, 20, 160))
	_particles.lifetime = 1.2
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = size * 0.5
	_particles.direction = push.normalized()
	_particles.spread = 6.0
	_particles.gravity = Vector3.ZERO
	_particles.initial_velocity_min = push.length() * 1.2
	_particles.initial_velocity_max = push.length() * 1.8
	var streak := BoxMesh.new()
	streak.size = Vector3(0.02, 0.35, 0.02)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.95, 1.0, 0.6)
	streak.material = m
	_particles.mesh = streak
	_particles.particle_flag_align_y = true
	add_child(_particles)


func _physics_process(delta: float) -> void:
	if period <= 0.0:
		return
	_t = fmod(_t + delta, period)
	var on := _t < on_time
	if on != active:
		active = on
		_particles.emitting = on
