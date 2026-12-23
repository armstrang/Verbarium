#!/usr/bin/env python3
"""Checks Guild curated content across 5 target kingdoms x 7 tiers x 6 instructional languages
and official exam blueprints (mobile/assets/guild/).

Run from repository root: python3 content/tools/check_guild.py
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "mobile", "assets", "guild")
PUBSPEC = os.path.join(os.path.dirname(__file__), "..", "..", "mobile", "pubspec.yaml")

KINGDOMS = ["en", "de", "es", "fr", "pt"]
TIERS = ["0-peasant", "1-squire", "2-knight", "3-baron", "4-count", "5-duke", "6-king"]
WINGS = ["speak", "listen", "read", "write"]
LANGS = {"id", "en", "es", "fr", "de", "pt"}

WORD_RE = re.compile(r"[A-Za-zÀ-ÖØ-öø-ÿŒœß0-9]+(?:[’'-][A-Za-zÀ-ÖØ-öø-ÿŒœß0-9]+)*")
FOLD_MAP = str.maketrans("áàâäãåéèêëíìîïóòôöõúùûüñçßœ", "aaaaaaeeeeiiiiooooouuuuncso")

bad = []
seen_ids = {}
counts = {w: 0 for w in WINGS + ["exam"]}


def err(where, msg):
    bad.append(f"{where}: {msg}")


def check_fr_apos(where, s):
    if "'" in s:
        err(where, "ASCII apostrophe (') forbidden in French text; use '’' (U+2019)")


def count_words(s):
    return len(WORD_RE.findall(s))


def fold(s):
    return s.lower().replace("’", "'").translate(FOLD_MAP)


def parse_blocks(path):
    blocks = []
    cur = None
    with open(path, encoding="utf-8") as fh:
        for lineno, raw in enumerate(fh, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("@"):
                uid = line[1:].strip()
                if not uid:
                    err(f"{path}:{lineno}", "empty @ id")
                    continue
                if cur is not None:
                    blocks.append(cur)
                cur = {"id": uid, "line": lineno, "fields": []}
            else:
                if cur is None:
                    err(f"{path}:{lineno}", "line before @ id")
                    continue
                cur["fields"].append((lineno, line.split("|")))
    if cur is not None:
        blocks.append(cur)
    return blocks


def check_i18n(where, tag, mapping):
    missing = LANGS - set(mapping.keys())
    if missing:
        err(where, f"missing {tag} translations for {sorted(missing)}")
    for lc, text in mapping.items():
        if not text.strip():
            err(where, f"empty {tag}|{lc}")
        if lc == "fr":
            check_fr_apos(f"{where} ({tag}|fr)", text)


def check_wing_file(wing, kingdom, tier_name, tier_idx, path):
    if not os.path.exists(path):
        err(path, "missing file")
        return
    blocks = parse_blocks(path)
    if len(blocks) < 4:
        err(path, f"expected >= 4 curated units per tier file, got {len(blocks)}")

    for b in blocks:
        uid = b["id"]
        where = f"{path}:{b['line']} ({uid})"
        if uid in seen_ids:
            err(where, f"duplicate unit id (first at {seen_ids[uid]})")
        else:
            seen_ids[uid] = where

        titles = {}
        prompts = {}
        tips = {}
        notes = {}
        rubrics = {}
        mode = ""
        banner = "both"
        say = ""
        accept = []
        rate = ""
        audio = ""
        exs = []
        passage = ""
        glosses = {}
        qs = []
        kind = ""
        must_parts = []
        model = ""

        for lineno, p in b["fields"]:
            lwhere = f"{path}:{lineno}"
            key = p[0]
            if kingdom == "fr":
                check_fr_apos(lwhere, "|".join(p))
            if key == "title" and len(p) >= 3:
                titles[p[1]] = "|".join(p[2:])
            elif key == "prompt" and len(p) >= 3:
                prompts[p[1]] = "|".join(p[2:])
            elif key == "tip" and len(p) >= 3:
                tips[p[1]] = "|".join(p[2:])
            elif key == "note" and len(p) >= 3:
                notes[p[1]] = "|".join(p[2:])
            elif key == "rubric" and len(p) >= 3:
                rubrics[p[1]] = "|".join(p[2:])
            elif key == "banner" and len(p) >= 2:
                banner = p[1]
            elif key == "mode" and len(p) >= 2:
                mode = p[1]
            elif key == "say" and len(p) >= 2:
                say = "|".join(p[1:])
            elif key == "accept" and len(p) >= 2:
                accept = [x.strip() for x in p[1:] if x.strip()]
            elif key == "rate" and len(p) >= 3:
                rate = f"{p[1]}|{p[2]}"
            elif key == "audio" and len(p) >= 2:
                audio = "|".join(p[1:])
            elif key == "ex" and len(p) >= 3:
                exs.append((lwhere, p[1], p[2:]))
            elif key == "passage" and len(p) >= 2:
                passage = "|".join(p[1:])
            elif key == "gloss" and len(p) >= 8:
                word = p[1].strip()
                gmap = {}
                for part in p[2:]:
                    if "=" in part:
                        k, v = part.split("=", 1)
                        gmap[k] = v
                glosses[word] = gmap
            elif key == "q" and len(p) >= 15:
                qs.append((lwhere, p))
            elif key == "kind" and len(p) >= 2:
                kind = p[1]
            elif key == "must" and len(p) >= 2:
                must_parts = p[1:]
            elif key == "model" and len(p) >= 2:
                model = "|".join(p[1:])
            else:
                err(lwhere, f"unrecognized or short field '{key}'")

        counts[wing] += 1
        check_i18n(where, "title", titles)

        if wing == "speak":
            if mode not in ("read_aloud", "respond"):
                err(where, f"invalid speak mode '{mode}'")
            check_i18n(where, "prompt", prompts)
            check_i18n(where, "tip", tips)
            if not say.strip() or not accept:
                err(where, "speak requires non-empty say and accept")
        elif wing == "listen":
            if not rate or not audio.strip():
                err(where, "listen requires rate and audio")
            check_i18n(where, "note", notes)
            if len(exs) < 2:
                err(where, f"listen requires >= 2 exercises, got {len(exs)}")
            for ewhere, ekind, ef in exs:
                if ekind == "fill":
                    if len(ef) != 2 or not re.search(r"\[[^\[\]]+\]", ef[0]) or not ef[1].strip():
                        err(ewhere, "listen ex|fill needs Sentence with [answer].|hint")
                elif ekind == "choose":
                    if len(ef) != 3 or not ef[0].strip() or not ef[1].strip():
                        err(ewhere, "listen ex|choose needs question|right|w1,w2,w3")
                    wrongs = [x.strip() for x in ef[2].split(",") if x.strip()]
                    if len(wrongs) < 2 or ef[1].strip() in wrongs:
                        err(ewhere, "listen ex|choose needs >=2 distinct wrong options != right")
                else:
                    err(ewhere, f"unknown listen ex kind '{ekind}'")
        elif wing == "read":
            bracket_words = re.findall(r"\[([^\[\]]+)\]", passage)
            if len(bracket_words) < 2:
                err(where, "read passage requires >= 2 [glossed] tokens")
            for bw in bracket_words:
                if bw not in glosses:
                    err(where, f"read passage token [{bw}] missing gloss|{bw}|...")
                else:
                    check_i18n(f"{where} gloss({bw})", f"gloss:{bw}", glosses[bw])
            if len(qs) < 2:
                err(where, f"read requires >= 2 comprehension questions, got {len(qs)}")
            for qwhere, qp in qs:
                qmap = {}
                for i in range(1, 13, 2):
                    qmap[qp[i]] = qp[i + 1]
                check_i18n(qwhere, "q", qmap)
                right = qp[13].strip()
                wrongs = [x.strip() for x in qp[14].split(",") if x.strip()]
                if not right or len(wrongs) < 2 or right in wrongs:
                    err(qwhere, "read q needs valid right|w1,w2,w3")
        elif wing == "write":
            expected_kind = "structured" if tier_idx <= 1 else "guided"
            if kind != expected_kind:
                err(where, f"tier {tier_idx} write requires kind|{expected_kind}, got '{kind}'")
            check_i18n(where, "prompt", prompts)
            check_i18n(where, "rubric", rubrics)
            for lc, rb in rubrics.items():
                parts = [x.strip() for x in rb.split(";") if x.strip()]
                if len(parts) != 3:
                    err(where, f"rubric|{lc} must have exactly 3 ';'-separated items, got {len(parts)}")
            min_w, max_w, kw_groups = 0, 999, []
            for mp in must_parts:
                if mp.startswith("min="):
                    min_w = int(mp.split("=", 1)[1])
                elif mp.startswith("max="):
                    max_w = int(mp.split("=", 1)[1])
                elif mp.startswith("kw="):
                    forms = [f.strip() for f in mp.split("=", 1)[1].split(",") if f.strip()]
                    if forms:
                        kw_groups.append(forms)
            wc = count_words(model)
            if not (min_w <= wc <= max_w):
                err(where, f"model word count {wc} outside [{min_w}, {max_w}]")
            if not kw_groups:
                err(where, "write must requires at least one kw=")
            folded_model = fold(model)
            for grp in kw_groups:
                if not any(fold(f) in folded_model for f in grp):
                    err(where, f"model does not contain any required kw form in {grp}")


def check_exam_file(kingdom, path):
    if not os.path.exists(path):
        err(path, "missing exam blueprint file")
        return
    blocks = parse_blocks(path)
    if len(blocks) < 2:
        err(path, "expected at least quick + full blueprints")
    banners_seen = set()
    for b in blocks:
        uid = b["id"]
        where = f"{path}:{b['line']} ({uid})"
        if uid in seen_ids:
            err(where, f"duplicate id (first at {seen_ids[uid]})")
        else:
            seen_ids[uid] = where
        counts["exam"] += 1
        mode = ""
        banner = "all"
        minutes = 0
        names, descs, disclaimers = {}, {}, {}
        sections = []
        for lineno, p in b["fields"]:
            lwhere = f"{path}:{lineno}"
            key = p[0]
            if kingdom == "fr":
                check_fr_apos(lwhere, "|".join(p))
            if key == "mode" and len(p) >= 2:
                mode = p[1]
            elif key == "banner" and len(p) >= 2:
                banner = p[1]
            elif key == "minutes" and len(p) >= 2:
                minutes = int(p[1])
            elif key == "name" and len(p) >= 3:
                names[p[1]] = "|".join(p[2:])
            elif key == "desc" and len(p) >= 3:
                descs[p[1]] = "|".join(p[2:])
            elif key == "disclaimer" and len(p) >= 3:
                disclaimers[p[1]] = "|".join(p[2:])
            elif key == "section" and len(p) >= 4:
                sections.append((p[1], int(p[2]), p[3]))
            else:
                err(lwhere, f"unrecognized exam field '{key}'")
        if mode not in ("quick", "full"):
            err(where, f"invalid exam mode '{mode}'")
        if minutes < 5:
            err(where, "exam minutes must be >= 5")
        if len(sections) < 4:
            err(where, "exam requires >= 4 sections")
        banners_seen.add((banner, mode))
        check_i18n(where, "name", names)
        check_i18n(where, "desc", descs)
        check_i18n(where, "disclaimer", disclaimers)
    if kingdom == "en":
        for bn in ("toefl", "ielts"):
            for md in ("quick", "full"):
                if (bn, md) not in banners_seen:
                    err(path, f"en exam missing ({bn}, {md})")


def check_pubspec():
    if not os.path.exists(PUBSPEC):
        err(PUBSPEC, "missing pubspec.yaml")
        return
    with open(PUBSPEC, encoding="utf-8") as fh:
        txt = fh.read()
    expected = [f"assets/guild/{w}/{k}/" for w in WINGS for k in KINGDOMS] + ["assets/guild/exam/"]
    for item in expected:
        if item not in txt:
            err(PUBSPEC, f"missing asset declaration '- {item}'")


def main():
    for w in WINGS:
        for k in KINGDOMS:
            for idx, t in enumerate(TIERS):
                check_wing_file(w, k, t, idx, os.path.join(ROOT, w, k, f"{t}.txt"))
    for k in KINGDOMS:
        check_exam_file(k, os.path.join(ROOT, "exam", f"{k}.txt"))
    check_pubspec()
    if bad:
        for msg in bad[:40]:
            print("ERR:", msg)
        if len(bad) > 40:
            print(f"... and {len(bad) - 40} more errors")
        sys.exit(1)
    summary = " ".join(f"{k} {v}" for k, v in counts.items())
    print(f"{summary} / guild ok")


if __name__ == "__main__":
    main()
