class_name WorldController
extends Node2D


const HUD_SCRIPT = preload("res://Scripts/hud.gd")
const ENEMY_SCRIPT = preload("res://Scripts/shadowling.gd")
const NPC_SCRIPT = preload("res://Scripts/story_npc.gd")
const SHARD_SCRIPT = preload("res://Scripts/aether_shard.gd")
const SHRINE_SCRIPT = preload("res://Scripts/aether_shrine.gd")
const RELIC_SCRIPT = preload("res://Scripts/lore_relic.gd")

@onready var player: Player = $Player
@onready var ground: TileMap = $"Grass-01"

var play_area: Rect2 = Rect2(0.0, 0.0, 480.0, 288.0)

var hud: HUD
var intro_active: bool = true
var pause_active: bool = false
var choice_active: bool = false
var ending_resolved: bool = false
var quest_started: bool = false
var archive_gate_open: bool = false
var catacombs_gate_open: bool = false
var sanctum_gate_open: bool = false
var boss_spawned: bool = false
var boss_defeated: bool = false
var plaza_shard_collected: bool = false
var archive_shard_collected: bool = false
var catacomb_shard_collected: bool = false
var archive_choice_made: bool = false
var ferran_choice_made: bool = false
var choice_context: String = ""
var shards_total: int = 3
var shards_collected: int = 0
var lesser_enemies_total: int = 0
var lesser_enemies_defeated: int = 0
var purity_points: int = 0
var power_points: int = 0

var shrine: AetherShrine
var serel: StoryNpc
var edda: StoryNpc
var ferran: StoryNpc
var lyra: StoryNpc
var boss: Shadowling
var enemies_node: Node2D

var archive_gate_barrier: StaticBody2D
var catacombs_gate_barrier: StaticBody2D
var sanctum_gate_barrier: StaticBody2D
var archive_gate_label: Label
var catacombs_gate_label: Label
var sanctum_gate_label: Label
var outer_boundary_top: StaticBody2D
var outer_boundary_bottom: StaticBody2D
var outer_boundary_left: StaticBody2D
var outer_boundary_right: StaticBody2D


func _ready() -> void:
	add_to_group("world_controller")
	randomize()
	_resolve_play_area_from_tilemap()
	player.global_position = Vector2(240, 234)
	_build_hud()
	_build_environment()
	
	enemies_node = Node2D.new()
	enemies_node.name = "Enemies"
	enemies_node.y_sort_enabled = true
	add_child(enemies_node)
	
	_build_story_nodes()
	_connect_player()
	_update_hud()
	player.set_controls_locked(true)
	_set_enemy_frozen(true)
	hud.show_overlay(
		"Crónicas de Aether",
		"Habla con Serel, reúne 3 fragmentos, decide el destino de las ruinas y derrota al Avatar del sanctum.",
		"Enter para comenzar"
	)


func _process(_delta: float) -> void:
	hud.set_zone(_get_region_name())


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var key_event: InputEventKey = event as InputEventKey
	if intro_active:
		if key_event.keycode == KEY_ENTER:
			_start_game()
		return

	if ending_resolved:
		if key_event.keycode == KEY_R:
			get_tree().reload_current_scene()
		return

	if choice_active:
		if key_event.keycode == KEY_1:
			_resolve_choice(1)
		elif key_event.keycode == KEY_2:
			_resolve_choice(2)
		elif key_event.keycode == KEY_3 and choice_context == "ending":
			_resolve_choice(3)
		return

	if key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_P:
		_set_paused(not pause_active)


func _start_game() -> void:
	intro_active = false
	player.set_controls_locked(false)
	_set_enemy_frozen(false)
	hud.hide_overlay()
	player.show_message("Las ruinas vuelven a abrirse. Busca a Serel y escucha lo que aún recuerdan estas piedras.", 4.5)
	_update_hud()


func _set_paused(value: bool) -> void:
	if ending_resolved or intro_active or choice_active:
		return
	pause_active = value
	player.set_controls_locked(value)
	_set_enemy_frozen(value)
	if value:
		hud.show_overlay("Pausa", "El claro queda suspendido entre respiraciones de Aether.", "Esc para volver al combate")
	else:
		hud.hide_overlay()


