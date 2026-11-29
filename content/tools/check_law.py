#!/usr/bin/env python3
"""Checks Hukum Negeri, the grammar of the kingdoms (mobile/assets/law/<kingdom>/<tier>-<title>.txt).

Each Decree: '@ id', then name|<lang>|…, story|…, rule|<lang>|…, optional link|…, and ex|<kind>|… lines
(see mobile/lib/data/law.dart for the fields of each kind). Every Decree needs a name and a rule in English and
Indonesian, a story with at least one [form], at least 8 exercises of at least 4 kinds, every exercise well formed,
no sentence twice in a kingdom, French with ’ never '. A rule is at most 40 words.
Run from the repository root:  python3 content/tools/check_law.py
"""
import glob, os, re, sys

root = os.path.join(os.path.dirname(__file__), "..", "..", "mobile", "assets", "law")
KINDS = {"fill", "choose", "build", "fix", "change", "match", "sort", "table", "listen", "pair", "why", "write"}
CHANGES = {"past", "negative", "question", "passive", "plural", "reported", "formal", "polite", "future", "singular", "present", "perfect", "conditional", "wish", "indirect", "infinitive", "pronoun"}
LANGS = {"id", "en", "es", "fr", "de", "pt"}
bad = []
counts = {}


def one_bracket(s):
    return len(re.findall(r"\[[^\[\]]+\]", s)) == 1 and s.count("[") == 1 and s.count("]") == 1


def check_ex(where, kind, f, tier):
    if kind not in KINDS:
        return f"unknown kind {kind}"
    n = len(f)
    if kind == "fill":
        if n != 2 or not one_bracket(f[0]) or not f[1].strip():
            return "fill wants: Sentence with [answer].|base"
    elif kind == "choose":
        if n != 2 or not one_bracket(f[0]):
            return "choose wants: Sentence with [answer].|wrong,wrong[,wrong]"
        ans = re.search(r"\[(.+?)\]", f[0]).group(1)
        wrong = [w.strip() for w in f[1].split(",")]
        if len(wrong) < 2 or ans in wrong or len(set(wrong)) != len(wrong):
            return "choose: 2–3 different wrong options, the answer not among them"
    elif kind == "build":
        if n != 1 or len(f[0].split()) < 3 or "[" in f[0]:
            return "build wants one sentence of at least three words"
    elif kind == "fix":
        if n != 2 or len(re.findall(r"\{[^{}]+\}", f[0])) != 1 or not f[1].strip():
            return "fix wants: Sentence with one {wrong} word.|right"
        if re.search(r"\{(.+?)\}", f[0]).group(1).lower() == f[1].strip().lower():
            return "fix: the right word equals the wrong one"
        if " " in re.search(r"\{(.+?)\}", f[0]).group(1):
            return "fix: the wrong part is one word (it is tapped)"
    elif kind == "change":
        if n != 3 or f[1] not in CHANGES or f[0].strip() == f[2].strip():
            return f"change wants: sentence|one of {sorted(CHANGES)}|changed sentence"
    elif kind == "match":
        pairs = [p.split("=") for p in f[0].split(";")] if n == 1 else []
        if len(pairs) < 3 or any(len(p) != 2 or not p[0].strip() or not p[1].strip() for p in pairs):
            return "match wants at least three left=right pairs"
    elif kind == "sort":
        if n != 2:
            return "sort wants: bin,bin|words;words"
        bins = f[0].split(",")
        groups = f[1].split(";")
        if len(bins) not in (2, 3) or len(groups) != len(bins) or any(len(g.split(",")) < 2 for g in groups):
            return "sort: 2–3 bins, at least two words in each"
    elif kind == "table":
        cells = [c.split("=") for c in f[1].split(";")] if n == 2 else []
        if len(cells) < 3 or any(len(c) != 2 or not c[1].strip() for c in cells):
            return "table wants: base|person=form;… (at least three)"
    elif kind == "listen":
        if n != 1 or not one_bracket(f[0]):
            return "listen wants: Sentence with [answer]."
    elif kind == "pair":
        if n != 2 or f[0].strip() == f[1].strip():
            return "pair wants: right sentence|wrong sentence"
    elif kind == "why":
        if n != 1 or len(f[0].split()) < 3:
            return "why wants one right sentence"
    elif kind == "write":
        if n != 2 or f[0].strip().lower() not in f[1].lower():
            return "write wants: required form|model sentence that contains it"
        if tier < 2:
            return "write is for the Knight and above"
    return None


