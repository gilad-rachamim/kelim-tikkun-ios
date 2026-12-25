"""בונה את קובצי הטקסט והלוח שבאפליקציה. שימוש: python -I -X utf8 tools/data.py <תיקיית-מטמון>

מקורות:
  Sefaria: "Miqra according to the Masorah" (CC BY-SA, ויקיטקסט), ולעשרת הדברות בטעם עליון "Wikisource -- Upper Accents".
  Hebcal: פרשת השבוע בארץ ישראל, חלוקת העליות, פרשות מחוברות ומפטיר של שבתות מיוחדות.

קידוד פסוק (מילים מופרדות ברווח):
  [כתיב|קרי]   כתיב וקרי (רווח בתוך צד כזה נכתב כ-_)
  +א+ / =א=    אות גדולה / אות קטנה
  §            פרשה סתומה (רווח בתוך השורה)
  ¶            פרשה פתוחה (סוף שורה ושורה ריקה)
  ~            רווח של שירה
"""
import json, re, sys, urllib.parse, urllib.request
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = Path(sys.argv[1]); CACHE.mkdir(parents=True, exist_ok=True)
BOOKS = ["Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy"]
MAM = "Miqra according to the Masorah"
UPPER = "Wikisource -- Upper Accents"
PLAIN = "Tanach with Text Only"
# ספר, פרק, פסוקים: עשרת הדברות בקריאה בציבור (טעם עליון)
ELYON = [(1, 20, range(2, 15)), (4, 5, range(6, 19))]
YEARS = range(2026, 2047)
TORAH_LETTERS = 304805


def get(name, url):
    f = CACHE / name
    if not f.exists():
        req = urllib.request.Request(url, headers={"User-Agent": "kelim-data-build"})
        with urllib.request.urlopen(req, timeout=120) as r:
            f.write_bytes(r.read())
    return json.loads(f.read_text(encoding="utf-8"))


def sefaria(ref, version, name):
    q = urllib.parse.urlencode({"version": "hebrew|" + version})
    d = get(name, f"https://www.sefaria.org/api/v3/texts/{urllib.parse.quote(ref)}?{q}")
    v = d["versions"][0]
    assert v["versionTitle"].strip() == version, v["versionTitle"]
    return v


def under(s):
    return s.strip().replace(" ", "_")


def encode(raw):
    s = raw
    # כתיב וקרי לפי שם המחלקה, לא לפי הסדר
    def kq(m):
        k = re.search(r'class="mam-kq-k">\((.*?)\)</span>', m.group(0)).group(1)
        q = re.search(r'class="mam-kq-q">\[(.*?)\]</span>', m.group(0)).group(1)
        return f"[{under(k)}|{under(q)}]"
    s = re.sub(r'<span class="mam-kq">\s*<span class="mam-kq-[kq]">.*?</span>\s*<span class="mam-kq-[kq]">.*?</span>\s*</span>', kq, s)
    s = re.sub(r'<span class="mam-kq-trivial">(.*?)</span>', r"\1", s)
    # פסק ולגרמיה נצמדים למילה שלפניהם
    s = re.sub(r"(?:&thinsp;|\s)*<(?:b|small)>׀</(?:b|small)>(?:&thinsp;)?", "\u2009׀ ", s)
    s = re.sub(r"<big>(.*?)</big>", r"+\1+", s)
    s = re.sub(r"<small>(.*?)</small>", r"=\1=", s)
    s = re.sub(r'(?:&nbsp;)*<span class="mam-spi-samekh">\{ס\}</span>(?:&nbsp;)*', " § ", s)
    s = re.sub(r'(?:&nbsp;)*<span class="mam-spi-pe">\{פ\}</span>(?:<br>)?', " ¶ ", s)
    s = re.sub(r'<span class="mam-spi-invnun">(׆)</span>(?:&nbsp;)?', r" \1 ", s)
    s = re.sub(r"(?:&nbsp;|\u2003)+", " ~ ", s)
    s = " ".join(s.split(" "))
    s = re.sub(r" +", " ", s).strip()
    assert not re.search(r"[<>&{}()\n]", s), raw
    return s


def encode_upper(raw, mam_encoded):
    s = raw.replace(":", "׃")
    # כתיב וקרי כתוב כאן כשתי מילים רגילות
    s = s.replace("מצותו מִצְוֺתָֽי", "[מצותו|מִצְוֺתָֽי]")
    s = re.sub(r"\u2003+", " § ", s)
    s = re.sub(r" +", " ", s).strip()
    tail = re.search(r"( [§¶])$", mam_encoded)
    assert not re.search(r"[<>&{}()\n]", s), raw
    return s + (tail.group(1) if tail else "")


