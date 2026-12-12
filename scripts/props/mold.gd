extends CharacterBody3D
class_name Mold
## 곰팡이 뭉치 적: 두 지점 사이를 순찰하고, 닿으면 하트 1개 피해. 꼬리 치기 2번이면 사라진다.

var a := Vector3.ZERO
var b := Vector3.ZERO
var speed := 1.3
var hp := 2
var chase_range := 4.0
var _to_b := true
var _hurt := 0.0
var _visual: Node3D
var _mats: Array[StandardMaterial3D] = []
var _t := 0.0
var _dead := false


func setup(p_a: Vector3, p_b: Vector3, p_speed := 1.3) -> Mold:
	a = p_a
	b = p_b
	speed = p_speed
	return self


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemy")
	set_meta("hit_radius", 0.35)
	position = a
	_t = randf() * 5.0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.38
	cs.shape = sh
	cs.position.y = 0.38
	add_child(cs)

	_visual = Node3D.new()
	add_child(_visual)
	var greens := [Color(0.45, 0.6, 0.38), Color(0.55, 0.68, 0.42), Color(0.38, 0.52, 0.4)]
	for i in 7:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := 0.42 if i == 0 else randf_range(0.14, 0.22)
		sm.radius = r
		sm.height = r * 2.0
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = greens[i % greens.size()]
		m.roughness = 1.0
		mi.material_override = m
		_mats.append(m)
		if i == 0:
			mi.position = Vector3(0, 0.38, 0)
			mi.scale = Vector3(1.0, 0.85, 1.0)
		else:
			var ang := i * TAU / 6.0
			mi.position = Vector3(cos(ang) * 0.32, 0.55 + randf() * 0.15, sin(ang) * 0.32)
		_visual.add_child(mi)
	# 화난 눈
	for sx in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.07
		em.height = 0.14
		e.mesh = em
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color.WHITE
		e.material_override = wm
		e.position = Vector3(0.12 * sx, 0.48, -0.33)
		_visual.add_child(e)
		var pu := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.04
		pm.height = 0.08
		pu.mesh = pm
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.1, 0.05, 0.05)
		pu.material_override = bm
		pu.position = Vector3(0.12 * sx, 0.47, -0.39)
		_visual.add_child(pu)
		var brow := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(0.14, 0.03, 0.03)
		brow.mesh = brm
		brow.material_override = bm
		brow.position = Vector3(0.12 * sx, 0.57, -0.38)
		brow.rotation.z = -0.5 * sx
		_visual.add_child(brow)

	# 몸에 닿으면 피해를 주는 영역
	var hurt := Area3D.new()
	var hs := CollisionShape3D.new()
	var hsh := SphereShape3D.new()
	hsh.radius = 0.55
	hs.shape = hsh
	hs.position.y = 0.4
	hurt.add_child(hs)
	add_child(hurt)
	hurt.body_entered.connect(_on_touch)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_t += delta
	var target := b if _to_b else a
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var chasing := false
	if player:
		var d := player.global_position - global_position
		# 순찰 구간 근처의 플레이어는 쫓아간다
		if d.length() < chase_range and absf(d.y) < 1.0:
			target = player.global_position
			chasing = true
	var to := target - global_position
	to.y = 0
	if to.length() < 0.15 and not chasing:
		_to_b = not _to_b
	var v := to.normalized() * speed * (1.4 if chasing else 1.0) if to.length() > 0.05 else Vector3.ZERO
	if _hurt > 0.0:
		_hurt -= delta
		v *= 0.0
	velocity.x = v.x
	velocity.z = v.z
	velocity.y -= 15.0 * delta
	move_and_slide()
	if is_on_floor():
		velocity.y = 0
	if v.length() > 0.01:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-v.x, -v.z), 8.0 * delta)
	var squish := 1.0 + sin(_t * 8.0) * 0.08
	_visual.scale = Vector3(1.0 / squish, squish, 1.0 / squish)
	if global_position.y < -5.0:
		queue_free()


func _on_touch(body: Node3D) -> void:
	if body is MousePlayer and not _dead:
		(body as MousePlayer).damage(1, body.global_position - global_position)


func take_hit(from: Vector3) -> void:
	if _dead:
		return
	hp -= 1
	_hurt = 0.5
	var away := global_position - from
	away.y = 0
	global_position += away.normalized() * 0.6
	for m in _mats:
		m.emission_enabled = true
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = 1.5
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		for m in _mats:
			m.emission_enabled = false)
	if hp <= 0:
		_die()


func _die() -> void:
	_dead = true
	remove_from_group("hittable")
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3(1.6, 0.05, 1.6), 0.3)
	tw.tween_callback(func() -> void:
		var c := Cheese.new()
		c.position = global_position
		get_parent().add_child(c)
		queue_free())
