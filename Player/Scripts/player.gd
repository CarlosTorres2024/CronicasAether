class_name Player extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal sword_level_changed(level: int)
signal message_requested(text: String, duration: float)
signal interaction_prompt(text: String)
signal interaction_cleared()
signal player_died()
signal skills_changed(dash_ready: bool, pulse_ready: bool, dash_unlocked: bool, pulse_unlocked: bool)

@export var max_health: int = 10
@export var base_attack_damage: int = 1
@export var interact_radius: float = 30.0
@export var attack_range: float = 45.0
@export var invulnerability_time: float = 0.65
@export var knockback_strength: float = 80.0
@export var knockback_decay: float = 560.0
@export var dash_speed: float = 270.0
@export var dash_time: float = 0.16
@export var dash_cooldown: float = 3.2
@export var pulse_radius: float = 58.0
@export var pulse_cooldown: float = 6.0
@export var hit_sound: AudioStream = preload("res://Player/Audio/Hit7.wav")

var cardinal_direction: Vector2 = Vector2.DOWN
var direction: Vector2 = Vector2.ZERO
var health: int = 0
var sword_level: int = 1
var attack_damage: float = 1.0
var attack_bonus: int = 0
var controls_locked: bool = false
var is_defeated: bool = false
var invulnerability_left: float = 0.0
var current_interactable: Node = null
var knockback_velocity: Vector2 = Vector2.ZERO
var dash_velocity: Vector2 = Vector2.ZERO
var dash_time_left: float = 0.0
var dash_cooldown_left: float = 0.0
var pulse_cooldown_left: float = 0.0
var dash_unlocked: bool = true
var pulse_unlocked: bool = true

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var state_machine: PlayerStateMachine = $StateMachine
@onready var camera: Camera2D = $Camera2D
@onready var audio_player: AudioStreamPlayer2D = $Audio/AudioStreamPlayer2D

var shake_amount: float = 0.0
var walk_time: float = 0.0
var essences_absorbed: int = 0


func absorb_essence() -> void:
	essences_absorbed += 1
	
	# Efecto visual de brillo rapido
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(2.5, 2.5, 5.0, 1.0), 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	
	# Cada 10 esencias, sube un nivel de espada
	if essences_absorbed % 10 == 0:
		sword_level += 1
		attack_damage += 0.1
		sword_level_changed.emit(sword_level)
		show_message("¡La espada de Aether resuena!", 2.8)
	
	# Efecto visual rapido de cura/brillo (opcional)
	if health < max_health and essences_absorbed % 5 == 0:
		health = min(max_health, health + 1)
		health_changed.emit(health, max_health)


func _ready() -> void:
	health = max_health
	attack_damage = base_attack_damage
	add_to_group("player")
	
	# Forzar radio de colision solido (posiblemente vacio en el tscn)
	var col_node = get_node_or_null("CollisionShape2D")
	if col_node and col_node.shape is CircleShape2D:
		col_node.shape.radius = 8.0
	
	collision_layer = 1
	collision_mask = 18
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	set_collision_layer_value(1, true)
	set_collision_mask_value(2, true) # Enemigos
	set_collision_mask_value(5, true) # Paredes (Capa 5 en project.godot)
	state_machine.Initialize(self)
	health_changed.emit(health, max_health)
	sword_level_changed.emit(sword_level)
	_emit_skill_state()


func _process(delta: float) -> void:
	if invulnerability_left > 0.0:
		invulnerability_left = maxf(0.0, invulnerability_left - delta)
		var alpha: float = 1.0
		if fmod(invulnerability_left * 14.0, 2.0) > 1.0:
			alpha = 0.5
		sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
	else:
		sprite.modulate = Color.WHITE

	if shake_amount > 0.0:
		shake_amount = maxf(0.0, shake_amount - delta * 15.0)
		camera.offset = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))
	else:
		if velocity.length() > 10.0:
			walk_time += delta * 12.0
			var bob_x = sin(walk_time * 0.5) * 2.8
			var bob_y = sin(walk_time) * 2.2
			camera.offset = Vector2(bob_x, bob_y)
		else:
			walk_time = 0.0
			camera.offset = camera.offset.move_toward(Vector2.ZERO, delta * 4.0)

	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	pulse_cooldown_left = maxf(0.0, pulse_cooldown_left - delta)
	if dash_time_left > 0.0:
		dash_time_left = maxf(0.0, dash_time_left - delta)
		if dash_time_left <= 0.0:
			dash_velocity = Vector2.ZERO
	_emit_skill_state()

	if controls_locked or is_defeated:
		direction = Vector2.ZERO
	else:
		direction = Input.get_vector("left", "right", "up", "down")
		_handle_skill_input()

	_update_interactable_prompt()


