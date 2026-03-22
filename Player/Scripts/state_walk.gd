class_name State_Walk extends State

@export var move_speed: float = 125.0

@onready var idle: State = $"../Idle"
@onready var attack: State = $"../Attack"


func Enter() -> void:
	player.UpdateAnimation("walk")


func Exit() -> void:
	pass


func Process(_delta: float) -> State:
	if player.direction == Vector2.ZERO:
		return idle

	player.velocity = player.velocity.move_toward(player.direction * move_speed, 1000.0 * _delta)

	if player.SetDirection():
		player.UpdateAnimation("walk")

	return null


func Physics(_delta: float) -> State:
	return null


func HandleInput(_event: InputEvent) -> State:
	if player.controls_locked or player.is_defeated:
		return null
	if _event.is_action_pressed("attack"):
		return attack
	return null
