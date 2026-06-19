extends Control

const CARD_DATA_PATH := "res://data/cards.json"
const STARTER_DECK_PATH := "res://data/starter_deck.json"
const ENEMY_DATA_PATH := "res://data/enemies.json"
const ROUTE_PATH := "res://data/route.json"
const REWARD_POOL_PATH := "res://data/reward_pools.json"
const RELIC_DATA_PATH := "res://data/relics.json"
const CLICK_SOUND_PATH := "res://assets/third_party/kenney_ui_pack/Sounds/click-a.ogg"
const BATTLE_BG_PATH := "res://assets/shuimo/battle_bg.png"
const PLAYER_ART_PATH := "res://assets/shuimo/characters/player_cultivator.png"
const ENEMY_ART_PATHS := {
	"bamboo_spirit": "res://assets/shuimo/characters/bamboo_spirit.png",
	"ink_fox": "res://assets/shuimo/characters/ink_fox.png",
	"sword_puppet": "res://assets/shuimo/characters/sword_puppet.png",
	"tribulation_avatar": "res://assets/shuimo/characters/tribulation_avatar.png",
}
const GameDataManagerResource := preload("res://scripts/data_manager.gd")
const RunStateResource := preload("res://scripts/run_state.gd")
const CombatSystemResource := preload("res://scripts/combat_system.gd")
const RewardSystemResource := preload("res://scripts/reward_system.gd")
const SHOP_CARD_PRICE := 45
const SHOP_RELIC_PRICE := 90
const SHOP_REMOVE_PRICE := 60

var rng := RandomNumberGenerator.new()
var data_manager: RefCounted = GameDataManagerResource.new()
var run_state: RefCounted = RunStateResource.new()
var combat_system: RefCounted = CombatSystemResource.new()
var reward_system: RefCounted = RewardSystemResource.new()

var cards_by_id: Dictionary = {}
var enemies_by_id: Dictionary = {}
var relics_by_id: Dictionary = {}
var route_nodes: Array = []
var route_floors: Array = []
var active_route_node: Dictionary = {}
var completed_route_nodes: Array = []
var reward_pool: Array = []
var relic_pool: Array = []

var player_max_hp := 70
var player_hp := 70
var player_block := 0
var gold := 0
var max_energy := 3
var energy := 3
var floor_index := 0

var deck: Array = []
var draw_pile: Array = []
var discard_pile: Array = []
var hand: Array = []
var relics: Array = []
var player_statuses: Dictionary = {}
var enemy_statuses: Dictionary = {}
var first_attack_played := false
var pending_relic_reward := false
var previous_screen := "map"
var shop_cards: Array = []
var shop_relic := ""
var shop_remove_available := true

var current_enemy: Dictionary = {}
var enemy_hp := 0
var enemy_block := 0
var intent_index := 0
var message := ""

var root: VBoxContainer
var title_label: Label
var status_row: HBoxContainer
var message_label: Label
var detail_preview_label: Label
var content: VBoxContainer
var overlay_layer: Control
var click_player: AudioStreamPlayer
var enemy_panel_ref: Control
var player_panel_ref: Control


func _ready() -> void:
	rng.randomize()
	load_game_data()
	build_ui()
	start_run()


func load_game_data() -> void:
	for card in load_json(CARD_DATA_PATH):
		cards_by_id[card["id"]] = card
	for enemy in load_json(ENEMY_DATA_PATH):
		enemies_by_id[enemy["id"]] = enemy
	for relic in load_json(RELIC_DATA_PATH):
		relics_by_id[relic["id"]] = relic
		relic_pool.append(relic["id"])
	var route_data: Dictionary = load_json(ROUTE_PATH)
	route_floors = build_route_floors(route_data)
	route_nodes = []
	for floor in route_floors:
		var choices: Array = floor["choices"]
		if not choices.is_empty():
			route_nodes.append(choices[0])
	reward_pool = load_json(REWARD_POOL_PATH)["cards"]


func load_json(path: String) -> Variant:
	return data_manager.load_json(path)


func build_ui() -> void:
	add_child(ShuiMoTheme.make_scene_backdrop("map"))

	root = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30
	root.offset_top = 22
	root.offset_right = -30
	root.offset_bottom = -24
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	root.add_child(top_bar)

	title_label = ShuiMoTheme.make_label("登仙试炼", ShuiMoTheme.FONT_TITLE, ShuiMoTheme.PAPER)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_label)

	status_row = HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_END
	status_row.add_theme_constant_override("separation", 8)
	top_bar.add_child(status_row)

	var message_panel := ShuiMoTheme.make_panel("message")
	root.add_child(message_panel)
	var message_margin := make_margin(12)
	message_panel.add_child(message_margin)
	message_label = ShuiMoTheme.make_label("", ShuiMoTheme.FONT_BODY, ShuiMoTheme.GOLD)
	message_margin.add_child(message_label)

	var scroll_panel := ShuiMoTheme.make_scroll_panel()
	root.add_child(scroll_panel)
	var scroll_margin := make_margin(16)
	scroll_panel.add_child(scroll_margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_margin.add_child(scroll)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	overlay_layer = Control.new()
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay_layer)

	click_player = AudioStreamPlayer.new()
	click_player.stream = load(CLICK_SOUND_PATH)
	add_child(click_player)


func start_run() -> void:
	player_max_hp = 70
	player_hp = player_max_hp
	player_block = 0
	gold = 60
	max_energy = 3
	energy = max_energy
	floor_index = 0
	active_route_node = {}
	completed_route_nodes = []
	deck = load_json(STARTER_DECK_PATH)["cards"].duplicate()
	relics = []
	player_statuses = {}
	enemy_statuses = {}
	first_attack_played = false
	pending_relic_reward = false
	shop_cards = []
	shop_relic = ""
	shop_remove_available = true
	message = "你踏入秘境，手中只有基础剑诀与护体法。"
	show_map()


func show_map() -> void:
	clear_content()
	previous_screen = "map"
	title_label.text = "登仙试炼"
	update_status()
	message_label.text = message

	var intro := ShuiMoTheme.make_label("秘境路径", ShuiMoTheme.FONT_HEADER, ShuiMoTheme.PAPER)
	content.add_child(intro)
	add_deck_view_button()
	render_route_choices()


