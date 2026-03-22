class_name HUD extends CanvasLayer

var info_panel: PanelContainer
var zone_label: Label
var health_label: Label
var sword_label: Label
var shards_label: Label
var enemies_label: Label
var skills_label: Label
var objective_label: Label

var boss_panel: PanelContainer
var boss_label: Label
var boss_bar: ColorRect
var boss_back: ColorRect

var message_panel: PanelContainer
var message_label: Label
var message_timer: Timer

var prompt_panel: PanelContainer
var prompt_label: Label

var controls_panel: PanelContainer
var controls_label: Label

var overlay: ColorRect
var overlay_title: Label
var overlay_body: Label
var overlay_footer: Label


func _ready() -> void:
	layer = 5
	_build_layout()


func set_zone(text: String) -> void:
	zone_label.text = text


func set_health(current: int, maximum: int) -> void:
	health_label.text = "HP %s/%s" % [current, maximum]


func set_sword_level(level: int, progress: int) -> void:
	sword_label.text = "Espada Nv.%s (%s/10)" % [level, progress]


func set_shards(current: int, target: int) -> void:
	shards_label.text = "Runas: %s/%s" % [current, target]


func set_enemies_remaining(current: int, total: int) -> void:
	enemies_label.text = "Sombras %s/%s" % [current, total]


func set_skills(dash_ready: bool, pulse_ready: bool, dash_unlocked: bool, pulse_unlocked: bool) -> void:
	var dash_text: String = "Dash listo" if dash_ready else "Dash..."
	var pulse_text: String = "Pulso listo" if pulse_ready else "Pulso..."
	if not dash_unlocked:
		dash_text = "Dash bloqueado"
	if not pulse_unlocked:
		pulse_text = "Pulso bloqueado"
	skills_label.text = "%s | %s" % [dash_text, pulse_text]


func set_objective(text: String) -> void:
	objective_label.text = "Obj: %s" % text


func show_message(text: String, duration: float = 3.0) -> void:
	message_label.text = text
	message_panel.visible = true
	if duration > 0.0:
		message_timer.start(duration)


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_panel.visible = true


func clear_prompt() -> void:
	prompt_panel.visible = false


func show_overlay(title: String, body: String, footer: String = "") -> void:
	overlay.visible = true
	overlay_title.text = title
	overlay_body.text = body
	overlay_footer.text = footer
	overlay_footer.visible = footer != ""


func hide_overlay() -> void:
	overlay.visible = false


func show_boss(name_text: String, current: int, maximum: int) -> void:
	boss_panel.visible = true
	boss_label.text = name_text
	var ratio: float = 0.0
	if maximum > 0:
		ratio = clampf(float(current) / float(maximum), 0.0, 1.0)
	boss_bar.custom_minimum_size = Vector2(180.0 * ratio, 8.0)


func hide_boss() -> void:
	boss_panel.visible = false


func _hide_message() -> void:
	message_panel.visible = false


func _build_layout() -> void:
	info_panel = PanelContainer.new()
	info_panel.offset_left = 8
	info_panel.offset_top = 8
	info_panel.custom_minimum_size = Vector2(90, 0)
	add_child(info_panel)

	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 0)
	info_panel.add_child(info_box)

	zone_label = Label.new()
	health_label = Label.new()
	sword_label = Label.new()
	shards_label = Label.new()
	enemies_label = Label.new()
	skills_label = Label.new()
	objective_label = Label.new()

	var labels: Array[Label] = [zone_label, health_label, sword_label, shards_label, enemies_label, skills_label, objective_label]
	for label in labels:
		label.add_theme_font_size_override("font_size", 6)
		label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	zone_label.text = "Ruinas"
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size = Vector2(100, 0)

	info_box.add_child(zone_label)
	info_box.add_child(health_label)
	info_box.add_child(sword_label)
	info_box.add_child(shards_label)
	info_box.add_child(enemies_label)
	info_box.add_child(skills_label)
	info_box.add_child(objective_label)

	boss_panel = PanelContainer.new()
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_top = 0.0
	boss_panel.anchor_right = 0.5
	boss_panel.anchor_bottom = 0.0
	boss_panel.offset_left = -110
	boss_panel.offset_right = 110
	boss_panel.offset_top = 8
	boss_panel.offset_bottom = 34
	boss_panel.visible = false
	add_child(boss_panel)

	var boss_box: VBoxContainer = VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 2)
	boss_panel.add_child(boss_box)

	boss_label = Label.new()
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 7)
	boss_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	boss_box.add_child(boss_label)

	boss_back = ColorRect.new()
	boss_back.color = Color(0.18, 0.08, 0.1, 0.88)
	boss_back.custom_minimum_size = Vector2(180, 8)
	boss_box.add_child(boss_back)

	boss_bar = ColorRect.new()
	boss_bar.color = Color(0.78, 0.18, 0.24, 0.95)
	boss_back.add_child(boss_bar)

	message_panel = PanelContainer.new()
	message_panel.anchor_left = 0.5
	message_panel.anchor_top = 1.0
	message_panel.anchor_right = 0.5
	message_panel.anchor_bottom = 1.0
	message_panel.offset_left = -100
	message_panel.offset_right = 100
	message_panel.offset_top = -70
	message_panel.offset_bottom = -45
	message_panel.visible = false
	add_child(message_panel)

	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.custom_minimum_size = Vector2(180, 18)
	message_label.add_theme_font_size_override("font_size", 7)
	message_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	message_panel.add_child(message_label)

	prompt_panel = PanelContainer.new()
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_left = -86
	prompt_panel.offset_right = 86
	prompt_panel.offset_top = -110
	prompt_panel.offset_bottom = -88
	prompt_panel.visible = false
	add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 7)
	prompt_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	prompt_panel.add_child(prompt_label)

	controls_panel = PanelContainer.new()
	controls_panel.anchor_left = 0.0
	controls_panel.anchor_top = 1.0
	controls_panel.anchor_right = 0.0
	controls_panel.anchor_bottom = 1.0
	controls_panel.offset_left = 8
	controls_panel.offset_right = 156
	controls_panel.offset_top = -28
	controls_panel.offset_bottom = -8
	add_child(controls_panel)

	controls_label = Label.new()
	controls_label.text = "Mover | Z/Ent | X | C | E | Esc"
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_label.add_theme_font_size_override("font_size", 6)
	controls_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	controls_panel.add_child(controls_label)

	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.02, 0.04, 0.88)
	overlay.visible = false
	add_child(overlay)

	var center_container: CenterContainer = CenterContainer.new()
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center_container)

	var overlay_panel: PanelContainer = PanelContainer.new()
	overlay_panel.custom_minimum_size = Vector2(360, 0)
	center_container.add_child(overlay_panel)

	var overlay_box: VBoxContainer = VBoxContainer.new()
	overlay_box.add_theme_constant_override("separation", 8)
	overlay_panel.add_child(overlay_box)

	overlay_title = Label.new()
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_size_override("font_size", 14)
	overlay_title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	overlay_box.add_child(overlay_title)

	overlay_body = Label.new()
	overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_body.add_theme_font_size_override("font_size", 10)
	overlay_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	overlay_box.add_child(overlay_body)

	overlay_footer = Label.new()
	overlay_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_footer.add_theme_font_size_override("font_size", 9)
	overlay_footer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	overlay_box.add_child(overlay_footer)

	message_timer = Timer.new()
	message_timer.one_shot = true
	message_timer.timeout.connect(_hide_message)
	add_child(message_timer)
