---
title: "SPARC64 and shared memory"
tags:
  - showcase
  - import
  - sparc64
---

The W1 FPGA design uses two physical [OpenSPARC T1](https://www.oracle.com/servers/technologies/opensparc-t1-page.html) cores. The [Ruby implementation](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/os2wb/s1_top.rb) pairs them with a shared floating-point unit and a Wishbone bridge. The separate [original T1 project](./open-sparc-t1.md) includes eight cores, the crossbar and a shared L2 cache.

[Run the Sierpiński triangle](https://circt.io/simulator/?runner=sparc64&demo=triangle) to see two physical OpenSPARC cores share a framebuffer. Core 0 draws even rows in cyan. Core 1 draws odd rows in purple. Both use the same 64-bit Wishbone bus. The activity strip shows which part of RAM changed between samples.

The drawing starts with a single lit cell. Each cell in the next row lights up when exactly one of its two diagonal neighbors above is lit. This is **Rule 90**. Apply it twice and the contributions from the center cancel. Each core can therefore jump ahead by two rows with shifts and XOR, working independently until the final check.

The display reads 4 KiB of shared memory at `$2000–$2FFF`. Each bit is one pixel. Four 64-bit stores make a row. A fifth store updates the checksum, then the core publishes its row count. The display uses that count to avoid showing a partially written row. Choose **Run** after completion to replay the guest.

## Check the workload before building the machine

Run this as `bundle exec ruby workload.rb` from the [configured workspace](../installation/dev-environment.md). It checks the declared dimensions and counts the lit cells with a one-row-at-a-time reference. The web simulator runs the [assembly program](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/firmware/dual_core_triangle.s) on both W1 cores.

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
p [board::Import::SystemImporter::DEFAULT_TOP, lit, lit.sum]
```

The completed 256 × 128 triangle contains **2,187 lit cells**. Hardware strands 0 and 4 run in the fast-boot configuration. The number of host simulation threads is a separate setting.

## Inspect the hardware

The guest runs on [s1_top](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/os2wb/s1_top.rb), a hierarchy of 490 Ruby classes. [W1](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/Top/w1.rb) uses those same files and adds the Wishbone interconnect, for 493 classes. Edit a CPU component once to change both profiles. The W1 profile exposes device interfaces at the bus boundary. FPGA pins, the physical DDR controller and peripheral implementations remain outside that boundary.

Start with [a scan-disabled register](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/T1-common/common/dff_s.rb). The `SIZE` parameter sets the port widths. Variants of the same cell inherit its ports and call the same `define_logic` method. Changing the shared body changes every width. Modules with configuration-specific wiring carry a fixed label. Each profile's report records source locations, uninitialized registers and explicit bindings for disabled signals.

<a id="import-w1"></a>

## Regenerate the two profiles

Install the [pinned compiler and host](../installation/dev-environment.md) and GNU `patch` and `diff`. Python and Slang are only required for the Verilog reader. Both profiles use the same pinned RTL and fast-boot settings. The [runner notes](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/README.md) detail the FPGA memory models, disabled scan pins, audited invalid results and write-forwarding patch.

```sh
git submodule update --init examples/sparc64/reference
python3 -m venv .venv
.venv/bin/python -m pip install pyslang==10.0.0
export CIRCT_SLANG_PYTHON="$PWD/.venv/bin/python"
bundle exec ruby packages/circt-workspace/verify_imports.rb s1_top W1
```

The check compares each complete tree in a temporary directory, including its manifest. To keep another editable copy use `bundle exec circt examples sparc64 import --top W1 --out tmp/w1`.

## Compare program execution

Install the native engines, Verilator, Arcilator, a C++ compiler, `llc`, SPARCV9-capable `llvm-mc`, `ld.lld` and `llvm-objcopy`. The following tests start with the checked-in Ruby files. The independent baseline compiles staged RTL directly in Verilator.

```sh
bundle exec rspec spec/examples/sparc64/runners/multicore_spec.rb
INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec \
  spec/examples/sparc64/integration/{triangle,multicore,runtime_parity,w1}_spec.rb
```

The triangle test checks all 128 rows of the framebuffer and compares each acknowledged transfer between the staged RTL and the Ruby export under Verilator. In the separate `dual_core_sum_squares` program, each core squares four inputs, reads its peer’s partial sum from shared RAM and writes the combined result. Core 0 checks both answers before signaling completion.

The arithmetic tests compare the cycle, address, byte enables and data of each acknowledged Wishbone transfer on Rust, Arcilator and Verilator. They also run Life, a prime sieve and Mandelbrot. Corrupting an input must produce the guest's error status. Holding either core back must prevent completion.

The [W1 test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc64/integration/w1_spec.rb) also runs the dual-core program through the board interconnect on Arcilator. Only the RAM and boot PROM respond. All seven scenarios must agree with the processor trace, including the cycles in which memory acknowledges each request. Three exercise single-worker benchmarks. The other four check the dual-core result, an incorrect sum and each core held at boot in turn.

## Interpret the mailbox

The fast-boot reset vector reaches DRAM at `$10000`. The guest records big-endian 64-bit words in shared memory. Check acknowledged Wishbone transfers. A write takes effect on acknowledgment.

| Guest address | Meaning |
| --- | --- |
| `$1040` through `$105F` | Core 0 identity, completed rows, running XOR and verified rows |
| `$1060` through `$107F` | Core 1 identity, completed rows, running XOR and verified rows |
| `$1008` | Total verified rows, written by core 0 after both checks |
| `$1000` | Status. Zero is pending, one is success and all ones is guest failure. |

The triangle completes on clock 94,039 with 22,859 acknowledged transfers. The cores and bridge run as HDL. The C++ runtime supplies shared RAM and runs in WebAssembly in the browser. This workload checks memory transactions and synchronization. It does not model DDR timing. See the [runner notes](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/README.md) for backend selection and the separate native arithmetic checks.

**Reference** · [Import and regeneration](../reference/import.md) · [Command-line options](../reference/cli.md)
