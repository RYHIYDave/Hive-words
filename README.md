# Hive Words

A cute, all-ages tower defense game where every word you spell grows a bee
colony, and the colony defends its honey from hungry animals. Built in
Godot 4 (GDScript), web first, portrait and touch.

Design doc: https://claude.ai/artifact/7RjvZ6jSg2P11BgaMajkBm

## Prototype scope

One biome (Backyard Meadow), 10 waves ending with a black bear boss.

| Word | Builds |
| --- | --- |
| 3 letters | Honeycomb: +1 comb cell, raises honey storage and unit caps |
| 4 letters | Worker: forages flowers for nectar, makes honey, repairs the hive |
| 5-6 letters | Soldier: stings one predator, then dies (re-hatches for honey) |
| 7+ letters | Wax Cannon tower (more long words level it up) |
| Pangram | Queen. With a drone she swarms to a new hive slot |
| Repeated letter | +1 drone (proposed drone rule) |

- Words count once per wave and come back next wave. Words spelled during a
  wave count half.
- Honey is health and currency. Shuffle (1), hint (5) and mite check (6) cost
  honey, but never a hive's last 10%.
- Enemies: yellowjacket (hunts bees), ant column and raccoon (steal honey and
  run), opossum (eats at the hive), black bear boss (eats and smashes).
- Real danger: varroa mites arrive on waves 4 and 7, drain infested workers,
  and spread. A mite check clears them.
- Field guide: 9 short, real facts unlocked as you play.
- Beekeeper Brian, an ornery old beekeeper, teaches the game in short speech
  bubbles the first time each thing happens (first word of each length, first
  of each enemy, varroa, swarming, the bear). Tips he has said are saved in
  `user://hive_words.cfg`, so returning players just get a grumpy hello.
  All his lines live in `scripts/brian_lines.gd`.

## Project layout

```
scenes/main.tscn        entry scene (UI is built in code)
scripts/main.gd         game flow, UI, word handling
scripts/field.gd        battlefield: hives, flowers, units, waves
scripts/{hive,bee,enemy,tower,flower,fx}.gd
scripts/puzzle.gd       puzzle rules and word-to-unit mapping
scripts/game_data.gd    every balance number, waves, field guide text
scripts/letter_panel.gd 7-hex letter panel
scripts/brian.gd        Beekeeper Brian: portrait and speech bubble
scripts/brian_lines.gd  everything Brian says
data/puzzles.json       puzzle pool (generated)
tools/gen_puzzles.py    builds the pool from SCOWL word lists
tools/web_artifact.py   repackages the web export for hosts that won't serve .pck
tests/                  headless unit tests and a full-run smoke test
```

## Run it

Needs Godot 4.8 (standard build, not .NET; C# can't export to the web).

```sh
godot --path .                    # play on desktop
godot --headless --path . -s tests/test_puzzle.gd
godot --headless --path . -s tests/test_hive.gd
SMOKE_WORDS=8 godot --headless --path . -s tests/smoke_test.gd
```

Web build (needs the 4.8 web export templates):

```sh
mkdir -p build/web && touch build/.gdignore
godot --headless --path . --export-release Web build/web/index.html
```

The web preset is single-threaded, so it runs on any static host without
special cross-origin headers. CI builds it on every PR and uploads it as a
workflow artifact.

## Puzzles

`python3 tools/gen_puzzles.py` rebuilds `data/puzzles.json`: common words
from SCOWL sizes 10-35, lowercase only (no proper nouns or abbreviations),
blocklisted words removed, no letter S. Each puzzle has 25-70 words, at least
4 words of 3, 4 and 5-6 letters, and at least 2 words of 7+.

## Balance

A scripted player that spells N random words per wave: about 4 per wave
loses around waves 8-9, about 8 per wave is a coin flip against the bear,
12+ wins. Tune numbers in `scripts/game_data.gd`.

## Credits

Word lists: SCOWL (see `tools/wordlists/SCOWL-Copyright.txt`). Blocklist:
LDNOOBW (`tools/wordlists/blocklist-LICENSE.txt`).
