class_name Shadowling extends CharacterBody2D

signal defeated(enemy: Shadowling)
signal health_updated(enemy: Shadowling, current: int, maximum: int)

@export var enemy_kind: String = "shadow"

var player: Player = null
var max_health: int = 3
var move_speed: float = 54.0
var chase_range: float = 135.0
@export var contact_range: float = 35.0
var contact_damage: int = 1
var knockback_strength: float = 135.0
var knockback_decay: float = 480.0
var separation_radius: float = 22.0
var stuck_timeout: float = 0.35
@export var body_scale: float = 1.0
var enemy_name: String = "Sombra errante"
var body_color: Color = Color(0.22, 0.18, 0.33, 0.95)
var eye_color: Color = Color(0.82, 0.14, 0.24, 1.0)
var is_boss: bool = false
var frozen: bool = false

var health: int = 0
var attack_cooldown: float = 0.0
var wander_timer: float = 0.0
var wander_direction: Vector2 = Vector2.ZERO
var is_dead: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var knockback_velocity: Vector2 = Vector2.ZERO
var body_polygon: Polygon2D
var eye_left: Polygon2D
var eye_right: Polygon2D
var previous_position: Vector2 = Vector2.ZERO
var stuck_time: float = 0.0
var sidestep_direction: Vector2 = Vector2.ZERO


func setup(kind: String, target: Player) -> Shadowling:
	enemy_kind = kind
	player = target
	_apply_kind_profile()
	return self


func _ready() -> void:
	_apply_kind_profile()
	add_to_group("enemies")
	if is_boss:
		add_to_group("boss_enemy")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true) # Enemigo
	set_collision_mask_value(1, true)  # Jugador
	set_collision_mask_value(2, true)  # Otros enemigos
	set_collision_mask_value(5, true)  # Paredes
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	health = max_health
	rng.randomize()
	_build_visuals()
	_pick_new_direction()
	previous_position = global_position
	health_updated.emit(self, health, max_health)


func _physics_process(delta: float) -> void:
	if is_dead or frozen:
		return

	if attack_cooldown > 0.0:
		attack_cooldown = maxf(0.0, attack_cooldown - delta)

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player

	var desired_velocity: Vector2 = Vector2.ZERO
	if player != null and not player.is_defeated:
		var to_player: Vector2 = player.global_position - global_position
		var distance: float = to_player.length()
		
		if distance <= chase_range:
			# LÓGICA DE PERSECUCIÓN ACTIVA
			var speed_multiplier: float = 1.0
			if enemy_kind == "stalker":
				speed_multiplier = 1.25 if fmod(Time.get_ticks_msec() / 180.0, 2.0) > 1.0 else 0.78
			elif is_boss and health <= max_health / 2.0:
				speed_multiplier = 1.18
			
			desired_velocity = to_player.normalized() * move_speed * speed_multiplier
			
			# Ralentizacion tactica durante el cooldown para dar aire al jugador
			if attack_cooldown > 0.0:
				desired_velocity *= 0.45 
			
			if distance <= contact_range and attack_cooldown <= 0.0:
				var attack_push: Vector2 = to_player.normalized()
				var push_strength: float = 95.0 if is_boss else 75.0
				player.take_damage(contact_damage, attack_push * push_strength)
				
				# REBOTE DE ATAQUE (Reculada) 
				# El enemigo salta hacia atras con fuerza tras el impacto
				knockback_velocity = -attack_push * 160.0
				attack_cooldown = 1.15 if is_boss else 0.90
		else:
			# MERODEANDO (Fuera de rango)
			wander_timer -= delta
			if wander_timer <= 0.0:
				_pick_new_direction()
			desired_velocity = wander_direction * (move_speed * 0.55)
	else:
		wander_timer -= delta
		if wander_timer <= 0.0:
			_pick_new_direction()
		desired_velocity = wander_direction * (move_speed * 0.55)

	desired_velocity += _compute_separation_force() * move_speed * 1.25
	if stuck_time > 0.0:
		desired_velocity += sidestep_direction * move_speed * 0.9

	velocity = desired_velocity + knockback_velocity
	move_and_slide()
	var world: WorldController = get_tree().get_first_node_in_group("world_controller") as WorldController
	if world != null:
		global_position = world.clamp_position_to_play_area(global_position, 14.0)
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
	_update_stuck_recovery(delta, desired_velocity)


func _compute_separation_force() -> Vector2:
	var push: Vector2 = Vector2.ZERO
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == self or not is_instance_valid(enemy):
			continue
		if not (enemy is Node2D):
			continue
		var enemy_node: Node2D = enemy as Node2D
		var offset: Vector2 = global_position - enemy_node.global_position
		var distance: float = offset.length()
		if distance <= 0.001 or distance >= separation_radius:
			continue
		push += offset.normalized() * ((separation_radius - distance) / separation_radius)
	return push.limit_length(1.0)


func _update_stuck_recovery(delta: float, desired_velocity: Vector2) -> void:
	var moved_distance: float = global_position.distance_to(previous_position)
	if desired_velocity.length() > 8.0 and moved_distance < 0.45:
		stuck_time += delta
		if stuck_time >= stuck_timeout:
			var basis: Vector2 = desired_velocity.normalized()
			sidestep_direction = Vector2(-basis.y, basis.x)
			if rng.randf() < 0.5:
				sidestep_direction *= -1.0
			stuck_time = 0.18
	else:
		stuck_time = maxf(0.0, stuck_time - delta * 2.0)
		if moved_distance > 1.2:
			sidestep_direction = sidestep_direction.move_toward(Vector2.ZERO, delta * 6.0)
	previous_position = global_position


