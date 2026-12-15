#!/usr/bin/env python3
"""Updates locale/<code>.po for every language from the game's texts.

Adapted from Hibi Town's tools/localization/update_po.py. Keys are the
English texts themselves (no separate key names). It finds every
player-facing English text, keeps every existing translation, adds new
texts with an EMPTY translation (tests/unit/test_language.gd fails until
they are filled in) and drops texts that are gone.

Where texts are found (explicit, so nothing is guessed):
  - GDScript: the first string of tr("..."), GameLanguage.t("..."),
    UiStyle.label("..."), UiStyle.title("...") and UiStyle.button("...");
    every "..." string on a line that ends with the comment `# i18n`
    (for constants such as period names). &"..." (StringName ids) never count.
  - Data (.tres under data/): the fields display_name, description, title, text, book_hint.

Usage (from the project root):
  python3 tools/localization/update_po.py           # rewrite the .po files
  python3 tools/localization/update_po.py --check   # exit 1 if any .po is out of date
Then fill the empty msgstr entries and run the tests (tools/run_tests.sh).
"""
import glob
import os
import re
import sys

LOCALES = {
    "ja": "Japanese", "zh_CN": "Chinese (Simplified)", "ko": "Korean", "fr": "French", "de": "German",
    "es": "Spanish", "it": "Italian", "ru": "Russian", "vi": "Vietnamese",
}
STRING = r'"((?:[^"\\\n]|\\.)*)"'
CALL = re.compile(r'(?:\btr|GameLanguage\.t|GoalGuide\._t|UiStyle\.(?:label|title|button))\(\s*' + STRING)
LITERAL = re.compile(r'(?<![&^\w])' + STRING)
MARKER = re.compile(r'#\s*i18n\s*$')
# Never translated (the game's name; shown as it is in every language).
SKIP = {"HIBI Market"}
TRES_FIELD = re.compile(r'^(display_name|description|title|text|book_hint|animal_name|bigger_name)\s*=\s*' + STRING + r'\s*$')


def unescape(s):
    return s.encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8") if "\\" in s else s


def escape(s):
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


def collect():
    texts = set()
    for path in sorted(glob.glob("src/**/*.gd", recursive=True)):
        for line in open(path, encoding="utf-8"):
            code = line.split("##", 1)[0] if line.lstrip().startswith("##") else line
            if code.lstrip().startswith("#"):
                continue
            for m in CALL.finditer(code):
                if m.group(1):
                    texts.add(unescape(m.group(1)))
            if MARKER.search(line):
                for m in LITERAL.finditer(line[:MARKER.search(line).start()]):
                    if m.group(1):
                        texts.add(unescape(m.group(1)))
    for path in sorted(glob.glob("data/**/*.tres", recursive=True)):
        for line in open(path, encoding="utf-8"):
            m = TRES_FIELD.match(line.strip())
            if m and m.group(2):
                texts.add(unescape(m.group(2)))
    # the story's lines ("speaker|text" in data/story/*.tres: the text part)
    for path in sorted(glob.glob("data/story/*.tres") + glob.glob("data/friends/*.tres")):
        for line in open(path, encoding="utf-8"):
            if line.startswith(("intro = ", "outro = ", "lines = ")):
                for m in re.finditer(STRING, line):
                    text = unescape(m.group(1)).split("|", 1)[-1]
                    if text and text != "...":
                        texts.add(text)
    # the weather rules' tips (polish-02 #39: data/weather_rules/*.tres, an array of lines)
    for path in sorted(glob.glob("data/weather_rules/*.tres")):
        for line in open(path, encoding="utf-8"):
            if line.startswith("tips = "):
                for m in re.finditer(STRING, line):
                    if m.group(1):
                        texts.add(unescape(m.group(1)))
    # the shop catalogue's names (one array of dictionaries in data/catalog/catalog.tres)
    for path in sorted(glob.glob("data/catalog/*.tres")):
        for m in re.finditer(r'"name": ' + STRING, open(path, encoding="utf-8").read()):
            if m.group(1):
                texts.add(unescape(m.group(1)))
    return sorted(texts - SKIP)


def read_po(path):
    """msgid -> msgstr for one .po file (header excluded)."""
    entries = {}
    if not os.path.exists(path):
        return entries
    msgid = msgstr = None
    field = None
    for raw in open(path, encoding="utf-8"):
        line = raw.strip()
        if line.startswith("msgid "):
            if msgid is not None:
                entries[msgid] = msgstr
            msgid, msgstr, field = unescape(line[7:-1]), "", "id"
        elif line.startswith("msgstr "):
            msgstr, field = unescape(line[8:-1]), "str"
        elif line.startswith('"') and field is not None:
            if field == "id":
                msgid += unescape(line[1:-1])
            else:
                msgstr += unescape(line[1:-1])
    if msgid is not None:
        entries[msgid] = msgstr
    entries.pop("", None)
    return entries


def render_po(code, texts, old):
    out = [
        "# HIBI Market - %s translation. Keys are the English texts." % LOCALES[code],
        "# Generated by tools/localization/update_po.py; fill msgstr, keep msgid.",
        "# Machine translations need a native-speaker review before launch.",
        'msgid ""',
        'msgstr ""',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Language: %s\\n"' % code,
        "",
    ]
    for text in texts:
        out.append('msgid "%s"' % escape(text))
        out.append('msgstr "%s"' % escape(old.get(text, "")))
        out.append("")
    return "\n".join(out)


def main():
    check = "--check" in sys.argv
    texts = collect()
    stale = []
    for code in LOCALES:
        path = os.path.join("locale", code + ".po")
        old = read_po(path)
        new = render_po(code, texts, old)
        current = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if current != new:
            stale.append(path)
            if not check:
                os.makedirs("locale", exist_ok=True)
                with open(path, "w", encoding="utf-8", newline="\n") as f:
                    f.write(new)
        empty = [t for t in texts if not old.get(t)]
        if empty:
            print("%s: %d empty translation(s)" % (path, len(empty)))
    print("%d texts, %d languages" % (len(texts), len(LOCALES)))
    if check and stale:
        print("Out of date (run tools/localization/update_po.py): " + ", ".join(stale))
        return 1
    if not check and stale:
        print("Updated: " + ", ".join(stale))
    return 0


if __name__ == "__main__":
    sys.exit(main())