func build_route_floors(route_data: Dictionary) -> Array:
	if route_data.has("floors"):
		var configured_floors: Array = route_data["floors"]
		return configured_floors
	var floors: Array = []
	for i in range(route_data["nodes"].size()):
		var node: Dictionary = route_data["nodes"][i]
		floors.append({
			"id": "legacy_%02d" % (i + 1),
			"name": node.get("name", "秘境"),
			"choices": [node],
		})
	return floors


func get_current_floor_choices() -> Array:
	if floor_index < 0 or floor_index >= route_floors.size():
		return []
	var floor: Dictionary = route_floors[floor_index]
	var choices: Array = floor["choices"]
	return choices


func render_route_choices() -> void:
	for i in range(completed_route_nodes.size()):
		var node: Dictionary = completed_route_nodes[i]
		var past := ShuiMoTheme.make_route_node_button(node, i + 1, "passed")
		past.disabled = true
		content.add_child(past)

	if floor_index >= route_floors.size():
		return

	var floor: Dictionary = route_floors[floor_index]
	var floor_label := ShuiMoTheme.make_label("第 %d 层：%s，选择下一步" % [floor_index + 1, floor.get("name", "秘境")], ShuiMoTheme.FONT_BODY, ShuiMoTheme.GOLD)
	content.add_child(floor_label)

	var choices: Array = get_current_floor_choices()
	var choice_row := HBoxContainer.new()
	choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_row.add_theme_constant_override("separation", 12)
	content.add_child(choice_row)
	for i in range(choices.size()):
		var node: Dictionary = choices[i]
		var button := ShuiMoTheme.make_route_node_button(node, floor_index + 1, "available")
		button.pressed.connect(enter_node.bind(i))
		bind_click_sound(button)
		choice_row.add_child(button)


func enter_node(index: int) -> void:
	var choices: Array = get_current_floor_choices()
	if index < 0 or index >= choices.size():
		return
	var node: Dictionary = choices[index]
	active_route_node = node
	if node["type"] in ["combat", "elite", "boss"]:
		start_combat(node["enemy_id"])
	elif node["type"] == "rest":
		show_rest_options()
	elif node["type"] == "shop":
		show_shop()
	else:
		show_event()


func show_event() -> void:
	clear_content()
	previous_screen = "event"
	title_label.text = "古碑"
	update_status()
	message_label.text = "古碑上刻着残缺心法。你可以稳固根基，或冒险参悟一张新牌。"
	add_deck_view_button()

	var event_panel := ShuiMoTheme.make_panel("event")
	content.add_child(event_panel)
	var body := make_vbox_panel_body(event_panel, 12)
	body.add_child(ShuiMoTheme.make_label("纸卷残碑", ShuiMoTheme.FONT_HEADER, ShuiMoTheme.PAPER))
	body.add_child(ShuiMoTheme.make_label("碑文如淡墨浮起，片刻后又隐入石纹。", ShuiMoTheme.FONT_BODY, ShuiMoTheme.MIST))

	var max_hp_button := ShuiMoTheme.make_button("稳固根基：最大生命 +8，并回复 8 点生命", "primary")
	max_hp_button.pressed.connect(choose_event_max_hp)
	bind_click_sound(max_hp_button)
	body.add_child(max_hp_button)

	var card_id: String = reward_pool[rng.randi_range(0, reward_pool.size() - 1)]
	var card: Dictionary = get_card_data(card_id)
	var card_button := ShuiMoTheme.make_button("参悟牌诀：获得 " + card["name"], "default")
	card_button.pressed.connect(choose_event_card.bind(card_id))
	bind_click_sound(card_button)
	body.add_child(card_button)

	var relic_id := pick_relic("common")
	if relic_id != "":
		var relic: Dictionary = relics_by_id[relic_id]
		var relic_button := ShuiMoTheme.make_button("以血炼器：失去 6 点生命，获得 " + relic["name"], "ghost")
		relic_button.pressed.connect(choose_event_relic.bind(relic_id))
		bind_click_sound(relic_button)
		body.add_child(relic_button)


func choose_event_max_hp() -> void:
	player_max_hp += 8
	player_hp = min(player_max_hp, player_hp + 8)
	message = "你参透古碑根基篇，气血更稳。"
	advance_route_node()
	show_map()


func choose_event_card(card_id: String) -> void:
	var card: Dictionary = get_card_data(card_id)
	deck.append(card_id)
	message = "你记下了 " + card["name"] + "。"
	advance_route_node()
	show_map()


func choose_event_relic(relic_id: String) -> void:
	player_hp = max(1, player_hp - 6)
	gain_relic(relic_id)
	var relic: Dictionary = relics_by_id[relic_id]
	message = "你以气血温养法宝，获得 " + relic["name"] + "。"
	advance_route_node()
	show_map()


func start_combat(enemy_id: String) -> void:
	current_enemy = enemies_by_id[enemy_id].duplicate(true)
	enemy_hp = current_enemy["max_hp"]
	enemy_block = 0
	intent_index = 0
	player_block = 0
	player_statuses = {}
	enemy_statuses = {}
	first_attack_played = false
	draw_pile = deck.duplicate()
	discard_pile = []
	hand = []
	shuffle_array(draw_pile)
	var start_effects: Dictionary = trigger_relics("combat_start")
	var start_block := int(start_effects.get("block", 0))
	if start_block > 0:
		player_block += start_block
		message = "遭遇 %s。法宝护体，获得 %d 护体。" % [current_enemy["name"], start_block]
	else:
		message = "遭遇 " + current_enemy["name"] + "。"
	start_player_turn(false)


func start_player_turn(reset_block := true) -> void:
	energy = max_energy
	if reset_block:
		player_block = 0
	draw_cards(5)
	render_combat()


func draw_cards(count: int) -> void:
	for _i in range(count):
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return
			draw_pile = discard_pile.duplicate()
			discard_pile.clear()
			shuffle_array(draw_pile)
		hand.append(draw_pile.pop_back())


