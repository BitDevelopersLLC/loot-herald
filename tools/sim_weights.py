#!/usr/bin/env python3
"""Turn the WoW Forever simulator's stat weights into Loot Herald's weights.

The open-source simulator wowsims/forever (https://github.com/wowsims/forever,
MIT license) publishes simulated "EP" stat weights for most specs in its UI
presets. This tool reads a local checkout of that repo, converts each preset
to Loot Herald's units and writes ``LootHerald/Data/SimWeights.lua``.

Unit conversion:

* The simulator weighs ratings per rating point. Loot Herald weighs Hit, Crit,
  Haste, Expertise, Dodge, Parry and Block per 1%, as Forever tooltips show
  them, so those weights are multiplied by the level-60 rating per 1%
  (``RATING_PER_PERCENT``, from the simulator's ``mechanics.ts``).
* Negative weights (simulation noise) are dropped.
* Every profile is scaled so its reference stat (``SPECS[key].reference``,
  the role's main stat) is worth 1.0. Scaling doesn't change any comparison.

Usage::

    git clone --depth 1 https://github.com/wowsims/forever /tmp/forever
    python3 tools/sim_weights.py --sim /tmp/forever              # report only
    python3 tools/sim_weights.py --sim /tmp/forever --write      # regenerate

The report lists every weight that moved by more than ``--threshold`` percent
against the committed SimWeights.lua. Standard library only.
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "LootHerald" / "Data" / "SimWeights.lua"

# Level-60 rating per 1%, from the simulator's ui/sim/constants/mechanics.ts.
RATING_PER_PERCENT: dict[str, float] = {
    "HIT": 10, "CRIT": 14, "HASTE": 10, "EXPERTISE": 10,
    "DODGE": 12, "PARRY": 15, "BLOCK": 5,
}

# Simulator stat name -> Loot Herald stat key. Stats the addon doesn't read
# from items (armor penetration, health, feral combat skill, school hit, ...)
# are left out on purpose.
STAT_MAP: dict[str, str] = {
    "StatStrength": "STR", "StatAgility": "AGI", "StatStamina": "STA",
    "StatIntellect": "INT", "StatSpirit": "SPI",
    "StatHealingPower": "HEAL", "StatSpellDamage": "SPDMG",
    "StatArcaneDamage": "SPARCANE", "StatFireDamage": "SPFIRE", "StatFrostDamage": "SPFROST",
    "StatHolyDamage": "SPHOLY", "StatNatureDamage": "SPNATURE", "StatShadowDamage": "SPSHADOW",
    "StatSpellPiercing": "SPPEN",
    "StatAttackPower": "AP", "StatRangedAttackPower": "RAP",
    "StatHitRating": "HIT", "StatCritRating": "CRIT", "StatHasteRating": "HASTE",
    "StatExpertiseRating": "EXPERTISE",
    "StatMP5": "MP5", "StatHP5": "HP5",
    "StatDefenseRating": "DEF", "StatDodgeRating": "DODGE", "StatParryRating": "PARRY",
    "StatBlockRating": "BLOCK", "StatBlockValue": "BLOCKVALUE", "StatArmor": "ARMOR",
    "PseudoStatMainHandDps": "DPS", "PseudoStatOffHandDps": "OHDPS", "PseudoStatRangedDps": "RDPS",
}


@dataclass(frozen=True)
class SpecSource:
    """Where one Loot Herald profile's weights come from in the simulator.

    kind is "preset" (a ``makePresetEpWeights('<name>', ...)`` call) or
    "const" (a ``const <name> = Stats.fromMap(...)`` block).
    """

    file: str
    kind: str
    name: str
    reference: str


# Loot Herald profile key -> simulator source. Profiles not listed here (Mage,
# Warlock, Holy Paladin, Restoration Shaman and Druid) have no
# simulator weights yet and keep the hand-set weights in Data/Profiles.lua.
SPECS: dict[str, SpecSource] = {
    "WARRIOR_ARMS": SpecSource("ui/specs/warrior/dps/presets.ts", "preset", "Pre-BiS - Arms", "STR"),
    "WARRIOR_FURY": SpecSource("ui/specs/warrior/dps/presets.ts", "preset", "Pre-BiS - Fury", "STR"),
    "WARRIOR_PROT": SpecSource("ui/specs/warrior/protection/presets.ts", "preset", "Pre-BiS - Balanced", "STA"),
    # Tracked only, like the healers: the preset (Umbrinoth fight) is in
    # armor-based units and values Stamina at 0.3 Armor, so it is not used for
    # scoring yet. Reference stat is Armor for that reason.
    "PALADIN_PROT": SpecSource("ui/specs/paladin/protection/presets.ts", "preset", "Pre-BiS - Balanced", "ARMOR"),
    "PALADIN_RET": SpecSource("ui/specs/paladin/retribution/presets.ts", "preset", "Unsealed Wrath", "STR"),
    # The simulator measures one ranged ("Turret") set with the MM build; BM
    # also shoots from range. Only Survival melee-weaves.
    "HUNTER_BM": SpecSource("ui/specs/hunter/dps/presets.ts", "preset", "Turret", "AGI"),
    "HUNTER_MM": SpecSource("ui/specs/hunter/dps/presets.ts", "preset", "Turret", "AGI"),
    "HUNTER_SV": SpecSource("ui/specs/hunter/dps/presets.ts", "preset", "Weave", "AGI"),
    "ROGUE_ASSA": SpecSource("ui/specs/rogue/dps/presets.ts", "preset", "Assassination", "AGI"),
    "ROGUE_COMBAT": SpecSource("ui/specs/rogue/dps/presets.ts", "preset", "Combat Sinister", "AGI"),
    "ROGUE_SUB": SpecSource("ui/specs/rogue/dps/presets.ts", "preset", "Subtlety", "AGI"),
    # Dungeon healing is mostly one target (the tank).
    "PRIEST_DISC": SpecSource("ui/specs/priest/healer/presets.ts", "preset", "Disc Single-Target", "HEAL"),
    "PRIEST_HOLY": SpecSource("ui/specs/priest/healer/presets.ts", "preset", "Holy Single-Target", "HEAL"),
    "PRIEST_SHADOW": SpecSource("ui/specs/priest/dps/presets.ts", "preset", "Shadow", "SPDMG"),
    "SHAMAN_ELE": SpecSource("ui/specs/shaman/elemental/presets.ts", "preset", "Default", "SPDMG"),
    "SHAMAN_ENH": SpecSource("ui/specs/shaman/enhancement/presets.ts", "preset", "Pre-Raid BiS", "STR"),
    "DRUID_BALANCE": SpecSource("ui/specs/druid/balance/presets.ts", "preset", "Pre-Raid BiS", "SPDMG"),
    "DRUID_FERAL_CAT": SpecSource("ui/specs/druid/feral_ep.ts", "const", "CatEp", "AGI"),
    "DRUID_FERAL_BEAR": SpecSource("ui/specs/druid/feralbear/ep.ts", "const", "BearEp", "STA"),
}

_ENTRY = re.compile(r"\[(?:Stat|PseudoStat)\.(\w+)\]\s*:\s*(-?[\d.]+)(?:\s*\*\s*Mechanics\.(\w+))?")
_MECHANIC = re.compile(r"export const (\w+)\s*=\s*([\d.]+)")


def balanced_block(text: str, open_index: int) -> str:
    """Return the text inside the parentheses that open at ``open_index``."""
    depth = 0
    for i in range(open_index, len(text)):
        if text[i] == "(":
            depth += 1
        elif text[i] == ")":
            depth -= 1
            if depth == 0:
                return text[open_index + 1:i]
    raise ValueError("unbalanced parentheses")


def find_block(text: str, kind: str, name: str) -> str:
    """Find a named preset call or Stats.fromMap const in a TypeScript file."""
    if kind == "preset":
        pattern = re.compile(r"makePresetEpWeights\(\s*'" + re.escape(name) + "'")
    elif kind == "const":
        pattern = re.compile(r"const " + re.escape(name) + r"\s*=\s*Stats\.fromMap\(")
    else:
        raise ValueError(f"unknown kind {kind!r}")
    match = pattern.search(text)
    if not match:
        raise LookupError(f"{kind} {name!r} not found")
    return balanced_block(text, text.index("(", match.start()))


def parse_entries(block: str, mechanics: dict[str, float] | None = None) -> dict[str, float]:
    """Read ``[Stat.X]: n`` entries (and ``n * Mechanics.C``) from a block."""
    out: dict[str, float] = {}
    for stat, number, constant in _ENTRY.findall(block):
        value = float(number)
        if constant:
            value *= (mechanics or {}).get(constant, 1.0)
        out[stat] = value
    return out


def convert(raw: dict[str, float], reference: str) -> dict[str, float]:
    """Map simulator weights to Loot Herald keys and units, reference stat = 1."""
    mapped: dict[str, float] = {}
    for stat, value in raw.items():
        key = STAT_MAP.get(stat)
        if key is None:
            continue
        mapped[key] = value * RATING_PER_PERCENT.get(key, 1)
    ref = mapped.get(reference)
    if not ref:
        raise ValueError(f"reference stat {reference} missing or zero")
    # A slightly negative weight is simulation noise (e.g. Shadow Priest Haste);
    # an item should never lose value for having a stat, so it's dropped.
    return {k: round_sig(v / ref) for k, v in mapped.items() if v > 0}


def round_sig(value: float, digits: int = 3) -> float:
    """Round to ``digits`` significant figures (keeps the generated file readable)."""
    if value == 0:
        return 0.0
    return float(f"{value:.{digits}g}")


def read_mechanics(sim: Path) -> dict[str, float]:
    """Read the simulator's numeric constants from mechanics.ts (may be empty)."""
    path = sim / "ui" / "sim" / "constants" / "mechanics.ts"
    if not path.exists():
        return {}
    return {name: float(v) for name, v in _MECHANIC.findall(path.read_text(encoding="utf-8"))}


