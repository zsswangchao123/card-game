import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
STATUS_KEYS = {"strength", "weak", "vulnerable"}
RELIC_TRIGGERS = {"combat_start", "first_attack", "combat_win", "rest_heal_bonus"}


def load_json(relative_path):
    path = ROOT / relative_path
    assert path.exists(), f"Missing data file: {relative_path}"
    return json.loads(path.read_text(encoding="utf-8"))


class GameDataTest(unittest.TestCase):
    def test_card_data_has_playable_starter_deck(self):
        cards = load_json("data/cards.json")
        card_ids = {card["id"] for card in cards}
        starter = load_json("data/starter_deck.json")["cards"]

        self.assertEqual(len(starter), 10)
        self.assertTrue(all(card_id in card_ids for card_id in starter))
        self.assertTrue(any(card["damage"] > 0 for card in cards if card["id"] in starter))
        self.assertTrue(any(card["block"] > 0 for card in cards if card["id"] in starter))

    def test_enemies_and_route_reference_existing_content(self):
        enemies = load_json("data/enemies.json")
        enemy_ids = {enemy["id"] for enemy in enemies}
        route = load_json("data/route.json")
        node_types = [node["type"] for node in route["nodes"]]

        self.assertGreaterEqual(len(route["nodes"]), 6)
        self.assertEqual(route["nodes"][-1]["type"], "boss")
        self.assertIn("shop", node_types)
        for node in route["nodes"]:
            if "enemy_id" in node:
                self.assertIn(node["enemy_id"], enemy_ids)

    def test_route_has_branching_floor_choices(self):
        enemies = load_json("data/enemies.json")
        enemy_ids = {enemy["id"] for enemy in enemies}
        route = load_json("data/route.json")

        self.assertIn("floors", route)
        self.assertGreaterEqual(len(route["floors"]), 7)
        self.assertTrue(any(len(floor["choices"]) >= 2 for floor in route["floors"]))
        self.assertEqual(route["floors"][-1]["choices"][0]["type"], "boss")

        for floor in route["floors"]:
            self.assertIn("choices", floor)
            self.assertGreaterEqual(len(floor["choices"]), 1)
            for node in floor["choices"]:
                self.assertIn("id", node)
                self.assertIn("name", node)
                self.assertIn("type", node)
                if "enemy_id" in node:
                    self.assertIn(node["enemy_id"], enemy_ids)

    def test_reward_pool_references_collectible_cards(self):
        cards = load_json("data/cards.json")
        collectible_ids = {card["id"] for card in cards if card["rarity"] != "starter"}
        rewards = load_json("data/reward_pools.json")

        self.assertGreaterEqual(len(rewards["cards"]), 8)
        self.assertTrue(all(card_id in collectible_ids for card_id in rewards["cards"]))

    def test_optional_status_fields_are_valid(self):
        cards = load_json("data/cards.json")
        enemies = load_json("data/enemies.json")

        for card in cards:
            for field in ["apply_self_status", "apply_enemy_status"]:
                if field in card:
                    self.assert_status_dict(card[field], f"{card['id']} {field}")

        for enemy in enemies:
            for intent in enemy["intents"]:
                for field in ["apply_player_status", "apply_self_status"]:
                    if field in intent:
                        self.assert_status_dict(intent[field], f"{enemy['id']} {field}")

    def test_relic_data_has_supported_effects(self):
        relics = load_json("data/relics.json")

        self.assertGreaterEqual(len(relics), 4)
        for relic in relics:
            for field in ["id", "name", "rarity", "description", "effects"]:
                self.assertIn(field, relic)
            self.assertIsInstance(relic["effects"], list)
            for effect in relic["effects"]:
                self.assertIn(effect["trigger"], RELIC_TRIGGERS)
                self.assertIsInstance(effect.get("amount", 0), int)

    def test_card_upgrades_are_optional_and_valid(self):
        cards = load_json("data/cards.json")
        upgrade_count = 0

        for card in cards:
            if "upgrade" not in card:
                continue
            upgrade_count += 1
            upgrade = card["upgrade"]
            self.assertIsInstance(upgrade, dict)
            self.assertIn("name", upgrade)
            self.assertIn("description", upgrade)
            for field in ["cost", "damage", "block", "draw", "energy"]:
                if field in upgrade:
                    self.assertIsInstance(upgrade[field], int, f"{card['id']} {field}")

        self.assertGreaterEqual(upgrade_count, 2)

    def assert_status_dict(self, statuses, context):
        self.assertIsInstance(statuses, dict, context)
        self.assertTrue(set(statuses).issubset(STATUS_KEYS), context)
        self.assertTrue(all(isinstance(value, int) and value > 0 for value in statuses.values()), context)


if __name__ == "__main__":
    unittest.main()