func get_card_data(card_entry: Variant) -> Dictionary:
	var card_id := base_card_id(str(card_entry))
	var card: Dictionary = cards_by_id[card_id].duplicate(true)
	if is_upgraded_card_id(str(card_entry)) and card.has("upgrade"):
		var upgrade: Dictionary = card["upgrade"]
		for key in upgrade.keys():
			card[key] = upgrade[key]
	return card


func base_card_id(card_entry: String) -> String:
	if card_entry.ends_with("+"):
		return card_entry.substr(0, card_entry.length() - 1)
	return card_entry


func is_upgraded_card_id(card_entry: String) -> bool:
	return card_entry.ends_with("+")


func build_upgraded_card(card: Dictionary) -> Dictionary:
	var upgraded: Dictionary = card.duplicate(true)
	if card.has("upgrade"):
		var upgrade: Dictionary = card["upgrade"]
		for key in upgrade.keys():
			upgraded[key] = upgrade[key]
	return upgraded


func get_upgradeable_deck_indices() -> Array[int]:
	var indices: Array[int] = []
	for i in range(deck.size()):
		var entry := str(deck[i])
		if is_upgraded_card_id(entry):
			continue
		var card_id := base_card_id(entry)
		if cards_by_id[card_id].has("upgrade"):
			indices.append(i)
	return indices


func add_deck_view_button() -> void:
	var button := ShuiMoTheme.make_button("查看牌组", "ghost")
	button.pressed.connect(show_deck_view)
	bind_click_sound(button)
	content.add_child(button)


func play_card(index: int) -> void:
	if index < 0 or index >= hand.size():
		return
	var card_id: String = hand[index]
	var card: Dictionary = get_card_data(card_id)
	if card["cost"] > energy:
		message = "灵气不足，无法打出 " + card["name"] + "。"
		render_combat()
		spawn_floating_text("灵气不足", "energy")
		return

	hand.remove_at(index)
	energy -= card["cost"]
	energy += card["energy"]
	var dealt_damage := 0
	var gained_block: int = card["block"]
	var drawn_cards: int = card["draw"]
	var gained_energy: int = card["energy"]
	if card["block"] > 0:
		player_block += card["block"]
	if card.has("apply_self_status"):
		apply_statuses(player_statuses, card["apply_self_status"])
	if card.has("apply_enemy_status"):
		apply_statuses(enemy_statuses, card["apply_enemy_status"])
	if card["damage"] > 0:
		var raw_damage: int = calculate_attack_damage(card["damage"], player_statuses, enemy_statuses, true)
		if not first_attack_played:
			var attack_effects: Dictionary = trigger_relics("first_attack")
			var bonus_damage := int(attack_effects.get("damage", 0))
			raw_damage += bonus_damage
			first_attack_played = true
		var absorbed: int = min(enemy_block, raw_damage)
		enemy_block -= absorbed
		dealt_damage = raw_damage - absorbed
		enemy_hp -= dealt_damage
	if card["draw"] > 0:
		draw_cards(card["draw"])
	discard_pile.append(card_id)
	message = build_card_action_summary(card, dealt_damage, gained_block, drawn_cards, gained_energy)

	if enemy_hp <= 0:
		render_combat()
		animate_combatant_action("player", card["type"])
		animate_card_play(card)
		show_card_feedback(dealt_damage, gained_block, drawn_cards, gained_energy)
		await get_tree().create_timer(0.22).timeout
		win_combat()
	else:
		render_combat()
		animate_combatant_action("player", card["type"])
		animate_card_play(card)
		show_card_feedback(dealt_damage, gained_block, drawn_cards, gained_energy)


func end_turn() -> void:
	discard_pile.append_array(hand)
	hand.clear()
	tick_statuses(player_statuses)
	resolve_enemy_turn()


func resolve_enemy_turn() -> void:
	var intent: Dictionary = get_enemy_intent()
	if intent["block"] > 0:
		enemy_block += intent["block"]
	if intent.has("apply_self_status"):
		apply_statuses(enemy_statuses, intent["apply_self_status"])
	if intent.has("apply_player_status"):
		apply_statuses(player_statuses, intent["apply_player_status"])
	if intent["attack"] > 0:
		var attack_damage: int = calculate_attack_damage(intent["attack"], enemy_statuses, player_statuses, true)
		var damage: int = max(0, attack_damage - player_block)
		player_hp -= damage
		message = current_enemy["name"] + " 使用 " + intent["text"] + "，你受到 %d 点伤害。" % damage
	else:
		message = current_enemy["name"] + " 使用 " + intent["text"] + "。"

	render_combat()
	animate_combatant_action("enemy", "attack" if intent["attack"] > 0 else "skill")
	if intent["block"] > 0:
		spawn_floating_text("+%d 护体" % intent["block"], "block")
		pulse_control(enemy_panel_ref, "block")
	if intent["attack"] > 0:
		var attack_damage: int = calculate_attack_damage(intent["attack"], enemy_statuses, player_statuses, true)
		var damage: int = max(0, attack_damage - player_block)
		spawn_floating_text("-%d 生命" % damage, "damage")
		pulse_control(player_panel_ref, "damage")
	await get_tree().create_timer(0.55).timeout

	if player_hp <= 0:
		show_game_over(false)
		return

	intent_index = (intent_index + 1) % current_enemy["intents"].size()
	tick_statuses(enemy_statuses)
	start_player_turn()


func win_combat() -> void:
	var node: Dictionary = current_route_node()
	if node["type"] == "boss":
		show_game_over(true)
		return
	var earned_gold: int = reward_system.combat_gold_reward(node["type"])
	gold += earned_gold
	var win_effects: Dictionary = trigger_relics("combat_win")
	var win_heal := int(win_effects.get("heal", 0))
	if win_heal > 0:
		player_hp = min(player_max_hp, player_hp + win_heal)
		message = "战斗胜利，获得 %d 金币。法宝回响，回复 %d 点生命。" % [earned_gold, win_heal]
	else:
		message = "战斗胜利，获得 %d 金币。" % earned_gold
	pending_relic_reward = node["type"] == "elite"
	advance_route_node()
	show_reward()