func is_alive() -> bool:
	return not is_dead


func set_frozen(value: bool) -> void:
	frozen = value
	if frozen:
		velocity = Vector2.ZERO


func take_damage(amount: int, knockback_direction: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return

	health = maxi(0, health - amount)
	health_updated.emit(self, health, max_health)
	if body_polygon != null:
		body_polygon.color = Color(0.95, 0.45, 0.45, 0.95)
	if knockback_direction != Vector2.ZERO:
		var push_strength: float = knockback_strength
		if knockback_direction.length() > 1.05:
			push_strength = knockback_direction.length()
		knockback_velocity = knockback_direction.normalized() * push_strength

	if health <= 0:
		_die()
	else:
		var timer: SceneTreeTimer = get_tree().create_timer(0.12)
		timer.timeout.connect(_restore_color)


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	if body_polygon != null:
		body_polygon.color = Color(0.35, 0.35, 0.43, 0.6)
	if eye_left != null:
		eye_left.visible = false
	if eye_right != null:
		eye_right.visible = false
	defeated.emit(self)
	var timer: SceneTreeTimer = get_tree().create_timer(0.35)
	timer.timeout.connect(queue_free)


func _restore_color() -> void:
	if body_polygon != null and not is_dead:
		body_polygon.color = body_color


func _pick_new_direction() -> void:
	wander_timer = rng.randf_range(1.1, 2.4)
	var directions: Array[Vector2] = [
		Vector2.LEFT,
		Vector2.RIGHT,
		Vector2.UP,
		Vector2.DOWN,
		Vector2(-1, -1).normalized(),
		Vector2(1, -1).normalized(),
		Vector2(-1, 1).normalized(),
		Vector2(1, 1).normalized(),
		Vector2.ZERO
	]
	wander_direction = directions[rng.randi_range(0, directions.size() - 1)]


func _apply_kind_profile() -> void:
	is_boss = false
	match enemy_kind:
		"stalker":
			enemy_name = "Acechante"
			max_health = 2
			move_speed = 78.0
			chase_range = 165.0
			contact_range = 32.0 
			contact_damage = 1
			knockback_strength = 90.0
			knockback_decay = 560.0
			separation_radius = 18.0
			stuck_timeout = 0.28
			body_scale = 0.84
			body_color = Color(0.28, 0.18, 0.46, 0.95)
			eye_color = Color(0.96, 0.2, 0.34, 1.0)
		"brute":
			enemy_name = "Bruto sombrío"
			max_health = 6
			move_speed = 38.0
			chase_range = 128.0
			contact_range = 36.0 
			contact_damage = 2
			knockback_strength = 65.0
			knockback_decay = 420.0
			separation_radius = 28.0
			stuck_timeout = 0.45
			body_scale = 1.38
			body_color = Color(0.24, 0.22, 0.28, 0.97)
			eye_color = Color(1.0, 0.42, 0.18, 1.0)
		"boss":
			enemy_name = "Avatar del Érebo"
			max_health = 18
			move_speed = 48.0
			chase_range = 185.0
			contact_range = 45.0
			contact_damage = 2
			knockback_strength = 110.0
			knockback_decay = 400.0
			separation_radius = 34.0
			stuck_timeout = 0.55
			body_scale = 1.82
			body_color = Color(0.16, 0.12, 0.22, 0.98)
			eye_color = Color(1.0, 0.18, 0.18, 1.0)
			is_boss = true
		_:
			enemy_name = "Sombra errante"
			max_health = 3
			move_speed = 54.0
			chase_range = 135.0
			contact_range = 20.0
			contact_damage = 1
			knockback_strength = 80.0
			knockback_decay = 480.0
			separation_radius = 22.0
			stuck_timeout = 0.35
			body_scale = 1.0
			body_color = Color(0.22, 0.18, 0.33, 0.95)
			eye_color = Color(0.82, 0.14, 0.24, 1.0)


func _build_visuals() -> void:
	var collision: CollisionShape2D = CollisionShape2D.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 8.0 * body_scale
	collision.shape = shape
	collision.position = Vector2(0, 4) # Base del sprite
	add_child(collision)

	body_polygon = Polygon2D.new()
	body_polygon.color = body_color
	body_polygon.polygon = PackedVector2Array([
		Vector2(0, -12),
		Vector2(10, -4),
		Vector2(8, 10),
		Vector2(0, 14),
		Vector2(-8, 10),
		Vector2(-10, -4)
	])
	body_polygon.scale = Vector2(body_scale, body_scale)
	add_child(body_polygon)

	eye_left = Polygon2D.new()
	eye_left.color = eye_color
	eye_left.polygon = PackedVector2Array([
		Vector2(-5, -2),
		Vector2(-2, -3),
		Vector2(-3, 1)
	])
	eye_left.scale = Vector2(body_scale, body_scale)
	add_child(eye_left)

	eye_right = Polygon2D.new()
	eye_right.color = eye_color
	eye_right.polygon = PackedVector2Array([
		Vector2(5, -2),
		Vector2(2, -3),
		Vector2(3, 1)
	])
	eye_right.scale = Vector2(body_scale, body_scale)
	add_child(eye_right)

	if is_boss:
		var crown: Line2D = Line2D.new()
		crown.width = 2.0
		crown.default_color = Color(0.64, 0.26, 0.22, 0.9)
		crown.points = PackedVector2Array([
			Vector2(-12, -18),
			Vector2(-4, -24),
			Vector2(0, -18),
			Vector2(6, -26),
			Vector2(12, -18)
		])
		add_child(crown)
