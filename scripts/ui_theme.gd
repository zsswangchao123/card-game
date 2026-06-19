extends RefCounted
class_name ShuiMoTheme

const INK: Color = Color(0.055, 0.075, 0.08)
const DEEP_INK: Color = Color(0.025, 0.035, 0.04)
const MIST: Color = Color(0.78, 0.87, 0.83)
const PAPER: Color = Color(0.91, 0.88, 0.78)
const PAPER_DIM: Color = Color(0.68, 0.71, 0.65)
const JADE: Color = Color(0.28, 0.62, 0.55)
const JADE_DARK: Color = Color(0.11, 0.32, 0.31)
const GOLD: Color = Color(0.86, 0.68, 0.34)
const RED_GOLD: Color = Color(0.78, 0.36, 0.23)
const PURPLE: Color = Color(0.62, 0.42, 0.74)
const MUTED: Color = Color(0.45, 0.53, 0.50)
const DAMAGE: Color = Color(0.92, 0.45, 0.30)
const BLOCK: Color = Color(0.55, 0.78, 0.70)
const DRAW: Color = Color(0.64, 0.72, 0.90)
const ENERGY: Color = Color(0.94, 0.78, 0.38)

const FONT_TITLE := 34
const FONT_HEADER := 24
const FONT_BODY := 18
const FONT_SMALL := 15

const CARD_SIZE := Vector2(164, 150)
const BUTTON_HEIGHT := 54
const PANEL_RADIUS := 8


static func rarity_color(rarity: String) -> Color:
	match rarity:
		"starter":
			return PAPER_DIM
		"common":
			return JADE
		"uncommon":
			return GOLD
		"rare":
			return PURPLE
		_:
			return MIST


static func card_base_color(card_type: String) -> Color:
	if card_type == "attack":
		return Color(0.08, 0.19, 0.19)
	if card_type == "skill":
		return Color(0.18, 0.31, 0.26)
	return Color(0.16, 0.18, 0.17)


static func intent_color(intent_type: String) -> Color:
	match intent_type:
		"attack":
			return DAMAGE
		"block":
			return BLOCK
		"mixed":
			return GOLD
		_:
			return MIST


static func make_style(bg: Color, border: Color, border_width := 1, radius := PANEL_RADIUS) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_top = 10
	style.content_margin_right = 12
	style.content_margin_bottom = 10
	return style


static func make_panel(title := "", variant := "default") -> PanelContainer:
	var panel := PanelContainer.new()
	var border := Color(0.32, 0.45, 0.40)
	var width := 1
	if variant == "elite" or variant == "boss":
		border = GOLD
		width = 2
	panel.add_theme_stylebox_override("panel", make_style(Color(0.09, 0.13, 0.13, 0.92), border, width, PANEL_RADIUS))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if title != "":
		panel.tooltip_text = title
	return panel


static func make_scroll_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_style(Color(0.88, 0.84, 0.72, 0.08), Color(0.42, 0.38, 0.28), 1, PANEL_RADIUS))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return panel


static func make_scene_backdrop(scene_type := "map") -> Control:
	var backdrop := Control.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)

	var paper := ColorRect.new()
	paper.color = Color(0.045, 0.060, 0.055, 1.0)
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(paper)

	var wash := ColorRect.new()
	var wash_color := JADE_DARK
	if scene_type == "combat":
		wash_color = Color(0.13, 0.18, 0.17)
	elif scene_type == "boss":
		wash_color = Color(0.18, 0.13, 0.16)
	wash.color = Color(wash_color.r, wash_color.g, wash_color.b, 0.42)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.offset_left = 18
	wash.offset_top = 18
	wash.offset_right = -18
	wash.offset_bottom = -18
	backdrop.add_child(wash)

	var horizon := PanelContainer.new()
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizon.add_theme_stylebox_override("panel", make_style(Color(0.02, 0.035, 0.035, 0.18), Color(0.45, 0.56, 0.50, 0.20), 1, 3))
	horizon.set_anchors_preset(Control.PRESET_FULL_RECT)
	horizon.offset_left = 42
	horizon.offset_top = 86
	horizon.offset_right = -42
	horizon.offset_bottom = -86
	backdrop.add_child(horizon)
	return backdrop


static func make_battle_stage(background_texture: Texture2D, min_height := 560) -> PanelContainer:
	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(980, min_height)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", make_style(Color(0.03, 0.04, 0.04, 0.96), Color(0.28, 0.38, 0.34), 1, 8))

	var layers := Control.new()
	layers.clip_contents = true
	layers.custom_minimum_size = Vector2(980, min_height)
	layers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layers.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_child(layers)

	var bg := TextureRect.new()
	bg.texture = background_texture
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layers.add_child(bg)

	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.035, 0.03, 0.24)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	layers.add_child(veil)
	return stage


static func make_combatant_sprite(texture: Texture2D, role := "enemy", variant := "combat") -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.custom_minimum_size = Vector2(300, 360) if variant == "boss" else Vector2(260, 320)
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sprite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sprite.tooltip_text = role + ":" + variant
	return sprite


