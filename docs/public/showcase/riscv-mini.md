---
title: "From Chisel to Ruby with riscv-mini"
tags:
  - showcase
  - import
  - riscv
---

[Berkeley's riscv-mini](https://github.com/ucb-bar/riscv-mini/tree/3eda724c437c73f3192fcbaaf76ae93b5eb870b0) is a three-stage RV32I core. Follow an instruction through the [Ruby datapath](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/area/datapath.rb) or start with its register file. The example imports the CPU at its instruction and data cache interfaces. The harness supplies the two memories.

## Change a register on a clock edge

The [register file](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/area/reg_file.rb) has two read addresses and one write port. Set the first read address to register 5 and leave the second on register 0. Save the following program as `read_register.rb` and run `bundle exec ruby read_register.rb` in the [workspace](../installation/dev-environment.md). The Ruby interpreter runs the checked-in component directly.

<!-- test:compiled -->
```ruby
require 'circt/dsl'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/riscv_mini/hardware/area/reg_file')

bank = RegFile.new
bank.set_input(:io_raddr1, 5)
bank.set_input(:io_raddr2, 0)
bank.set_input(:io_wen, 1)
[[5, 42, 42], [0, 17, 42]].each do |address, value, expected_x5|
  bank.set_input(:io_waddr, address)
  bank.set_input(:io_wdata, value)
  [0, 1].each do |level|
    bank.set_input(:clock, level)
    bank.propagate
  end
  pair = [:io_rdata1, :io_rdata2].map { |port| bank.get_output(port) }
  raise 'unexpected register contents' unless pair == [expected_x5, 0]
  p pair
end
```

The first rising edge stores 42. The second attempts to write 17 to register zero. Find `regs_MPORT_en` in the Ruby file. A reduction OR on the write address disables writes to zero. A mux on each read path guarantees that a read from zero returns zero. Each row specifies the write address, write data and expected value in register 5. Change the second row to `[5, 17, 17]` and rerun the example. The second read now returns `[17, 0]`.

## Trace the configuration back to Chisel

The [elaborator](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/Emit.scala) constructs each configuration separately. CIRCT resolves the CHIRRTL memory ports, bit widths and resets. The [FIRRTL importer](../reference/import.md#firrtl-and-chirrtl) uses that typed hierarchy to produce eight Ruby classes per configuration. The [manifest](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/manifest.json) associates the fixed configurations with their upstream Scala locations, uninitialized state and FIRRTL digests.

| Configuration | Constructor | Compare the ALUs |
| --- | --- | --- |
| Area optimized | `MiniConfig().core` | [Shared logic](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/area/alu_area.rb) |
| Simple | `CoreConfig(xlen = 32)` | [Separate operations](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/simple/alu_simple.rb) |

Each tree is editable at its selected widths. A new generator configuration requires a new elaboration.

## Run the upstream programs

Install the pinned CIRCT tools, JDK 17, Coursier (`cs`), Verilator, a C++ compiler and the native simulators. The [project instructions](https://github.com/circtio/circt-workspace/tree/main/examples/riscv_mini) explain how to run one backend or regenerate to a temporary directory.

```sh
git submodule update --init examples/riscv_mini/reference
bundle exec examples/riscv_mini/bin/riscv-mini verify --suite isa --backend all
```

The command first compares regenerated files with the checkout. The reference simulator runs SystemVerilog emitted independently by Chisel. Five candidates compile the checked-in Ruby through fresh FIRRTL. A sixth runs that Ruby directly in a separate process with compiler tools off its search path. Select `--backend ruby` to check this interpreter alone. The checks follow each program from reset release to its host completion write. They compare instruction fetches, valid data requests, selected write bytes, aborts and the reported result on every cycle. Empty and invalid bus slots carry no meaningful data.