def letters(s, side="k"):
    s = re.sub(r"\[([^|\]]*)\|([^\]]*)\]", lambda m: m.group(1 if side == "k" else 2), s)
    return "".join(ch for ch in s if "א" <= ch <= "ת")


torah, plain = [], []
for i, en in enumerate(BOOKS):
    v = sefaria(en, MAM, f"{en}.mam.json")
    assert v["license"] == "CC-BY-SA", v["license"]
    torah.append([[encode(x) for x in ch] for ch in v["text"]])
    plain.append(sefaria(en, PLAIN, f"{en}.plain.json")["text"])
    assert [len(c) for c in torah[i]] == [len(c) for c in plain[i]], en

# אימות 1: מספר האותיות בספר תורה (לפי הכתיב)
count = sum(len(letters(v)) for b in torah for c in b for v in c)
print("letters", count, "expected", TORAH_LETTERS)
# אימות 2: אות באות מול מהדורה עצמאית (כתב יד לנינגרד)
diff = []
for i, b in enumerate(torah):
    for c, ch in enumerate(b, 1):
        for v, s in enumerate(ch, 1):
            # במהדורה ההיא הקרי בסוגריים מרובעים אחרי הכתיב
            other = re.sub(r"<[^>]*>|&\w+;|\{[^}]\}|\[[^\]]*\]", "", plain[i][c - 1][v - 1])
            other = "".join(x for x in other if "א" <= x <= "ת")
            if letters(s) != other:
                diff.append((f"{BOOKS[i]} {c}:{v} MAM={letters(s)} other={other}", letters(s).replace("ו", "").replace("י", ""), other.replace("ו", "").replace("י", "")))
real = [d for d in diff if d[1] != d[2]]
diff = [x[0] for x in diff]
print(len(diff), "verses differ from the second edition,", len(real), "of them not only in yod/vav")
(CACHE / "letter-diff.txt").write_text("\n".join(diff), encoding="utf-8")

for book, chapter, verses in ELYON:
    u = sefaria(f"{BOOKS[book]} {chapter}", UPPER, f"{BOOKS[book]}.{chapter}.upper.json")
    for n in verses:
        old = torah[book][chapter - 1][n - 1]
        new = encode_upper(u["text"][n - 1], old)
        a, b = letters(old), letters(new)
        # שני המקורות נבדלים לכל היותר בכתיב מלא וחסר
        assert a.replace("ו", "").replace("י", "") == b.replace("ו", "").replace("י", ""), (book, chapter, n, a, b)
        if a != b:
            print("elyon spelling differs, keeping MAM letters are not replaced:", BOOKS[book], chapter, n, a, b)
        torah[book][chapter - 1][n - 1] = new


def span(ref):
    """'Exodus 30:11-31:17' / 'Deuteronomy 31:1-30' -> (ספר, [פרק, פסוק, פרק, פסוק])"""
    book, rng = ref.replace("–", "-").strip().rsplit(" ", 1)
    a, _, b = rng.partition("-")
    b = b or a.split(":")[1]
    c1, v1 = map(int, a.split(":"))
    c2, v2 = map(int, b.split(":")) if ":" in b else (c1, int(b))
    return BOOKS.index(book), [c1, v1, c2, v2]


def slug(en):
    return "".join(ch for ch in en.lower().replace(" ", "-") if ch.isalnum() or ch == "-")


singles = []
for i, en in enumerate(BOOKS):
    idx = get(f"{en}.i.json", f"https://www.sefaria.org/api/v2/raw/index/{en}")
    for n in idx["alt_structs"]["Parasha"]["nodes"]:
        heb = n.get("heTitle") or next((x["text"] for x in n.get("titles", []) if x["lang"] == "he" and x.get("primary")), "")
        if not heb:
            term = get(f"term-{n['sharedTitle']}.json", "https://www.sefaria.org/api/terms/" + urllib.parse.quote(n["sharedTitle"]))
            heb = next(x["text"] for x in term["titles"] if x["lang"] == "he" and x.get("primary"))
        singles.append({"en": n["sharedTitle"], "name": heb, "book": i, "range": span(n["wholeRef"])[1],
                        "aliyot": [span(r)[1] for r in n["refs"]]})
assert len(singles) == 54

KEYS = [str(k) for k in range(1, 8)] + ["maftir"]
REASONS = {"Shekalim": "שבת שקלים", "Zachor": "שבת זכור", "Parah": "שבת פרה", "HaChodesh": "שבת החודש",
           "Rosh Chodesh": "שבת ראש חודש", "Chanukah": "שבת חנוכה"}