func begin_quest() -> void:
	if quest_started:
		_update_hud()
		return
	quest_started = true
	_update_hud()
	hud.show_message("Misión: encuentra el fragmento del patio. Su eco abrirá el Archivo del Oeste.", 4.0)


func handle_npc_interaction(npc_id: String, talker: Player) -> void:
	match npc_id:
		"serel":
			if not quest_started:
				begin_quest()
				talker.show_message("Serel: Aldric Thornvale... Llegaste antes de que el claro colapsara. El primer fragmento yace en el patio roto. Sin él, las antiguas puertas no obedecerán tu sangre.", 7.2)
			elif not plaza_shard_collected:
				talker.show_message("Serel: El patio central aún guarda un latido de Aether. Busca donde la tierra parece haberse hundido hacia el corazón del santuario.", 6.2)
			elif not archive_choice_made:
				talker.show_message("Serel: El Archivo del Oeste se ha abierto. Edda custodia memorias que podrían salvar o condenar al reino otra vez.", 6.0)
			elif not ferran_choice_made:
				talker.show_message("Serel: Ferran jamás abandonó las catacumbas. Escúchalo... pero no olvides que también es un eco del desastre.", 6.0)
			elif lesser_enemies_defeated < lesser_enemies_total:
				talker.show_message("Serel: Aún quedan sombras menores alimentando al Avatar del sanctum. Purga el claro antes de tocar el altar final.", 6.0)
			elif not boss_defeated:
				talker.show_message("Serel: El sello del sanctum ya cedió. Lo que aguarda arriba aprendió a usar la corrupción como un rey usa una corona.", 6.2)
			else:
				talker.show_message("Serel: Ya no queda combate, solo destino. El santuario recordará cada decisión que tomaste aquí.", 5.4)
		"edda":
			if not archive_shard_collected:
				talker.show_message("Edda: El archivo no te reconocerá sin su fragmento. Recupera la luz caída y después hablaremos del precio de recordar.", 5.8)
			elif not archive_choice_made:
				_begin_choice("archive")
			else:
				talker.show_message("Edda: Ya elegiste qué hacer con nuestras crónicas. Ahora ve al este: las catacumbas nunca perdonaron el olvido.", 5.6)
		"ferran":
			if not catacomb_shard_collected:
				talker.show_message("Ferran: Mi eco sigue atado a las piedras. Trae el último fragmento y decidiré si debo partir... o servirte.", 5.6)
			elif not ferran_choice_made:
				_begin_choice("ferran")
			else:
				talker.show_message("Ferran: La decisión quedó sellada. Ahora las sombras del patio caerán o el sanctum jamás abrirá por completo.", 5.2)


func collect_shard(_shard: Node, shard_id: String) -> void:
	shards_collected += 1
	match shard_id:
		"plaza":
			plaza_shard_collected = true
			hud.show_message("El primer fragmento despierta el Archivo del Oeste.", 3.0)
			_open_archive_gate()
		"archive":
			archive_shard_collected = true
			hud.show_message("Las crónicas de Edda reaccionan a tu espada. Habla con ella antes de seguir.", 3.4)
		"catacomb":
			catacomb_shard_collected = true
			hud.show_message("El eco de Ferran se agita. Tu último paso antes del sanctum es decidir su destino.", 3.4)
	_update_hud()
	_maybe_unlock_sanctum_gate()


func can_unlock_shrine() -> bool:
	return boss_defeated and not choice_active and not intro_active


func begin_ending_choice() -> void:
	if choice_active or ending_resolved or not boss_defeated:
		return
	_begin_choice("ending")


