#!/usr/bin/env python3
"""Multilingual tables -> app resources.

Localization/Strings.csv holds every sentence the app shows, one row per
sentence: key, context, then one column per language (zh-Hans, en, ja, ...).
Localization/Terms.csv holds the agreed words (Focus = 专注 = 集中 ...). Any
sentence whose English uses a checked term must use that term's translation in
every language.

To add a language, add a column headed with its code (ko, fr, de, zh-Hant, ...)
to both tables and fill it in; empty cells fall back to English. Also add the
code to CFBundleLocalizations in Resources/Info.plist and to L10n.languages.

Placeholders are written {name} and must appear in every language. {app} and
{scheme} are filled in automatically (the app's name in that language, the URL
scheme); any other placeholder becomes a function parameter.

Writes (do not edit by hand):
  Sources/NoBounce/L10n+Strings.swift              typed accessors, English fallback
  Localization/Build/<lang>.lproj/Localizable.strings
  Localization/Build/<lang>.lproj/InfoPlist.strings   (rows keyed CFBundle...)

  python3 scripts/localize.py          regenerate
  python3 scripts/localize.py --check  verify tables, code and generated files
"""
import csv, re, sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
table = root / "Localization/Strings.csv"
terms_table = root / "Localization/Terms.csv"
sources_dir = root / "Sources/NoBounce"
swift_out = sources_dir / "L10n+Strings.swift"
build = root / "Localization/Build"
fallback = "en"
auto = {"app", "scheme"}
placeholder = re.compile(r"\{([A-Za-z][A-Za-z0-9]*)\}")
problems, warnings = [], []


def read(path):
    with path.open(encoding="utf-8-sig", newline="") as f:
        rows = [r for r in csv.reader(f)]
    return rows[0], [r + [""] * (len(rows[0]) - len(r)) for r in rows[1:] if any(c.strip() for c in r)]


header, body = read(table)
if header[:2] != ["key", "context"]:
    sys.exit("Strings.csv must start with the columns key, context")
langs = [h.strip() for h in header[2:]]
if fallback not in langs:
    sys.exit("Strings.csv needs an en column")
for lang in langs:
    if not re.fullmatch(r"[a-z]{2,3}(-[A-Za-z]{2,4})?", lang):
        problems.append(f"column '{lang}' is not a language code such as ja or zh-Hant")

entries, seen = [], set()
for n, r in enumerate(body, start=2):
    key, texts = r[0].strip(), {l: r[2 + i] for i, l in enumerate(langs)}
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*(\.[A-Za-z][A-Za-z0-9]*)*", key):
        problems.append(f"line {n}: key '{key}' should look like section.name")
    if key in seen:
        problems.append(f"line {n}: key '{key}' appears twice")
    seen.add(key)
    if not texts[fallback].strip():
        problems.append(f"line {n} ({key}): English is required as the fallback")
    names = placeholder.findall(texts[fallback])
    for lang, text in texts.items():
        if not text.strip():
            warnings.append(f"{lang}: {key} not translated yet (English shown)")
        elif sorted(placeholder.findall(text)) != sorted(names):
            problems.append(f"line {n} ({key}): {lang} placeholders {placeholder.findall(text)} != en {names}")
    entries.append((key, r[1], texts, [x for x in dict.fromkeys(names) if x not in auto]))

# Terms: every checked term used in an English sentence must be translated the agreed way.
theader, tbody = read(terms_table)
if theader[:3] != ["term", "check", "note"] or [h.strip() for h in theader[3:]] != langs:
    problems.append(f"Terms.csv must have the columns term, check, note, {', '.join(langs)}")
else:
    for t in tbody:
        tr = {l: t[3 + i] for i, l in enumerate(langs)}
        if t[1].strip().lower() != "yes":
            continue
        word = re.compile(r"(?<![A-Za-z])" + re.escape(tr[fallback]) + r"(?![A-Za-z])")
        for key, _, texts, _ in entries:
            if not word.search(texts[fallback]):
                continue
            for lang in langs:
                if texts[lang].strip() and tr[lang] not in texts[lang]:
                    problems.append(f"term '{t[0]}': {key} [{lang}] should contain '{tr[lang]}': {texts[lang]}")


