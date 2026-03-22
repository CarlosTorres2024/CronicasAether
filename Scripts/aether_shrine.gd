class_name AetherShrine extends Node2D

var body: Polygon2D


func _ready() -> void:
	add_to_group("interactable")
	_build_visuals()


func interact(player: Player) -> void:
	var world: Node = get_tree().get_first_node_in_group("world_controller")
	if world == null:
		return

	if world.has_method("can_unlock_shrine") and world.can_unlock_shrine():
		player.show_message("El santuario responde a tus decisiones.", 3.0)
		if world.has_method("begin_ending_choice"):
			world.begin_ending_choice()
	else:
		player.show_message("Aún no puedes cerrar esta historia. Falta algo por hacer.", 3.2)


func get_interaction_text() -> String:
	return "Usar santuario [E]"


func is_interactable() -> bool:
	return true


func _build_visuals() -> void:
	body = Polygon2D.new()
	body.color = Color(0.58, 0.8, 1.0, 0.85)
	body.polygon = PackedVector2Array([
		Vector2(0, -26),
		Vector2(16, -10),
		Vector2(22, 12),
		Vector2(0, 28),
		Vector2(-22, 12),
		Vector2(-16, -10)
	])
	add_child(body)

	var core: Polygon2D = Polygon2D.new()
	core.color = Color(1.0, 1.0, 1.0, 0.88)
	core.polygon = PackedVector2Array([
		Vector2(0, -10),
		Vector2(8, 0),
		Vector2(0, 10),
		Vector2(-8, 0)
	])
	add_child(core)