func _begin_choice(context: String) -> void:
	choice_active = true
	choice_context = context
	player.set_controls_locked(true)
	_set_enemy_frozen(true)
	match context:
		"archive":
			hud.show_overlay(
				"Edda y el Archivo",
				"Edda: Las crónicas describen la caída del reino y cómo la Orden de Aether escondió la verdad para evitar otra guerra.\n\n1) Preservar las crónicas y jurar aprender de ellas.\n2) Quemarlas y forjar con sus cenizas una espada más cruel.",
				"Pulsa 1 o 2"
			)
		"ferran":
			hud.show_overlay(
				"Ferran en las Catacumbas",
				"Ferran: Mi espíritu quedó atrapado intentando sellar el Érebo.\n\n1) Liberar a Ferran y aceptar su sacrificio.\n2) Atar su eco a la hoja para reclamar su fuerza.",
				"Pulsa 1 o 2"
			)
		"ending":
			hud.show_overlay(
				"El destino de Aether",
				"Las runas del santuario reconocen tus actos.\n\n1) Purificar el claro y sellar al Érebo.\n2) Dominar la corrupción y gobernarla desde la espada.\n3) Forjar un equilibrio inestable entre luz y sombra.",
				"Pulsa 1, 2 o 3"
			)


func _resolve_choice(option: int) -> void:
	var context: String = choice_context
	choice_active = false
	choice_context = ""
	hud.hide_overlay()
	player.set_controls_locked(false)
	_set_enemy_frozen(false)

	match context:
		"archive":
			archive_choice_made = true
			if option == 1:
				purity_points += 1
				player.heal_full()
				player.show_message("Edda preserva los textos. Aprendes a luchar sin repetir la ceguera de la Orden.", 5.0)
			else:
				power_points += 1
				player.grant_attack_bonus(1)
				player.show_message("Las crónicas arden y la hoja absorbe su furia. Golpearás más fuerte, pero el costo quedará contigo.", 5.4)
			_open_catacombs_gate()
		"ferran":
			ferran_choice_made = true
			if option == 1:
				purity_points += 1
				player.increase_max_health(1)
				player.show_message("Ferran descansa por fin. Su calma se queda contigo como una segunda respiración en combate.", 5.2)
			else:
				power_points += 1
				player.grant_attack_bonus(1)
				player.show_message("El eco de Ferran entra en la espada. Tu daño aumenta, pero su voz ya no volverá a pedir clemencia.", 5.4)
			_maybe_unlock_sanctum_gate()
		"ending":
			_resolve_ending(option)
			return

	_update_hud()
	_maybe_unlock_sanctum_gate()


func _resolve_ending(option: int) -> void:
	ending_resolved = true
	player.set_controls_locked(true)
	_set_enemy_frozen(true)
	var title: String = ""
	var body: String = ""
	if option == 1:
		title = "Final: Luz sobre Aether"
		body = "Aldric purifica el santuario y cierra la grieta. "
		if purity_points >= power_points:
			body += "Las decisiones compasivas pesan más que la ambición"
		else:
			body += "Incluso cargando sombras, eliges romper su cadena"
		body += ". Serel ve nacer a un guardián capaz de recordar sin obedecer al pasado."
	elif option == 2:
		title = "Final: Corona del Érebo"
		body = "Aldric dobla la corrupción bajo su voluntad y hace de la Espada de Aether un cetro. "
		if power_points >= purity_points:
			body += "El poder que acumulaste durante las ruinas responde con hambre antigua"
		else:
			body += "Incluso tras actos de misericordia, eliges gobernar desde la herida"
		body += ". El reino sobrevive, pero ahora respira bajo tu sombra."
	else:
		title = "Final: Pacto del Umbral"
		body = "Aldric rehúsa destruirlo todo o someterlo todo. En cambio, ata luz y sombra a un juramento nuevo. "
		body += "Tus decisiones mezcladas hacen posible sostener ese equilibrio sin quebrarte. "
		body += "Aether no queda limpio, pero sí vivo."
	hud.show_overlay("Nivel completado • " + title, body, "Pulsa R para reiniciar")


