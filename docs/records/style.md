# Style guide

[Docs](../README.md) › Style guide

How the pages, records, script headers and code comments in this repo are written: a page a stranger can act on, in the way one engineer writes notes for himself and for whoever comes next.
`bin/check.sh` checks the links, the backticked paths and the `see:` lines (§6); the rest is read when a page is.

## Voice and words

- "I" for choices, preferences and history, never "we": one person keeps this repo. Facts about the system take no person: "The bar has no icons."
- Steps are imperative and may say "you". A sentence with "should" in it is a defect.
- A page says what the system does and why; how it got there belongs in the decision log, the commit and the changelog.
- Plain verbs: use, run, build, write, check, keep, add, remove. Not leverage, utilize, ensure, facilitate, robust, seamless, streamline, crucial, battle-tested.
- No adverbs that grade the writing (simply, just, easily, really, very, actually); give the reason instead.
- Name the file, the command, the host, the number and the date. Dates, not "now", "currently" or "soon".
- No tracking numbers from notes. Decision numbers stay, cited as `D65` in code and commit subjects and as a link in a page; the test tiers T0 to T4 stay.
- An absolute ("every", "never", "always") needs the check that enforces it; otherwise write "each", or the count.
- "for example" and "that is", not e.g. and i.e. American spelling. One name per thing: the command is `dram`, the design Letterpress, the package repo `[dram]`.

## Sentences and layout

- Lead with the point, one idea per sentence, and split a sentence over 40 words. No openers that announce the page, no closers that restate it, no rhetorical questions.
- At most one semicolon per paragraph and one parenthesis per sentence. Arrows only in tables and diagrams.
- Bold only for "Never" or "Do not" at the start of a rule, and for a term where it is defined. No all-caps emphasis, emoji, badges or callout boxes: a warning is a sentence that starts with "Never" or "Do not" and says what happened the last time.
- Headings in sentence case, at most six words, with no dash and no question mark.
- Numbered lists for steps, bullets for parallel facts, a table for a lookup of three or more rows.
- One sentence per line, so a diff shows the sentence that changed.
- A page the reader reads gets a relative link, a file the reader opens or runs gets backticks, and link text is the page's title, never "here".

## Pages

- Under the title, one line of links up to the page's topic: `[Security](../README.md) › [Boot trust](../README.md#boot-trust) › Secure Boot`. No YAML front matter.
- A module README opens with the fact box, three rows labeled Needs, Copy alone and License ([the module template](templates/module.md)).
- A decision record's title states the decision after its number, and the line under it holds its topic, its status and the date: `[Security › Software supply](…) · accepted 2026-10-10`. `bin/gen-org-doc.py` reads both into [the index](../../decisions/README.md).
- One fact lives on one page, and the others link to it. A page changes in the same commit as the code it describes.
- A page keeps no Status section or list of open items: what is not done yet goes to [Open items](../open.md), with its date and what closes it.

## Commands and comments

- Fenced blocks name their language, commands show real output in `# prints:` comments or a following block, placeholders go in `<angle brackets>`, and `--dry-run` comes first.
- Comments explain why, in the same plain register as the pages. A generated file says so on its first line and names its generator.
- A script's header is its `--help`: `usage:` on line 2, the text to the first blank line, then `see:` naming the page that documents it. `bin/check.sh` §13 and §6 check both.

## Habits to keep

- The incident behind a rule, with its date: "crashed boot twice, forced ISO recovery".
- What was tried and dropped, and why, and the limits stated plainly under "Limits".
- Sections as long as their content: one sentence is a fine section.
- An opinion with its reason, once, and my own jokes, once: the drink-named themes, "dram: a measure of whiskey".
