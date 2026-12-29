---
title: "RAM, ROM and queues"
tags:
  - components
  - memory
  - ruby
---

A RAM has separate contracts for reading and writing. A synchronous write changes storage on an edge. An asynchronous read follows the current address as the inputs settle. A synchronous read adds a clock boundary to the response. Your processor must know which contract it is using.

## Synchronous writes and asynchronous reads

The library RAM stores 256 bytes. In this test, address 7 starts at `0x12` and address 8 at `0x34`. The write takes effect at the rising edge. Changing the read address afterwards needs no new edge.

```ruby
require 'circt/components'
require 'circt/test'

ram = CIRCT::HDL::RAM.new('scratch')
ram.load_program([0x12, 0x34], 7)
CIRCT::Test.check(ram, [
  { inputs: { clk: 0, addr: 7, din: 0xa5, we: 1 }, outputs: { dout: 0x12 } },
  { inputs: { clk: 1 }, commit: true, outputs: {} },
  { inputs: { clk: 0, addr: 8, we: 0 }, outputs: { dout: 0x34 } },
  { inputs: { addr: 7 }, outputs: { dout: 0xa5 } }
])
raise 'overwrote neighbor' unless ram.read_mem(8) == 0x34
```

Write a nonzero value in the lab, disable writes and visit a different address. Return to the first address. The byte belongs to the storage cell even if the data input has changed.

<div data-lab="ram"></div>

## Define a smaller memory

A depth of 16 needs four address bits. This component exposes a synchronous write and a combinational read. It gives the write and read independent addresses.

```ruby
require 'circt/dsl'

class Scratchpad < CIRCT::Component
  include CIRCT::DSL::Memory
  input :clk
  input :we
  input :dst, width: 4
  input :src, width: 4
  input :data, width: 8
  output :value, width: 8

  memory :cells, depth: 16, width: 8
  sync_write :cells, clock: :clk, enable: :we, addr: :dst, data: :data
  async_read :value, from: :cells, addr: :src
end

dut = Scratchpad.new('local')
{ we: 1, dst: 9, src: 0, data: 42 }.each { |pin, v| dut.set_input(pin, v) }
[0, 1].each do |level|
  dut.set_input(:clk, level)
  dut.propagate
end
dut.set_input(:we, 0)
dut.set_input(:src, 9)
dut.propagate
raise 'wrong byte' unless dut.get_output(:value) == 42
```

To request a registered read, replace the read declaration with `sync_read :value, from: :cells, clock: :clk, addr: :src` and drive the next edge before checking it. For a ROM, omit writes and use `initial:` on the memory declaration to supply initial words. The library `ROM` also exposes `load_contents` for a Ruby testbench.