func _on_enemy_defeated(enemy: Shadowling) -> void:
	if enemy.is_boss:
		boss_defeated = true
		hud.hide_boss()
		hud.show_message("El Avatar del Érebo cae. Objetivo: vuelve al Santuario y decide el destino de Aether.", 4.4)
	else:
		lesser_enemies_defeated += 1
		if lesser_enemies_defeated == 4:
			hud.show_message("El patio central se despeja, pero otras sombras siguen alimentando el sanctum.", 3.2)
		elif lesser_enemies_defeated >= lesser_enemies_total:
			hud.show_message("La purga menor ha terminado. Si todo está reunido, el sanctum se abrirá.", 3.2)
	
	# Crear Esencia de Aether
	if is_instance_valid(player):
		var essence = Polygon2D.new()
		essence.polygon = PackedVector2Array([Vector2(0, -3), Vector2(3, 0), Vector2(0, 3), Vector2(-3, 0)])
		essence.color = Color(0.65, 0.85, 1.0, 1.0)
		essence.global_position = enemy.global_position
		essence.scale = Vector2(1.2, 1.2)
		add_child(essence)
		
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(essence, "global_position", player.global_position, 0.6)
		tween.parallel().tween_property(essence, "scale", Vector2(0.2, 0.2), 0.6)
		tween.tween_callback(func():
			if is_instance_valid(player):
				player.absorb_essence()
				_update_hud() # Actualizar HUD justo al absorber
			essence.queue_free()
		)
	
	_update_hud()
	_maybe_unlock_sanctum_gate()


func _on_enemy_health_updated(enemy: Shadowling, current: int, maximum: int) -> void:
	if enemy.is_boss:
		hud.show_boss(enemy.enemy_name, current, maximum)


func _on_player_health_changed(current: int, maximum: int) -> void:
	hud.set_health(current, maximum)


func _on_player_sword_level_changed(level: int) -> void:
	hud.set_sword_level(level, player.essences_absorbed % 10)


func _on_player_message_requested(text: String, duration: float) -> void:
	hud.show_message(text, duration)


func _on_player_prompt(text: String) -> void:
	hud.show_prompt(text)


func _on_player_prompt_cleared() -> void:
	hud.clear_prompt()


func _on_player_died() -> void:
	ending_resolved = true
	_set_enemy_frozen(true)
	hud.show_overlay("Caíste ante el Érebo", "Las ruinas reclaman a Aldric antes de decidir el destino de Aether.", "Pulsa R para intentarlo otra vez")


func _on_player_skills_changed(dash_ready: bool, pulse_ready: bool, dash_unlocked: bool, pulse_unlocked: bool) -> void:
	hud.set_skills(dash_ready, pulse_ready, dash_unlocked, pulse_unlocked)


func _set_enemy_frozen(value: bool) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("set_frozen"):
			enemy.set_frozen(value)


func _build_hud() -> void:
	hud = HUD_SCRIPT.new()
	add_child(hud)


func _build_environment() -> void:
	_build_outer_limits()

	# Se han eliminado las ruinas y marcos decorativos según solicitud del usuario.
	
	archive_gate_barrier = _create_wall(Vector2(154, 154), Vector2(16, 30), Color(0.4, 0.48, 0.64, 1.0))
	catacombs_gate_barrier = _create_wall(Vector2(326, 154), Vector2(16, 30), Color(0.4, 0.48, 0.64, 1.0))
	sanctum_gate_barrier = _create_wall(Vector2(240, 80), Vector2(48, 14), Color(0.4, 0.48, 0.64, 1.0))
	archive_gate_label = _create_world_label(Vector2(96, 136), "Archivo")
	catacombs_gate_label = _create_world_label(Vector2(344, 136), "Catacumbas")
	sanctum_gate_label = _create_world_label(Vector2(204, 52), "Sanctum")

# Limpieza de obstáculos decorativos finalizada.

