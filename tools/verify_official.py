"""Compare the statute texts in source/ with the official XML from Justice Laws.

Usage: python3 tools/verify_official.py XML_DIR
XML_DIR holds the official files (see FILES below), plus I-21.xml, the
Interpretation Act. The Department of Justice publishes them in eng/acts and
eng/regulations at https://github.com/justicecanada/laws-lois-xml.

For each section number in a source/ file, the words and punctuation of that
section are compared with the same section in the official XML. Marginal
notes, section headings, amendment citations, repealed ranges, footnotes, the
enacting text, round brackets and markdown formatting are left out, and
different kinds of quotation marks and dashes are treated as the same. Every
difference is printed with the official wording, so the copy can be corrected.
Exit status is 1 if any difference is found.
"""
import difflib
import hashlib
import os
import re
import sys
import xml.etree.ElementTree as ET

FILES = [
    ("source/competition-act-part-IX.md", "C-34.xml"),
    ("source/competition-act-s2-and-part-VIII-mergers.md", "C-34.xml"),
    ("source/investment-canada-act-part1.md", "I-21.8.xml"),
    ("source/investment-canada-act-part2.md", "I-21.8.xml"),
    ("source/investment-canada-regulations.md", "SOR-85-611.xml"),
    ("source/national-security-review-regulations.md", "SOR-2009-271.xml"),
    ("source/notifiable-transactions-regulations.md", "SOR-87-348.xml"),
]
# Sections of the Interpretation Act that the code or the README relies on:
# s. 3 (it applies to every enactment), s. 14 (marginal notes), ss. 26-30 and
# 35 (time and holidays, through s. 108(3) of the Competition Act).
INTERPRETATION = ["3", "14", "26", "27", "28", "29", "30", "35"]

# Marginal notes are left out on both sides: they are not part of the
# enactment (Interpretation Act s. 14) and the copies place them differently.
SKIP_TAGS = {"HistoricalNote", "HistoricalNoteSubItem", "Footnote", "FootnoteRef", "MarginalNote"}


def local(tag):
    return tag.rsplit("}", 1)[-1]


def text_of(el):
    """All text under el except amendment history, in document order."""
    out = []

    # Inline elements (formula letters, table cells, defined terms) touch the
    # words around them in the XML, so a space is put at every element
    # boundary. Spaces never change the comparison, which is of words and
    # punctuation only.
    def walk(e):
        if local(e.tag) in SKIP_TAGS:
            if e.tail:
                out.append(" " + e.tail)
            return
        out.append(" ")
        if e.text:
            out.append(e.text)
        for c in e:
            walk(c)
        out.append(" ")
        if e.tail:
            out.append(e.tail)

    for c in el:
        walk(c)
    if el.text:
        out.insert(0, el.text)
    return "".join(out)


def official_sections(root):
    """Section label -> text, for sections in the body (not schedules)."""
    body = None
    for e in root.iter():
        if local(e.tag) == "Body":
            body = e
            break
    secs = {}
    for e in (body if body is not None else root).iter():
        if local(e.tag) != "Section":
            continue
        label = None
        for c in e:
            if local(c.tag) == "Label":
                label = "".join(c.itertext()).strip()
                break
        if label and label not in secs:
            secs[label] = text_of(e)
    return secs


SEC_RE = re.compile(r"^\*\*(?:\\\*)?(\d+(?:\.\d+)*)( (?:to|and) [\d.]+)?\*\*")
CITE_RE = re.compile(r"^\s*-\s*(R\.S\.|S\.C\.|SOR/|\d{4}, c\.|\d{4}, ch\.|C\.R\.C\.)")


# Editorial matter added in the source/ copies, which is not statute text:
# HTML comments, editor's notes, [sic] notes, and
# whole lines in italics (marginal notes and end-of-part notes).
EDITORIAL = [
    re.compile(r"<!--.*?-->", re.S),
    re.compile(r"\[(sic|Note:)[^\]]*\]"),
]
ITALIC_LINE = re.compile(r"^\s*\*[^*\s][^*]*\*\s*$")
CITE_LINE = re.compile(r"^\s*(-\s*)?(R\.S\.|S\.C\.|SOR/|\d{4}, c\.|\d{4}, ch\.|C\.R\.C\.)")


# A whole line in bold that does not start with a section number is a
# heading (a Part or group heading), which the XML keeps outside sections.
BOLD_HEADING = re.compile(r"^\s*\*\*(?!\\?\*?\d)[^*]+\*\*\s*$")


def md_clean(text, in_schedule=False):
    for r in EDITORIAL:
        text = r.sub(" ", text)
    out = []
    for l in text.splitlines():
        if CITE_LINE.match(l) or "Marginal note" in l or l.startswith("Note:"):
            continue
        if re.match(r"^\s*\|?\s*-{3,}\s*(\|\s*-{3,}\s*)*\|?\s*$", l):
            continue
        if ITALIC_LINE.match(l) and (not in_schedule or l.strip().startswith("*End of")):
            continue
        if BOLD_HEADING.match(l) and not in_schedule:
            continue
        out.append(l)
    return "\n".join(out)