def plist_key(key):
    return key.startswith("CFBundle")


def strings_file(items):
    esc = lambda s: s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    lines = ["/* Generated from Localization/Strings.csv by scripts/localize.py. Do not edit. */", ""]
    for key, ctx, text in items:
        lines += [f"/* {ctx} */", f'"{esc(key)}" = "{esc(text)}";', ""]
    return "\n".join(lines)


def accessor(key):
    parts = key.split(".")
    return parts[0][0].lower() + parts[0][1:] + "".join(p[0].upper() + p[1:] for p in parts[1:])


def swift_file():
    lit = lambda s: '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    app_en = next(t[fallback] for k, _, t, _ in entries if k == "CFBundleDisplayName")
    out = ["// Generated from Localization/Strings.csv by scripts/localize.py. Do not edit.",
           "// Add or change sentences in the table, then run the script.",
           "import Foundation", "",
           "extension L10n {",
           "    /// The app's name in the user's language (CFBundleDisplayName row).",
           "    static var appName: String {",
           "        let found = Bundle.main.localizedString(forKey: \"CFBundleDisplayName\", value: \"\\u{1}\", table: \"InfoPlist\")",
           f"        return found == \"\\u{{1}}\" ? {lit(app_en)} : found",
           "    }", ""]
    for key, ctx, texts, names in entries:
        if plist_key(key):
            continue
        out.append(f"    /// {texts.get('zh-Hans') or texts[fallback]}")
        call = f"text({lit(key)}, {lit(texts[fallback])})"
        if names:
            params = ", ".join(f"{n}: Any" for n in names)
            values = ", ".join(f'("{n}", {n})' for n in names)
            out.append(f"    static func {accessor(key)}({params}) -> String {{ fill({call}, [{values}]) }}")
        else:
            out.append(f"    static var {accessor(key)}: String {{ fill({call}, []) }}")
    out.append("}")
    return "\n".join(out) + "\n"


generated = {swift_out: swift_file()}
for lang in langs:
    texts = [(k, c, t[lang]) for k, c, t, _ in entries if t[lang].strip()]
    generated[build / f"{lang}.lproj/Localizable.strings"] = strings_file([x for x in texts if not plist_key(x[0])])
    generated[build / f"{lang}.lproj/InfoPlist.strings"] = strings_file([x for x in texts if plist_key(x[0])])

# Every sentence the app shows must come from the table: no Chinese or Japanese in code.
cjk = re.compile(r'"(?:[^"\\\n]|\\.)*[\u3040-\u30ff\u3400-\u9fff](?:[^"\\\n]|\\.)*"')
code_files = [p for p in sorted(sources_dir.glob("*.swift")) if p != swift_out]
for path in code_files:
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        code = line.split("//")[0] if "//" in line and not re.search(r'"[^"]*//', line) else line
        if cjk.search(code):
            problems.append(f"{path.relative_to(root)}:{n}: text not in the table: {code.strip()[:80]}")
        if re.search(r"\btr\(", code):
            problems.append(f"{path.relative_to(root)}:{n}: old tr(...) call, use L10n")
sources = "\n".join(p.read_text(encoding="utf-8") for p in code_files)
for key, _, _, _ in entries:
    if not plist_key(key) and not re.search(r"L10n\." + accessor(key) + r"\b", sources):
        warnings.append(f"unused: {key}")

if "--check" in sys.argv:
    stale = [str(p.relative_to(root)) for p, text in generated.items() if not p.exists() or p.read_text(encoding="utf-8") != text]
    extra = [str(p.relative_to(root)) for p in build.glob("*.lproj") if p.name[:-6] not in langs]
    if stale or extra:
        problems.append("generated files out of date, run scripts/localize.py: " + ", ".join(stale + extra))
else:
    for d in build.glob("*.lproj"):
        if d.name[:-6] not in langs:
            for f in d.iterdir():
                f.unlink()
            d.rmdir()
    for path, text in generated.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            path.write_text(text, encoding="utf-8")

for w in warnings:
    print("note:", w)
if problems:
    print("\n".join("FAIL " + p for p in problems))
    sys.exit(1)
print(f"PASS localization: {len(entries)} sentences, {len(tbody)} terms, languages {', '.join(langs)}")