func _build_story_nodes() -> void:
	serel = _spawn_npc("serel", "Serel", Vector2(240, 206), Color(0.72, 0.78, 0.92, 1.0), Color(0.55, 0.78, 1.0, 0.18))
	serel.add_dialogue("Aldric... el Aether está agitado. El Érebo ha despertado en el sanctum.")
	serel.add_dialogue("Toma la Espada de Aether. Absorberá la energía de las sombras para crecer.")
	serel.add_dialogue("Si derrotas al Avatar, podrás decidir el destino de este mundo roto.")
	
	lyra = _spawn_npc("lyra", "Lyra", Vector2(206, 220), Color(0.85, 0.65, 0.55, 1.0), Color(1.0, 0.8, 0.6, 0.2))
	lyra.add_dialogue("No dejes que el frío del Érebo te endurezca el corazón, Aldric.")
	lyra.add_dialogue("Merrick dice que las sombras no son vida, sino hambre pura. Ten cuidado.")
	lyra.add_dialogue("Estaré aquí cuando necesites recordar por qué luchamos.")
	
	edda = _spawn_npc("edda", "Edda", Vector2(84, 150), Color(0.8, 0.84, 0.68, 1.0), Color(1.0, 0.9, 0.45, 0.16))
	ferran = _spawn_npc("ferran", "Ferran", Vector2(396, 150), Color(0.68, 0.78, 0.86, 0.94), Color(0.6, 0.8, 1.0, 0.14))

	var shrine_instance: AetherShrine = SHRINE_SCRIPT.new()
	shrine_instance.position = Vector2(240, 34)
	add_child(shrine_instance)
	shrine = shrine_instance

	_spawn_shard(
		"plaza",
		Vector2(240, 146),
		"El fragmento del patio despierta un juramento antiguo."
	)
	_spawn_shard(
		"archive",
		Vector2(88, 94),
		"El Archivo aún recuerda nombres que nadie quiso pronunciar."
	)
	_spawn_shard(
		"catacomb",
		Vector2(392, 94),
		"El último fragmento pesa como una despedida."
	)

	_create_lore_relic(Vector2(68, 224), "Crónica rota", "La Orden ocultó su fracaso y dejó que otros pagaran el precio.")
	_create_lore_relic(Vector2(414, 222), "Losa sepulcral", "Aquí quedaron quienes sellaron las catacumbas sin esperar recompensa.")

	_spawn_lesser_enemy("shadow", Vector2(184, 108))
	_spawn_lesser_enemy("shadow", Vector2(296, 108))
	_spawn_lesser_enemy("shadow", Vector2(118, 160))
	_spawn_lesser_enemy("shadow", Vector2(360, 166))
	_spawn_lesser_enemy("stalker", Vector2(88, 126))
	_spawn_lesser_enemy("stalker", Vector2(370, 190))
	_spawn_lesser_enemy("brute", Vector2(122, 196))
	_spawn_lesser_enemy("brute", Vector2(364, 118))

func _connect_player() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.sword_level_changed.connect(_on_player_sword_level_changed)
	player.message_requested.connect(_on_player_message_requested)
	player.interaction_prompt.connect(_on_player_prompt)
	player.interaction_cleared.connect(_on_player_prompt_cleared)
	player.player_died.connect(_on_player_died)
	player.skills_changed.connect(_on_player_skills_changed)


func _update_hud() -> void:
	hud.set_health(player.health, player.max_health)
	hud.set_sword_level(player.sword_level, player.essences_absorbed % 10)
	hud.set_shards(shards_collected, shards_total)
	hud.set_enemies_remaining(lesser_enemies_defeated, lesser_enemies_total)
	hud.set_skills(player.dash_cooldown_left <= 0.0, player.pulse_cooldown_left <= 0.0, player.dash_unlocked, player.pulse_unlocked)
	hud.set_objective(_get_objective_text())


func _get_objective_text() -> String:
	if intro_active:
		return "Pulsa Enter"
	if not quest_started:
		return "Habla con Serel"
	if not plaza_shard_collected:
		return "Recupera el fragmento del patio"
	if not archive_shard_collected:
		return "Ve al Archivo del Oeste"
	if not archive_choice_made:
		return "Decide junto a Edda"
	if not catacomb_shard_collected:
		return "Explora las Catacumbas"
	if not ferran_choice_made:
		return "Escucha a Ferran"
	if lesser_enemies_defeated < lesser_enemies_total:
		return "Purga sombras %s/%s" % [lesser_enemies_defeated, lesser_enemies_total]
	if not boss_defeated:
		return "Vence al Avatar del Érebo"
	return "Vuelve al Santuario"