func _physics_process(delta: float) -> void:
	var final_velocity: Vector2 = velocity
	if dash_time_left > 0.0:
		final_velocity += dash_velocity
	final_velocity += knockback_velocity
	velocity = final_velocity
	move_and_slide()
	var world: WorldController = get_tree().get_first_node_in_group("world_controller") as WorldController
	if world != null:
		global_position = world.clamp_position_to_play_area(global_position, 12.0)
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked or is_defeated:
		return

	if event.is_action_pressed("interact"):
		_interact_with_target()


func _handle_skill_input() -> void:
	if Input.is_action_just_pressed("special_dash"):
		perform_blade_dash()
	if Input.is_action_just_pressed("special_pulse"):
		perform_aether_pulse()


func SetDirection() -> bool:
	if direction == Vector2.ZERO:
		return false

	var new_dir: Vector2 = cardinal_direction
	if absf(direction.x) > absf(direction.y):
		new_dir = Vector2.LEFT if direction.x < 0.0 else Vector2.RIGHT
	else:
		new_dir = Vector2.UP if direction.y < 0.0 else Vector2.DOWN

	if new_dir == cardinal_direction:
		return false

	cardinal_direction = new_dir
	sprite.scale.x = -1 if cardinal_direction == Vector2.LEFT else 1
	return true


func UpdateAnimation(state: String) -> void:
	animation_player.play(state + "_" + AnimDirection())


func AnimDirection() -> String:
	if cardinal_direction == Vector2.DOWN:
		return "down"
	elif cardinal_direction == Vector2.UP:
		return "up"
	return "side"


func PerformAttack() -> void:
	if is_defeated:
		return

	SetDirection()
	var attack_origin: Vector2 = global_position + cardinal_direction * 22.0

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.is_alive():
			continue

		var enemy_node: Node2D = enemy as Node2D
		if enemy_node == null:
			continue
		var to_enemy: Vector2 = enemy_node.global_position - attack_origin
		if to_enemy.length() > attack_range:
			continue
		if to_enemy == Vector2.ZERO:
			to_enemy = cardinal_direction
		if to_enemy.normalized().dot(cardinal_direction) < -0.25:
			continue

		if enemy.has_method("take_damage"):
			enemy.take_damage(int(attack_damage + attack_bonus), cardinal_direction)


func perform_blade_dash() -> void:
	if not dash_unlocked:
		show_message("La espada aún no responde al Tajo fugaz.", 1.2)
		return
	if dash_cooldown_left > 0.0 or dash_time_left > 0.0:
		show_message("Tajo fugaz recargándose.", 0.7)
		return
	if direction != Vector2.ZERO:
		SetDirection()
	dash_time_left = dash_time
	dash_cooldown_left = dash_cooldown
	dash_velocity = cardinal_direction * dash_speed
	knockback_velocity = Vector2.ZERO
	show_message("Tajo fugaz de Aether.", 1.0)
	_spawn_dash_effect()
	_damage_enemies_in_line(82.0, 30.0, int(attack_damage + attack_bonus + 3), 180.0)
	_emit_skill_state()


func perform_aether_pulse() -> void:
	if not pulse_unlocked:
		show_message("Necesitas más resonancia para liberar el Pulso.", 1.2)
		return
	if pulse_cooldown_left > 0.0:
		show_message("Pulso de Aether recargándose.", 0.7)
		return
	pulse_cooldown_left = pulse_cooldown
	show_message("Pulso de Aether liberado.", 1.0)
	_spawn_pulse_effect()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.is_alive():
			continue
		var enemy_node: Node2D = enemy as Node2D
		if enemy_node == null:
			continue
		var offset: Vector2 = enemy_node.global_position - global_position
		var distance: float = offset.length()
		if distance > pulse_radius:
			continue
		var push_direction: Vector2 = offset.normalized() if distance > 0.01 else cardinal_direction
		if enemy.has_method("take_damage"):
			enemy.take_damage(int(attack_damage + attack_bonus + 1), push_direction * 140.0)
	_emit_skill_state()


func _spawn_dash_effect() -> void:
	var effect: Polygon2D = Polygon2D.new()
	effect.position = cardinal_direction * 26.0
	effect.color = Color(0.5, 0.95, 1.0, 0.78)
	var side: Vector2 = Vector2(-cardinal_direction.y, cardinal_direction.x)
	effect.polygon = PackedVector2Array([
		-side * 8.0,
		cardinal_direction * 44.0,
		side * 8.0,
		cardinal_direction * 12.0
	])
	add_child(effect)
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(effect, "modulate:a", 0.0, 0.18)
	tween.parallel().tween_property(effect, "scale", Vector2(1.15, 1.15), 0.18)
	tween.finished.connect(effect.queue_free)


func _spawn_pulse_effect() -> void:
	var effect: Polygon2D = Polygon2D.new()
	effect.color = Color(0.62, 0.98, 1.0, 0.22)
	var points: PackedVector2Array = PackedVector2Array()
	var segments: int = 18
	for i in range(segments):
		var angle: float = TAU * float(i) / float(segments)
		points.append(Vector2.RIGHT.rotated(angle) * pulse_radius)
	effect.polygon = points
	add_child(effect)
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(effect, "scale", Vector2(1.22, 1.22), 0.22)
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.22)
	tween.finished.connect(effect.queue_free)