static func make_combatant_status_stack(title: String, hp_text: String, block_text: String, role := "enemy") -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(230, 90)
	stack.add_theme_constant_override("separation", 5)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER

	var name := make_label(title, FONT_BODY, GOLD if role == "enemy" else PAPER)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(name)

	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 6)
	stack.add_child(stats)
	stats.add_child(make_stat_chip(hp_text, true))
	stats.add_child(make_stat_chip(block_text))
	return stack


static func make_combatant_art(title: String, role := "enemy", variant := "combat") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(210, 132)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border := JADE
	var sigil := "修"
	var tint := Color(0.07, 0.13, 0.12, 0.86)
	if role == "enemy":
		sigil = "妖"
		border = intent_color("attack")
		tint = Color(0.12, 0.08, 0.08, 0.86)
	if variant == "elite":
		border = GOLD
		sigil = "剑"
	elif variant == "boss":
		border = PURPLE
		sigil = "劫"
	panel.add_theme_stylebox_override("panel", make_style(tint, border, 2, 8))

	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 2)
	panel.add_child(body)

	var sigil_label := make_label(sigil, 48, Color(border.r, border.g, border.b, 0.92))
	sigil_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(sigil_label)

	var name_label := make_label(title, FONT_BODY, PAPER)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(name_label)
	return panel


static func make_route_node_button(node: Dictionary, floor_number: int, state := "available") -> Button:
	var variant := "primary" if state == "available" else "ghost"
	if state == "locked":
		variant = "disabled_path"
	var detail := str(node.get("description", ""))
	var text := "%02d  %s\n%s" % [floor_number, str(node["name"]), _route_type_name(str(node["type"]))]
	if detail != "":
		text += "  /  " + detail
	var button := make_button(text, variant)
	button.custom_minimum_size = Vector2(260, 82)
	button.add_theme_font_size_override("font_size", FONT_SMALL)
	button.disabled = state == "locked"
	return button


static func make_label(text: String, font_size := FONT_BODY, color := PAPER) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(text: String, variant := "default") -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(180, BUTTON_HEIGHT)
	button.add_theme_font_size_override("font_size", FONT_BODY)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_disabled_color", Color(PAPER_DIM.r, PAPER_DIM.g, PAPER_DIM.b, 0.62))
	_apply_button_style(button, variant)
	return button


static func make_card_button(card: Dictionary, enabled := true, disabled_reason := "") -> Button:
	var rarity: String = card["rarity"]
	var card_type: String = card["type"]
	var accent: Color = rarity_color(rarity)
	var button := Button.new()
	button.text = "%s\n费 %d  %s\n%s" % [card["name"], card["cost"], _type_name(card_type), card["description"]]
	button.custom_minimum_size = CARD_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", FONT_SMALL)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_disabled_color", Color(PAPER_DIM.r, PAPER_DIM.g, PAPER_DIM.b, 0.55))
	button.add_theme_stylebox_override("normal", make_style(card_base_color(card_type), accent, 2, 8))
	button.add_theme_stylebox_override("hover", make_style(card_base_color(card_type).lightened(0.08), GOLD, 2, 8))
	button.add_theme_stylebox_override("pressed", make_style(card_base_color(card_type).darkened(0.08), RED_GOLD, 2, 8))
	button.add_theme_stylebox_override("disabled", make_style(Color(0.10, 0.12, 0.12, 0.62), MUTED, 1, 8))
	button.disabled = not enabled
	button.modulate = Color(1, 1, 1, 1) if enabled else Color(1, 1, 1, 0.62)
	if disabled_reason != "":
		button.tooltip_text = disabled_reason
	return button


