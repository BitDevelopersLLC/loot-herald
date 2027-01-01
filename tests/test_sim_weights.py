"""Tests for tools/sim_weights.py.  Run:  python -m unittest discover tests"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import sim_weights as s  # noqa: E402

PRESETS = """
export const FuryEp = PresetUtils.makePresetEpWeights(
	'Pre-BiS - Fury',
	Stats.fromMap(
		{
			[Stat.StatStrength]: 2.2,
			[Stat.StatAttackPower]: 1,
			[Stat.StatHitRating]: 1.69,
			[Stat.StatCritRating]: 2.26,
			[Stat.StatArmorPenetration]: 0.39,
			[Stat.StatHasteRating]: -0.09,
		},
		{
			[PseudoStat.PseudoStatMainHandDps]: 12.59,
			[PseudoStat.PseudoStatOffHandDps]: 2.66,
			[PseudoStat.PseudoStatSchoolHitPercentHoly]: 1.35 * Mechanics.HIT_RATING_PER_HIT_PERCENT,
		},
	),
);
export const Other = PresetUtils.makePresetEpWeights('Other', Stats.fromMap({ [Stat.StatStrength]: 9 }));
"""

CONST = "export const CatEp = Stats.fromMap(\n\t{ [Stat.StatAgility]: 0.5, [Stat.StatHitRating]: 0.25 },\n);\n"


class SimWeightsTests(unittest.TestCase):
    def test_find_preset_block(self):
        block = s.find_block(PRESETS, "preset", "Pre-BiS - Fury")
        self.assertIn("StatStrength]: 2.2", block)
        self.assertNotIn("StatStrength]: 9", block)
        with self.assertRaises(LookupError):
            s.find_block(PRESETS, "preset", "Missing")

    def test_find_const_block(self):
        self.assertIn("StatAgility", s.find_block(CONST, "const", "CatEp"))

    def test_parse_entries_with_mechanics(self):
        raw = s.parse_entries(s.find_block(PRESETS, "preset", "Pre-BiS - Fury"),
                              {"HIT_RATING_PER_HIT_PERCENT": 10})
        self.assertEqual(raw["StatStrength"], 2.2)
        self.assertEqual(raw["PseudoStatSchoolHitPercentHoly"], 13.5)

    def test_convert_units_and_reference(self):
        raw = s.parse_entries(s.find_block(PRESETS, "preset", "Pre-BiS - Fury"))
        w = s.convert(raw, "STR")
        self.assertEqual(w["STR"], 1.0)
        self.assertAlmostEqual(w["HIT"], 1.69 * 10 / 2.2, places=1)   # per 1%: 10 hit rating
        self.assertAlmostEqual(w["CRIT"], 2.26 * 14 / 2.2, places=1)  # per 1%: 14 crit rating
        self.assertAlmostEqual(w["OHDPS"], 2.66 / 2.2, places=2)
        self.assertNotIn("HASTE", w, "negative weights (noise) are dropped")
        self.assertFalse({"StatArmorPenetration", "ARP"} & set(w), "unread stats are left out")
        with self.assertRaises(ValueError):
            s.convert(raw, "AGI")

    def test_round_sig(self):
        self.assertEqual(s.round_sig(0.0051234), 0.00512)
        self.assertEqual(s.round_sig(22.877), 22.9)
        self.assertEqual(s.round_sig(0), 0.0)

    def test_render_and_parse_roundtrip(self):
        weights = {"WARRIOR_FURY": {"STR": 1.0, "HIT": 7.68, "OHDPS": 1.21}}
        text = s.render_lua(weights, "abc1234", "2026-12-10")
        self.assertIn('commit = "abc1234"', text)
        self.assertIn('WARRIOR_FURY = { preset = "Pre-BiS - Fury", weights = { HIT = 7.68, OHDPS = 1.21, STR = 1.0 } },', text)
        self.assertEqual(s.parse_lua(text), weights)

    def test_changes_report(self):
        old = {"A": {"HIT": 10.0, "CRIT": 5.0}}
        new = {"A": {"HIT": 10.5, "CRIT": 8.0, "HASTE": 1.0}}
        rows = s.changes(old, new, 10)
        self.assertEqual(len(rows), 2)  # CRIT moved 37.5%, HASTE is new; HIT moved under 10%
        self.assertTrue(any("CRIT" in r for r in rows))

    def test_load_all_from_a_fake_checkout(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for src in s.SPECS.values():
                path = root / src.file
                path.parent.mkdir(parents=True, exist_ok=True)
                stat = {"STR": "StatStrength", "AGI": "StatAgility", "STA": "StatStamina",
                        "HEAL": "StatHealingPower", "SPDMG": "StatSpellDamage",
                "ARMOR": "StatArmor"}[src.reference]
                if src.kind == "preset":
                    block = f"PresetUtils.makePresetEpWeights('{src.name}', Stats.fromMap({{ [Stat.{stat}]: 2 }}));\n"
                else:
                    block = f"const {src.name} = Stats.fromMap({{ [Stat.{stat}]: 2 }});\n"
                existing = path.read_text() if path.exists() else ""
                path.write_text(existing + block)
            result = s.load_all(root)
            self.assertEqual(set(result), set(s.SPECS))
            self.assertTrue(all(len(w) == 1 and 1.0 in w.values() for w in result.values()))

    def test_committed_file_parses_and_covers_every_spec(self):
        committed = s.parse_lua(s.OUTPUT.read_text(encoding="utf-8"))
        self.assertEqual(set(committed), set(s.SPECS))


if __name__ == "__main__":
    unittest.main()