func show_reward() -> void:
	clear_content()
	previous_screen = "reward"
	title_label.text = "战斗奖励"
	update_status()
	message_label.text = "选择一张牌加入牌组，或保持牌组精简。"
	add_deck_view_button()
	add_detail_preview("悬浮奖励卡牌或法宝，可查看完整详情。")

	if pending_relic_reward:
		var relic_id := pick_relic()
		if relic_id != "":
			gain_relic(relic_id)
			var relic: Dictionary = relics_by_id[relic_id]
			var relic_title := ShuiMoTheme.make_label("精英战利品", ShuiMoTheme.FONT_HEADER, ShuiMoTheme.GOLD)
			content.add_child(relic_title)
			var relic_chip := ShuiMoTheme.make_relic_chip(relic)
			bind_detail_preview(relic_chip, relic_detail_text(relic))
			content.add_child(relic_chip)
			message_label.text = "击败精英，获得法宝 " + relic["name"] + "。也可再选择一张牌。"
		pending_relic_reward = false

	var reward_row := HBoxContainer.new()
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 12)
	content.add_child(reward_row)

	var choices: Array = pick_reward_cards(3)
	for card_id in choices:
		var card: Dictionary = get_card_data(card_id)
		var button := ShuiMoTheme.make_card_button(card, true)
		button.pressed.connect(choose_reward_card.bind(card_id))
		bind_detail_preview(button, card_detail_text(card))
		bind_click_sound(button)
		reward_row.add_child(button)

	var skip_button := ShuiMoTheme.make_button("跳过奖励", "ghost")
	skip_button.pressed.connect(skip_reward)
	bind_click_sound(skip_button)
	content.add_child(skip_button)


func choose_reward_card(card_id: String) -> void:
	var card: Dictionary = get_card_data(card_id)
	deck.append(card_id)
	message = "获得 " + card["name"] + "。"
	show_map()


func skip_reward() -> void:
	message = "你选择保持牌组精简。"
	show_map()


func show_rest_options() -> void:
	clear_content()
	previous_screen = "rest"
	title_label.text = "灵泉"
	update_status()
	var bonus: int = trigger_relics("rest_heal_bonus").get("heal", 0)
	message_label.text = "泉雾绕身。选择一次调息、淬炼或忘诀。"
	add_deck_view_button()

	var panel := ShuiMoTheme.make_panel("rest")
	content.add_child(panel)
	var body := make_vbox_panel_body(panel, 12)
	body.add_child(ShuiMoTheme.make_label("灵泉抉择", ShuiMoTheme.FONT_HEADER, ShuiMoTheme.PAPER))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)

	var heal_button := ShuiMoTheme.make_rest_choice_button("调息", "回复 %d 点生命" % [20 + bonus], "primary")
	heal_button.pressed.connect(choose_rest_heal.bind(20 + bonus))
	bind_click_sound(heal_button)
	row.add_child(heal_button)

	var upgrade_button := ShuiMoTheme.make_rest_choice_button("淬炼", "强化一张可升级牌", "default")
	upgrade_button.disabled = get_upgradeable_deck_indices().is_empty()
	if upgrade_button.disabled:
		upgrade_button.tooltip_text = "当前牌组没有可升级牌。"
	upgrade_button.pressed.connect(show_upgrade_choices)
	bind_click_sound(upgrade_button)
	row.add_child(upgrade_button)

	var remove_button := ShuiMoTheme.make_rest_choice_button("忘诀", "移除一张牌", "ghost")
	remove_button.disabled = deck.size() <= 1
	if remove_button.disabled:
		remove_button.tooltip_text = "牌组至少需要保留 1 张牌。"
	remove_button.pressed.connect(show_remove_choices)
	bind_click_sound(remove_button)
	row.add_child(remove_button)


func choose_rest_heal(amount: int) -> void:
	player_hp = min(player_max_hp, player_hp + amount)
	advance_after_rest("灵泉洗净伤势，回复 %d 点生命。" % amount)


func show_upgrade_choices() -> void:
	clear_content()
	previous_screen = "rest"
	title_label.text = "淬炼牌诀"
	update_status()
	message_label.text = "选择一张牌进行强化。"

	var choices := get_upgradeable_deck_indices()
	for deck_index in choices:
		var card := get_card_data(deck[deck_index])
		var upgraded_preview := build_upgraded_card(card)
		var button := ShuiMoTheme.make_button("%s  →  %s\n%s" % [card["name"], upgraded_preview["name"], upgraded_preview["description"]], "default")
		button.pressed.connect(upgrade_deck_card.bind(deck_index))
		bind_click_sound(button)
		content.add_child(button)

	var back_button := ShuiMoTheme.make_button("返回灵泉", "ghost")
	back_button.pressed.connect(show_rest_options)
	bind_click_sound(back_button)
	content.add_child(back_button)


func show_remove_choices() -> void:
	clear_content()
	previous_screen = "rest"
	title_label.text = "忘诀"
	update_status()
	message_label.text = "选择一张牌移出牌组。"

	for i in range(deck.size()):
		var card := get_card_data(deck[i])
		var button := ShuiMoTheme.make_button("忘却 " + card["name"] + "\n" + card["description"], "ghost")
		button.disabled = deck.size() <= 1
		button.pressed.connect(remove_deck_card.bind(i))
		bind_click_sound(button)
		content.add_child(button)

	var back_button := ShuiMoTheme.make_button("返回灵泉", "ghost")
	back_button.pressed.connect(show_rest_options)
	bind_click_sound(back_button)
	content.add_child(back_button)


func upgrade_deck_card(deck_index: int) -> void:
	if deck_index < 0 or deck_index >= deck.size():
		return
	var card := get_card_data(deck[deck_index])
	if not card.has("upgrade"):
		message = card["name"] + " 暂无可淬炼之法。"
		show_rest_options()
		return
	deck[deck_index] = str(deck[deck_index]) + "+"
	advance_after_rest("你淬炼了 " + card["name"] + "。")


func remove_deck_card(deck_index: int) -> void:
	if deck.size() <= 1 or deck_index < 0 or deck_index >= deck.size():
		return
	var card := get_card_data(deck[deck_index])
	deck.remove_at(deck_index)
	advance_after_rest("你忘却了 " + card["name"] + "。")


