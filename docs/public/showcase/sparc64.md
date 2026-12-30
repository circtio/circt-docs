---
title: "SPARC64 and shared memory"
tags:
  - showcase
  - import
  - sparc64
---

The W1 FPGA design uses two physical [OpenSPARC T1](https://www.oracle.com/servers/technologies/opensparc-t1-page.html) cores. The [Ruby implementation](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/os2wb/s1_top.rb) pairs them with a shared floating-point unit and a Wishbone bridge. The separate [original T1 project](./open-sparc-t1.md) includes eight cores, the crossbar and a shared L2 cache.

The fast-boot configuration starts thread zero on each core. A bare-metal program gives each core four inputs. It checks that each core can compute a partial sum, read the other core's result and agree on a final answer through shared RAM.

## Check the workload before building the machine

Run this as `bundle exec ruby workload.rb` from the [configured workspace](../installation/dev-environment.md). This reads the actual program description and checks its expected result against ordinary Ruby arithmetic. It requires the workspace fixture files. The expensive hardware run is separate.

<!-- test:compiled -->
```ruby
require 'circt/examples/sparc64'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/sparc64/utilities/integration/programs')

board = CIRCT::Examples::SPARC64
program = board::Integration::Programs.fetch(:dual_core_sum_squares)
partial = [[2, 3, 5, 7], [11, 13, 17, 19]].map do |batch|
  batch.sum { |number| number * number }
end
raise 'wrong core count' unless program.cores == 2
raise 'unexpected result' unless partial.sum == program.expected_value
p [board::Import::SystemImporter::DEFAULT_TOP, partial, partial.sum]
```

The partial sums are 87 and 940. Both reductions should produce **1,027**. Single-worker programs use a lock and park the second worker. The [multicore workload](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/utilities/integration/programs.rb) explicitly enables both cores. Hardware strands 0 and 4 run in the fast-boot configuration. Host simulator thread count is an independent setting.

## Inspect the hardware

The guest runs on [s1_top](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/os2wb/s1_top.rb), a hierarchy of 490 Ruby classes. [W1](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/Top/w1.rb) uses those same files and adds the Wishbone interconnect, for 493 classes. Edit a CPU component once to change both profiles. The W1 profile exposes device interfaces at the bus boundary. FPGA pins, the physical DDR controller and peripheral implementations remain outside that boundary.

Start with [a scan-disabled register](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/raised/s1_top/T1-common/common/dff_s.rb). The `SIZE` parameter sets the port widths. Variants of the same cell inherit its ports and call the same `define_logic` method. Changing the shared body changes every width. Modules with configuration-specific wiring carry a fixed label. Each profile's report records source locations, uninitialized registers and explicit bindings for disabled signals.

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
  spec/examples/sparc64/integration/{multicore,runtime_parity,w1}_spec.rb
```

The tests compare the cycle, address, byte enables and data of each acknowledged Wishbone transfer on Rust, Arcilator and Verilator. Besides the dual-core workload, they run Life, a prime sieve and Mandelbrot. Corrupting an input must produce the guest's error status. Holding either core back must prevent completion.

The [W1 test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc64/integration/w1_spec.rb) also runs the dual-core program through the board interconnect on Arcilator. Only the RAM and boot PROM respond. All seven scenarios must agree with the processor trace, including the cycles in which memory acknowledges each request. Three exercise single-worker benchmarks. The other four check the dual-core result, an incorrect sum and each core held at boot in turn.

## Interpret the mailbox

The fast-boot reset vector reaches DRAM at `$10000`. The guest records big-endian 64-bit words in shared memory. Check acknowledged Wishbone transfers. A write takes effect on acknowledgment.

| Guest address | Meaning |
| --- | --- |
| `$1040`, `$1048`, `$1050` | Core 0 identity, partial sum and reduction |
| `$1060`, `$1068`, `$1070` | Core 1 identity, partial sum and reduction |
| `$1008` | Final result, stored before completion |
| `$1000` | Status. Zero is pending, one is success and all ones is guest failure. |

Require the right identities, both partial sums, peer reads, both reductions and the final status. Also check timeout and unmapped accesses. This run covers two active strands, shared RAM and the Wishbone bridge. Broader claims about operating-system boot or cache coherence need their own workloads. See the [runner notes](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/README.md) for backend selection and the memory protocol.

**Reference** · [Import and regeneration](../reference/import.md) · [Command-line options](../reference/cli.md)
