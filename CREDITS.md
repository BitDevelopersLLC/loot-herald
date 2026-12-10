# Credits

Loot Herald gets better when players tell us where it's wrong. Thank you.

## Player feedback

- **r/wow player, December 2026** spotted that the "why" line for a healing
  weapon swap said "+14 Spell Power" when the real gain was 3. Forever items
  carry healing and spell damage as two separate bonuses, and Loot Herald
  showed them as one. Since v0.3.0 they're split, and the why line matches the
  game's own comparison.
- **r/wow player, December 2026** explained why fixed stat weights mislead
  (they're measured at one point in gear and don't compare two real items),
  pointed to simulation as the real answer, and noticed the one-hand vs
  two-hand comparison in our own screenshot. That led to v0.3.0's
  simulator-based weights, the whole-character percent, off-hand weapon DPS,
  pairing one-handers with an off-hand from your bags, and the twice-monthly
  simulator review.

## Data

- **The wowsims team**, for the open-source
  [WoW Forever simulator](https://github.com/wowsims/forever). Loot Herald's
  simulated stat weights (`LootHerald/Data/SimWeights.lua`) are converted from
  its presets by `tools/sim_weights.py`. Used under the MIT License:

  > Copyright (c) 2022 wowsims team
  >
  > Permission is hereby granted, free of charge, to any person obtaining a copy
  > of this software and associated documentation files (the "Software"), to deal
  > in the Software without restriction, including without limitation the rights
  > to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  > copies of the Software, and to permit persons to whom the Software is
  > furnished to do so, subject to the following conditions:
  >
  > The above copyright notice and this permission notice shall be included in all
  > copies or substantial portions of the Software.
  >
  > THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  > IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  > FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  > AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  > LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  > OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  > SOFTWARE.

- Healer, Mage and Warlock weights are cross-checked against published WoW
  Forever simulations, December 2026:
  [Swing Timer](https://swingtimer.com/wow-forever/stat-weights/),
  [Naowh](https://naowh.gg/forever/stat-weights) and
  [SixtySim](https://sixtysim.com/guides/shaman/restoration/stats/). Only
  the numbers are used, rounded to the middle of what the sims agree on.
- Other cross-checks: [foreverdb.net](https://foreverdb.net/stats) (stat
  conversions), [NeverFF](https://www.neverff.com/wow-forever/stats) (earlier
  Mage and Warlock Hit and Crit), and Raidbots' article
  [Beware of Stat Weights](https://support.raidbots.com/article/66-beware-of-stat-weights).

Want to be credited for a correction? Open an issue or pull request on
[GitHub](https://github.com/BitDevelopersLLC/loot-herald).