func advance_after_rest(rest_message: String) -> void:
	message = rest_message
	advance_route_node()
	show_map()


func show_deck_view() -> void:
	clear_content()
	title_label.text = "当前牌组"
	update_status()
	message_label.text = "经卷展开，所有已习得牌诀一览。"

	var counts: Dictionary = {}
	var order: Array[String] = []
	for entry in deck:
		var key := str(entry)
		if not counts.has(key):
			counts[key] = 0
			order.append(key)
		counts[key] = int(counts[key]) + 1

	for key in order:
		var card := get_card_data(key)
		content.add_child(ShuiMoTheme.make_deck_card_panel(card, int(counts[key]), is_upgraded_card_id(key)))

	var back_button := ShuiMoTheme.make_button("返回", "primary")
	back_button.pressed.connect(return_from_deck_view)
	bind_click_sound(back_button)
	content.add_child(back_button)


func return_from_deck_view() -> void:
	match previous_screen:
		"reward":
			show_reward()
		"event":
			show_event()
		"rest":
			show_rest_options()
		"shop":
			show_shop()
		_:
			show_map()


func add_detail_preview(default_text: String) -> void:
	add_detail_preview_to(content, default_text)


func add_detail_preview_to(parent: Control, default_text: String) -> void:
	var preview_panel := ShuiMoTheme.make_detail_preview_panel()
	parent.add_child(preview_panel)
	var margin := make_margin(10)
	preview_panel.add_child(margin)
	detail_preview_label = ShuiMoTheme.make_label(default_text, ShuiMoTheme.FONT_SMALL, ShuiMoTheme.MIST)
	margin.add_child(detail_preview_label)


func set_detail_preview(text: String) -> void:
	if detail_preview_label != null:
		detail_preview_label.text = text


func clear_detail_preview() -> void:
	if detail_preview_label != null:
		detail_preview_label.text = "悬浮选项，可查看完整详情。"


func card_detail_text(card: Dictionary) -> String:
	return ShuiMoTheme.format_card_detail(card)


func relic_detail_text(relic: Dictionary) -> String:
	return ShuiMoTheme.format_relic_detail(relic)


func bind_detail_preview(control: Control, text: String) -> void:
	control.tooltip_text = text
	control.mouse_entered.connect(set_detail_preview.bind(text))
	control.mouse_exited.connect(clear_detail_preview)


func show_shop() -> void:
	clear_content()
	previous_screen = "shop"
	title_label.text = "玉市"
	update_status()
	message_label.text = "玉灯半明，摊主把牌诀与法宝铺在旧纸上。"
	add_deck_view_button()
	ensure_shop_inventory()

	var panel := ShuiMoTheme.make_panel("shop")
	content.add_child(panel)
	var body := make_vbox_panel_body(panel, 12)
	body.add_child(ShuiMoTheme.make_label("玉市商铺", ShuiMoTheme.FONT_HEADER, ShuiMoTheme.PAPER))
	add_detail_preview_to(body, "悬浮商品，可查看完整详情、价格与购买限制。")

	for i in range(shop_cards.size()):
		var card_id: String = shop_cards[i]
		if card_id == "":
			continue
		var card := get_card_data(card_id)
		var button := ShuiMoTheme.make_shop_item_button("购买 " + card["name"], card["description"], SHOP_CARD_PRICE, can_afford(SHOP_CARD_PRICE))
		button.pressed.connect(buy_shop_card.bind(i))
		bind_detail_preview(button, card_detail_text(card) + "\n价格：" + ShuiMoTheme.price_text(SHOP_CARD_PRICE))
		bind_click_sound(button)
		body.add_child(button)

	if shop_relic != "":
		var relic: Dictionary = relics_by_id[shop_relic]
		var relic_button := ShuiMoTheme.make_shop_item_button("购买 " + relic["name"], relic["description"], SHOP_RELIC_PRICE, can_afford(SHOP_RELIC_PRICE))
		relic_button.pressed.connect(buy_shop_relic)
		bind_detail_preview(relic_button, relic_detail_text(relic) + "\n价格：" + ShuiMoTheme.price_text(SHOP_RELIC_PRICE))
		bind_click_sound(relic_button)
		body.add_child(relic_button)

	var remove_button := ShuiMoTheme.make_shop_item_button("忘诀服务", "移除一张牌", SHOP_REMOVE_PRICE, shop_remove_available and deck.size() > 1 and can_afford(SHOP_REMOVE_PRICE))
	if deck.size() <= 1:
		remove_button.tooltip_text = "牌组至少需要保留 1 张牌。"
	elif not shop_remove_available:
		remove_button.tooltip_text = "本次商店已经使用过忘诀服务。"
	elif not can_afford(SHOP_REMOVE_PRICE):
		remove_button.tooltip_text = "金币不足，需要 %d 金币。" % SHOP_REMOVE_PRICE
	remove_button.pressed.connect(buy_shop_remove)
	bind_detail_preview(remove_button, "忘诀服务\n移除一张牌，精简牌组。\n价格：" + ShuiMoTheme.price_text(SHOP_REMOVE_PRICE))
	bind_click_sound(remove_button)
	body.add_child(remove_button)

	var leave_button := ShuiMoTheme.make_button("离开玉市", "primary")
	leave_button.pressed.connect(leave_shop)
	bind_click_sound(leave_button)
	body.add_child(leave_button)


func ensure_shop_inventory() -> void:
	if shop_cards.is_empty():
		shop_cards = pick_reward_cards(2)
	if shop_relic == "":
		shop_relic = pick_relic()


func buy_shop_card(shop_index: int) -> void:
	if shop_index < 0 or shop_index >= shop_cards.size():
		return
	var card_id: String = shop_cards[shop_index]
	if card_id == "" or not spend_gold(SHOP_CARD_PRICE):
		message = "金币不足，买不起这张牌。"
		show_shop()
		return
	deck.append(card_id)
	var card := get_card_data(card_id)
	shop_cards[shop_index] = ""
	message = "花费 %d 金币，买下 %s。" % [SHOP_CARD_PRICE, card["name"]]
	show_shop()


