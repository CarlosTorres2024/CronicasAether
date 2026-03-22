class_name State_Idle extends State

@onready var walk: State = $"../Walk"
@onready var attack: State = $"../Attack"


## Que ocurre cuando el jugador entra en este estado?
func Enter() -> void:
	player.UpdateAnimation("idle")
	pass


## Que ocurre cuando el jugador sale este estado?
func Exit() -> void:
	pass

##Que sucede durante la actualización del proceso en este estado?
func Process( delta: float) -> State:
	if player.direction != Vector2.ZERO:
		return walk
	player.velocity = player.velocity.move_toward(Vector2.ZERO, 1500.0 * delta)
	return null

##Que sucede durante la actualización del proceso de fisica en este estado?
func Physics( _delta : float) -> State:
	return null

##Que sucede durante los ventos de entrada en este estado?
func HandleInput( _event: InputEvent) -> State:
	if player.controls_locked or player.is_defeated:
		return null
	if _event.is_action_pressed("attack"):
		return attack
	return null
