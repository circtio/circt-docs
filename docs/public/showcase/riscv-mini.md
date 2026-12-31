---
title: "riscv-mini: import a Chisel processor"
tags:
  - showcase
  - import
  - riscv
---

[riscv-mini](https://github.com/ucb-bar/riscv-mini/tree/3eda724c437c73f3192fcbaaf76ae93b5eb870b0) is a small RISC-V processor from Berkeley. It was written in Chisel, a hardware language based on Scala. This example imports it into Ruby, where you can read it, change it and check it against the original.

The import covers the processor itself. Its caches aren't included, so the tests connect it directly to two memories, one for instructions and one for data.

<a id="change-a-register-on-a-clock-edge"></a>

## Change a register

The [register file](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/area/reg_file.rb) is a good part to begin with. It has two outputs and one input. This program writes 42 to register 5, then tries to write 17 to register 0. In RISC-V, register 0 always reads as zero, so the second write should have no effect. Save it as `read_register.rb` in the [workspace](../installation/dev-environment.md) and run `bundle exec ruby read_register.rb`.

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
  puts "write #{value} to x#{address}: x5 = #{pair[0]}, x0 = #{pair[1]}"
end
```

```text
write 42 to x5: x5 = 42, x0 = 0
write 17 to x0: x5 = 42, x0 = 0
```

In the Ruby file, look for `regs_MPORT_en`. It turns off writing when the address is zero. The two read paths also return zero for register 0, so the rule is applied twice.

To see a write that does work, change the second row to `[5, 17, 17]` and run the program again. Register 5 now becomes 17.

<a id="trace-the-configuration-back-to-chisel"></a>

## Compare the two versions

Chisel generates hardware from settings, and the project imports two versions of the processor. The most visible difference is in the arithmetic unit.

| Version | Chisel configuration | Arithmetic unit |
| --- | --- | --- |
| Small | `MiniConfig().core` | [Shares logic between operations](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/area/alu_area.rb) |
| Simple | `CoreConfig(xlen = 32)` | [Has separate logic for each operation](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/simple/alu_simple.rb) |

A good way to understand the processor is to follow one instruction through the [datapath](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/area/datapath.rb), which connects its three stages.

Chisel writes [FIRRTL](../reference/glossary.md#firrtl), and the [importer](../reference/import.md#firrtl-and-chirrtl) turns that into eight Ruby classes for each version. The widths are fixed by then. If you want a different configuration, you have to generate it again from [Chisel](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/Emit.scala). The [manifest](https://github.com/circtio/circt-workspace/blob/main/examples/riscv_mini/hardware/manifest.json) records which Scala source each module came from.

<a id="run-the-upstream-programs"></a>

## Run the project's test programs

You need the [compiler](../installation/dev-environment.md) and native engines, JDK 17, Coursier (`cs`), Verilator and a C++ compiler.

```sh
git submodule update --init examples/riscv_mini/reference
bundle exec examples/riscv_mini/bin/riscv-mini verify --suite isa --backend all
```

This repeats the import and checks that the files are the same. It then runs the programs on the Verilog that Chisel produces and on the Ruby version, and compares every instruction fetch, memory access and result on each clock cycle. The Ruby version runs on six engines: five compiled ones and the Ruby interpreter.

To run only the interpreter, which doesn't use the compiler, replace `all` with `ruby`. The [project notes](https://github.com/circtio/circt-workspace/tree/main/examples/riscv_mini) list the other options.

**Reference** · [Importing HDL as Ruby](../reference/import.md) · [RISC-V reference](../reference/risc-v.md)
