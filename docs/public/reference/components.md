---
title: "Component behavior and timing"
tags:
  - reference
  - components
  - ruby
---

`require 'circt/components'` loads the library under `CIRCT::HDL`. The [pin tables](../components/index.md) give every component's names, directions and default widths. This reference covers configuration, priority when controls coincide, result flags and sampling rules.

Run the direct Ruby examples with the [SDK](../installation/ruby-sdk.md) or `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib example.rb` from the workspace root. The gate comparison also requires a compiler and the native gate interpreter.

## Parameters and fixed widths

Pass an instance name first, then the declared parameters as keywords. A Ruby instance can accept an undeclared keyword and silently retain its original shape. Check `parameter_values` and the actual wire widths when changing a datapath. For example, `Counter` always has eight data bits. Use a custom [clocked block](./ruby-dsl.md) if the counter must be wider.

```ruby
require 'circt/components'

reg = CIRCT::HDL::Register.new('payload', width: 12)
mul = CIRCT::HDL::Multiplier.new('area', width: 12)
raise 'register' unless reg.outputs.fetch(:q).width == 12
raise 'product' unless mul.outputs.fetch(:product).width == 24
p mul.parameter_values
```

- `width:` defaults to **one** for mux and demux data, **16** for `ProgramCounter`, **eight** for the bitwise operators, word arithmetic, `Register`, `StackPointer`, `BitReverse`, `ZeroDetect`, `PopCount` and `LZCount`.
- `Multiplier` derives `product_width:` as twice `width:`. `PopCount` and `LZCount` derive `out_width:` as the ceiling of log₂(width + 1). That includes the all-set or all-zero case, where the count can equal the entire width.
- `SignExtend` and `ZeroExtend` use `in_width:` and `out_width:`, defaulting to 8 and 16. `StackPointer` accepts `initial_rhdl:` as its reset pointer. `ROM` accepts `contents:` for initial bytes.
- The remaining pin widths and library memory depths are fixed. To change depth or add read ports, declare a [memory](../components/memory-components.md#define-a-smaller-memory).

## Scalar gates

Use the [single-bit pins](../components/index.md#gates-and-bitwise-logic) for Boolean control. `Buffer` copies its input and `NotGate` inverts it. `TristateBuffer` passes the bit while enabled and drives zero when disabled. Multiple such outputs require explicit arbitration.

| Gate | Condition for a high output |
| --- | --- |
| `AndGate` | Both inputs high |
| `OrGate` | At least one high |
| `XorGate` | Exactly one high |
| `NandGate` | At least one low |
| `NorGate` | Both low |
| `XnorGate` | Inputs equal |

These six gates have exactly two inputs, `a0` and `a1`. For a wider predicate, use a reduction over a bus or compose the gates. This implementation selects a transfer only when all three conditions are high.

```ruby
require 'circt/dsl'
require 'circt/test'

class Transfer < CIRCT::Component
  input :valid
  input :ready
  input :grant
  output :fire

  behavior do
    fire <= valid & ready & grant
  end
end

tests = 8.times.map do |n|
  { inputs: { valid: n[0], ready: n[1], grant: n[2] },
    outputs: { fire: n == 7 ? 1 : 0 } }
end
CIRCT::Test.check(Transfer.new('link'), tests)
```

## Bitwise operations

`BitwiseAnd`, `BitwiseOr` and `BitwiseXor` apply the corresponding truth table independently to each pair of bits in `a` and `b`. `BitwiseNot` inverts each bit of `a` within the selected width. For an eight-bit input `0xf0` and mask `0xaa`, AND gives `0xa0`, OR gives `0xfa` and XOR gives `0x5a`. Inverting the input alone gives `0x0f`.

## Routing and encoding

See [routing pins](../components/index.md#routing-and-encoding) for selector widths and output names. An unsigned selector counts from zero.

| Part | Selection rule |
| --- | --- |
| `Mux2`, `Mux4` | `sel` indexes `a`, `b` or `a`, `b`, `c`, `d` in order. |
| `Mux8` | Indexes `in0` through `in7`. Use [`case_select`](../components/combinational-logic.md#select-an-operation) for other input counts and supply a default for unused selectors. |
| `Demux2`, `Demux4` | The selected output takes `a`. All other outputs are zero. |
| `Decoder2to4`, `Decoder3to8` | With `en` high exactly one output is high, indexed by `a`. With `en` low every output is zero. |
| `Encoder4to2`, `Encoder8to3` | The highest set bit of `a` supplies its index. `valid` indicates any set bit. An all-zero input and a request on bit zero both yield index zero. |

The following test chains a priority encoder and a decoder. The decoder's enable prevents a spurious grant to device zero when the request bus is idle.

```ruby
require 'circt/components'

encoder = CIRCT::HDL::Encoder4to2.new('requests')
decoder = CIRCT::HDL::Decoder2to4.new('grant')
CIRCT::Component.connect(encoder.outputs.fetch(:y), decoder.inputs.fetch(:a))
CIRCT::Component.connect(encoder.outputs.fetch(:valid), decoder.inputs.fetch(:en))

16.times do |requests|
  encoder.set_input(:a, requests)
  encoder.propagate
  decoder.propagate
  grant = 4.times.sum { |i| decoder.get_output(:"y#{i}") << i }
  winner = requests.zero? ? 0 : 1 << (requests.bit_length - 1)
  raise "request #{requests}" unless grant == winner
end
```

## Shifts, extension and counts

[`BarrelShifter`](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/combinational/barrel_shifter.rb) operates on one byte with `shift` from 0 through 7. `dir = 0` selects left and `dir = 1` selects right. `rotate` wraps displaced bits to the opposite end and takes priority over `arith`. Otherwise only a right shift with `arith = 1` fills with the sign bit. Every other shift fills with zero.

For input `0x81` and a right shift by two, the logical result is `0x20`, the arithmetic result is `0xe0` and the rotation is `0x60`. A shift of zero preserves all bits.

| Part | Operation |
| --- | --- |
| `BitReverse` | Output bit zero receives the highest input bit. All remaining positions reverse in the same way. |
| `SignExtend` | Copy the high bit into each added position. From eight to 16 bits, `0x81` becomes `0xff81`. |
| `ZeroExtend` | Fill added positions with zero. The same byte becomes `0x0081`. |
| `ZeroDetect` | Assert `zero` exactly when every input bit is clear. |
| `PopCount` | Count ones. An all-zero input returns zero. |
| `LZCount` | Count zeros from the most significant end. An all-zero input returns the width and asserts `all_zero`. |

For narrowing, use an explicit [bit slice](../basics/signals-and-types.md) so the discarded bits are clear at the call site.

## Arithmetic and comparison

Word results wrap at their output width. `cout` or `bout` describes unsigned arithmetic. `overflow` reports a two's-complement result outside the signed range. The sign bit of the wrapped result can disagree with the mathematical sign on overflow.

| Part | Result and flags |
| --- | --- |
| `HalfAdder` | The sum is XOR. Carry is high when both operands are one. |
| `FullAdder` | Adds `cin`. Carry is high when at least two inputs are one. See [generate and propagate](../components/combinational-logic.md#full-adder-carry-generation-and-propagation). |
| `RippleCarryAdder` | Adds `a + b + cin`. The next high bit becomes `cout`. Overflow requires equal operand signs and a different result sign. |
| `Subtractor` | Computes `a - b - bin`. `bout` is high when `a < b + bin` using the extended subtrahend. Overflow requires different operand signs and a result sign different from `a`. |
| `AddSub` | `sub = 0` adds. `sub = 1` subtracts, with `cout` indicating borrow. Also reports `zero`, `negative` and signed `overflow`. |
| `IncDec` | `inc = 1` increments and sets `cout` on wrap from all ones. `inc = 0` decrements and sets `cout` on wrap from zero. |
| `Multiplier` | Unsigned product. Keep the derived product width for the complete result. |
| `Divider` | Unsigned quotient and remainder. A zero divisor sets `div_by_zero` and clears both results. |
| `Comparator` | `signed_cmp = 0` selects unsigned order. When high, different signs make the operand with its high bit set smaller. Equality is independent of mode. `gte` and `lte` include equality. |

For example, `0xff` is larger than `0x01` as an unsigned byte and smaller as a signed byte. This test changes the interpretation while retaining both input bytes.

```ruby
require 'circt/components'
require 'circt/test'

cmp = CIRCT::HDL::Comparator.new('cmp')
CIRCT::Test.check(cmp, [
  { inputs: { a: 0xff, b: 1, signed_cmp: 0 }, outputs: { gt: 1, eq: 0, lt: 0 } },
  { inputs: { signed_cmp: 1 }, outputs: { gt: 0, eq: 0, lt: 1 } }
])
```

## ALU flag contract

Select the [ALU operation](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/arithmetic/alu.rb) with a constant such as `CIRCT::HDL::ALU::OP_ADD`. All operations set `zero` from the wrapped result and `negative` from its high bit. Only addition, subtraction, increment and decrement can set signed `overflow`.

| `op` | Constant suffix | Result | `cout` |
| --- | --- | --- | --- |
| 0 | `ADD` | `a + b + cin` | Carry |
| 1 | `SUB` | `a - b - cin` | Borrow |
| 2–4 | `AND`, `OR`, `XOR` | Bitwise operation on `a` and `b` | Zero |
| 5 | `NOT` | Invert `a` | Zero |
| 6 | `SHL` | Logical left shift | Original high bit |
| 7–8 | `SHR`, `SAR` | Logical or arithmetic right shift | Original low bit |
| 9–10 | `ROL`, `ROR` | Rotate left or right | Original high or low bit, respectively |
| 11 | `MUL` | Low word of unsigned product | Any nonzero bit in the high word |
| 12–13 | `DIV`, `MOD` | Unsigned quotient or remainder, zero on zero divisor | Divisor is zero |
| 14 | `INC` | `a + 1` | Input is all ones |
| 15 | `DEC` | `a - 1` | Input is zero |

Shifts and rotates use `b` modulo the data width. The implementation takes `cout` directly from the original boundary bit, including for shifts by zero or more than one. For the signed boundary cases see [the arithmetic flags](../components/combinational-logic.md#read-the-arithmetic-flags).

### Compare an ALU against its gates

With the [gate interpreter](../simulation/gate-level-simulation.md) installed, run `bundle exec ruby alu.rb`. One lane takes an array containing one operand. The output bus returns [one mask per bit](./gate-level.md#bus-values-and-lane-masks).

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/gates'

alu = CIRCT::HDL::ALU.new('alu', width: 8)
ops = CIRCT::HDL::ALU
tests = [
  [ops::OP_ADD, 10, 5, 0, 15, 0],
  [ops::OP_SUB, 0, 0, 1, 255, 1],
  [ops::OP_SHL, 0x80, 2, 0, 0, 1],
  [ops::OP_MOD, 37, 0, 0, 0, 1]
]
sim = CIRCT::Sim.gate_level([alu], backend: :interpreter, lanes: 1)
begin
  tests.each do |op, a, b, cin, expected, carry|
    { op: op, a: a, b: b, cin: cin }.each do |pin, value|
      alu.set_input(pin, value)
      sim.poke("alu.#{pin}", [value])
    end
    alu.propagate
    sim.evaluate
    result = sim.peek('alu.result').each_with_index.sum { |bit, i| bit << i }
    raise 'Ruby ALU' unless [alu.get_output(:result), alu.get_output(:cout)] == [expected, carry]
    raise 'gate ALU' unless [result, sim.peek('alu.cout')] == [expected, carry]
  end
ensure
  sim.close
end
```

## Flip-flops and latches

The [flip-flop family](../components/index.md#flip-flops-and-latches) uses positive clock edges and an active-high asynchronous `rst` that clears `q` even when `en` is low. Both `DFlipFlop` and `DFlipFlopAsync` use the same default reset kind. For a synchronous reset, specify `reset_kind: :sync` in a [custom register](../installation/first-circuit.md).

With reset released, `en = 0` holds state. `qn` follows the complement of `q`. For an enabled edge the following rules apply.

| Part | Update |
| --- | --- |
| `DFlipFlop`, `DFlipFlopAsync` | Capture `d`. |
| `TFlipFlop` | Toggle when `t` is one. Otherwise hold. |
| `JKFlipFlop` | `jk` of `00` holds, `01` clears, `10` sets and `11` toggles. |
| `SRFlipFlop` | `r` clears with priority over `s`. Otherwise `s` sets, or hold when both are zero. |

`SRLatch` is level-sensitive. While `en` is high it applies the same reset-before-set rule immediately. When disabled it holds. There is no separate reset pin. To establish known state, enable and assert `r` before testing hold.

## Registers and counters

All parts in the [register group](../components/index.md#registers-and-counters) use the same rising-edge and active-high asynchronous reset convention. Reset clears `q` except on `StackPointer`. Test each priority by driving competing controls on one edge.

| Part | Priority after reset |
| --- | --- |
| `Register` | `en` loads `d`, otherwise hold. |
| `RegisterLoad` | `load` loads the byte, otherwise hold. |
| `ShiftRegister` | `load` captures `d` even when disabled. Otherwise `en` shifts in `d_in`, or hold. |
| `Counter` | `load` captures `d`. Otherwise `en` permits an increment when `up` is high or a decrement when low. Counts wrap at eight bits. |
| `ProgramCounter` | `load` replaces the address. Otherwise `en` advances by `inc`. An increment of zero means one. Lower `en` for a stall. |
| `StackPointer` | `push` decrements with priority over `pop`, which increments. Both wrap. Status flags do not inhibit either request. |

On `ShiftRegister`, `dir = 0` shifts right and `dir = 1` shifts left, the opposite encoding from `BarrelShifter`. `d_out` continuously selects bit zero for right or bit seven for left. Sample it **before** the edge to get the departing bit.

On `Counter`, `zero` means `q = 0`. Terminal count `tc` means `q = 255` going up or `q = 0` going down. Both flags are combinational, so changing `up` can change `tc` without a clock. See [rollover and load priority](../components/sequential-logic.md#counter-rollover-and-load-priority).

`StackPointer` resets to `initial_rhdl`, by default all ones. `empty` tests equality with this value and `full` tests zero. The pointer carries no data memory. The [stack component](#fifo-and-stack-boundaries) stores bytes and applies different boundary rules.

## RAM, ROM and register files

The [storage ports](../components/index.md#memory-and-queues) read asynchronously. A write commits on a rising edge. A reader sampling the old value at the same edge and a testbench reading after propagation can therefore see different bytes.

| Part | Storage and collision behavior | Ruby testbench methods |
| --- | --- | --- |
| `RAM` | 256 bytes. An enabled write changes the addressed byte and the read port reflects the new value after settling. | `read_mem(addr)`, `write_mem(addr, data)`, `load_program(bytes, start_addr = 0)` |
| `DualPortRAM` | Two address and data groups share a clock. Both writes can commit. On the same address the Ruby model processes A then B, so B wins. Check target RAM collision rules before relying on that order. | `read_mem`, `write_mem` |
| `ROM` | 256 bytes. Disabled reads return zero. `contents:` loads the first 256 supplied values. No write pin. | `read_mem`, `write_mem`, `load_contents(bytes, start_addr = 0)` |
| `RegisterFile` | Eight writable byte registers, including register zero. Both read ports can select the same word. | `read_reg(addr)`, `write_reg(addr, data)` |

The direct helpers mask the RAM or ROM address to eight bits and the register-file index to three. Writes keep one byte. Bulk helper loads wrap at the end because they repeatedly call `write_mem`. Propagate after testbench initialization to refresh a read port. To include a ROM image in a compiled design, [supply it during compilation](../architecture/compilation-pipeline.md). Editing a Ruby instance later cannot change an existing model.

## FIFO and stack boundaries

Both structures store 16 bytes. Reset clears their position and occupancy state. Keep write controls low during reset. The backing memory has its own write enable and reset does not erase the bytes.

**[FIFO](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/memory/fifo.rb)** exposes the byte at `rd_ptr`. Consume `dout` only when `empty` is low. Each accepted read or write increments its own four-bit pointer modulo 16. The five-bit `count` distinguishes empty and full when the pointers coincide. Simultaneous requests use the status **before** the edge.

| Starting count | Accepted when both requested | Ending count |
| --- | --- | --- |
| 0 | Write only | 1 |
| 1–15 | Read and write | Unchanged |
| 16 | Read only | 15 |

```ruby
require 'circt/components'

fifo = CIRCT::HDL::FIFO.new('pending')
cycle = lambda do |write, read, byte|
  fifo.set_input(:wr_en, write)
  fifo.set_input(:rd_en, read)
  fifo.set_input(:din, byte)
  [0, 1].each do |level|
    fifo.set_input(:clk, level)
    fifo.propagate
  end
end

fifo.set_input(:rst, 1)
cycle.call(0, 0, 0)
fifo.set_input(:rst, 0)
cycle.call(1, 1, 0x20)
raise 'read accepted on empty' unless fifo.get_output(:count) == 1
(1..15).each { |i| cycle.call(1, 0, 0x20 + i) }
raise 'missing full' unless fifo.get_output(:full) == 1
raise 'head lost' unless fifo.get_output(:dout) == 0x20
cycle.call(1, 1, 0xff)
raise 'write accepted on full' unless fifo.get_output(:count) == 15
raise 'next byte' unless fifo.get_output(:dout) == 0x21
cycle.call(1, 1, 0xee)
raise 'occupancy' unless fifo.get_output(:count) == 15
raise 'wrapped tail' unless fifo.get_output(:wr_ptr) == 1
```

**[Stack](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/memory/stack.rb)** uses `sp` as the number of bytes and next free position. A permitted push writes at `sp` and increments it. A permitted pop decrements it. With both requests, push wins while space remains. At full, a simultaneous pop succeeds. `dout` shows the byte at `sp - 1`, or zero when empty. Read it before issuing a pop to retain the removed byte.