def load_all(sim: Path) -> dict[str, dict[str, float]]:
    """Return converted weights for every profile in SPECS."""
    mechanics = read_mechanics(sim)
    result: dict[str, dict[str, float]] = {}
    for key, src in SPECS.items():
        text = (sim / src.file).read_text(encoding="utf-8")
        raw = parse_entries(find_block(text, src.kind, src.name), mechanics)
        result[key] = convert(raw, src.reference)
    return result


def sim_commit(sim: Path) -> tuple[str, str]:
    """The checkout's short commit id and commit date (YYYY-MM-DD)."""
    try:
        out = subprocess.run(["git", "-C", str(sim), "log", "-1", "--format=%h %cs"],
                             capture_output=True, text=True, check=True).stdout.split()
        return out[0], out[1]
    except (subprocess.CalledProcessError, FileNotFoundError, IndexError):
        return "unknown", "unknown"


def format_number(value: float) -> str:
    """Format a weight for Lua without float noise (0.3 not 0.30000000000000004)."""
    text = f"{value:.6g}"
    return text if "." in text or "e" in text else text + ".0"


def render_lua(weights: dict[str, dict[str, float]], commit: str, date: str) -> str:
    """Render Data/SimWeights.lua: one profile per line, keys sorted."""
    lines = [
        "-- Loot Herald: stat weights from the WoW Forever simulator.",
        "-- GENERATED by tools/sim_weights.py. Do not edit by hand: re-run the tool.",
        "-- Source: wowsims/forever (https://github.com/wowsims/forever, MIT license),",
        f"-- commit {commit} ({date}). Converted to Loot Herald units: percent stats per 1%,",
        "-- the profile's main stat = 1.0. Simulated on pre-raid level 60 gear.",
        "local _, ns = ...",
        "",
        f'ns.SIM_SOURCE = {{ repo = "wowsims/forever", commit = "{commit}", date = "{date}" }}',
        "",
        "ns.SimWeights = {",
    ]
    for key in sorted(weights):
        src = SPECS[key]
        body = ", ".join(f"{stat} = {format_number(v)}" for stat, v in sorted(weights[key].items()))
        lines.append(f'    {key} = {{ preset = "{src.name}", weights = {{ {body} }} }},')
    lines.append("}")
    return "\n".join(lines) + "\n"


