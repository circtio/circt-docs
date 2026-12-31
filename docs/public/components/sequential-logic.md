---
title: "Registers, counters and clock edges"
tags:
  - components
  - sequential
  - ruby
---

A register remembers a value and changes it only on a clock edge. Every register in a design looks at its inputs at the same instant, just before the edge, and then they all change together. This guide starts with one register and builds up to a counter and a small processor controller.

You can [run every example](../installation/getting-started.md#run-the-examples) here with plain Ruby. If clocks are new to you, begin with [Build your first circuit](../installation/first-circuit.md).

<a id="gate-an-update"></a><a id="reset-between-clock-edges"></a>

## Store a byte and reset it

The library `Register` has an enable pin, `en`. When `en` is high, a clock edge stores the input `d`. When it's low, the register writes its own value back, so nothing changes. In your own component, the same behavior is one line: `q <= mux(en, d, q)`.

Try it in the simulator. Store a value, turn `en` off and change `d`. The next edge leaves the output as it was.

<div data-lab="register"><a hidden href="https://circt.io/embed/v1/index.html?demo=register&view=inspect">Open this circuit on circt.io</a></div>

This register's reset is **asynchronous**, which means it takes effect immediately instead of waiting for a clock edge. The next program stores 42, holds it and then pulses reset while the clock stays low. Save it as `reset_pulse.rb` and run `ruby reset_pulse.rb`.

```ruby
require 'circt/components'
require 'circt/test'

reg = CIRCT::HDL::Register.new('saved')
rows = [
  { inputs: { clk: 0, rst: 0, en: 1, d: 42 }, outputs: {} },
  { inputs: { clk: 1 }, commit: true, outputs: { q: 42 } },
  { inputs: { clk: 0, en: 0, d: 85 }, outputs: { q: 42 } },
  { inputs: { rst: 1 }, outputs: { q: 0 } },
  { inputs: { rst: 0 }, outputs: { q: 0 } }
]
CIRCT::Test.check(reg, rows)
puts 'stored 42, held it, then reset without a clock edge'
```

```text
stored 42, held it, then reset without a clock edge
```

A **synchronous** reset would have kept 42 until the next rising edge. The register in [Build your first circuit](../installation/first-circuit.md) works that way.

<a id="reset-and-initialization"></a>

## Reset options

You choose the clock and the reset behavior with keywords on the `sequential` block.

| Keyword | Meaning |
| --- | --- |
| `clock: :clk` | Update on the rising edge of this pin. In a test, drive it low before each time you drive it high. |
| `reset: :rst` | Use this pin as the reset. Leave it out if the block has no reset. |
| `reset_kind: :sync` | Check reset only on a rising clock edge. |
| `reset_kind: :async` | Reset as soon as the pin becomes active, even between edges. This is the default. |
| `reset_active_low: true` | Treat 0 as active. Set this explicitly if the pin's name could be misread. |
| `reset_values: { q: 0 }` | The values to load on reset. A symbol can name a parameter. |
| `initial_values: { q: 1 }` | Ask for a value at power-on, independent of reset. Not every target supports this, so check when you export. |

<figure class="circuit-figure">
  <div class="drawing wave" aria-hidden="true">
    <div class="wave-labels"><span>clk</span><span>rst</span><span>async q</span><span>sync q</span></div>
    <div class="wave-plot">
      <b class="first">A</b><b class="second">B</b>
      <svg viewBox="0 0 480 160" preserveAspectRatio="none">
        <rect x="112" y="0" width="32" height="160"/>
        <rect x="260" y="0" width="48" height="160"/>
        <path class="marker" d="M112 0V160M288 0V160"/>
        <path class="stimulus" d="M0 30H32V10H96V30H160V10H224V30H288V10H352V30H416V10H480"/>
        <path class="stimulus" d="M0 70H112V50H144V70H260V50H308V70H480"/>
        <path d="M0 90H112V110H480"/>
        <path d="M0 130H288V150H480"/>
      </svg>
    </div>
  </div>
  <figcaption>Both registers start at 1 with writes disabled. At <strong>A</strong>, a reset pulse between clock edges clears only the <a href="#store-a-byte-and-reset-it">asynchronous register</a>. At <strong>B</strong>, reset is high on a rising edge, so the <a href="../installation/first-circuit.md">synchronous register</a> clears too.</figcaption>
</figure>

To find out which kind of reset a component has, store a nonzero value, hold the clock low, activate reset and call `propagate`. An asynchronous register clears straight away.

<a id="two-stage-register-delay"></a>

## Connect two registers

When one register feeds another, a value takes two clock edges to get through both. This happens because the second register reads the first one's **old** value, the one it held before the edge. Save this as `delay.rb` and run `ruby delay.rb`.

```ruby
require 'circt/dsl'

class Delay < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential

  input :clk
  input :rst
  input :d, width: 8
  output :first, width: 8
  output :second, width: 8

  sequential clock: :clk, reset: :rst, reset_kind: :sync,
             reset_values: { first: 0, second: 0 } do
    first <= d
    second <= first
  end
end

dut = Delay.new('pipe')
[[1, 0, [0, 0]], [0, 42, [42, 0]], [0, 9, [9, 42]]].each do |rst, d, expected|
  dut.set_input(:rst, rst)
  dut.set_input(:d, d)
  [0, 1].each do |level|
    dut.set_input(:clk, level)
    dut.propagate
  end
  actual = [dut.get_output(:first), dut.get_output(:second)]
  raise "saw #{actual}" unless actual == expected
  puts "input #{d}: first #{actual[0]}, second #{actual[1]}"
end
```

```text
input 0: first 0, second 0
input 42: first 42, second 0
input 9: first 9, second 42
```

For the same reason, the order of the two assignments makes no difference. You could swap them and the output would stay the same. Processor pipelines depend on this rule, because it lets each stage pass on its instruction while receiving the next one.

If a class needs combinational logic as well as registers, include `CIRCT::DSL::Behavior` alongside `CIRCT::DSL::Sequential` and add a `behavior` block.

## Counter rollover and load priority

<a id="count-up-load-or-hold"></a>

A counter returns to zero after its highest value, because there is no extra bit to hold the carry. The simulator's counter has four bits, so it wraps after 15.

<div data-lab="counter"><a hidden href="https://circt.io/embed/v1/index.html?demo=counter&view=inspect">Open this circuit on circt.io</a></div>

The [library `Counter`](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/sequential/counter.rb) has eight bits, so it wraps after 255. It can also count down, load a value or hold. If several controls are active at once, the first match in this table decides what happens.

<a id="resolve-simultaneous-controls"></a>

| First match | Next value |
| --- | --- |
| Reset is active | 0 |
| `load` is high | The `d` input |
| `en` is high and `up` is high | Current value + 1, wrapping from 255 to 0 |
| `en` is high and `up` is low | Current value − 1, wrapping from 0 to 255 |
| None of these | Unchanged |

This program loads 254 so that it reaches the wrap quickly. It then counts up twice, holds once and counts down once. The second row sets `load` and `en` together to check that loading wins. Save it as `wrap.rb` and run `ruby wrap.rb`.

```ruby
require 'circt/components'

dut = CIRCT::HDL::Counter.new('position')
# rst, load, enable, up, data, expected
rows = [
  [1, 0, 0, 1,   0,   0],
  [0, 1, 1, 1, 254, 254],
  [0, 0, 1, 1,   0, 255],
  [0, 0, 1, 1,   0,   0],
  [0, 0, 0, 1,   0,   0],
  [0, 0, 1, 0,   0, 255]
]
rows.each do |rst, load, en, up, d, expected|
  { rst: rst, load: load, en: en, up: up, d: d }.each { |k, v| dut.set_input(k, v) }
  [0, 1].each do |level|
    dut.set_input(:clk, level)
    dut.propagate
  end
  raise 'wrong count' unless dut.get_output(:q) == expected
  puts format('q %3d  zero %d  tc %d', *%i[q zero tc].map { |pin| dut.get_output(pin) })
end
```

```text
q   0  zero 1  tc 0
q 254  zero 0  tc 0
q 255  zero 0  tc 1
q   0  zero 1  tc 0
q   0  zero 1  tc 0
q 255  zero 0  tc 0
```

The `zero` flag is 1 whenever the value is 0. The `tc` flag (terminal count) marks the last value before a wrap, which is 255 when counting up and 0 when counting down. That explains the last row, where the value is 255 but `tc` is 0 because the counter is going down.

For a processor's address, use `ProgramCounter`, which is 16 bits wide and can add any amount. If your counter needs to behave differently in different phases, use a [state machine](./state-machines.md). To see one at work, read [how a processor keeps its place](https://circt.io/books/digital-logic/boxes-full-of-instructions/#keeping-your-place).

<a id="give-a-redirect-priority-over-a-stall"></a>

## Decide which request wins

Hardware often receives two conflicting requests in the same cycle. A processor, for example, may be told to wait and to jump to a new address at once. The design has to say which one wins.

This controller chooses where the next instruction address comes from: 0 to advance, 1 to wait and 2 to jump. `if_chain` takes the first condition that is true, so listing `redirect` first gives it priority. It also shows `case_of`, which can match several values with one entry.

```ruby
require 'circt/dsl'
require 'circt/test'

class NextPc < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :clk
  input :op, width: 2
  input :stall
  input :redirect
  output :length, width: 2
  output :source, width: 2

  sequential clock: :clk do
    length <= case_of(op, { [0, 1] => 1, 2 => 2, default: 3 })
    source <= if_chain(width: 2).when_cond(redirect, 2)
                                .when_cond(stall, 1).else_val(0)
  end
end

rows = [[0, 0, 0, 1, 0], [1, 1, 0, 1, 1], [2, 1, 1, 2, 2], [3, 0, 1, 3, 2]]
vectors = rows.flat_map do |op, stall, redirect, length, source|
  [{ inputs: { clk: 0, op: op, stall: stall, redirect: redirect }, outputs: {} },
   { inputs: { clk: 1 }, commit: true, outputs: { length: length, source: source } }]
end
results = CIRCT::Test.check(NextPc.new('fetch'), vectors)
puts "source: #{results.values_at(1, 3, 5, 7).map { |row| row[:source] }.join(' ')}"
```

```text
source: 0 1 2 2
```

In the third test, both `stall` and `redirect` are high and the controller chooses 2, the jump. If you swap the two conditions, it waits instead and the check fails. [Pipeline stalls and jumps](../showcase/risc-v-rv32i.md#wait-for-a-load-or-follow-a-jump) shows why a processor needs the jump to win.

<a id="pick-a-state-element"></a>

## Choose a component

| To store | Use | Test first |
| --- | --- | --- |
| One bit with an enable | `DFlipFlop` | It holds while the data changes |
| One byte | `Register` | Reset while it is holding a value |
| A stream of single bits | `ShiftRegister` | The shift direction, and loading a whole byte |
| An instruction address | `ProgramCounter` | Loading a new address while counting |

To see the clock and data pins together over time, [record a waveform](../tools/debugging.md). To run the same clock-by-clock checks on compiled hardware, see [Regression and compatibility tests](../tools/verification.md).

**Reference** · [Component behavior](../reference/components.md)
