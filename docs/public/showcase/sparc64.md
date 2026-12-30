---
title: "SPARC64: two cores sharing memory"
tags:
  - showcase
  - import
  - sparc64
---

This computer has two processor cores that use the same memory. The cores come from [OpenSPARC T1](https://www.oracle.com/servers/technologies/opensparc-t1-page.html), a design that Sun published in Verilog, and have been [imported into Ruby](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/os2wb/s1_top.rb). This guide shows them drawing a picture together, then explains how to inspect, change and test the hardware.

Sun's complete chip has eight cores. It is a [separate example](./open-sparc-t1.md).

## Watch two cores draw one picture

[Run the Sierpiński triangle](https://circt.io/simulator/?runner=sparc64&demo=triangle). Core 0 draws the even rows in cyan, and core 1 draws the odd rows in purple. The activity strip shows which parts of memory have just changed. Choose **Run** after it finishes to play it again.

The picture starts with one lit cell. In each new row, a cell lights up if exactly one of its two diagonal neighbors in the row above is lit. This pattern is known as **Rule 90**. It has a useful property: a core can calculate the row *two* steps ahead directly. That lets each core work on its own rows without waiting for the other.

The picture is 4 KiB of shared memory, with one bit for each pixel. After finishing a row, a core updates a counter, and the display reads that counter so that it never shows a half-finished row.

<a id="check-the-workload-before-building-the-machine"></a>

## Calculate the expected picture

To know whether the hardware drew the right picture, you need the answer from somewhere else. This Ruby program calculates the triangle one row at a time and counts the lit cells. In the [workspace](../installation/dev-environment.md), save it as `workload.rb` and run `bundle exec ruby workload.rb`.

<!-- test:compiled -->
```ruby
require 'circt/examples/sparc64'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/sparc64/utilities/integration/programs')

board = CIRCT::Examples::SPARC64
program = board::Integration::Programs.fetch(:dual_core_triangle)
raise 'wrong core count' unless program.cores == 2
raise 'unexpected row count' unless program.expected_value == 128
lit = [0, 0]
row = 1 << 128
program.expected_value.times do |y|
  lit[y % 2] += row.to_s(2).count('1')
  row = (row << 1) ^ (row >> 1)
end
raise 'unexpected triangle' unless lit == [729, 1458]
puts "core 0 draws #{lit[0]} cells, core 1 draws #{lit[1]}, total #{lit.sum}"
```

```text
core 0 draws 729 cells, core 1 draws 1458, total 2187
```

The cores themselves run an [assembly program](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/firmware/dual_core_triangle.s).

<a id="inspect-the-hardware"></a>

## Look inside the hardware

There are two versions, made from the same files. A change to a processor file affects both.

| Version | What it contains | Ruby classes |
| --- | --- | --- |
| [`s1_top`](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/os2wb/s1_top.rb) | Two cores, a floating-point unit and a bridge to the memory bus. The picture runs on this one. | 490 |
| [`W1`](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/Top/w1.rb) | The same, with the interconnect of the W1 board | 493 |

The bus is a standard one called Wishbone. The real board's memory controller and other devices aren't included, so the simulator provides them.

A good first file to read is [this register](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/T1-common/common/dff_s.rb). Its `SIZE` parameter sets the width, and every width uses the same code, so one change affects them all. Some larger modules work only at the size they were imported with. These are marked as fixed.

<a id="compare-program-execution"></a>

## Compare the Ruby version with the original

The tests compile the original Verilog and the Ruby version separately, run the same programs on both and compare every memory transfer. You need the [native engines](../installation/dev-environment.md#build-the-native-simulation-engines), Verilator, Arcilator, a C++ compiler, `llc`, `ld.lld`, `llvm-objcopy` and a version of `llvm-mc` that supports SPARCV9.

```sh
bundle exec rspec spec/examples/sparc64/runners/multicore_spec.rb
INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec \
  spec/examples/sparc64/integration/{triangle,multicore,runtime_parity,w1}_spec.rb
```

| Test | What it checks |
| --- | --- |
| Triangle | All 128 rows of the picture, and every memory transfer |
| Sum of squares | Each core calculates half of a sum and reads the other half from shared memory. Core 0 checks both answers. |
| Other programs | Life, prime numbers and Mandelbrot give the same results on three engines |
| Failure cases | A wrong input must be reported as an error, and the program must not finish if either core is held back |
| [W1 board](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc64/integration/w1_spec.rb) | The two-core programs also work through the board's interconnect |

<a id="interpret-the-mailbox"></a>

## Follow the progress in memory

While they draw, the cores record their progress at fixed addresses in shared memory. If the triangle doesn't finish, these values show how far each core got. The dollar sign marks a hexadecimal address.

| Address | What it holds |
| --- | --- |
| `$1040`–`$105F` | Core 0: its number, rows finished, a running checksum and rows checked |
| `$1060`–`$107F` | The same for core 1 |
| `$1008` | The total number of rows checked, written by core 0 at the end |
| `$1000` | The result: 0 while running, 1 for success, all ones for failure |

Each value is a 64-bit number with its highest byte first. When you read them from a bus recording, a write counts only once memory has acknowledged it. A successful run finishes at clock 94,039, after 22,859 transfers.

The simulator's memory answers with simple, fixed timing, so these numbers don't tell you how fast the program would be with real DDR memory.

<a id="regenerate-the-two-profiles"></a><a id="import-w1"></a>

## Import the hardware again

You only need this if you want to repeat the import from Verilog. It needs the [compiler](../installation/dev-environment.md), GNU `patch` and `diff`, and Slang, which is installed below.

```sh
git submodule update --init examples/sparc64/reference
python3 -m venv .venv
.venv/bin/python -m pip install pyslang==10.0.0
export CIRCT_SLANG_PYTHON="$PWD/.venv/bin/python"
bundle exec ruby packages/circt-workspace/verify_imports.rb s1_top W1
```

The last command imports both versions into a temporary directory and checks that they match the files in the workspace. To keep a copy that you can edit, use `bundle exec circt examples sparc64 import --top W1 --out tmp/w1`. The [project notes](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/README.md) list the changes made to the original source and explain how to choose an engine.

**Reference** · [Importing HDL as Ruby](../reference/import.md) · [Command-line reference](../reference/cli.md)
