---
title: "Simulate a circuit as gates"
tags:
  - simulation
  - gates
  - ruby
---

[Gate synthesis](../synthesis/gate-synthesis.md) turns a design into individual logic gates. Simulating those gates lets you check that nothing changed on the way. It also has a useful speed advantage: one run can test many independent inputs at the same time.

You need the compiler and the gate engine. After [setting up the development environment](../installation/dev-environment.md), run `bundle exec circt-native build gates interpreter`.

<a id="pack-full-adder-vectors-into-bit-masks"></a>

## Test eight cases in one run

The simulator can treat each bit of a number as a separate test, called a **lane**. A full adder has three one-bit inputs and therefore eight input combinations, so eight lanes cover all of them at once.

| Lane | a | b | cin | sum | cout |
| --- | --- | --- | --- | --- | --- |
| 0 | 0 | 0 | 0 | 0 | 0 |
| 1 | 0 | 0 | 1 | 1 | 0 |
| 2 | 0 | 1 | 0 | 1 | 0 |
| 3 | 0 | 1 | 1 | 0 | 1 |
| 4 | 1 | 0 | 0 | 1 | 0 |
| 5 | 1 | 0 | 1 | 0 | 1 |
| 6 | 1 | 1 | 0 | 0 | 1 |
| 7 | 1 | 1 | 1 | 1 | 1 |

To turn a column into a number, read it from the bottom up. Column `a` becomes `11110000`, with lane 7 on the left and lane 0 on the right. Save this program as `lanes.rb` and run `bundle exec ruby lanes.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/gates'

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
netlist = CIRCT::Synth::Lower.from_components(design)
gates = CIRCT::Sim::Native::Netlist::Simulator.new(
  netlist, lanes: 8, backend: :interpreter
)
begin
  gates.poke('Add.a',   0b11110000)
  gates.poke('Add.b',   0b11001100)
  gates.poke('Add.cin', 0b10101010)
  gates.evaluate
  raise 'sum mismatch' unless gates.peek('Add.sum') == 0b10010110
  raise 'carry mismatch' unless gates.peek('Add.cout') == 0b11101000
  puts gates.stats.map { |name, count| "#{name} #{count}" }
ensure
  gates.close
end
```

```text
net_count 8
gate_count 5
dff_count 0
lanes 8
input_count 3
output_count 2
```

A net is a wire, and a DFF is a flip-flop. This circuit has none, because an adder stores nothing.

`Add.a` means the pin `a` on the top module `Add`. Don't confuse lanes with a bus. The eight bits here are eight separate tests of one wire, whereas a bus is several wires that make up one value. For your first test of a circuit with buses, use `lanes: 1`.

<a id="check-clocked-state-against-rtl"></a>

## Compare gates with the compiled design

This program runs a one-bit register both as gates and as a compiled design, and checks that they agree after every clock edge. It needs both native engines. Save it as `gate_register.rb` and run `bundle exec ruby gate_register.rb`.

<!-- test:native -->
```ruby
require 'circt/dsl'
require 'circt/sim/gates'
require 'circt/sim/rust'

class BitCell < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :d
  input :clk
  output :q
  sequential(clock: :clk) { q <= d }
end

design = CIRCT.compile(BitCell, frontend: :ruby, top: 'Cell')
netlist = CIRCT::Synth::Lower.from_components(design)
gates = CIRCT::Sim::Native::Netlist::Simulator.new(
  netlist, lanes: 1, backend: :interpreter
)
begin
  CIRCT::Session.open(design, backend: :interpreter) do |rtl|
    [1, 0, 1].each do |value|
      rtl.poke(:d, value).step(:clk).expect(:q, value)
      gates.poke('Cell.d', value)
      gates.tick
      raise 'gate mismatch' unless gates.peek('Cell.q') == rtl.peek(:q)
    end
  end
  puts 'gates and RTL match'
ensure
  gates.close
end
```

```text
gates and RTL match
```

The two simulators advance the clock differently. `gates.tick` moves the gate version forward by one cycle, while `rtl.step(:clk)` drives the clock low and then high. The register has no reset, so its starting value is unknown and the program compares only after the first write.

A few more methods are useful in longer tests:

- `input_names` and `output_names` list the pins.
- `stats` reports the number of nets, gates, flip-flops and lanes.
- `run_ticks(n)` advances many cycles while the inputs stay the same.

The gate simulator has the same choice of `:interpreter`, `:jit` and `:compiler` as other engines, along with `:auto`. If you [compare speeds](./performance-tuning.md), record which one you used.

Gate simulation checks logic, not timing. To find out how fast the circuit can run on a real chip, use the timing report from the [target's own tools](../synthesis/fpga-workflows.md).

**Reference** · [Gate netlists and simulation](../reference/gate-level.md)