func _maybe_unlock_sanctum_gate() -> void:
	if sanctum_gate_open:
		return
	if not archive_choice_made or not ferran_choice_made:
		return
	if not plaza_shard_collected or not archive_shard_collected or not catacomb_shard_collected:
		return
	if lesser_enemies_defeated < lesser_enemies_total:
		return
	sanctum_gate_open = true
	_set_barrier_open(sanctum_gate_barrier, sanctum_gate_label, "Sanctum abierto")
	hud.show_message("El sello del sanctum se quiebra. Una presencia asciende desde el altar mayor.", 4.0)
	if not boss_spawned:
		_spawn_boss()
	_update_hud()


func _open_archive_gate() -> void:
	if archive_gate_open:
		return
	archive_gate_open = true
	_set_barrier_open(archive_gate_barrier, archive_gate_label, "Archivo abierto")
	_update_hud()


func _open_catacombs_gate() -> void:
	if catacombs_gate_open:
		return
	catacombs_gate_open = true
	_set_barrier_open(catacombs_gate_barrier, catacombs_gate_label, "Catacumbas abiertas")
	hud.show_message("El eco del Archivo afloja el paso hacia las Catacumbas del Este.", 3.6)
	_update_hud()


func _set_barrier_open(barrier: StaticBody2D, label_node: Label, text: String) -> void:
	if barrier == null:
		return
	barrier.visible = false
	barrier.collision_layer = 0
	barrier.collision_mask = 0
	if label_node != null:
		label_node.text = text


func _spawn_lesser_enemy(kind: String, position_value: Vector2) -> void:
	var enemy: Shadowling = ENEMY_SCRIPT.new()
	enemy.position = position_value
	enemy.setup(kind, player)
	enemy.defeated.connect(_on_enemy_defeated)
	enemy.health_updated.connect(_on_enemy_health_updated)
	enemies_node.add_child(enemy)
	lesser_enemies_total += 1


func _spawn_boss() -> void:
	boss_spawned = true
	boss = ENEMY_SCRIPT.new()
	boss.position = Vector2(240, 50)
	boss.setup("boss", player)
	boss.defeated.connect(_on_enemy_defeated)
	boss.health_updated.connect(_on_enemy_health_updated)
	enemies_node.add_child(boss)
	hud.show_message("El Avatar del Érebo ha despertado.", 2.6)


func _spawn_shard(shard_id: String, position_value: Vector2, text: String) -> void:
	var shard: AetherShard = SHARD_SCRIPT.new()
	shard.position = position_value
	shard.shard_id = shard_id
	shard.shard_text = text
	add_child(shard)


func _spawn_npc(id_value: String, name_value: String, position_value: Vector2, robe: Color, aura: Color) -> StoryNpc:
	var npc: StoryNpc = NPC_SCRIPT.new()
	npc.npc_id = id_value
	npc.npc_name = name_value
	npc.robe_color = robe
	npc.aura_color = aura
	npc.position = position_value
	add_child(npc)
	return npc


func clamp_position_to_play_area(position_value: Vector2, margin: float = 12.0) -> Vector2:
	var min_x: float = play_area.position.x + margin
	var max_x: float = play_area.position.x + play_area.size.x - margin
	var min_y: float = play_area.position.y + margin
	var max_y: float = play_area.position.y + play_area.size.y - margin
	return Vector2(clampf(position_value.x, min_x, max_x), clampf(position_value.y, min_y, max_y))


func _get_region_name() -> String:
	var position_value: Vector2 = player.global_position
	if position_value.y < 88.0:
		return "Sanctum de Aether"
	if position_value.x < 154.0:
		return "Archivo Oeste"
	if position_value.x > 326.0:
		return "Catacumbas del Este"
	return "Patio roto"

