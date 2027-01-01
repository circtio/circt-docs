---
title: "OpenSPARC T2, IBM A2O and SonicBOOM"
tags:
  - reference
  - import
  - simulation
---

Start with a small hardware block, edit it in Ruby and check the effect
inside a running processor. Each example also includes the complete
configured processor as a separate tree of Ruby classes. The three
programs compute a sum, read it back and add one. They expose different
parts of the implementation along the way.

## Compare programs in the browser

Open a link to run a short experiment on the full Verilated design.
Change the selection in **System** to restart the hardware. Each completed
choice keeps its clock count until you leave the board. **Assembly** opens
the guest code and **Model source** downloads the corresponding design,
board, inputs and rebuild instructions.

| Demo | What changes | Observations with the supplied board |
| --- | --- | --- |
| [T2 strand selection](https://circt.io/simulator/?runner=sparc_t2&demo=strands) | Each enabled strand draws a row and inverts it. | Strands 0 + 1 give 0 dual picks. Strands 0 + 4 give 6. All eight give 97 and complete in 525 clocks. |
| [A2O multiply chains](https://circt.io/simulator/?runner=a2o&demo=chains) | Run the multiplies on one accumulator or four. | The last group spans 15 clocks with one chain and 3 with four. Both programs take 1,190 clocks including boot, looping and memory traffic. |
| [BOOM branch prediction](https://circt.io/simulator/?runner=boom&demo=pixels) | Reorder 16 lit and 16 dark pixels. | Alternating, grouped and mixed inputs give 12, 19 and 26 recoveries in 461, 509 and 583 clocks. Each stores 16 and then 17. |

The browser workloads are different from the native summation tests below.
Compare clock counts within one board. These clock counts measure the
simulated hardware. They do not measure elapsed time on your computer.
See also the [T1 barrier](../showcase/open-sparc-t1.md) and the
[NVDLA digit recognizer](../showcase/nvdla.md).

## Run the Ruby demos

From a [development workspace](../installation/dev-environment.md) with
the Ruby bundle installed, try any of these commands. The demos run the
checked-in hardware in the Ruby interpreter without the upstream sources.

```sh
bundle exec circt examples sparc-t2 demo
bundle exec circt examples a2o demo
bundle exec circt examples boom demo
```

## OpenSPARC T2

The [T2 project](https://github.com/circtio/circt-workspace/tree/main/examples/sparc_t2)
uses the OpenSPARC 1.3 FPGA design. One core has eight hardware strands,
divided into groups 0–3 and 4–7. Each group can select a strand in the
same cycle. The demo drives the two selectors with all strands ready.
Each one-hot selection moves that strand to the back of its group's queue.
The `check` command compares late instruction-cache fills against Sun's
RTL. It also checks all three register-file read ports when the write
enable changes after the read clock rises.

The native runs enable strand 0, strands 0 and 4, then all eight strands.
The guest reads its hardware strand ID and uses a different pair of memory
addresses per strand. For the eight-strand run, the sum of 1 through 7 is
28. Strand 3 writes 31 to 0x1018 and then 32 to 0x1058. Look for `PICK`
events with bits set in both halves of the mask and `TRACE` events with
the correct strand tags. This is a single FPGA core. The separate
[T1 example](../showcase/open-sparc-t1.md) exercises an eight-core chip.

## IBM A2O

The [A2O project](https://github.com/circtio/circt-workspace/tree/main/examples/a2o)
uses the single-thread POWER configuration and its LiteX Wishbone bridge.
The demo advances a pair of instruction tags and compares their age.
The 32-slot queue uses bit 6 to identify the next generation. Follow the
transition from 31 to 64, and from 95 back to 0.

The guest initializes a data address translation entry and uses
cache-inhibited loads and stores. The two runs sum 1 through 5 and 1
through 37. Look for `C0` and `C1` events at the same cycle to see both
completion lanes. The longer run should write 703 to 0x1000, read it back,
and write 704 to 0x1040. Both builds make the same store-data token timing
correction in a temporary copy of the bridge to avoid a race on the first
store. The board README describes the two changed assignments.

## SonicBOOM

The [BOOM project](https://github.com/circtio/circt-workspace/tree/main/examples/boom)
uses Chipyard's `SmallBoomV3Config`. The demo creates two branch checkpoints
and recovers from the younger one. Watch which physical register the free
list offers first after recovery.

The RV64 program starts at 0x10000 and reads N from a cold cache line
at 0x80000000. It writes the sum into that line, loads it and reports
both results through ordered mailbox writes. `B` events show branch
resolution and misprediction. `C` events show the reorder buffer head
and the retiring instruction. `A`, `D` and `E` mark TileLink handshakes.
In `fallthrough` the branch is predicted correctly. Compare it with
`short` to see a misprediction and recovery. The `delayed` case increases
response latency from one to five cycles.
The board supplies the 17 synchronous SRAM models missing from the
generated RTL. Its single-client memory manager handles the requests
used by these programs.

## Check a change

Initialize the reference for the board you want. Install the
[pinned compiler](../installation/dev-environment.md#install-the-pinned-compiler)
and Icarus Verilog. Regeneration also needs Python with `pyslang==10.0.0`.
Each reference is a Git submodule. The runners check its revision and
read the committed files into a temporary directory.

```sh
git submodule update --init --depth 1 -- examples/boom/reference
python3 -m venv .venv
.venv/bin/python -m pip install pyslang==10.0.0
export CIRCT_SLANG_PYTHON="$PWD/.venv/bin/python"
work=$(mktemp -d)
bundle exec circt examples boom source
bundle exec circt examples boom verify
bundle exec circt examples boom import --out "$work/rename"
bundle exec circt examples boom check --input "$work/rename"
```

Edit the Ruby in `$work/rename` and run the last command again. The
Icarus test compares the exported unit against the original RTL. To see
the same change inside BOOM, install Verilator 5.048, Make and a C++
compiler, then run the following comparison.

```sh
bundle exec rake deps:verilator
bundle exec circt examples boom compare --input "$work/rename" --out "$work/unit-run" --jobs 2
```

For T2 use `sparc-t2` with `examples/sparc_t2/reference`. For A2O use
`a2o` with `examples/a2o/reference`. Use a new or empty output directory
each time. Only load trusted trees with `--input`, since these are Ruby
programs.

## Work with the complete processor

Pass `--system` to select the processor hierarchy instead of the small
unit. For example, these commands rebuild, export and run the whole tile.

```sh
bundle exec circt examples boom verify --system
bundle exec circt examples boom import --system --out "$work/tile"
bundle exec circt examples boom export --system --input "$work/tile" --out "$work/rtl"
bundle exec circt examples boom compare --system --input "$work/tile" --out "$work/system-run"
```

| Command | Result |
| --- | --- |
| `source` | Validates the pinned reference and extracts its inputs. |
| `demo` | Steps the selected unit with Ruby. This is the default. |
| `import` | Generates editable Ruby in `--out DIR`. The system tree includes a source inventory in `hierarchy.json`. |
| `verify` | Regenerates from the pinned inputs and compares every file with the checked-in tree. |
| `check` | Compares the small unit and its RTL reference with Icarus. |
| `export` | Elaborates the Ruby and writes FIRRTL, HW MLIR and SystemVerilog. |
| `run` | Builds and runs the upstream processor on its test board. |
| `compare` | Checks the guest results and compares every recorded event at the same cycle in both builds. |
| `replay` | Repeats the comparison using trusted executables from `--build DIR`. |

The `raised/` directory holds the small exercise and `system/` holds the
complete configuration. `demo`, `check`, `export` and `compare` accept
`--input DIR`. With `compare --system`, the second processor is built
entirely from the Ruby export. Both runs use the same external harness.
The logs are under `reference/` and `ruby/`. A successful run writes
`summary.json` with the reference revision, tool version, input values,
event counts, trace hashes and the hashes of both binaries.

## Try more program inputs

After a successful comparison, keep the build and write new logs to
another directory. Only replay executables from a trusted source.
The hashes detect accidental changes but cannot authenticate a build.

```sh
bundle exec circt examples boom replay --build "$work/system-run" --out "$work/repeated"
bundle exec circt examples boom replay --build "$work/system-run" --out "$work/extended" --sweep
```

Replay checks the processor, source revision, harness and both binary
hashes. The default inputs must also reproduce the saved event counts,
cycle numbers and trace hashes. The extended runs include those defaults.

| Board | Inputs with `--sweep` | Runs |
| --- | --- | ---: |
| T2 | Seven loop lengths with 18 strand masks, including each strand alone | 126 |
| A2O | All loop lengths from 1 through 63 | 63 |
| BOOM | 18 loop lengths at eight memory latencies from 1 to 32 cycles | 144 |

The `--build` directory determines which binaries run. To test hardware
edits, start a new `compare` build first.

These are bounded two-state functional tests. The board READMEs document
the memory, clock, scan and source adaptations for each configuration.
Matching event streams cover the tested programs and observations only.
