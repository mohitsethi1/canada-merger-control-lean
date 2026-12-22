"""Check the rule index (CanadaMergers/Index/) against the texts in source/.

Usage: python3 tools/check_index.py [--json]

Every quotation must be word for word in the provision it names, every id must be
unique, and every section in source/ must have a rule or be in `leftOut`. Lean
itself checks that the definitions named in the index exist. With --json, prints
the index as JSON for use outside Lean.
"""
import glob
import json
import re
import sys

SOURCES = {
    "CA": ["competition-act-s2-and-part-VIII-mergers", "competition-act-part-IX"],
    "NTR": ["notifiable-transactions-regulations"],
    "ICA": ["investment-canada-act-part1", "investment-canada-act-part2"],
    "ICR": ["investment-canada-regulations"],
    "NSR": ["national-security-review-regulations"],
}
STRING = r'"((?:[^"\\]|\\.)*)"'


def sections(act):
    """Section number -> plain text, from the bold section numbers in source/."""
    out, current = {}, None
    for name in SOURCES[act]:
        current = None
        for line in open(f"source/{name}.md", encoding="utf-8"):
            start = re.match(r"\*\*(\d+(?:\.\d+)*)\*\*", line)
            if start:
                current = start.group(1)
            elif re.match(r"#+ ", line):
                current = None
            if current:
                out[current] = out.get(current, "") + " " + line
    return {k: plain(v) for k, v in out.items()}


def plain(text):
    text = re.sub(r"\*Marginal note:.*?\*(?=\s|$)", " ", text)
    text = re.sub(r"[*>]|^\s*-\s", " ", text, flags=re.M)
    text = re.sub(r"\s-\s", " ", text)
    text = text.translate(str.maketrans("’‘“”–", "''\"\"-"))
    text = re.sub(r"\s+", " ", text)
    return re.sub(r"\s+([,.;:)])", r"\1", re.sub(r"\(\s+", "(", text)).strip()


def field(body, name):
    found = re.search(rf"\b{name} := {STRING}", body)
    return json.loads(f'"{found.group(1)}"') if found else ""


def names(body, name):
    found = re.search(rf"\b{name} := \[(.*?)\]", body, re.S)
    return re.findall(r"``([\w.]+)", found.group(1)) if found else []


def load():
    rules, left_out = [], set()
    for path in sorted(glob.glob("CanadaMergers/Index/*.lean")):
        text = open(path, encoding="utf-8").read()
        for body in re.findall(r"\{ (id := .*?) \}", text, re.S):
            kind = re.search(r"\bkind := \.(\w+)", body)
            rules.append({
                "id": field(body, "id"), "provision": field(body, "provision"),
                "kind": kind.group(1) if kind else "", "quote": field(body, "quote"),
                "code": names(body, "code"), "inputs": names(body, "inputs"),
                "note": field(body, "note")})
        for block in re.findall(r"def leftOut\w* : List String := \[(.*?)\]", text, re.S):
            left_out |= set(re.findall(r'"([^"]+)"', block))
    return rules, left_out


def main():
    rules, left_out = load()
    if "--json" in sys.argv:
        print(json.dumps(rules, ensure_ascii=False, indent=1))
        return 0
    problems, indexed, text = [], set(), {act: sections(act) for act in SOURCES}
    ids = [r["id"] for r in rules]
    problems += [f"{i}: used twice" for i in sorted({i for i in ids if ids.count(i) > 1})]
    for r in rules:
        act = r["id"].split("-")[0]
        number = re.match(r"\d+(?:\.\d+)*", r["provision"])
        if act not in text or not number or number.group(0) not in text[act]:
            problems.append(f"{r['id']}: no provision {r['provision']} in source/")
            continue
        indexed.add(f"{act}-{number.group(0)}")
        body, at = text[act][number.group(0)], 0
        for part in plain(r["quote"]).split(" ... "):
            found = body.find(part, at)
            if not part or found < 0:
                problems.append(f"{r['id']}: not word for word: {part[:80]!r}")
                break
            at = found + len(part)
        if not r["code"] and not r["inputs"] and not r["note"]:
            problems.append(f"{r['id']}: no definition, input or note")
    every = {f"{act}-{n}" for act in text for n in text[act]}
    problems += [f"{s}: no rule, and not in leftOut" for s in sorted(every - indexed - left_out)]
    problems += [f"{s}: in leftOut but indexed or not in source/" for s in sorted(left_out - (every - indexed))]
    print("\n".join(problems))
    print(f"{len(rules)} rules, {len(indexed)} of {len(every)} sections indexed, "
          f"{len(left_out)} left out, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
