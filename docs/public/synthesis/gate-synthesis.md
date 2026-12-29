---
title: "Gate synthesis"
tags:
  - synthesis
  - gates
  - ruby
---

Synthesis lowers word-level operations to gates, nets and state cells. Inspect the resulting netlist to count storage bits, identify the logic that drives a carry and trace connections from ports to gates.

## Lower a full adder

After [compiler setup](../installation/dev-environment.md), run `bundle exec ruby netlist.rb`. This example needs the synthesis library and the compiler. The optional gate simulator comes later.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/synth'

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
ir = CIRCT::Synth::Lower.from_components(design)
p ir.inputs
p ir.outputs
p ir.gates.map(&:type).tally
p nets: ir.net_count, flip_flops: ir.dffs.length
raise 'unexpected state' unless ir.dffs.empty? && ir.sr_latches.empty?

ir.schedule.each do |index|
  gate = ir.gates.fetch(index)
  puts "#{gate.type} #{gate.inputs.inspect} -> #{gate.output}"
end
File.write('adder.netlist.json', ir.to_json)
```

In the pinned build the full adder has eight nets and five gates. Each value in `inputs` and `outputs` lists the net numbers for one port. Find `Add.cout` and follow its net back through the scheduled operations. Select `cout` in the full adder to inspect the carry.

<div data-lab="adder"></div>

## Lowering rules and netlist fields

The [synthesis adapter](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/synthesis.rb) prepares the verified module hierarchy for CIRCT Synth. It can preserve simple logic primitives. Arithmetic and comparisons may lower to AND-inverter networks. State cells, array access and feedback require their own handling. A schedule orders the resulting combinational gates.

| Netlist field | Meaning |
| --- | --- |
| `gates` | Operation type, input net numbers, output net and any constant |
| `dffs` | Data and output nets, clock, enables, reset and initial values |
| `sr_latches` | Set, reset, enable and complementary state outputs |
| `clock_inputs` | Input clocks recognized by the simulator |
| `schedule` | Gate indices in evaluation order |

`CIRCT::Synth::IR.from_json` reloads the serialized netlist. Keep this format distinct from compiler bytecode, a native execution plan and a physical cell library. A logical gate count cannot predict timing, area or FPGA lookup-table count by itself.

## Batch reports

From the workspace, `bundle exec circt gates --stats` reports component statistics. `--export` generates netlist files and `--simcpu` selects the example datapath. For an individual module, the Ruby API above lets you choose the output file and inspect failures directly.

Next, [apply all eight input combinations simultaneously](../simulation/gate-level-simulation.md) and compare a stateful circuit with its RTL session.

## Find the drivers of sum and carry

Adding two single bits gives an even-or-odd sum bit and a carry bit. The sum is high when the operands differ. Carry is high only when both are one. A full adder also accepts a carry from the column to its right.

Set carry-in to zero to reproduce the two-input half adder in the full-adder lab.

<div data-lab="adder"></div>

The lowered representation stores a number for each wire. This example finds the gate that produces each output net. The numbers can change between compiler versions, so the test uses the named ports.

Set up the [compiler environment](../installation/dev-environment.md). Save `drivers.rb` at the workspace root and run `bundle exec ruby drivers.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/synth'

design = CIRCT.compile(CIRCT::HDL::HalfAdder, frontend: :ruby, top: 'Half')
net = CIRCT::Synth::Lower.from_components(design)
drivers = net.gates.to_h { |gate| [gate.output, gate] }
net.outputs.each do |pin, wires|
  gate = drivers.fetch(wires.fetch(0))
  p [pin, gate.type, gate.inputs]
end
raise 'unexpected state' unless net.dffs.empty?
```

The two outputs have separate logic. Notice how each references the input nets. Wider arithmetic can be decomposed into a much larger network during lowering.

### Read the result at the right level

| Measure | Answers |
| --- | --- |
| `net.gates.size` | How many logical operations remain? |
| `net.dffs.size` | How many flip-flop records represent state? |
| `net.schedule` | In what order can the combinational gates evaluate? |
| Device timing report | Does the mapped and routed design meet the requested clock? |

A logical netlist is useful for [packed gate simulation](../simulation/gate-level-simulation.md). For FPGA resource use and clock timing, run the [device toolchain](fpga-workflows.md).

**Reference** · [Gate-level execution](../reference/gate-level.md)