found, weeks, normal = {}, [], {}
for year in YEARS:
    d = get(f"hebcal-{year}.json", f"https://www.hebcal.com/hebcal?v=1&cfg=json&s=on&i=on&leyning=on&year={year}")
    for it in d["items"]:
        if it["category"] != "parashat":
            continue
        ly = it["leyning"]
        book, whole = span(re.split("[;,]", ly["torah"])[0])
        start, end = tuple(whole[:2]), tuple(whole[2:])
        inside = [s for s in singles if s["book"] == book and start <= tuple(s["range"][:2]) and tuple(s["range"][2:]) <= end]
        assert inside and tuple(inside[0]["range"][:2]) == start and tuple(inside[-1]["range"][2:]) == end, (it["date"], it["title"])
        key = "+".join(slug(s["en"]) for s in inside)
        found[key] = {"name": "־".join(s["name"] for s in inside), "book": book}
        refs, reasons = {}, []
        for k in KEYS:
            ref, _, why = ly[k].partition("|")
            parts = []
            for p in re.split("[;,]", ref):
                p = p.strip()
                if not re.match(r"[A-Z]", p):  # "Numbers 7:1-3, 7:4-6"
                    p = parts[-1][0] + " " + p
                parts.append((p.rsplit(" ", 1)[0], p))
            refs[k] = [[b, *r] for b, r in (span(p) for _, p in parts)]
            if why:
                why = why.strip()
                name = next((h for e, h in REASONS.items() if e in why), None)
                assert name, why
                if name not in reasons:
                    reasons.append(name)
            else:
                normal.setdefault(key, {}).setdefault(k, Counter())[json.dumps(refs[k])] += 1
        weeks.append((it["date"], key, refs, reasons))
    hy = year + 3761
    g = get(f"st-{year}.json", f"https://www.hebcal.com/converter?cfg=json&h2g=1&hy={hy}&hm=Tishrei&hd=22")
    weeks.append((f"{g['gy']}-{g['gm']:02d}-{g['gd']:02d}", "vzot-haberachah", None, []))

vz = singles[-1]
found["vzot-haberachah"] = {"name": vz["name"], "book": vz["book"]}
for s in singles:
    assert slug(s["en"]) in found, s["en"]


def default(key, k):
    c = normal.get(key, {}).get(k)
    if not c:
        # קריאה שאין לה אף שבת רגילה: כמו בפרשה האחרונה של הזוג, או בזוג שמכיל אותה
        other = key.split("+")[-1] if "+" in key else next(x for x in normal if key in x.split("+") and k in normal[x])
        print("default", k, "of", key, "taken from", other)
        c = normal[other][k]
    return json.loads(c.most_common(1)[0][0])


for key, r in found.items():
    s = next((s for s in singles if slug(s["en"]) == key), None)
    if s:
        r["aliyot"] = s["aliyot"]  # בפרשה יחידה החלוקה של Sefaria
    else:
        r["aliyot"] = [default(key, str(k))[0][1:] for k in range(1, 8)]
    # בשמחת תורה אין מפטיר מהפרשה עצמה
    r["maftir"] = [] if key == "vzot-haberachah" else default(key, "maftir")

order = {slug(s["en"]): i for i, s in enumerate(singles)}
parashot = [{"id": k, **found[k]} for k in sorted(found, key=lambda k: (order[k.split("+")[0]], "+" in k))]
by_id = {p["id"]: p for p in parashot}

lines, seen = [], set()
for date, key, refs, reasons in sorted(weeks, key=lambda w: w[0]):
    if date in seen:
        continue
    seen.add(date)
    over = {}
    if refs:
        r = by_id[key]
        for i, k in enumerate(KEYS):
            base = r["maftir"] if k == "maftir" else [[r["book"], *r["aliyot"][i]]]
            if refs[k] != base:
                over[str(i)] = refs[k]
    extra = json.dumps({"why": " ו".join(reasons), "over": over}, ensure_ascii=False, separators=(",", ":")) if over or reasons else ""
    lines.append(f"{date}\t{key}\t{extra}\n")

dest = ROOT / "Resources"
dest.mkdir(exist_ok=True)
for name, obj in (("torah.json", torah), ("parashot.json", parashot)):
    (dest / name).write_text(json.dumps(obj, ensure_ascii=False, separators=(",", ":")), encoding="utf-8", newline="\n")
(dest / "weeks.tsv").write_text("".join(lines), encoding="utf-8", newline="\n")
print(len(parashot), "readings,", len(lines), "weeks", lines[0][:10], "-", lines[-1][:10])
