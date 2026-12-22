"""Asks Spotlight the same questions about the same text.

    python3 eval/spotlight.py <a new folder that Spotlight indexes>

Spotlight reads images on its own schedule, which can take days. To compare only the searching, this gives it the text
this app read (ocr.jsonl) as 88 text files, waits until they are indexed, and runs every query with `mdfind -interpret`.
Its manual says that treats the query as if it had been typed into the Spotlight menu; the window itself was not tested.
mdfind gives no order, so "found" means anywhere in its answer.
The answers go to eval/spotlight.jsonl. The folder is removed at the end.
"""
import json, subprocess, sys, time
from pathlib import Path

EVAL = Path(__file__).resolve().parent
folder = Path(sys.argv[1]).resolve()
folder.mkdir()  # fails if it exists, so nothing of yours is ever removed

def lines(name): return [json.loads(line) for line in open(EVAL / name, encoding="utf-8")]

def ask(*query):
    found = subprocess.run(["mdfind", "-0", "-onlyin", str(folder), *query], capture_output=True, check=True).stdout.decode()
    return sorted(Path(path).stem for path in found.split("\0") if path.endswith(".txt"))

try:
    documents = lines("ocr.jsonl")
    for document in documents:
        (folder / f"{document['id']}.txt").write_text("\n".join(line["text"] for line in document["lines"]), encoding="utf-8")
    expected = sum(bool(document["lines"]) for document in documents)
    for _ in range(60):
        time.sleep(1)
        if len(ask("kMDItemTextContent == '*'")) >= expected: break
    else: sys.exit("Spotlight has not indexed the folder after a minute. It skips hidden folders (any name in the path that starts with a dot), "
                   "/tmp, and places excluded in System Settings. Try another folder.")
    time.sleep(5)

    answers = [{"id": query["id"], "found": ask("-interpret", query["text"])} for query in lines("queries.jsonl")]
    with open(EVAL / "spotlight.jsonl", "w", encoding="utf-8") as output:
        for answer in answers: output.write(json.dumps(answer) + "\n")
finally:
    for file in folder.glob("img-*.txt"): file.unlink()
    folder.rmdir()

print("type\tfound\tamong five or fewer\tonly wrong\tnothing\tqueries")
rows = {}
for query, answer in zip(lines("queries.jsonl"), answers):
    found = set(answer["found"]) - set(query["borderline"])
    right = bool(found & set(query["relevant"]))
    row = rows.setdefault(query["type"], [0] * 5)
    for i, counts in enumerate((right, right and len(found) <= 5, found and not right, not found, True)): row[i] += bool(counts)
for kind, row in rows.items(): print(kind, *row, sep="\t")
