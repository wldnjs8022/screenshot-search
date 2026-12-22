"""How many of the words drawn on the 88 images did the app read exactly right?

    python3 eval/accuracy.py

Compares docs.jsonl (what was drawn) with ocr.jsonl (what was read). A word of two or more letters counts as read if the
same letters appear somewhere in the text of that image, ignoring spaces, punctuation and case, as searching does.
"""
import json, re, unicodedata
from pathlib import Path

EVAL = Path(__file__).resolve().parent
def lines(name): return [json.loads(line) for line in open(EVAL / name, encoding="utf-8")]
def letters(text): return re.sub(r"[\W_]", "", unicodedata.normalize("NFKC", text)).lower()

read = {document["id"]: letters(" ".join(line["text"] for line in document["lines"])) for document in lines("ocr.jsonl")}
KINDS = {"Korean": r"[가-힣]{2,}", "Latin": r"[A-Za-z]{2,}", "numbers": r"\d[\d,.:-]*\d"}
for kind, pattern in KINDS.items():
    words = [(document["id"], letters(word)) for document in lines("docs.jsonl") for word in re.findall(pattern, "\n".join(document["blocks"]))]
    right = sum(word in read[image] for image, word in words)
    print(f"{kind}\t{right} of {len(words)}\t{right / len(words):.1%}")