_LUA_LINE = re.compile(r"^\s*(\w+) = \{ preset = \"[^\"]*\", weights = \{ (.*) \} \},$")


def parse_lua(text: str) -> dict[str, dict[str, float]]:
    """Read a SimWeights.lua written by render_lua (for the change report)."""
    out: dict[str, dict[str, float]] = {}
    for line in text.splitlines():
        m = _LUA_LINE.match(line)
        if m:
            pairs = (p.split(" = ") for p in m.group(2).split(", ") if p)
            out[m.group(1)] = {k: float(v) for k, v in pairs}
    return out


def changes(old: dict[str, dict[str, float]], new: dict[str, dict[str, float]],
            threshold: float) -> list[str]:
    """Human-readable lines for weights that moved more than ``threshold`` %."""
    rows = []
    for key in sorted(set(old) | set(new)):
        o, n = old.get(key, {}), new.get(key, {})
        for stat in sorted(set(o) | set(n)):
            a, b = o.get(stat, 0.0), n.get(stat, 0.0)
            base = max(abs(a), abs(b))
            if base and abs(b - a) / base * 100 > threshold:
                rows.append(f"{key:18} {stat:10} {a:8.3f} -> {b:8.3f}")
    return rows


def main(argv: list[str] | None = None) -> int:
    """Command-line entry point; returns the process exit code."""
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--sim", type=Path, required=True, help="path to a wowsims/forever checkout")
    ap.add_argument("--write", action="store_true", help="rewrite LootHerald/Data/SimWeights.lua")
    ap.add_argument("--threshold", type=float, default=10.0, help="report changes above this %% (default 10)")
    args = ap.parse_args(argv)

    new = load_all(args.sim)
    old = parse_lua(OUTPUT.read_text(encoding="utf-8")) if OUTPUT.exists() else {}
    rows = changes(old, new, args.threshold)
    commit, date = sim_commit(args.sim)
    print(f"Simulator commit {commit} ({date}); {len(new)} profiles converted.")
    print(f"{len(rows)} weight(s) changed by more than {args.threshold:g}%:")
    for row in rows:
        print("  " + row)
    if args.write:
        OUTPUT.write_text(render_lua(new, commit, date), encoding="utf-8")
        print(f"Wrote {OUTPUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
