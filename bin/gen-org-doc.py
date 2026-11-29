#!/usr/bin/env python3
"""usage: gen-org-doc.py [--check]

Writes decisions/README.md, the index of the decisions, from the title and status line
of each decisions/NNNN-*.md and from the sections of decisions/log.md: every record,
then the open and the held decisions of the log. Each record and each log decision
names its topic, and the topic must be one of TOPICS below: a folder of docs/, or a
topic that left the repo and keeps its decisions. Deterministic: running it twice
produces no diff. Needs only python3; runs on the Mac. bin/check.sh §23 runs it with
--check.

A record's head is `# NNNN: <decision>`, then one line:
`[<Topic>](<page>) · <status> <YYYY-MM-DD>[ · <relation>]...`; a status is proposed,
accepted, superseded by NNNN or D<n> (a record or a log decision), or withdrawn.
A log section is `### D<n>`, the decision, then a status line that starts with
Decided, Open since, Held since or Superseded by, then ` · <Topic>`.

  --check       write nothing; exit 1 (with a diff) when a page is stale
  -h, --help    this text

exit: 0 ok · 1 --check found a difference, or a record or log section is malformed · 2 bad usage
see: decisions/log.md, docs/README.md
"""
import difflib
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DECISIONS = os.path.join(ROOT, "decisions")
LOG = os.path.join(DECISIONS, "log.md")
INDEX = os.path.join(DECISIONS, "README.md")
STATUS_WORDS = ("Decided", "Open since", "Held since", "Superseded by", "Withdrawn")
# The topic a decision names, and the folder of docs/ that explains it. A topic that left
# the repo maps to None: its decisions keep the name.
TOPICS = {
    "Platforms": "docs/platforms",
    "Platforms › Arch Linux": "docs/platforms/arch",
    "Platforms › macOS": "docs/platforms/macos",
    "Platforms › Windows": None,  # left on 2026-11-28 (decisions/log.md#d222)
    "Platforms › WSL clone": None,  # left with Windows (decisions/log.md#d224)
    "Platforms › Bench OSes": None,  # dropped on 2026-11-28 (decisions/log.md#d231)
    "Design": "docs/design",
    "Design › Themes": "docs/design/themes",
    "Design › Typography": "docs/design/typography",
    "Design › Iconography": "docs/design/iconography",
    "Design › Shell & bars": "docs/design/shell-and-bars",
    "Toolchain": "docs/toolchain",
    "Toolchain › Development": "docs/toolchain/development",
    "Toolchain › Packaging": "docs/toolchain/packaging",
    "Toolchain › Profiles": "docs/toolchain/profiles",
    "Security": "docs/security",
    "Security › Identity": "docs/security/identity",
    "Security › Boot trust": "docs/security/boot-trust",
    "Security › Network": "docs/security/network",
    "Security › Software supply": "docs/security/software-supply",
    "Operations": "docs/operations",
    "Operations › dram CLI": "docs/operations/dram",
    "Operations › Releases & pushes": "docs/operations/releases",
    "Operations › Backups": "docs/operations/backups",
    "Operations › Quality": "docs/operations/quality",
    "Office of Records": "docs/records",
}


class Malformed(Exception):
    pass


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def topics():
    """The topics a decision may name; a topic whose folder of docs/ is gone is malformed."""
    for t, folder in TOPICS.items():
        if folder is not None and not os.path.isdir(os.path.join(ROOT, folder)):
            raise Malformed("bin/gen-org-doc.py: topic %r names %s/, which does not exist" % (t, folder))
    return set(TOPICS)


# --------------------------------------------------------------------------- the records
HEAD = re.compile(r"^# (\d{4}): (.+)$")
OWNER = re.compile(r"^\[([^\]]+)\]\(([^)]+)\)((?: · [^·]+)+)$")
STATUS = re.compile(r"^(proposed|accepted|superseded by (?:\d{4}|D\d+)|withdrawn) (\d{4}-\d{2}-\d{2})$")


def records(known):
    out = []
    for name in sorted(os.listdir(DECISIONS)):
        if not re.match(r"^\d{4}-.+\.md$", name):
            continue
        lines = [l.rstrip() for l in read(os.path.join(DECISIONS, name)).split("\n")]
        m = HEAD.match(lines[0]) if lines else None
        if not m or m.group(1) != name[:4]:
            raise Malformed("decisions/%s: line 1 is not '# %s: <decision>'" % (name, name[:4]))
        body = [l for l in lines[1:] if l.strip()]
        o = OWNER.match(body[0]) if body else None
        if not o:
            raise Malformed("decisions/%s: the line under the title is not "
                            "'[<Topic>](<page>) · <status> <date>'" % name)
        owner = o.group(1)
        if owner not in known:
            raise Malformed("decisions/%s: topic %r is not one of TOPICS in bin/gen-org-doc.py" % (name, owner))
        parts = [p.strip() for p in o.group(3).split(" · ") if p.strip()]
        s = STATUS.match(parts[0])
        if not s:
            raise Malformed("decisions/%s: status %r is not proposed, accepted, superseded by NNNN or "
                            "D<n>, or withdrawn, then a date" % (name, parts[0]))
        out.append({"no": name[:4], "file": name, "title": m.group(2), "owner": owner,
                    "status": parts[0], "relations": parts[1:]})
    return out


