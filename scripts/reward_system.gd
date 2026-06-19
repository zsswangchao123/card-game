extends RefCounted
class_name RewardSystem

const SHOP_CARD_PRICE := 45
const SHOP_RELIC_PRICE := 90
const SHOP_REMOVE_PRICE := 60
const COMBAT_GOLD_REWARD := 18
const ELITE_GOLD_REWARD := 35


func can_afford(gold: int, price: int) -> bool:
	return gold >= price


func spend_gold(current_gold: int, price: int) -> int:
	if not can_afford(current_gold, price):
		return current_gold
	return current_gold - price


func combat_gold_reward(node_type: String) -> int:
	return ELITE_GOLD_REWARD if node_type == "elite" else COMBAT_GOLD_REWARD
