---
title: "RAM, ROM and queues"
tags:
  - components
  - memory
  - ruby
---

A memory stores many values and uses an address to pick one. The main thing to know about any memory is **when** a read or write takes effect, because the rest of your design has to wait for it.

- A **synchronous write** stores the value on a rising clock edge.
- An **asynchronous read** follows the address straight away, without a clock edge.
- A **synchronous read** gives you the value after the next clock edge.

The library RAM uses synchronous writes and asynchronous reads. You can [run every example](../installation/getting-started.md#run-the-examples) here with plain Ruby.

<a id="synchronous-writes-and-asynchronous-reads"></a><a id="ram-readback-at-both-address-boundaries"></a>

## Write and read back a byte

Try the RAM in the simulator first. Choose an address and a nonzero value, enable writes and step the clock once. Then disable writes, change the input value and step again. The output still shows the first byte, because it comes from the stored cell and not from the input. Choose another address to see a different cell.

<div data-lab="ram"><a hidden href="https://circt.io/embed/v1/index.html?demo=ram&view=inspect">Open this circuit on circt.io</a></div>

This program writes to the first and last addresses, attempts a write while writing is disabled, and then reads both cells back. Save it as `readback.rb` and run `ruby readback.rb`.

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
  actual = ram.get_output(:dout)
  raise "address #{address}" unless actual == expected
  puts format('address %3d: 0x%02X', address, actual)
end
```

```text
address   0: 0x55
address 255: 0xAA
```

The two reads at the end change only the address, without another clock edge. If your own memory test fails, the wrong value usually points to the cause.

<a id="what-a-failure-suggests"></a>

| What you see | What to check |
| --- | --- |
| Both reads show `0xAA` | The address: both writes went to the same cell |
| Address 0 shows `0xFF` | Write enable: the disabled write went through |
| The output belongs to the previous address | Read timing, or a missing `propagate` after changing the address |
| A write never appears | The clock: it needs to go low and then high |

To find an address line that is stuck, extend the test with pairs of addresses that differ by a single bit.

## Define a smaller memory

If you need a different size, or separate addresses for reading and writing, declare your own memory. This one holds 16 bytes, so its addresses need four bits.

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
puts "address 9: #{dut.get_output(:value)}"
```

```text
address 9: 42
```

You can adapt the declaration in two ways:

- **Synchronous read:** replace the `async_read` line with `sync_read :value, from: :cells, clock: :clk, addr: :src`. Your test then has to drive another clock edge before checking the value.
- **ROM:** leave out the write and give the `memory` line an `initial:` option with the starting values. The library `ROM` also has a `load_contents` method for use in Ruby tests.

> [!WARNING]
> Don't use the memory DSL's `lookup_table` helper in a circuit you plan to compile. It works in a direct Ruby test, but the compiler can turn the table into constant, incorrect outputs without reporting an error. For a small fixed table use [`case_select`](./combinational-logic.md#select-an-operation) with a default, or a ROM. Whichever you choose, check at least two different entries after compiling.

<a id="two-register-reads-in-one-cycle"></a>

## Read two registers at once

Processors often need two values at the same time, for example to add them. The library's `RegisterFile` holds eight bytes and has two read addresses, so it can output any two of them together. It has one write address.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Address inputs</span><small>Two three-bit selectors</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Register file</span><small>Eight stored bytes</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Data outputs</span><small>Two byte-wide operands</small></div>
  </div>
</figure>

This program writes 21 to register 2 and 34 to register 5, then changes only the read addresses. Save it as `operands.rb` and run `ruby operands.rb`.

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
  pair = [regs.get_output(:rdata1), regs.get_output(:rdata2)]
  raise 'port order' unless pair == [x, y]
  puts "registers #{a} and #{b}: #{pair.join(', ')}"
end
```

```text
registers 2 and 5: 21, 34
registers 5 and 2: 34, 21
registers 2 and 2: 21, 21
```

Both read ports can use the same address, as in the last line. If a processor needs a result before it has been written to the register file, it has to pass the value along directly. [Handing On Results](https://circt.io/books/risc-v-linux/handing-on-results/) shows how.

<a id="choose-a-storage-layout"></a><a id="match-memory-ports-to-the-workload"></a>

## Choose a storage component

| Component | What it provides | What to test |
| --- | --- | --- |
| `RAM` | 256 bytes, one address, synchronous write and asynchronous read | The first and last addresses |
| `DualPortRAM` | Two sets of address, data and write-enable pins on one clock | Two writes in the same cycle. Avoid writing both ports to one address unless you know what the target hardware does. |
| `ROM` | A table you load once and then only read | Two different entries after compiling |
| `RegisterFile` | Eight bytes, two read addresses, one write address | Reading a register just after writing it |
| `FIFO` | 16 bytes, read back in the order they arrived | Filling the last slot, wrapping around and reading when empty |
| `Stack` | Values read back in reverse order | The order of reads, and pushing or popping at the limits |

`load_program`, `read_mem` and `write_mem` are shortcuts for Ruby tests and don't exist in a compiled design, which has only the pins you declared. To test both the same way, change the pins as shown above and follow [Regression and compatibility tests](../tools/verification.md). If you are targeting an FPGA, also check the [toolchain's memory report](../synthesis/fpga-workflows.md) to see how the memory was built.

**Reference** · [Component behavior](../reference/components.md)
