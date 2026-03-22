class_name LoreRelic extends StaticBody2D

@export var relic_title: String = "Ecos de las ruinas"
@export_multiline var relic_text: String = "Una inscripción corroída habla de la guerra contra el Érebo."

var body: Polygon2D
var glow: Polygon2D


func _ready() -> void:
	add_to_group("interactable")
	_build_visuals()


func interact(player: Player) -> void:
	player.show_message("%s: %s" % [relic_title, relic_text], 6.0)


func get_interaction_text() -> String:
	return "Leer runa [E]"


func is_interactable() -> bool:
	return true


func _build_visuals() -> void:
	collision_layer = 16
	collision_mask = 0
	var col_shape: CollisionShape2D = CollisionShape2D.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 12.0
	col_shape.shape = shape
	add_child(col_shape)

	glow = Polygon2D.new()
	glow.color = Color(0.38, 0.62, 0.92, 0.14)
	glow.polygon = PackedVector2Array([
		Vector2(0, -20),
		Vector2(18, -4),
		Vector2(14, 18),
		Vector2(-14, 18),
		Vector2(-18, -4)
	])
	add_child(glow)

	body = Polygon2D.new()
	body.color = Color(0.48, 0.52, 0.62, 0.96)
	body.polygon = PackedVector2Array([
		Vector2(0, -15),
		Vector2(10, -4),
		Vector2(8, 14),
		Vector2(-8, 14),
		Vector2(-10, -4)
	])
	add_child(body)

	var line_a := Line2D.new()
	line_a.width = 1.2
	line_a.default_color = Color(0.78, 0.88, 1.0, 0.75)
	line_a.points = PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(0, 2), Vector2(4, 7)])
	add_child(line_a)

