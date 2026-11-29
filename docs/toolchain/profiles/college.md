# College

[Toolchain](../README.md) › [Profiles](../README.md#profiles) › College

The college [role](../../glossary.md) carries the tools for Computer Engineering coursework: circuits, digital design, maths, reports and microcontrollers.
Where a course names closed software, a free substitute comes first and a waiver per tool and term comes last.

| | |
|---|---|
| Code | `packages/roles/college.txt`, `system/printing-setup.sh` |
| Runs on | cabin and lantern |
| Needs | KiCad, Octave, Typst, TeX Live, CUPS |
| Decided in | the course-mandated waiver class of [decision 0013](../../../decisions/0013-software-rules-and-waivers.md) ([D6](../../../decisions/log.md#d6)); cabin-win denied WCH's own USB-serial driver ([D142](../../../decisions/log.md#d142)), and on Arch the kernel's driver serves those chips |

| Course work | Tools |
|---|---|
| Circuits, PCBs | KiCad with its libraries, ngspice (KiCad's simulator) |
| Digital design | Verilator, Icarus Verilog, GTKWave, Yosys, prjtrellis with openFPGALoader for the Lattice ECP5 |
| Maths, labs | Octave (MATLAB-compatible), uv for SciPy, NumPy and SymPy notebooks, gnuplot |
| Reports, notes | Typst by default, TeX Live with biber for IEEE and professors' templates, draw.io, Xournal++ for handwriting and PDF notes, Anki; Zotero for citations, once it is vendored |
| Microcontrollers | arduino-cli, PlatformIO, avr-gcc, avr-libc, avrdude; OpenOCD and the logic analyzer are the re-lab role's |

A board whose USB serial chip is a CH340 or CH341 is served by the kernel's own `ch341` driver.

Later, vendored into `[dram]`: Zotero, Logisim-evolution (accepted on Arch) and nextpnr.
Qucs-S is not used: its donations go through Boosty.

## Printing

CUPS answers through its socket: `system/printing-setup.sh`, a `dram apply` hook, enables `cups.socket`.
Add the printer in system-config-printer or at `http://localhost:631`.
A network printer that speaks IPP Everywhere needs no driver.
A network multifunction scans driverless through `sane-airscan`, which waits for an Origin ruling and is not installed (2026-10-13).

## When a course requires closed software

For MATLAB, Multisim, LTspice, Quartus, Vivado, LabVIEW or Altium, in this order:

1. the FOSS substitute above, if the course accepts its files
2. the school's VDI or lab machines
3. a waiver on Linux per tool and per term, ending with the term

Ask each professor early which file formats are graded.
