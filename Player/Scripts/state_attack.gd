class_name State_Attack extends State

var attacking: bool = false

@export var attack_sound: AudioStream
@export_range(1, 20, 0.5) var decelerate_speed: float = 7.0

@onready var animation_player: AnimationPlayer = $"../../AnimationPlayer"
@onready var attack_anim: AnimationPlayer = $"../../Sprite2D/AttackEffectSprite/AnimationPlayer"
@onready var audio: AudioStreamPlayer2D = $"../../Audio/AudioStreamPlayer2D"

@onready var idle: State = $"../Idle"
@onready var walk: State = $"../Walk"


func Enter() -> void:
	player.SetDirection()
	player.UpdateAnimation("attack")
	player.PerformAttack()
	attack_anim.play("attack_" + player.AnimDirection())

	if not animation_player.animation_finished.is_connected(EndAttack):
		animation_player.animation_finished.connect(EndAttack)

	audio.stream = attack_sound
	audio.pitch_scale = randf_range(0.93, 1.07)
	audio.play()
	attacking = true


func Exit() -> void:
	if animation_player.animation_finished.is_connected(EndAttack):
		animation_player.animation_finished.disconnect(EndAttack)
	attacking = false


func Process(delta: float) -> State:
	player.velocity = player.velocity.move_toward(player.direction * (walk.move_speed * 0.35), 800.0 * delta)

	if not attacking:
		if player.direction == Vector2.ZERO:
			return idle
		return walk
	return null


func Physics(_delta: float) -> State:
	return null


func HandleInput(_event: InputEvent) -> State:
	return null


func EndAttack(_new_anim_name: String) -> void:
	attacking = false
