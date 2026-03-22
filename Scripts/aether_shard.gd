class_name AetherShard extends Node2D

@export var shard_id: String = "plaza"
@export_multiline var shard_text: String = "El fragmento palpita con memorias antiguas."

var collected: bool = false
var polygon: Polygon2D


func _ready() -> void:
	add_to_group("interactable")
	_build_visuals()


func interact(player: Player) -> void:
	if collected:
		return

	collected = true
	visible = false
	var world: Node = get_tree().get_first_node_in_group("world_controller")
	if world != null and world.has_method("collect_shard"):
		world.collect_shard(self, shard_id)
	player.show_message(shard_text, 4.5)
	player.upgrade_sword()
	queue_free()


func get_interaction_text() -> String:
	return "Recoger fragmento [E]"


func is_interactable() -> bool:
	return not collected


func _build_visuals() -> void:
	polygon = Polygon2D.new()
	polygon.color = Color(0.35, 0.92, 1.0, 0.95)
	polygon.polygon = PackedVector2Array([
		Vector2(0, -14),
		Vector2(10, 0),
		Vector2(0, 14),
		Vector2(-10, 0)
	])
	add_child(polygon)

	var inner: Polygon2D = Polygon2D.new()
	inner.color = Color(0.9, 1.0, 1.0, 0.9)
	inner.polygon = PackedVector2Array([
		Vector2(0, -7),
		Vector2(5, 0),
		Vector2(0, 7),
		Vector2(-5, 0)
	])
	add_child(inner)
