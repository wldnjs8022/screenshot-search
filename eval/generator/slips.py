"""One wrong key in every place: for each exact and partial query, every query you get by pressing a neighbouring key
instead of the right one, or two neighbouring keys in the wrong order.

    python3 eval/generator/slips.py > eval/slips.jsonl

These were not used to choose settings. They did reveal one bug, which is fixed.
"""
import json
from pathlib import Path
from hangul_keys import compose, keys

ROWS = ("qwertyuiop", "asdfghjkl", "zxcvbnm")
EVAL = Path(__file__).resolve().parent.parent

near = {}
def neighbours(a, b):
    near.setdefault(a, set()).add(b)
    near.setdefault(b, set()).add(a)
for row in ROWS:
    for a, b in zip(row, row[1:]): neighbours(a, b)
for upper, lower in zip(ROWS, ROWS[1:]):
    for i, key in enumerate(upper):
        for j in (i - 1, i):
            if 0 <= j < len(lower): neighbours(key, lower[j])

def slips(pressed):
    """Yields what was pressed, and how many keys the damaged word has."""
    for i, key in enumerate(pressed):
        if not key.isalpha(): continue
        start = pressed.rfind(" ", 0, i) + 1
        end = pressed.find(" ", i) if " " in pressed[i:] else len(pressed)
        for other in sorted(near.get(key.lower(), ())):
            yield pressed[:i] + (other.upper() if key.isupper() else other) + pressed[i + 1:], end - start
        after = pressed[i + 1:i + 2]
        if after.isalpha() and after != key: yield pressed[:i] + after + key + pressed[i + 2:], end - start

queries = [json.loads(line) for line in open(EVAL / "queries.jsonl", encoding="utf-8")]
taken = {query["text"] for query in queries}
count = 0
for query in queries:
    if query["type"] not in ("exact", "partial"): continue
    is_korean = any("가" <= letter <= "힣" for letter in query["text"])
    seen = {query["text"]}
    for pressed, length in slips(keys(query["text"])):
        text = compose(pressed) if is_korean else pressed
        if text in seen or text in taken: continue
        seen.add(text)
        size = "4 or fewer" if length <= 4 else "5-6" if length <= 6 else "7-8" if length <= 8 else "9 or more"
        print(json.dumps({"id": f"s-{count:05d}", "text": text, "type": f"word of {size} keys", "relevant": query["relevant"],
                          "borderline": query["borderline"], "meant": query["text"]}, ensure_ascii=False))
        count += 1