func buy_shop_relic() -> void:
	if shop_relic == "" or not spend_gold(SHOP_RELIC_PRICE):
		message = "金币不足，买不起这件法宝。"
		show_shop()
		return
	var relic_id := shop_relic
	gain_relic(relic_id)
	var relic: Dictionary = relics_by_id[relic_id]
	shop_relic = ""
	message = "花费 %d 金币，买下法宝 %s。" % [SHOP_RELIC_PRICE, relic["name"]]
	show_shop()


func buy_shop_remove() -> void:
	if not shop_remove_available or deck.size() <= 1 or not can_afford(SHOP_REMOVE_PRICE):
		message = "暂时无法使用忘诀服务。"
		show_shop()
		return
	show_shop_remove_choices()


func show_shop_remove_choices() -> void:
	clear_content()
	previous_screen = "shop"
	title_label.text = "玉市忘诀"
	update_status()
	message_label.text = "选择一张牌移出牌组，服务费 %d 金币。" % SHOP_REMOVE_PRICE
	for i in range(deck.size()):
		var card := get_card_data(deck[i])
		var button := ShuiMoTheme.make_button("忘却 " + card["name"] + "\n" + card["description"], "ghost")
		button.pressed.connect(confirm_shop_remove.bind(i))
		bind_click_sound(button)
		content.add_child(button)
	var back_button := ShuiMoTheme.make_button("返回玉市", "primary")
	back_button.pressed.connect(show_shop)
	bind_click_sound(back_button)
	content.add_child(back_button)


func confirm_shop_remove(deck_index: int) -> void:
	if deck_index < 0 or deck_index >= deck.size() or deck.size() <= 1:
		return
	if not spend_gold(SHOP_REMOVE_PRICE):
		message = "金币不足，无法忘诀。"
		show_shop()
		return
	var card := get_card_data(deck[deck_index])
	deck.remove_at(deck_index)
	shop_remove_available = false
	message = "花费 %d 金币，忘却 %s。" % [SHOP_REMOVE_PRICE, card["name"]]
	show_shop()


func leave_shop() -> void:
	shop_cards = []
	shop_relic = ""
	shop_remove_available = true
	message = "你离开玉市，继续深入秘境。"
	advance_route_node()
	show_map()


func can_afford(price: int) -> bool:
	return reward_system.can_afford(gold, price)


func spend_gold(price: int) -> bool:
	if not can_afford(price):
		return false
	gold = reward_system.spend_gold(gold, price)
	return true


func show_game_over(victory: bool) -> void:
	clear_content()
	title_label.text = "飞升成功" if victory else "试炼失败"
	update_status()
	message_label.text = "雷劫散去，你完成了登仙试炼。" if victory else "道心受损，你倒在了秘境深处。"

	var restart := ShuiMoTheme.make_button("重新开始", "primary")
	restart.pressed.connect(start_run)
	bind_click_sound(restart)
	content.add_child(restart)


func render_combat() -> void:
	clear_content()
	title_label.text = "战斗"
	update_status()

	var intent: Dictionary = get_enemy_intent()
	var combat_area := VBoxContainer.new()
	combat_area.add_theme_constant_override("separation", 10)
	content.add_child(combat_area)

	var enemy_variant := current_node_type()
	var enemy_art_path := enemy_art_path_for_id(str(current_enemy["id"]))
	var stage_height: int = max(520, int(get_viewport_rect().size.y) - 250)
	var stage := ShuiMoTheme.make_battle_stage(load(BATTLE_BG_PATH), stage_height)
	combat_area.add_child(stage)
	var stage_layers: Control = stage.get_child(0)

	var stage_overlay := MarginContainer.new()
	stage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_overlay.add_theme_constant_override("margin_left", 78)
	stage_overlay.add_theme_constant_override("margin_top", 24)
	stage_overlay.add_theme_constant_override("margin_right", 78)
	stage_overlay.add_theme_constant_override("margin_bottom", 20)
	stage_layers.add_child(stage_overlay)

	var combatants := HBoxContainer.new()
	combatants.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combatants.size_flags_vertical = Control.SIZE_EXPAND_FILL
	combatants.alignment = BoxContainer.ALIGNMENT_CENTER
	combatants.add_theme_constant_override("separation", 180)
	stage_overlay.add_child(combatants)

	var player_column := VBoxContainer.new()
	player_column.custom_minimum_size = Vector2(300, stage_height - 48)
	player_column.alignment = BoxContainer.ALIGNMENT_END
	player_column.add_theme_constant_override("separation", 4)
	combatants.add_child(player_column)

	var player_stack := ShuiMoTheme.make_combatant_status_stack("修行者", "生命 %d/%d" % [max(0, player_hp), player_max_hp], "护体 %d" % player_block, "player")
	player_column.add_child(player_stack)
	var player_status_row := HBoxContainer.new()
	player_status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	player_status_row.add_theme_constant_override("separation", 5)
	player_column.add_child(player_status_row)
	add_status_chips(player_status_row, player_statuses)
	var player_sprite := ShuiMoTheme.make_combatant_sprite(load(PLAYER_ART_PATH), "player", "combat")
	player_panel_ref = player_sprite
	player_column.add_child(player_sprite)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combatants.add_child(spacer)

	var enemy_column := VBoxContainer.new()
	enemy_column.custom_minimum_size = Vector2(320, stage_height - 48)
	enemy_column.alignment = BoxContainer.ALIGNMENT_END
	enemy_column.add_theme_constant_override("separation", 4)
	combatants.add_child(enemy_column)

	var enemy_stack := ShuiMoTheme.make_combatant_status_stack(current_enemy["name"], "生命 %d/%d" % [max(0, enemy_hp), current_enemy["max_hp"]], "护体 %d" % enemy_block, "enemy")
	enemy_column.add_child(enemy_stack)
	enemy_column.add_child(ShuiMoTheme.make_intent_chip(intent_label(intent), intent_type(intent)))
	var enemy_status_row := HBoxContainer.new()
	enemy_status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_status_row.add_theme_constant_override("separation", 5)
	enemy_column.add_child(enemy_status_row)
	add_status_chips(enemy_status_row, enemy_statuses)
	var enemy_sprite := ShuiMoTheme.make_combatant_sprite(load(enemy_art_path), "enemy", enemy_variant)
	enemy_panel_ref = enemy_sprite
	enemy_column.add_child(enemy_sprite)

	var player_panel := ShuiMoTheme.make_panel("player")
	combat_area.add_child(player_panel)
	var player_body := make_vbox_panel_body(player_panel, 12)
	player_body.add_child(ShuiMoTheme.make_label("手牌", ShuiMoTheme.FONT_HEADER, ShuiMoTheme.PAPER))

	var hand_row := HBoxContainer.new()
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 10)
	player_body.add_child(hand_row)

	for i in range(hand.size()):
		var card: Dictionary = get_card_data(hand[i])
		var can_play: bool = card["cost"] <= energy
		var disabled_reason := "" if can_play else "灵气不足：需要 %d 点，当前 %d 点" % [card["cost"], energy]
		var button := ShuiMoTheme.make_card_button(card, can_play, disabled_reason)
		button.pressed.connect(play_card.bind(i))
		bind_click_sound(button)
		hand_row.add_child(button)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	player_body.add_child(action_row)

	var pile_label := ShuiMoTheme.make_label("牌库 %d / 弃牌 %d / 牌组 %d" % [draw_pile.size(), discard_pile.size(), deck.size()], ShuiMoTheme.FONT_BODY, ShuiMoTheme.MIST)
	pile_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(pile_label)
	add_status_chips(action_row, player_statuses)

	var end_button := ShuiMoTheme.make_button("结束回合", "primary")
	end_button.custom_minimum_size = Vector2(180, 56)
	end_button.pressed.connect(end_turn)
	bind_click_sound(end_button)
	action_row.add_child(end_button)

	message_label.text = message

	if not relics.is_empty():
		var relic_row := HBoxContainer.new()
		relic_row.add_theme_constant_override("separation", 8)
		player_body.add_child(relic_row)
		for relic_id in relics:
			var relic: Dictionary = relics_by_id[relic_id]
			relic_row.add_child(ShuiMoTheme.make_relic_chip(relic))


