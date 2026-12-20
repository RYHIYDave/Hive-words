#!/usr/bin/env python3
"""Build the puzzle pool for Hive Words.

Runs offline (no Godot needed). Reads the SCOWL-derived word lists in
tools/wordlists/, filters them to common, family-friendly words, then finds
7-letter puzzles (7 distinct letters, one required center letter) whose word
lists land in the target band from the design doc.

Writes data/puzzles.json, which the game loads at runtime. The browser never
does dictionary work.

Usage: python3 tools/gen_puzzles.py [--count 120] [--seed 7]
"""
import argparse
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LISTS = ROOT / "tools" / "wordlists"
OUT = ROOT / "data" / "puzzles.json"

SCOWL_SIZES = [10, 20, 35, 40, 50]  # 50 = a standard spellchecker size; 35 alone missed words like BUMBLE and TITHE
MIN_LEN = 3
# Like the classic puzzle, S is never offered (it turns every noun into two words).
BANNED_LETTERS = set("s")
MIN_WORDS, MAX_WORDS = 30, 90


def tier(n: int) -> str:
    if n == 3:
        return "3"
    if n == 4:
        return "4"
    if n <= 6:
        return "5-6"
    return "7+"


def load_words() -> list[str]:
    words: set[str] = set()
    for size in SCOWL_SIZES:
        for variant in ("english", "american"):
            path = LISTS / f"{variant}-words-{size}.json"
            if path.exists():
                words.update(json.loads(path.read_text()))
    block = {w.lower() for w in json.loads((LISTS / "blocklist-en.json").read_text())}
    extra_block = {
        line.strip().lower()
        for line in (LISTS / "blocklist-extra.txt").read_text().splitlines()
        if line.strip() and not line.startswith("#")
    }
    block |= extra_block
    keep = []
    for w in words:
        # Lowercase only drops proper nouns and abbreviations (OK, NASA, Paris).
        if not w.isalpha() or not w.islower() or not w.isascii():
            continue
        if len(w) < MIN_LEN or set(w) & BANNED_LETTERS or w in block:
            continue
        keep.append(w)
    return sorted(keep)


def build(count: int, seed: int) -> list[dict]:
    rng = random.Random(seed)
    words = load_words()
    letter_sets = [(w, frozenset(w)) for w in words]
    pangram_sets = sorted({s for w, s in letter_sets if len(s) == 7})
    rng.shuffle(pangram_sets)

    puzzles = []
    seen = set()
    for letters in pangram_sets:
        valid_any = [w for w, s in letter_sets if s <= letters]
        for center in sorted(letters):
            key = (letters, center)
            if key in seen:
                continue
            seen.add(key)
            ws = sorted(w for w in valid_any if center in w)
            if not MIN_WORDS <= len(ws) <= MAX_WORDS:
                continue
            tiers = {"3": 0, "4": 0, "5-6": 0, "7+": 0}
            for w in ws:
                tiers[tier(len(w))] += 1
            if min(tiers["3"], tiers["4"], tiers["5-6"]) < 4 or tiers["7+"] < 2:
                continue
            pangrams = sorted(w for w in ws if len(set(w)) == 7)
            outer = sorted(letters - {center})
            puzzles.append({
                "center": center,
                "outer": "".join(outer),
                "words": ws,
                "pangrams": pangrams,
            })
            break  # one center per letter set keeps the pool varied
        if len(puzzles) >= count:
            break
    return puzzles


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=120)
    ap.add_argument("--seed", type=int, default=7)
    args = ap.parse_args()
    puzzles = build(args.count, args.seed)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({"version": 1, "puzzles": puzzles}, separators=(",", ":")))
    sizes = sorted(len(p["words"]) for p in puzzles)
    print(f"wrote {len(puzzles)} puzzles to {OUT.relative_to(ROOT)}; words per puzzle {sizes[0]}..{sizes[-1]}")


if __name__ == "__main__":
    main()