func _build_outer_limits() -> void:
	var boundary_thickness: float = 48.0
	var expanded: Rect2 = play_area.grow(boundary_thickness * 0.5)
	var center_x: float = expanded.position.x + expanded.size.x * 0.5
	var center_y: float = expanded.position.y + expanded.size.y * 0.5
	outer_boundary_top = _create_boundary_wall(Vector2(center_x, expanded.position.y - boundary_thickness * 0.5), Vector2(expanded.size.x + boundary_thickness * 2.0, boundary_thickness))
	outer_boundary_bottom = _create_boundary_wall(Vector2(center_x, expanded.position.y + expanded.size.y + boundary_thickness * 0.5), Vector2(expanded.size.x + boundary_thickness * 2.0, boundary_thickness))
	outer_boundary_left = _create_boundary_wall(Vector2(expanded.position.x - boundary_thickness * 0.5, center_y), Vector2(boundary_thickness, expanded.size.y + boundary_thickness * 2.0))
	outer_boundary_right = _create_boundary_wall(Vector2(expanded.position.x + expanded.size.x + boundary_thickness * 0.5, center_y), Vector2(boundary_thickness, expanded.size.y + boundary_thickness * 2.0))
	_configure_camera_limits()


func _resolve_play_area_from_tilemap() -> void:
	if ground == null or ground.tile_set == null:
		return
	var used: Rect2i = ground.get_used_rect()
	if used.size == Vector2i.ZERO:
		return
	var tile_size: Vector2 = Vector2(ground.tile_set.tile_size)
	var top_left: Vector2 = ground.map_to_local(used.position) - tile_size * 0.5
	var bottom_right: Vector2 = ground.map_to_local(used.position + used.size - Vector2i.ONE) + tile_size * 0.5
	play_area = Rect2(top_left, bottom_right - top_left)


func _configure_camera_limits() -> void:
	var camera: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	camera.limit_left = int(floor(play_area.position.x))
	camera.limit_top = int(floor(play_area.position.y))
	camera.limit_right = int(ceil(play_area.position.x + play_area.size.x))
	camera.limit_bottom = int(ceil(play_area.position.y + play_area.size.y))


func _create_boundary_wall(center: Vector2, size: Vector2) -> StaticBody2D:
	var boundary: StaticBody2D = StaticBody2D.new()
	boundary.position = center
	boundary.set_collision_layer_value(4, true) # Layer 4 for boundaries
	boundary.set_collision_mask_value(1, true) # Collide with player
	var collision: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	boundary.add_child(collision)
	add_child(boundary)
	return boundary


func _create_scenery_wall(center: Vector2, size: Vector2, color: Color) -> Node2D:
	return _create_wall(center, size, color)


func _add_wall_visuals(target: Node2D, size: Vector2, color: Color) -> void:
	var hx: float = size.x / 2.0
	var hy: float = size.y / 2.0
	var top_height: float = minf(10.0, maxf(4.0, size.y * 0.22))

	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-hx, -hy + top_height),
		Vector2(hx, -hy + top_height),
		Vector2(hx, hy),
		Vector2(-hx, hy)
	])
	body.color = color.lightened(0.12)
	target.add_child(body)

	var top: Polygon2D = Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(-hx, -hy),
		Vector2(hx, -hy),
		Vector2(hx - 4, -hy + top_height),
		Vector2(-hx + 4, -hy + top_height)
	])
	top.color = color.lightened(0.28)
	target.add_child(top)

	var trim: Line2D = Line2D.new()
	trim.width = 2.0
	trim.default_color = color.lightened(0.42)
	trim.points = PackedVector2Array([
		Vector2(-hx + 3, -hy + top_height + 1),
		Vector2(hx - 3, -hy + top_height + 1)
	])
	target.add_child(trim)

	if size.x >= 28.0:
		var crack: Line2D = Line2D.new()
		crack.width = 2.0
		crack.default_color = color.darkened(0.18)
		var crack_x: float = clampf(size.x * 0.16, 6.0, hx - 8.0)
		crack.points = PackedVector2Array([
			Vector2(-crack_x, -hy + top_height + 5),
			Vector2(-crack_x - 4, -hy + top_height + 12),
			Vector2(-crack_x + 2, -hy + top_height + 18)
		])
		target.add_child(crack)


