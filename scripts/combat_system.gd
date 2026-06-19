extends RefCounted
class_name CombatSystem


func calculate_attack_damage(base_damage: int, attacker_statuses: Dictionary, defender_statuses: Dictionary, is_attack := true) -> int:
	var damage := base_damage
	if is_attack:
		damage += int(attacker_statuses.get("strength", 0))
		if int(attacker_statuses.get("weak", 0)) > 0:
			damage = int(floor(float(damage) * 0.75))
		if int(defender_statuses.get("vulnerable", 0)) > 0:
			damage = int(ceil(float(damage) * 1.5))
	return max(0, damage)


func apply_statuses(target_statuses: Dictionary, statuses: Dictionary) -> void:
	for key in statuses.keys():
		var status_id: String = key
		var amount := int(statuses[status_id])
		target_statuses[status_id] = int(target_statuses.get(status_id, 0)) + amount


func tick_statuses(statuses: Dictionary) -> void:
	for key in statuses.keys():
		var status_id: String = key
		if status_id == "strength":
			continue
		statuses[status_id] = int(statuses[status_id]) - 1
		if int(statuses[status_id]) <= 0:
			statuses.erase(status_id)