func build_card_action_summary(card: Dictionary, dealt_damage: int, gained_block: int, drawn_cards: int, gained_energy: int) -> String:
	var parts: Array[String] = []
	if dealt_damage > 0:
		parts.append("造成 %d 伤害" % dealt_damage)
	elif card["damage"] > 0:
		parts.append("伤害被护体抵消")
	if gained_block > 0:
		parts.append("获得 %d 护体" % gained_block)
	if drawn_cards > 0:
		parts.append("抽 %d 张牌" % drawn_cards)
	if gained_energy > 0:
		parts.append("回复 %d 灵气" % gained_energy)
	if parts.is_empty():
		return "打出 " + card["name"] + "。"
	return "打出 %s：%s。" % [card["name"], "，".join(parts)]


func calculate_attack_damage(base_damage: int, attacker_statuses: Dictionary, defender_statuses: Dictionary, is_attack := true) -> int:
	return combat_system.calculate_attack_damage(base_damage, attacker_statuses, defender_statuses, is_attack)


func apply_statuses(target_statuses: Dictionary, statuses: Dictionary) -> void:
	combat_system.apply_statuses(target_statuses, statuses)


func tick_statuses(statuses: Dictionary) -> void:
	combat_system.tick_statuses(statuses)


func trigger_relics(trigger: String) -> Dictionary:
	var totals: Dictionary = {}
	for relic_id in relics:
		var relic: Dictionary = relics_by_id[relic_id]
		for effect in relic["effects"]:
			if effect["trigger"] != trigger:
				continue
			var effect_type: String = effect["type"]
			totals[effect_type] = int(totals.get(effect_type, 0)) + int(effect.get("amount", 0))
	return totals


func gain_relic(relic_id: String) -> void:
	if relic_id == "" or relics.has(relic_id):
		return
	relics.append(relic_id)


func pick_relic(rarity := "") -> String:
	var candidates: Array[String] = []
	for relic_id in relic_pool:
		if relics.has(relic_id):
			continue
		var relic: Dictionary = relics_by_id[relic_id]
		if rarity == "" or relic["rarity"] == rarity:
			candidates.append(relic_id)
	if candidates.is_empty():
		return ""
	return candidates[rng.randi_range(0, candidates.size() - 1)]


func add_status_chips(row: HBoxContainer, statuses: Dictionary) -> void:
	for key in statuses.keys():
		var status_id: String = key
		var amount := int(statuses[status_id])
		if amount > 0:
			row.add_child(ShuiMoTheme.make_status_chip(status_id, amount))


func show_card_feedback(dealt_damage: int, gained_block: int, drawn_cards: int, gained_energy: int) -> void:
	if dealt_damage > 0:
		spawn_floating_text("-%d" % dealt_damage, "damage")
		pulse_control(enemy_panel_ref, "damage")
	if gained_block > 0:
		spawn_floating_text("+%d 护体" % gained_block, "block")
		pulse_control(player_panel_ref, "block")
	if drawn_cards > 0:
		spawn_floating_text("+%d 抽牌" % drawn_cards, "draw")
	if gained_energy > 0:
		spawn_floating_text("+%d 灵气" % gained_energy, "energy")