func _damage_enemies_in_line(length: float, width: float, damage: int, push_strength: float) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.is_alive():
			continue
		var enemy_node: Node2D = enemy as Node2D
		if enemy_node == null:
			continue
		var offset: Vector2 = enemy_node.global_position - global_position
		var forward: float = offset.dot(cardinal_direction)
		if forward < 0.0 or forward > length:
			continue
		var side_axis: Vector2 = Vector2(-cardinal_direction.y, cardinal_direction.x)
		var side_distance: float = absf(offset.dot(side_axis))
		if side_distance > width:
			continue
		if enemy.has_method("take_damage"):
			enemy.take_damage(damage, cardinal_direction * push_strength)


func upgrade_sword() -> void:
	sword_level += 1
	attack_damage = base_attack_damage + sword_level - 1
	if sword_level >= 2:
		dash_cooldown = 2.4
		dash_speed = 300.0
	if sword_level >= 3:
		pulse_cooldown = 4.8
		pulse_radius = 68.0
	sword_level_changed.emit(sword_level)
	_emit_skill_state()
	var extra_text: String = ""
	if sword_level == 2:
		extra_text = " Tu Tajo fugaz [X] ahora atraviesa más lejos."
	elif sword_level == 3:
		extra_text = " Tu Pulso [C] ahora cubre más área y recarga antes."
	show_message("La Espada de Aether absorbe un fragmento. Poder +1.%s" % extra_text, 3.2)


func grant_attack_bonus(amount: int) -> void:
	attack_bonus += amount
	show_message("La espada guarda una resonancia extra. Daño +%s." % amount, 3.0)


func increase_max_health(amount: int) -> void:
	max_health += amount
	health = min(max_health, health + amount)
	health_changed.emit(health, max_health)
	show_message("Tu vínculo con Aether fortalece tu cuerpo. HP máx +%s." % amount, 3.0)


func heal_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func apply_knockback(direction_value: Vector2, strength: float = -1.0) -> void:
	if direction_value == Vector2.ZERO:
		return
	var applied_strength: float = knockback_strength if strength < 0.0 else strength
	knockback_velocity = direction_value.normalized() * applied_strength


func take_damage(amount: int, knockback_direction: Vector2 = Vector2.ZERO) -> void:
	if invulnerability_left > 0.0 or is_defeated:
		return

	health = maxi(0, health - amount)
	invulnerability_left = invulnerability_time
	if knockback_direction != Vector2.ZERO:
		var applied_strength: float = knockback_strength
		if knockback_direction.length() > 1.05:
			applied_strength = knockback_direction.length()
		apply_knockback(knockback_direction, applied_strength)
	health_changed.emit(health, max_health)
	show_message("Las sombras del Érebo te hieren.", 1.2)
	
	shake_amount = 4.0
	if hit_sound != null:
		audio_player.stream = hit_sound
		audio_player.pitch_scale = randf_range(0.8, 1.2)
		audio_player.play()

	if health <= 0:
		is_defeated = true
		controls_locked = true
		velocity = Vector2.ZERO
		player_died.emit()


func show_message(text: String, duration: float = 3.0) -> void:
	message_requested.emit(text, duration)


func set_controls_locked(value: bool) -> void:
	controls_locked = value
	if controls_locked:
		direction = Vector2.ZERO
		velocity = Vector2.ZERO
		dash_velocity = Vector2.ZERO
		dash_time_left = 0.0


func _interact_with_target() -> void:
	var target: Node = _find_best_interactable()
	if target != null and target.has_method("interact"):
		target.interact(self)


func _update_interactable_prompt() -> void:
	var target: Node = _find_best_interactable()
	if target is AetherShard:
		target.interact(self)
		interaction_cleared.emit()
		return
	if target == current_interactable:
		return

	current_interactable = target
	if current_interactable != null and current_interactable.has_method("get_interaction_text"):
		interaction_prompt.emit(current_interactable.get_interaction_text())
	else:
		interaction_cleared.emit()


func _find_best_interactable() -> Node:
	var best_target: Node = null
	var best_distance: float = interact_radius

	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(node):
			continue
		if not (node is Node2D):
			continue
		if node.has_method("is_interactable") and not node.is_interactable():
			continue

		var node_2d: Node2D = node as Node2D
		var distance: float = global_position.distance_to(node_2d.global_position)
		if distance <= best_distance:
			best_distance = distance
			best_target = node

	return best_target


func _emit_skill_state() -> void:
	skills_changed.emit(dash_cooldown_left <= 0.0, pulse_cooldown_left <= 0.0, dash_unlocked, pulse_unlocked)