# --------------------------------------------------------------------------- the log
def log_sections(known):
    text = read(LOG)
    out, cur = [], None
    for line in text.split("\n"):
        m = re.match(r"^### D(\d+)\s*$", line)
        if m:
            cur = {"n": int(m.group(1)), "paras": [[]]}
            out.append(cur)
            continue
        if line.startswith("#"):
            cur = None
            continue
        if cur is None:
            continue
        if line.strip():
            cur["paras"][-1].append(line.strip())
        elif cur["paras"][-1]:
            cur["paras"].append([])
    entries = []
    for i, s in enumerate(out):
        paras = [p for p in s["paras"] if p]
        if s["n"] != i + 1:
            raise Malformed("decisions/log.md: D%d follows D%d (the log runs D1, D2, … without gaps)"
                            % (s["n"], out[i - 1]["n"] if i else 0))
        if len(paras) < 2:
            raise Malformed("decisions/log.md: D%d needs the decision and a status line" % s["n"])
        status = " ".join(paras[-1])
        if not status.startswith(STATUS_WORDS):
            raise Malformed("decisions/log.md: D%d: the last paragraph starts with none of %s"
                            % (s["n"], ", ".join(STATUS_WORDS)))
        segs = [x.strip() for x in status.split(" · ")]
        if len(segs) < 2 or segs[1] not in known:
            raise Malformed("decisions/log.md: D%d: topic %r is not one of TOPICS in bin/gen-org-doc.py"
                            % (s["n"], segs[1] if len(segs) > 1 else ""))
        date = re.search(r"\d{4}-\d{2}-\d{2}", segs[0])
        word = next(w for w in STATUS_WORDS if segs[0].startswith(w))
        # the summary moves from log.md to README.md: a link to a section of the log keeps working
        summary = paras[0][0].replace("](#", "](log.md#")
        entries.append({"n": s["n"], "summary": summary, "status": word,
                        "since": date.group(0) if date else "", "owner": segs[1]})
    return entries


def index_page(recs, entries):
    o = []
    o.append("<!-- GENERATED by bin/gen-org-doc.py from the records in decisions/ and decisions/log.md; "
             "edit those, not this page (bin/check.sh §23 fails when it is stale). -->")
    o.append("# Decisions")
    o.append("")
    o.append("[Docs](../docs/README.md) › Decisions")
    o.append("")
    o.append("Why the repo is the way it is: each choice I made, with the reason for it.")
    o.append("Read it when a page or a line of code makes you ask why; each topic's index in "
             "[the docs](../docs/README.md) also lists the decisions behind it.")
    o.append("")
    o.append("The choices come in two forms.")
    o.append("A [decision record](../docs/glossary.md#adr) explains one larger choice: its "
             "context, the alternatives, the consequences, and the check that fails when it "
             "stops holding.")
    o.append("The [decision log](log.md) holds every numbered [decision](../docs/glossary.md#decision), "
             "one or two sentences each, with its status and the record or code that carries it.")
    o.append("A number of either kind is never reused, and a superseded decision stays, "
             "linked to its successor.")
    o.append("")
    o.append("## Records")
    o.append("")
    o.append("| No. | Decision | Status | Topic |")
    o.append("|---|---|---|---|")
    for r in recs:
        status = r["status"] + "".join(" · " + x for x in r["relations"])
        o.append("| [%s](%s) | %s | %s | %s |" % (r["no"], r["file"], r["title"], status, r["owner"]))
    o.append("")
    for word, head, lead in (
            ("Open since", "Open decisions", "Decisions that wait on me, oldest first."),
            ("Held since", "Held decisions", "Decided, and waiting on a named condition before anything is built.")):
        rows = [e for e in entries if e["status"] == word]
        if not rows:
            continue
        o.append("## %s" % head)
        o.append("")
        o.append(lead)
        o.append("")
        o.append("| Decision | Since | Topic |")
        o.append("|---|---|---|")
        for e in sorted(rows, key=lambda e: (e["since"], e["n"])):
            o.append("| [D%d](log.md#d%d): %s | %s | %s |" % (e["n"], e["n"], e["summary"], e["since"], e["owner"]))
        o.append("")
    return "\n".join(o)


# --------------------------------------------------------------------------- main
def main(argv):
    check = False
    for a in argv:
        if a in ("-h", "--help"):
            print(__doc__.strip("\n"))
            return 0
        if a == "--check":
            check = True
        else:
            print("gen-org-doc.py: unknown argument: %s" % a, file=sys.stderr)
            print(__doc__.split("\n", 1)[0], file=sys.stderr)
            return 2
    try:
        known = topics()
        pages = {INDEX: index_page(records(known), log_sections(known))}
    except (Malformed, OSError) as e:
        print("gen-org-doc.py: %s" % e, file=sys.stderr)
        return 1
    stale = 0
    for path, new in pages.items():
        old = read(path) if os.path.exists(path) else ""
        if old == new:
            continue
        name = os.path.relpath(path, ROOT)
        if check:
            stale += 1
            diff = difflib.unified_diff(old.split("\n"), new.split("\n"), name, name + " (generated)", lineterm="", n=1)
            print("\n".join(list(diff)[:40]))
        else:
            with open(path, "w", encoding="utf-8") as f:
                f.write(new)
            print("wrote %s" % name)
    return 1 if stale else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