For a small fixed decoder, use [`case_select`](./combinational-logic.md#select-an-operation) with a default, or drive an address into a ROM. The memory DSL's `lookup_table` helper can evaluate entries in a direct Ruby test, but the pinned compiler can emit constant outputs for that table. Verify at least two distinct entries after compilation before relying on a decoder in a larger circuit.

## Choose a storage layout

| Component | Default interface | Boundary worth testing |
| --- | --- | --- |
| `DualPortRAM` | Two address, data and write-enable groups, one clock | Simultaneous writes. Avoid writing the same location until the target's policy is defined. |
| `RegisterFile` | Eight bytes, two read addresses, one write address | Read after a write to the same register |
| `FIFO` | 16 bytes, read and write enables, empty, full, count and pointers | Last free slot, pointer wrap and an empty read |
| `Stack` | Push, pop, empty, full and stack pointer | Pop order and stack limits |

`load_program`, `read_mem` and `write_mem` are testbench conveniences on the Ruby RAM. A compiled design exposes the pins you declared. Use the same pin transitions in [cross-engine tests](../tools/verification.md) and inspect the target's memory inference report during [FPGA synthesis](../synthesis/fpga-workflows.md).

## Two register reads in one cycle

The library register file stores eight bytes. Each read port selects an address independently. One write port updates a selected byte on a rising clock edge. Both read addresses can point to the same register.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Address inputs</span><small>Two three-bit selectors</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Register file</span><small>Eight stored bytes</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Data outputs</span><small>Two byte-wide operands</small></div>
  </div>
</figure>

Write 21 to register 2 and 34 to register 5. When both writes are complete, change only the two read addresses. The read ports are combinational.

Set up the [workspace](../installation/getting-started.md). Save `operands.rb` at the workspace root and run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib operands.rb`.

```ruby
require 'circt/components'

regs = CIRCT::HDL::RegisterFile.new('operands')
regs.set_input(:we, 1)
{ 2 => 21, 5 => 34 }.each do |address, byte|
  regs.set_input(:waddr, address)
  regs.set_input(:wdata, byte)
  [0, 1].each do |clk|
    regs.set_input(:clk, clk)
    regs.propagate
  end
end
regs.set_input(:we, 0)
[[2, 5, 21, 34], [5, 2, 34, 21], [2, 2, 21, 21]].each do |a, b, x, y|
  regs.set_input(:raddr1, a)
  regs.set_input(:raddr2, b)
  regs.propagate
  raise 'port order' unless [regs.get_output(:rdata1), regs.get_output(:rdata2)] == [x, y]
end
```

Changing the read addresses swaps the outputs without another write. When the inputs are equal, both outputs show 21. There is still only one stored copy of that byte.

### Match memory ports to the workload

| Part | Access pattern |
| --- | --- |
| `RegisterFile` | Two read addresses and one write address |
| `RAM` | One address, synchronous write and asynchronous read |
| `DualPortRAM` | Two address and data groups on one clock |
| `ROM` | Read an initialized table |
| `FIFO` and `Stack` | Read in arrival order or reverse order |

The [RAM example](#ram-readback-at-both-address-boundaries) shows how to test writes using explicit edges. The [RISC-V walkthrough](https://circt.io/blog/series/risc-v/) shows why a processor sometimes needs to forward a value before it reaches the register file.

## RAM readback at both address boundaries

Write distinct values at opposite ends of memory. Reading them back after a disabled write checks both address decoding and the write-enable signal.

Set an address and a nonzero input byte. Enable writes and step once. Now disable writes, change the data and step again. The output should still contain the first byte. Select a different address to see a different storage cell.

A rising edge performs a write. Reading uses the address currently on the bus.

<div data-lab="ram"></div>

The output check deliberately happens after a disabled write. Reading the input data directly would fail because the data pin now holds a different value.

Set up the [workspace](../installation/getting-started.md). Save `readback.rb` at the workspace root and run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib readback.rb`.

```ruby
require 'circt/components'

ram = CIRCT::HDL::RAM.new('scratch')
def write(ram, address, byte, enabled)
  ram.set_input(:addr, address)
  ram.set_input(:din, byte)
  ram.set_input(:we, enabled)
  [0, 1].each do |level|
    ram.set_input(:clk, level)
    ram.propagate
  end
end

write(ram, 0, 0x55, 1)
write(ram, 255, 0xaa, 1)
write(ram, 0, 0xff, 0)
{ 0 => 0x55, 255 => 0xaa }.each do |address, expected|
  ram.set_input(:addr, address)
  ram.propagate
  raise "address #{address}" unless ram.get_output(:dout) == expected
end
```

The final two reads need no new clock edge. To catch an address line stuck high or low, extend the test to pairs of addresses differing in exactly one bit.

### What a failure suggests

| Observation | Investigate |
| --- | --- |
| Both reads show 0xAA | Address decoding or aliasing |
| Address zero shows 0xFF | Write-enable handling |
| Output follows the previous address | Read latency or a missing settle step |
| A write never appears | Clock transition and pin order |

Try [two independent read ports](#two-register-reads-in-one-cycle) or trace an [Apple II text store](https://circt.io/blog/series/apple-ii/) into the display.

**Reference** · [Component behavior](../reference/components.md)
