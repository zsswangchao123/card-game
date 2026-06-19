from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]


class GodotProjectTest(unittest.TestCase):
    def test_project_points_to_main_scene(self):
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertIn('run/main_scene="res://scenes/main.tscn"', project)

    def test_main_scene_and_script_are_wired(self):
        scene = (ROOT / "scenes/main.tscn").read_text(encoding="utf-8")
        script = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")

        self.assertIn('path="res://scripts/main.gd"', scene)
        self.assertIn("func start_run()", script)
        self.assertIn("func start_combat(", script)
        self.assertIn("func play_card(", script)
        self.assertIn("func end_turn()", script)

    def test_core_system_scripts_exist_and_are_used(self):
        script = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        expected_scripts = [
            "data_manager.gd",
            "run_state.gd",
            "combat_system.gd",
            "reward_system.gd",
        ]

        for filename in expected_scripts:
            self.assertTrue((ROOT / "scripts" / filename).exists(), filename)

        self.assertIn("GameDataManager", script)
        self.assertIn("RunState", script)
        self.assertIn("CombatSystem", script)
        self.assertIn("RewardSystem", script)

    def test_kenney_ui_pack_license_is_included(self):
        license_file = ROOT / "assets/third_party/kenney_ui_pack/License.txt"
        self.assertTrue(license_file.exists())
        self.assertIn("Creative Commons Zero, CC0", license_file.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