func _create_wall(center: Vector2, size: Vector2, color: Color) -> StaticBody2D:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.position = center
	wall.set_collision_layer_value(4, true) # Layer 4 for walls
	wall.set_collision_mask_value(1, true) # Collide with player
	var collision: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	wall.add_child(collision)
	_add_wall_visuals(wall, size, color)
	add_child(wall)
	return wall


func _create_obstacle(center: Vector2, size: Vector2, color: Color) -> void:
	_create_scenery_wall(center, size, color)


func _create_corruption_patch(center: Vector2, size: Vector2, color: Color) -> void:
	var patch: Polygon2D = Polygon2D.new()
	patch.position = center
	var hx: float = size.x / 2.0
	var hy: float = size.y / 2.0
	patch.polygon = PackedVector2Array([
		Vector2(-hx, -hy * 0.45),
		Vector2(-hx * 0.4, -hy),
		Vector2(hx * 0.7, -hy * 0.75),
		Vector2(hx, hy * 0.15),
		Vector2(hx * 0.45, hy),
		Vector2(-hx * 0.7, hy * 0.8),
		Vector2(-hx, hy * 0.1)
	])
	patch.color = color
	add_child(patch)


func _create_ruin_cluster(anchor: Vector2, pieces: Array[Vector2]) -> void:
	var index: int = 0
	for piece in pieces:
		var offset: Vector2 = Vector2(index * 16.0, 0.0)
		if index % 2 == 1:
			offset.y += 14.0
		_create_scenery_wall(anchor + offset, piece, Color(0.26, 0.28, 0.34, 1.0))
		index += 1


func _create_stone_pillar(center: Vector2) -> void:
	var pillar_body: StaticBody2D = StaticBody2D.new()
	pillar_body.position = center
	pillar_body.collision_layer = 16
	pillar_body.collision_mask = 0
	var col_shape: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(16, 26)
	col_shape.shape = shape
	pillar_body.add_child(col_shape)
	add_child(pillar_body)

	var pillar: Polygon2D = Polygon2D.new()
	pillar.color = Color(0.46, 0.48, 0.56, 0.95)
	pillar.polygon = PackedVector2Array([
		Vector2(-6, -14),
		Vector2(6, -14),
		Vector2(8, 12),
		Vector2(-8, 12)
	])
	pillar_body.add_child(pillar)

	var cap: Polygon2D = Polygon2D.new()
	cap.position = Vector2(0, -15)
	cap.color = Color(0.62, 0.65, 0.74, 0.95)
	cap.polygon = PackedVector2Array([
		Vector2(-10, -3), Vector2(10, -3), Vector2(8, 4), Vector2(-8, 4)
	])
	pillar_body.add_child(cap)


func _create_brazier(center: Vector2) -> void:
	var brazier_body: StaticBody2D = StaticBody2D.new()
	brazier_body.position = center
	brazier_body.collision_layer = 16
	brazier_body.collision_mask = 0
	var col_shape: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(20, 10)
	col_shape.shape = shape
	brazier_body.add_child(col_shape)
	add_child(brazier_body)

	var bowl: Polygon2D = Polygon2D.new()
	bowl.color = Color(0.24, 0.2, 0.2, 0.96)
	bowl.polygon = PackedVector2Array([
		Vector2(-7, -2), Vector2(7, -2), Vector2(10, 6), Vector2(-10, 6)
	])
	brazier_body.add_child(bowl)

	var flame: Polygon2D = Polygon2D.new()
	flame.position = Vector2(0, -8)
	flame.color = Color(0.86, 0.58, 0.18, 0.86)
	flame.polygon = PackedVector2Array([
		Vector2(0, -8), Vector2(5, -1), Vector2(2, 6), Vector2(-2, 6), Vector2(-5, -1)
	])
	brazier_body.add_child(flame)


func _create_lore_relic(pos: Vector2, title: String, text: String) -> void:
	var relic: LoreRelic = RELIC_SCRIPT.new()
	relic.position = pos
	relic.relic_title = title
	relic.relic_text = text
	add_child(relic)


func _create_world_label(pos: Vector2, text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = pos
	label.modulate = Color(1.0, 1.0, 1.0, 0.8)
	label.add_theme_font_size_override("font_size", 13)
	add_child(label)
	return label