for kingdom_dir in sorted(glob.glob(os.path.join(root, "*"))):
    kingdom = os.path.basename(kingdom_dir)
    sentences = {}
    ids = set()
    for path in sorted(glob.glob(os.path.join(kingdom_dir, "*.txt"))):
        name = os.path.basename(path)
        m = re.match(r"(\d)-[a-z]+(-[a-z])?\.txt$", name)
        if not m:
            bad.append(f"{kingdom}/{name}: file name should be <tier>-<title>.txt")
            continue
        tier = int(m.group(1))
        dec = None

        def close(d):
            if d is None:
                return
            w = f"{kingdom}/{name} @{d['id']}"
            for l in sorted(LANGS):
                if l not in d["name"]: bad.append(f"{w}: no name|{l}")
                if l not in d["rule"]: bad.append(f"{w}: no rule|{l}")
            for l, r in d["rule"].items():
                if len(r.split()) > 40: bad.append(f"{w}: rule|{l} has {len(r.split())} words (at most 40)")
            if not re.search(r"\[[^\]]+\]", d["story"]): bad.append(f"{w}: the story shows no [form]")
            if len(d["ex"]) < 8: bad.append(f"{w}: {len(d['ex'])} exercises (at least 8)")
            if len({k for k, _ in d["ex"]}) < 4: bad.append(f"{w}: {len({k for k, _ in d['ex']})} kinds (at least 4)")
            counts[(kingdom, tier)] = counts.get((kingdom, tier), 0) + 1

        for ln, line in enumerate(open(path, encoding="utf-8"), 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            where = f"{kingdom}/{name}:{ln}"
            if (kingdom == "fr" or line.startswith(("name|fr|", "rule|fr|"))) and "'" in line:
                bad.append(f"{where}: French wants ’ not '")
            if line.startswith("@"):
                close(dec)
                did = line[1:].strip()
                if not re.match(r"^[a-z0-9-]+$", did): bad.append(f"{where}: id {did}")
                if did in ids: bad.append(f"{where}: id {did} twice")
                ids.add(did)
                dec = {"id": did, "name": {}, "rule": {}, "story": "", "ex": []}
                continue
            if dec is None:
                bad.append(f"{where}: line before the first @")
                continue
            p = line.split("|")
            if p[0] in ("name", "rule"):
                if len(p) < 3 or p[1] not in LANGS or not p[2].strip():
                    bad.append(f"{where}: {p[0]}|<lang>|text")
                else:
                    dec[p[0]][p[1]] = "|".join(p[2:])
            elif p[0] == "story":
                dec["story"] = "|".join(p[1:])
            elif p[0] == "link":
                pass
            elif p[0] == "ex":
                if len(p) < 3:
                    bad.append(f"{where}: ex|kind|…")
                    continue
                err = check_ex(where, p[1], p[2:], tier)
                if err:
                    bad.append(f"{where}: {err}")
                    continue
                dec["ex"].append((p[1], p[2:]))
                key = re.sub(r"[\[\]{}]", "", p[2]).strip().lower()
                if p[1] in ("fill", "choose", "listen", "fix", "build", "pair", "why") :
                    if key in sentences and sentences[key] != (dec["id"], p[1]):
                        bad.append(f"{where}: sentence also at {sentences[key]}")
                    sentences.setdefault(key, (dec["id"], p[1]))
            else:
                bad.append(f"{where}: unknown line {p[0]}")
        close(dec)

for b in bad:
    print(b)
for (k, t), n in sorted(counts.items()):
    print(f"{k} tier {t}: {n} decrees")
if bad:
    print(f"{len(bad)} problems")
    sys.exit(1)
print("law ok")