static func make_intent_chip(text: String, intent_type := "idle") -> PanelContainer:
	var color: Color = intent_color(intent_type)
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(150, 40)
	chip.add_theme_stylebox_override("panel", make_style(Color(0.05, 0.08, 0.08, 0.84), color, 1, 6))
	var label := make_label(text, FONT_BODY, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


static func make_status_chip(status_id: String, amount: int) -> PanelContainer:
	var color := status_color(status_id)
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(86, 32)
	chip.tooltip_text = status_tooltip(status_id)
	chip.add_theme_stylebox_override("panel", make_style(Color(0.04, 0.07, 0.07, 0.82), color, 1, 6))
	var label := make_label("%s %d" % [status_name(status_id), amount], FONT_SMALL, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


static func make_relic_chip(relic: Dictionary) -> PanelContainer:
	var color := rarity_color(relic["rarity"])
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(110, 32)
	chip.tooltip_text = relic["description"]
	chip.add_theme_stylebox_override("panel", make_style(Color(0.09, 0.08, 0.05, 0.82), color, 1, 6))
	var label := make_label(relic["name"], FONT_SMALL, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


static func make_deck_card_panel(card: Dictionary, count: int, upgraded := false) -> PanelContainer:
	var border := rarity_color(card["rarity"])
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_style(Color(0.07, 0.10, 0.10, 0.86), border, 1, 7))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	panel.add_child(body)
	var title_suffix := "+" if upgraded and not card["name"].ends_with("+") else ""
	var title := "%s%s  x%d" % [card["name"], title_suffix, count]
	body.add_child(make_label(title, FONT_BODY, GOLD if upgraded else PAPER))
	body.add_child(make_label("费 %d  %s  %s" % [card["cost"], _type_name(card["type"]), card["description"]], FONT_SMALL, MIST))
	return panel


static func make_rest_choice_button(title: String, detail: String, variant := "default") -> Button:
	var button := make_button(title + "\n" + detail, variant)
	button.custom_minimum_size = Vector2(220, 76)
	button.add_theme_font_size_override("font_size", FONT_SMALL)
	return button


static func make_shop_item_button(title: String, detail: String, price: int, affordable := true) -> Button:
	var button := make_button("%s\n%s  /  %s" % [title, detail, price_text(price)], "default" if affordable else "ghost")
	button.custom_minimum_size = Vector2(260, 86)
	button.add_theme_font_size_override("font_size", FONT_SMALL)
	button.disabled = not affordable
	if not affordable:
		button.tooltip_text = "金币不足"
	return button


static func price_text(price: int) -> String:
	return "%d 金币" % price


static func make_detail_preview_panel() -> PanelContainer:
	var panel := make_panel("detail_preview")
	panel.custom_minimum_size = Vector2(280, 132)
	return panel


static func format_card_detail(card: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("%s  [%s / %s]" % [card["name"], _type_name(card["type"]), card["rarity"]])
	lines.append("费用 %d" % card["cost"])
	lines.append(card["description"])
	if card.has("upgrade"):
		var upgrade: Dictionary = card["upgrade"]
		lines.append("升级后：%s" % upgrade.get("description", card["description"]))
	if card.has("apply_self_status"):
		lines.append("自身状态：" + str(card["apply_self_status"]))
	if card.has("apply_enemy_status"):
		lines.append("敌方状态：" + str(card["apply_enemy_status"]))
	return "\n".join(lines)


static func format_relic_detail(relic: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("%s  [%s]" % [relic["name"], relic["rarity"]])
	lines.append(relic["description"])
	var triggers: Array[String] = []
	for effect in relic["effects"]:
		triggers.append("%s: %s %+d" % [effect["trigger"], effect["type"], int(effect.get("amount", 0))])
	if not triggers.is_empty():
		lines.append("触发：" + "；".join(triggers))
	return "\n".join(lines)


static func make_feedback_label(text: String, feedback_type := "default") -> Label:
	var color := MIST
	match feedback_type:
		"damage":
			color = DAMAGE
		"block":
			color = BLOCK
		"draw":
			color = DRAW
		"energy":
			color = ENERGY
	var label := make_label(text, FONT_BODY, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_HEADER)
	return label


static func make_stat_chip(text: String, important := false) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(92, 34)
	chip.add_theme_stylebox_override("panel", make_style(Color(0.05, 0.08, 0.08, 0.78), Color(0.25, 0.34, 0.32), 1, 6))
	var label := make_label(text, FONT_BODY, GOLD if important else MIST)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


static func _apply_button_style(button: Button, variant: String) -> void:
	var normal_bg := Color(0.13, 0.25, 0.23)
	var border := JADE
	if variant == "primary":
		normal_bg = Color(0.21, 0.36, 0.28)
		border = GOLD
	elif variant == "ghost":
		normal_bg = Color(0.08, 0.11, 0.11, 0.74)
		border = MUTED
	elif variant == "disabled_path":
		normal_bg = Color(0.07, 0.08, 0.08, 0.58)
		border = Color(0.22, 0.25, 0.24)

	button.add_theme_stylebox_override("normal", make_style(normal_bg, border, 1, 7))
	button.add_theme_stylebox_override("hover", make_style(normal_bg.lightened(0.08), GOLD, 1, 7))
	button.add_theme_stylebox_override("pressed", make_style(normal_bg.darkened(0.08), RED_GOLD, 1, 7))
	button.add_theme_stylebox_override("disabled", make_style(Color(0.07, 0.08, 0.08, 0.62), MUTED, 1, 7))


static func _type_name(card_type: String) -> String:
	match card_type:
		"attack":
			return "攻击"
		"skill":
			return "技能"
		_:
			return "法诀"


static func _route_type_name(node_type: String) -> String:
	match node_type:
		"combat":
			return "战斗"
		"elite":
			return "精英"
		"event":
			return "事件"
		"rest":
			return "灵泉"
		"shop":
			return "商店"
		"boss":
			return "雷劫"
		_:
			return node_type


static func status_name(status_id: String) -> String:
	match status_id:
		"strength":
			return "强劲"
		"weak":
			return "虚弱"
		"vulnerable":
			return "易伤"
		_:
			return status_id


static func status_tooltip(status_id: String) -> String:
	match status_id:
		"strength":
			return "攻击伤害提高。"
		"weak":
			return "攻击输出降低。"
		"vulnerable":
			return "受到攻击伤害提高。"
		_:
			return ""


static func status_color(status_id: String) -> Color:
	match status_id:
		"strength":
			return GOLD
		"weak":
			return MUTED
		"vulnerable":
			return RED_GOLD
		_:
			return MIST
