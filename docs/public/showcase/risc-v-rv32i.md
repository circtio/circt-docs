---
title: "RISC-V cores and operating systems"
tags:
  - showcase
  - riscv
  - ruby
---

RISC-V is an open processor design. This example has two versions of a 32-bit core written in Ruby. The simple one finishes each instruction in one clock cycle, and the other works on five instructions at a time. It also has the memory hardware needed to boot Linux.

This guide begins with one branch instruction, then covers the pipeline, virtual memory and finally a complete operating system. The Ruby examples need the `circt-examples` gem but no compiler. [Run the examples](../installation/getting-started.md#run-the-examples) shows how to install it.

<a id="signed-and-unsigned-branches"></a>

## Compare signed and unsigned numbers

The same 32 bits can mean different numbers. With all bits set, the value is −1 if you read it as signed, or 4,294,967,295 if you read it as unsigned. RISC-V has a separate branch instruction for each reading.

This program compares −1 with 1 and prints `Y` if it branches or `N` if it doesn't. Switch bit 13 of the instruction to change `BLT` (signed) into `BLTU` (unsigned), and the answer changes from `Y` to `N`.

<div data-lab="riscv"><a hidden href="https://circt.io/embed/v1/index.html?demo=riscv&view=inspect">Open this circuit on circt.io</a></div>

You can test the part that makes this decision on its own. Save this as `branch.rb` and run `ruby branch.rb`.

```ruby
require 'circt/examples/riscv'

rv = CIRCT::Examples::RISCV
branch = rv::BranchCond.new('compare')
branch.set_input(:rs1_data, 0xffff_ffff)
branch.set_input(:rs2_data, 1)
{ rv::Funct3::BLT => 1, rv::Funct3::BLTU => 0 }.each do |op, expected|
  branch.set_input(:funct3, op)
  branch.propagate
  raise 'wrong branch' unless branch.get_output(:branch_taken) == expected
  puts "#{expected == 1 ? 'signed:   -1 < 1, branch' : 'unsigned: 4294967295 > 1, continue'}"
end
```

```text
signed:   -1 < 1, branch
unsigned: 4294967295 > 1, continue
```

The [single-cycle core](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb) shows how this comparison fits together with the registers, decoder and arithmetic unit.

<a id="forwarding-priority-for-consecutive-writes"></a>

## Use a result before it has been saved

The second core is **pipelined**. It splits each instruction into five steps (fetch, decode, execute, memory and writeback) and starts a new instruction before the earlier ones have finished. This is faster, but it creates a problem: an instruction may need a result that hasn't reached the registers yet.

The solution is **forwarding**, which passes the result straight from a later step back to the instruction that needs it. If two unfinished instructions have both written the same register, the newer result must win.

In this simulator, the instruction being executed reads register `x5`. Compare **EX/MEM priority**, where the newer result is used, with **MEM/WB fallback**, where only the older one is available.

<div data-lab="pipeline"><a hidden href="https://circt.io/embed/v1/index.html?demo=pipeline&view=inspect">Open this circuit on circt.io</a></div>

This program tests the same choice for `x5`. The second operand reads `x7`, which nobody is writing, so it should never be forwarded. Save it as `forward.rb` and run `ruby forward.rb`.

```ruby
require 'circt/examples/riscv'

pipe = CIRCT::Examples::RISCV::Pipeline
unit = pipe::ForwardingUnit.new('forward')
{ ex_rs1_addr: 5, ex_rs2_addr: 7, mem_rd_addr: 5, wb_rd_addr: 5 }.each do |k, v|
  unit.set_input(k, v)
end
[[1, 1, 1], [0, 1, 2], [0, 0, 0]].each do |mem, wb, expected|
  unit.set_input(:mem_reg_write, mem)
  unit.set_input(:wb_reg_write, wb)
  unit.propagate
  raise 'source A' unless unit.get_output(:forward_a) == expected
  raise 'source B' unless unit.get_output(:forward_b) == 0
  puts "newer #{mem}, older #{wb}: choose #{expected}"
end
```

```text
newer 1, older 1: choose 1
newer 0, older 1: choose 2
newer 0, older 0: choose 0
```

Choice 1 is the newer result, 2 is the older one and 0 is the value in the registers.

<a id="a-pipeline-has-different-hazards"></a><a id="check-control-interactions"></a>

## Wait for a load, or follow a jump

Forwarding can't help when the value is still being read from memory. The [hazard unit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/hazard_unit.rb) then makes the next instruction wait for one cycle. This is called a **stall**.

A jump adds a second complication. By the time the processor knows that it has to jump, it has already started on instructions that should never run, so it has to discard them. If it needs to wait and to jump in the same cycle, the jump wins, because the waiting instruction is one of those being discarded.

| Situation | What the pipeline does |
| --- | --- |
| A newer unfinished instruction writes the register | Use its result |
| Only an older unfinished instruction writes it | Use that result |
| The register is `x0` | Use zero, because `x0` is always zero |
| The value is still being loaded | Wait for one cycle |
| The processor jumps | Discard the wrong instructions, even if one was waiting |

This program creates a load that the next instruction depends on, first without a jump and then with one. Save it as `hazard.rb` and run `ruby hazard.rb`. You can see the same cases under **Load-use** and **Redirect** in the simulator above.

```ruby
require 'circt/examples/riscv'

unit = CIRCT::Examples::RISCV::Pipeline::HazardUnit.new('hazard')
{ id_rs1_addr: 5, id_rs2_addr: 8, ex_rd_addr: 5, ex_mem_read: 1,
  mem_rd_addr: 0, mem_mem_read: 0, jump: 0 }.each { |k, v| unit.set_input(k, v) }
[0, 1].each do |redirect|
  unit.set_input(:branch_taken, redirect)
  unit.propagate
  actual = [:stall, :flush_if_id, :flush_id_ex].map { |pin| unit.get_output(pin) }
  raise 'redirect priority' unless actual == [1 - redirect, redirect, 1]
  puts "jump #{redirect}: #{actual[0] == 1 ? 'wait' : 'discard'}"
end
```

```text
jump 0: wait
jump 1: discard
```

These waits cost time, so a pipeline can need more clocks than the simple core for the same small program. A real pipeline makes up for it by running its clock faster. The book builds one in [Five Stages](https://circt.io/books/risc-v-linux/five-stages/).

<a id="follow-a-byte-through-the-polling-loop"></a>

## Wait for a byte to arrive

One of the demo programs reads a character from the serial port and sends it back. The serial port is a device called a UART, and the processor uses it by reading and writing address `$10000000`.

- [Clock 4](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=status): the program asks whether a byte has arrived. It arrives just too late, so the answer is no and the program [asks again](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=retry).
- [Clock 10](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=receive): the program reads the byte.
- [Clock 14](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=transmit): the program sends it back, using the same address. The UART accepts it one clock later.

<a id="follow-a-virtual-store-to-the-uart"></a>

## Write through virtual memory

Operating systems give each program its own **virtual** addresses, and the processor translates them into real ones. RISC-V calls its 32-bit scheme Sv32.

This program writes to virtual address `$1000`, which is mapped to the serial port at `$10000000`. If the mapping allows writing, `data_we` goes high and the byte is sent. If the mapping is read-only, the write is blocked and the processor reports a page fault (`trap_cause = 15`).

<div data-lab="riscv" data-preset="store"><a hidden href="https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=store">Open this circuit on circt.io</a></div>

Select `data_ptw_addr1` and `data_eff_perm_w` under **Probe** to see the translation and the permission. **Tests** checks the three cases: no translation, a writable page and a read-only page. After a fault, `trap_tval` contains the virtual address, so that the operating system knows [what the program tried to reach](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=fault).

<a id="boot-a-guest"></a>

## Boot an operating system

You can start [xv6](https://circt.io/simulator/?runner=riscv), a small teaching operating system, or [Linux](https://circt.io/simulator/?runner=riscv_linux) in the browser. To boot them on your own computer, [build the native engines](../installation/dev-environment.md#build-the-native-simulation-engines) and run one of these commands in the workspace.

```sh
bundle exec circt examples riscv --xv6
bundle exec circt examples riscv --linux
```

The [workspace](https://github.com/circtio/circt-workspace/tree/main/examples/riscv/software/bin) includes the files both systems need. If you want to boot your own kernel, first read about [load addresses and boot arguments](../reference/risc-v-systems.md#boot-an-operating-system).

If a system doesn't finish booting, compare it with the [boot milestone tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/linux_boot_milestones_spec.rb). Look for the first difference in the program counter, trap cause, serial output or disk activity.

The [RISC-V book](https://circt.io/books/risc-v-linux/) covers all of this in more detail. One thing to watch for is that the demo program and xv6 finish an interrupt at different addresses: `$0C200004` [in the demo](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=complete) and `$0C201004` in [xv6](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/bin/xv6_kernel.asm#L11909-L11959).

**Reference** · [RISC-V reference](../reference/risc-v.md)
