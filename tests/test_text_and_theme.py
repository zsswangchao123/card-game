from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
TEXT_FILES = [
    ROOT / "scripts/main.gd",
    ROOT / "data/cards.json",
    ROOT / "data/enemies.json",
    ROOT / "data/route.json",
    ROOT / "data/relics.json",
]
MOJIBAKE_MARKERS = [
    "鐧",
    "浣",
    "闆",
    "锛",
    "銆",
    "€",
    "�",
]


class TextAndThemeTest(unittest.TestCase):
    def test_user_facing_text_is_utf8_chinese_not_mojibake(self):
        for path in TEXT_FILES:
            text = path.read_text(encoding="utf-8")
            for marker in MOJIBAKE_MARKERS:
                self.assertNotIn(marker, text, f"{path} contains mojibake marker {marker!r}")

        cards = (ROOT / "data/cards.json").read_text(encoding="utf-8")
        self.assertIn("云剑", cards)
        self.assertIn("石息护体", cards)

    def test_shuimo_theme_entrypoint_exists_and_is_used(self):
        theme_path = ROOT / "scripts/ui_theme.gd"
        self.assertTrue(theme_path.exists())

        theme = theme_path.read_text(encoding="utf-8")
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")

        self.assertIn("class_name ShuiMoTheme", theme)
        self.assertIn("func make_panel", theme)
        self.assertIn("func make_card_button", theme)
        self.assertIn("ShuiMoTheme", main)
        self.assertIn("make_card_button", main)

    def test_theme_defines_card_size_and_kenney_click_audio_is_used(self):
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")

        self.assertIn("const CARD_SIZE", theme)
        self.assertIn("click-a.ogg", main)
        self.assertIn("func bind_click_sound", main)

    def test_combat_feedback_helpers_exist(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")

        self.assertIn("func spawn_floating_text", main)
        self.assertIn("func pulse_control", main)
        self.assertIn("func build_card_action_summary", main)
        self.assertIn("func resolve_enemy_turn", main)
        self.assertIn("await get_tree().create_timer", main)

    def test_theme_defines_intent_and_disabled_card_styles(self):
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")

        self.assertIn("func make_intent_chip", theme)
        self.assertIn("func make_feedback_label", theme)
        self.assertIn("func intent_color", theme)
        self.assertIn("灵气不足", main)

    def test_status_and_relic_helpers_exist(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")

        self.assertIn("const RELIC_DATA_PATH", main)
        self.assertIn("var relics_by_id", main)
        self.assertIn("var player_statuses", main)
        self.assertIn("var enemy_statuses", main)
        self.assertIn("func calculate_attack_damage", main)
        self.assertIn("func apply_statuses", main)
        self.assertIn("func tick_statuses", main)
        self.assertIn("func trigger_relics", main)
        self.assertIn("func gain_relic", main)
        self.assertIn("func make_status_chip", theme)
        self.assertIn("func make_relic_chip", theme)

    def test_deck_management_and_rest_helpers_exist(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")

        self.assertIn("func show_deck_view", main)
        self.assertIn("func show_rest_options", main)
        self.assertIn("func show_upgrade_choices", main)
        self.assertIn("func show_remove_choices", main)
        self.assertIn("func upgrade_deck_card", main)
        self.assertIn("func remove_deck_card", main)
        self.assertIn("func get_card_data", main)
        self.assertIn("func make_deck_card_panel", theme)
        self.assertIn("func make_rest_choice_button", theme)
        self.assertIn("查看牌组", main)

    def test_gold_and_shop_helpers_exist(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")

        self.assertIn("var gold", main)
        self.assertIn("func show_shop", main)
        self.assertIn("func buy_shop_card", main)
        self.assertIn("func buy_shop_relic", main)
        self.assertIn("func buy_shop_remove", main)
        self.assertIn("func can_afford", main)
        self.assertIn("func spend_gold", main)
        self.assertIn("金币", main)
        self.assertIn("func make_shop_item_button", theme)
        self.assertIn("func price_text", theme)

    def test_friendly_preview_helpers_exist(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")

        self.assertIn("var detail_preview_label", main)
        self.assertIn("func set_detail_preview", main)
        self.assertIn("func clear_detail_preview", main)
        self.assertIn("func card_detail_text", main)
        self.assertIn("func relic_detail_text", main)
        self.assertIn("func bind_detail_preview", main)
        self.assertIn("mouse_entered", main)
        self.assertIn("make_detail_preview_panel", theme)
        self.assertIn("format_card_detail", theme)
        self.assertIn("format_relic_detail", theme)

    def test_visual_polish_and_route_choice_helpers_exist(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")

        self.assertIn("var route_floors", main)
        self.assertIn("var active_route_node", main)
        self.assertIn("func build_route_floors", main)
        self.assertIn("func get_current_floor_choices", main)
        self.assertIn("func render_route_choices", main)
        self.assertIn("func animate_card_play", main)
        self.assertIn("make_scene_backdrop", main)
        self.assertIn("make_combatant_sprite", main)

        self.assertIn("func make_scene_backdrop", theme)
        self.assertIn("func make_combatant_art", theme)
        self.assertIn("func make_route_node_button", theme)

    def test_battle_image_assets_and_layout_helpers_exist(self):
        asset_dir = ROOT / "assets" / "shuimo"
        expected_assets = [
            asset_dir / "battle_bg.png",
            asset_dir / "characters" / "player_cultivator.png",
            asset_dir / "characters" / "bamboo_spirit.png",
            asset_dir / "characters" / "ink_fox.png",
            asset_dir / "characters" / "sword_puppet.png",
            asset_dir / "characters" / "tribulation_avatar.png",
        ]
        for asset in expected_assets:
            self.assertTrue(asset.exists(), f"Missing battle image asset: {asset}")
            self.assertGreater(asset.stat().st_size, 1024, f"Battle asset is too small: {asset}")

        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        theme = (ROOT / "scripts/ui_theme.gd").read_text(encoding="utf-8")

        self.assertIn("const BATTLE_BG_PATH", main)
        self.assertIn("const PLAYER_ART_PATH", main)
        self.assertIn("const ENEMY_ART_PATHS", main)
        self.assertIn("func make_battle_stage", theme)
        self.assertIn("func make_combatant_sprite", theme)
        self.assertIn("func make_combatant_status_stack", theme)
        self.assertIn("make_battle_stage", main)
        self.assertIn("make_combatant_sprite", main)
        self.assertIn("make_combatant_status_stack", main)
        self.assertIn("func enemy_art_path_for_id", main)
        self.assertIn("func animate_combatant_action", main)
        self.assertIn("ENEMY_ART_PATHS.get", main)


if __name__ == "__main__":
    unittest.main()
