class_name State extends Node

## Almacena una referencia al jugador al que pertenece este estado
static var player: Player

func _ready():
	pass


## Que ocurre cuando el jugador entra en este estado?
func Enter() -> void:
	pass


## Que ocurre cuando el jugador sale este estado?
func Exit() -> void:
	pass

##Que sucede durante la actualización del proceso en este estado?
func Process( _delta: float) -> State:
	return null

##Que sucede durante la actualización del proceso de fisica en este estado?
func Physics( _delta : float) -> State:
	return null

##Que sucede durante los ventos de entrada en este estado?
func HandleInput( _event: InputEvent) -> State:
	return null