def md_sections(path):
    secs, cur, buf = {}, None, []
    with open(path, encoding="utf8") as f:
        for line in md_clean(f.read()).splitlines(keepends=True):
            if re.match(r"^##\s+SCHEDULE", line, re.I):
                break
            m = SEC_RE.match(line)
            if m:
                if cur and cur not in secs:
                    secs[cur] = "\n".join(buf)
                # a repealed range such as "120 to 122" is not compared
                cur, buf = (("~" + m.group(1)) if m.group(2) else m.group(1)), []
            if cur is None:
                continue
            if CITE_RE.match(line) or line.startswith("#") or line.strip() == "---" \
                    or line.startswith("Marginal note:"):
                continue
            buf.append(line)
    if cur and cur not in secs:
        secs[cur] = "\n".join(buf)
    return {k: v for k, v in secs.items() if not k.startswith("~")}


def md_schedules(path):
    """Everything from the first SCHEDULE heading on, headings included."""
    with open(path, encoding="utf8") as f:
        text = f.read()
    m = re.search(r"^##\s+SCHEDULE", text, re.I | re.M)
    if not m:
        return None
    lines = [l for l in md_clean(text[m.start():], in_schedule=True).splitlines()
             if not CITE_RE.match(l) and l.strip() != "---" and not l.startswith("Marginal note:")]
    return "\n".join(l.lstrip("#") for l in lines)


NOT_SCHEDULE = ("RELATED PROVISIONS", "AMENDMENTS NOT IN FORCE")


def official_schedules(root):
    """The schedules proper. The consolidation also carries related
    provisions and amendments not in force as schedule-like blocks at the
    end; those are listed, not compared."""
    parts = []
    for e in root.iter():
        if local(e.tag) == "Schedule":
            t = text_of(e)
            head = re.sub(r"\s+", " ", t).strip()
            attrs = {local(k): v for k, v in e.attrib.items()}
            print(f"  [schedule block] attrs {attrs} starts: {head[:70]!r}")
            if head.upper().startswith(NOT_SCHEDULE):
                continue
            parts.append(t)
    return " ".join(parts)


def tokens(s):
    s = s.replace("Marginal note:", " ")
    s = re.sub(r"\[[^\]]*(Repealed|SOR/|R\.S\.|S\.C\.|\d{4}, c\.)[^\]]*\]", lambda m: " Repealed " if "Repealed" in m.group(0) else " ", s)
    s = s.replace("\\*", " ").replace("*", " ").replace("__", " ").replace("|", " ")
    s = re.sub(r"^\s*>", " ", s, flags=re.M)
    s = re.sub(r"^\s*-\s", " ", s, flags=re.M)
    s = s.replace("’", "'").replace("‘", "'").replace("“", '"').replace("”", '"')
    s = s.replace("–", "-").replace("—", "-").replace(" ", " ")
    s = s.replace("(", " ").replace(")", " ")
    # A full stop is its own token except inside a number such as 14.11 or
    # an abbreviation such as R.S. or c.
    return re.findall(r"\d+(?:\.\d+)+|(?:[A-Za-z]\.){2,}|\b(?:c|ss?|ch|No|art|para)\.|[\w'’\-]+|[^\w\s]", s)


def compare(label, mine, official, where):
    a, b = tokens(mine), tokens(official)
    if a == b:
        return 0
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    n = 0
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == "equal":
            continue
        n += 1
        ctx = " ".join(b[max(0, j1 - 8):j1])
        print(f"  s. {label} [{op}] after \"...{ctx}\"")
        print(f"      source/ has : {' '.join(a[i1:i2]) or '(nothing)'}")
        print(f"      official    : {' '.join(b[j1:j2]) or '(nothing)'}")
    return n


def main(xml_dir):
    total = 0
    roots = {}
    for _, x in FILES + [(None, "I-21.xml")]:
        if x in roots:
            continue
        p = os.path.join(xml_dir, x)
        data = open(p, "rb").read()
        roots[x] = ET.fromstring(data)
        attrs = {local(k): v for k, v in roots[x].attrib.items()}
        print(f"{x}: sha256 {hashlib.sha256(data).hexdigest()} size {len(data)} "
              f"current-date {attrs.get('current-date')} last-amended {attrs.get('lastAmendedDate')}")
    for x, root in roots.items():
        for e in root.iter():
            if local(e.tag) == "Schedule" and e.attrib.get("id") == "NifProvs":
                t = re.sub(r"\s+", " ", text_of(e))
                cites = re.findall(r"— (\d{4}, c\. \d+, ss?\. [\d(), ]+?) \d", t)
                print(f"{x}: amendments not in force listed: {cites}")
    for md, x in FILES:
        print(f"\n== {md} against {x}")
        off = official_sections(roots[x])
        mine = md_sections(md)
        for label, txt in mine.items():
            if label not in off and "*" + label in off:
                # the official label carries a footnote mark, as in "*51"
                off[label] = off["*" + label]
            if label not in off:
                near = [k for k in off if k.strip("*").strip() == label or k.endswith(label)]
                print(f"  s. {label}: not found in the official XML (labels like it: {near}; "
                      f"last labels: {list(off)[-4:]})")
                total += 1
                continue
            d = compare(label, txt, off[label], md)
            total += d
            if d == 0:
                print(f"  s. {label}: same")
        sch = md_schedules(md)
        if sch is not None:
            d = compare("schedules", sch, official_schedules(roots[x]), md)
            total += d
            if d == 0:
                print("  schedules: same")
    print("\n== Interpretation Act (I-21), official text")
    off = official_sections(roots["I-21.xml"])
    for s in INTERPRETATION:
        print(f"--- s. {s}")
        print(re.sub(r"\s+", " ", off.get(s, "(not found)")).strip())
    print(f"\nDIFFERENCES: {total}")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
