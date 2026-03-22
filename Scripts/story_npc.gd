class_name StoryNpc extends Node2D

@export var npc_id: String = "serel"
@export var npc_name: String = "Serel"
@export var robe_color: Color = Color(0.72, 0.78, 0.92, 1.0)
@export var aura_color: Color = Color(0.55, 0.78, 1.0, 0.2)

var body: Polygon2D
var dialogue_lines: Array[String] = []
var current_dialogue_index: int = 0


func _ready() -> void:
	add_to_group("interactable")
	_build_visuals()
	_animate_breathing()


func _animate_breathing() -> void:
	var tween: Tween = create_tween().set_loops()
	tween.tween_interval(randf() * 0.5)
	tween.tween_property(self, "scale", Vector2(1.025, 0.97), 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 1.4).set_trans(Tween.TRANS_SINE)


func add_dialogue(text: String) -> void:
	dialogue_lines.append(text)


func interact(player: Player) -> void:
	# Si tenemos lineas de dialogo propias, las mostramos en ciclo
	if dialogue_lines.size() > 0:
		var text = dialogue_lines[current_dialogue_index]
		player.show_message("%s: %s" % [npc_name, text], 4.5)
		current_dialogue_index = (current_dialogue_index + 1) % dialogue_lines.size()
	
	# Llamada al controlador para logica de misiones opcional
	var world: Node = get_tree().get_first_node_in_group("world_controller")
	if world != null and world.has_method("handle_npc_interaction"):
		world.handle_npc_interaction(npc_id, player)


func get_interaction_text() -> String:
	return "Hablar con %s [E]" % npc_name


func is_interactable() -> bool:
	return true


func _build_visuals() -> void:
	var tex: Texture2D = load("res://Player/Sprites/PlayerSprite02.png")
	
	if tex != null:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = tex
		sprite.hframes = 16
		sprite.vframes = 3
		sprite.frame = 1 # Idle down frame (0, 1 or 2 are fine)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST 
		sprite.modulate = robe_color
		sprite.position = Vector2(0, -20)
		add_child(sprite)
	else:
		body = Polygon2D.new()
		body.color = robe_color
		body.polygon = PackedVector2Array([
			Vector2(0, -16),
			Vector2(12, -2),
			Vector2(9, 16),
			Vector2(-9, 16),
			Vector2(-12, -2)
		])
		add_child(body)
	
		var aura: Polygon2D = Polygon2D.new()
		aura.color = aura_color
		aura.polygon = PackedVector2Array([
			Vector2(0, -24),
			Vector2(18, 0),
			Vector2(0, 24),
			Vector2(-18, 0)
		])
		add_child(aura)
