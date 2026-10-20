# Folder README

[Office of Records](../README.md) › [Templates](README.md) › Folder README

A folder README says what a folder of this repo holds when the folder is not a part someone would copy alone: a set of host files, the Mac's scripts, a test's fixtures.
It has no fact box, so `bin/gen-catalogue.py` leaves it out of [the catalogue](../../catalogue.md).
A folder that is a part someone could copy alone takes a [module README](module.md) instead.

The table under Contents has a header row with words in it.
`bin/gen-catalogue.py` reads a table that starts `| | |` as a fact box, and a fact box without the three module rows is an error.
Before adding a README to a folder, check the list under [Where a README cannot go](module.md#where-a-readme-cannot-go).

````markdown
# <folder name>

[<Directorate>](…) › [<Division>](…) › <Branch>

<What the folder holds, in one sentence under 120 characters.
Who reads it, and the rule its files follow, in one or two more.>

## Contents

| File | What it holds |
|---|---|

## How it is wired here

<Which script or module reads the folder, and how: by name, by a glob such as `*.nix`, or whole.
What a new file here does, and what else must change with it.>
````

A folder that `docs/map.tsv` covers with a directory row needs no row of its own for its README.
A folder with no directory row (`bin/`, for example) gets a row for its README, or §22 reports the README as unmapped.
