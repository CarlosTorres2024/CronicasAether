class_name LoreKeeper extends Node2D

var has_started_quest: bool = false
var body: Polygon2D


func _ready() -> void:
	add_to_group("interactable")
	_build_visuals()


func interact(player: Player) -> void:
	var world = get_tree().get_first_node_in_group("world_controller")
	if world == null:
		return

	if not has_started_quest:
		has_started_quest = true
		world.begin_quest()
		player.show_message("Serel: Aldric Thornvale, escucha. Estas ruinas guardaban la primera forja de Aether y ahora el Érebo brota desde abajo. Recupera los fragmentos, rompe a las sombras y llega al santuario antes de que el claro caiga por completo.", 8.0)
	elif world.can_unlock_shrine():
		player.show_message("Serel: Sientes la espada distinta, ¿verdad? El Santuario de Aether ya responde a tu presencia. Decide con cuidado lo que harás con ese poder.", 5.6)
	elif world.shards_collected > 0:
		player.show_message("Serel: Cada fragmento despierta recuerdos de la antigua orden. Pero también llama a más criaturas del Érebo. Mantente en movimiento, Aldric.", 5.6)
	else:
		player.show_message("Serel: Bajo estas piedras hay cámaras colapsadas, altares quebrados y juramentos olvidados. Busca entre las ruinas, no solo en el centro del claro.", 5.2)


func get_interaction_text() -> String:
	return "Hablar con Serel [E]"


func is_interactable() -> bool:
	return true


func _build_visuals() -> void:
	body = Polygon2D.new()
	body.color = Color(0.72, 0.78, 0.92, 1.0)
	body.polygon = PackedVector2Array([
		Vector2(0, -16),
		Vector2(12, -2),
		Vector2(9, 16),
		Vector2(-9, 16),
		Vector2(-12, -2)
	])
	add_child(body)

	var aura := Polygon2D.new()
	aura.color = Color(0.55, 0.78, 1.0, 0.2)
	aura.polygon = PackedVector2Array([
		Vector2(0, -24),
		Vector2(18, 0),
		Vector2(0, 24),
		Vector2(-18, 0)
	])
	add_child(aura)

	var name_label := Label.new()
	name_label.text = "Serel"
	name_label.position = Vector2(-18, -36)
	add_child(name_label)