func animate_card_play(card: Dictionary) -> void:
	if overlay_layer == null:
		return
	var played_panel := ShuiMoTheme.make_panel("played_card")
	played_panel.custom_minimum_size = Vector2(220, 64)
	played_panel.modulate = Color(1, 1, 1, 0.0)
	overlay_layer.add_child(played_panel)
	var margin := make_margin(8)
	played_panel.add_child(margin)
	var title := ShuiMoTheme.make_label("打出 " + str(card["name"]), ShuiMoTheme.FONT_BODY, ShuiMoTheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	margin.add_child(title)
	var viewport_size: Vector2 = get_viewport_rect().size
	played_panel.position = Vector2((viewport_size.x - 220.0) * 0.5, viewport_size.y * 0.58)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(played_panel, "position:y", played_panel.position.y - 44.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(played_panel, "modulate:a", 1.0, 0.10)
	tween.chain().tween_property(played_panel, "modulate:a", 0.0, 0.28)
	tween.tween_callback(played_panel.queue_free)


func animate_combatant_action(actor: String, action_type: String) -> void:
	var target: Control = player_panel_ref if actor == "player" else enemy_panel_ref
	if target == null:
		return
	var base_position := target.position
	var base_scale := target.scale
	target.pivot_offset = target.size * 0.5
	var tween := create_tween()
	tween.set_parallel(true)
	if action_type == "attack":
		var direction := 42.0 if actor == "player" else -42.0
		tween.tween_property(target, "position:x", base_position.x + direction, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(target, "scale", base_scale * 1.04, 0.10)
		tween.chain().tween_property(target, "position:x", base_position.x, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(target, "scale", base_scale, 0.16)
	else:
		var tint := ShuiMoTheme.BLOCK if actor == "player" else ShuiMoTheme.GOLD
		tween.tween_property(target, "position:y", base_position.y - 14.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(target, "scale", base_scale * 1.06, 0.14)
		tween.tween_property(target, "modulate", Color(tint.r, tint.g, tint.b, 1.0), 0.14)
		tween.chain().tween_property(target, "position:y", base_position.y, 0.18)
		tween.parallel().tween_property(target, "scale", base_scale, 0.18)
		tween.parallel().tween_property(target, "modulate", Color.WHITE, 0.18)


func spawn_floating_text(text: String, feedback_type := "default") -> void:
	if content == null:
		return
	var label := ShuiMoTheme.make_feedback_label(text, feedback_type)
	label.modulate = Color(1, 1, 1, 0.0)
	label.position = Vector2(0, 8)
	content.add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 26.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 1.0, 0.12)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.28)
	tween.tween_callback(label.queue_free)


func pulse_control(target: Control, feedback_type := "default") -> void:
	if target == null:
		return
	var base_scale := target.scale
	var tint := ShuiMoTheme.intent_color("attack" if feedback_type == "damage" else feedback_type)
	target.pivot_offset = target.size * 0.5
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(target, "scale", base_scale * 1.025, 0.10)
	tween.tween_property(target, "modulate", Color(tint.r, tint.g, tint.b, 1.0), 0.10)
	tween.chain().tween_property(target, "scale", base_scale, 0.16)
	tween.parallel().tween_property(target, "modulate", Color.WHITE, 0.16)


func intent_type(intent: Dictionary) -> String:
	if intent["attack"] > 0 and intent["block"] > 0:
		return "mixed"
	if intent["attack"] > 0:
		return "attack"
	if intent["block"] > 0:
		return "block"
	return "idle"


func intent_label(intent: Dictionary) -> String:
	if intent["attack"] > 0:
		var attack_damage: int = calculate_attack_damage(intent["attack"], enemy_statuses, player_statuses, true)
		var expected_damage: int = max(0, attack_damage - player_block)
		if intent["block"] > 0:
			return "攻 %d / 护 %d / 预计受伤 %d" % [intent["attack"], intent["block"], expected_damage]
		return "攻击 %d / 预计受伤 %d" % [intent["attack"], expected_damage]
	if intent["block"] > 0:
		return "护体 %d" % intent["block"]
	return intent["text"]


func current_route_node() -> Dictionary:
	if not active_route_node.is_empty():
		return active_route_node
	var choices: Array = get_current_floor_choices()
	if not choices.is_empty():
		return choices[0]
	return {}


func advance_route_node() -> void:
	var node: Dictionary = current_route_node()
	if not node.is_empty():
		completed_route_nodes.append(node)
	floor_index += 1
	active_route_node = {}


func current_node_type() -> String:
	var node := current_route_node()
	if not node.is_empty():
		return node["type"]
	return "combat"


func enemy_art_path_for_id(enemy_id: String) -> String:
	return str(ENEMY_ART_PATHS.get(enemy_id, ENEMY_ART_PATHS["bamboo_spirit"]))


func get_enemy_intent() -> Dictionary:
	return current_enemy["intents"][intent_index]


func pick_reward_cards(count: int) -> Array:
	var pool: Array = reward_pool.duplicate()
	shuffle_array(pool)
	return pool.slice(0, min(count, pool.size()))


func update_status() -> void:
	for child in status_row.get_children():
		child.queue_free()
	status_row.add_child(ShuiMoTheme.make_stat_chip("生命 %d/%d" % [max(0, player_hp), player_max_hp], true))
	status_row.add_child(ShuiMoTheme.make_stat_chip("金币 %d" % gold, true))
	status_row.add_child(ShuiMoTheme.make_stat_chip("护体 %d" % player_block))
	status_row.add_child(ShuiMoTheme.make_stat_chip("灵气 %d/%d" % [energy, max_energy], true))
	status_row.add_child(ShuiMoTheme.make_stat_chip("法宝 %d" % relics.size()))
	status_row.add_child(ShuiMoTheme.make_stat_chip("层数 %d/%d" % [min(floor_index + 1, route_floors.size()), route_floors.size()]))


func node_type_name(node_type: String) -> String:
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


func make_margin(margin: int) -> MarginContainer:
	var margin_container := MarginContainer.new()
	margin_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin_container.add_theme_constant_override("margin_left", margin)
	margin_container.add_theme_constant_override("margin_top", margin)
	margin_container.add_theme_constant_override("margin_right", margin)
	margin_container.add_theme_constant_override("margin_bottom", margin)
	return margin_container


func make_vbox_panel_body(panel: PanelContainer, margin: int) -> VBoxContainer:
	var margin_container := make_margin(margin)
	panel.add_child(margin_container)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	margin_container.add_child(body)
	return body


func bind_click_sound(button: Button) -> void:
	button.pressed.connect(play_click_sound)


func play_click_sound() -> void:
	if click_player != null and click_player.stream != null:
		click_player.play()


func clear_content() -> void:
	for child in content.get_children():
		child.queue_free()


func shuffle_array(values: Array) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var temp = values[i]
		values[i] = values[j]
		values[j] = temp
