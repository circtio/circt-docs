---
title: "SPARC64 and shared memory"
tags:
  - showcase
  - import
  - sparc64
---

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

## Import W1

Prepare the reference tree and [compiler](../installation/dev-environment.md). The staging logic uses the mixed import path. For the guest checks, install Arcilator, a C++ compiler, `llc`, SPARCV9-capable `llvm-mc`, `ld.lld` and `llvm-objcopy`. Build native engines before comparing native execution. Use a fresh output directory because the importer cleans its destination by default.

```sh
git submodule update --init --recursive -- examples/sparc64/reference
bundle exec circt examples sparc64 import --out build/w1 --keep-workspace
bundle exec rspec spec/examples/sparc64/runners/multicore_spec.rb
INCLUDE_SLOW_TESTS=1 bundle exec rspec spec/examples/sparc64/integration/multicore_spec.rb
```

The [system importer](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-sparc64/lib/circt/examples/sparc64/utilities/import/system_importer.rb) starts from `Top/W1.v`. Override `--reference-root`, `--top-file` and `--top` together when supplying a different tree. Strict mode is enabled by default. The runner specs exercise their own staging and build paths.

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
