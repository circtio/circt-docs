---
title: "Gate synthesis"
tags:
  - synthesis
  - gates
  - ruby
---

Gate synthesis breaks a design down into simple gates, the wires between them and the flip-flops that store its state. The result is called a **netlist**. Use it to count storage bits, to see how much logic an operation needs or to trace which gate drives an output.

You need the compiler, so [set up the development environment](../installation/dev-environment.md) first.

<a id="find-the-drivers-of-sum-and-carry"></a>

## Find the gate behind each output

A half adder has two outputs, and each one comes from a single gate. The sum is 1 when the inputs differ, and the carry is 1 when both are 1. This program finds those gates. Save it as `drivers.rb` and run `bundle exec ruby drivers.rb`.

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

```text
["Half.sum", :xor, [0, 1]]
["Half.cout", :and, [0, 1]]
```

In a netlist, every wire has a number. Each line of output shows a pin, the type of gate that drives it and the numbers of that gate's input wires. Wire numbers can change between compiler versions, so look things up by pin name as this program does.

You can see the same thing in the simulator. Set the carry input to zero and the full adder behaves like a half adder.

<div data-lab="adder"><a hidden href="https://circt.io/embed/v1/index.html?demo=adder&view=inspect">Open this circuit on circt.io</a></div>

<a id="lower-a-full-adder"></a>

## List every gate in a design

This program lists all the gates in a full adder, in the order in which they can be evaluated, and saves the netlist as JSON. Save it as `netlist.rb` and run `bundle exec ruby netlist.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/synth'

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
ir = CIRCT::Synth::Lower.from_components(design)
puts "inputs #{ir.inputs.keys.join(', ')}", "outputs #{ir.outputs.keys.join(', ')}"
puts "#{ir.gates.size} gates, #{ir.net_count} wires, #{ir.dffs.size} flip-flops"
raise 'unexpected state' unless ir.dffs.empty? && ir.sr_latches.empty?

ir.schedule.each do |index|
  gate = ir.gates.fetch(index)
  puts "#{gate.type} #{gate.inputs.inspect} -> #{gate.output}"
end
File.write('adder.netlist.json', ir.to_json)
```

```text
inputs Add.a, Add.b, Add.cin
outputs Add.sum, Add.cout
5 gates, 8 wires, 0 flip-flops
xor [0, 1] -> 5
and [0, 1] -> 6
xor [5, 2] -> 3
and [2, 5] -> 7
or [6, 7] -> 4
```

Each of the last five lines is a gate, with the numbers of its input wires and its output wire. To trace the carry, find the wire number of `Add.cout`, then find the gate that outputs that number, and repeat with its inputs.

A larger operation, such as adding two bytes, can turn into many more gates than you might expect. Some are rewritten entirely as AND gates and inverters.

<a id="lowering-rules-and-netlist-fields"></a><a id="read-the-result-at-the-right-level"></a>

## What a netlist contains

| Field | Contents | Question it answers |
| --- | --- | --- |
| `gates` | Each gate's type, input wires and output wire | How many logic operations are there? |
| `dffs` | Flip-flops, with their data, clock, enable, reset and starting values | How many bits does the design store? |
| `sr_latches` | Latches, with their set, reset and enable inputs | Does the design have storage without a clock? |
| `clock_inputs` | The inputs that are used as clocks | What clocks does the simulator need? |
| `schedule` | The order in which to evaluate the gates | Which gates depend on which? |

A gate count can't tell you how large or fast the circuit will be on a real chip. An FPGA uses lookup tables instead of individual gates, and its speed also depends on wiring. For those answers, read the reports from the [device's own tools](./fpga-workflows.md).

To load a saved netlist, use `CIRCT::Synth::IR.from_json`. This JSON file is only for netlists, and isn't interchangeable with a compiled model or an execution plan.

<a id="batch-reports"></a>

## Report on many components

From the workspace, you can create reports for the whole library:

- `bundle exec circt gates --stats` prints gate and flip-flop counts for each component.
- `bundle exec circt gates --export` writes a netlist file for each component.
- `bundle exec circt gates --simcpu` writes netlists for the parts of the example CPU.

> [!WARNING]
> `circt gates` can finish successfully even if some components failed. Look for `ERROR` lines in its output and check the number of exported components.

Next, [simulate the gates](../simulation/gate-level-simulation.md) and test all eight inputs of the full adder at once.

**Reference** · [Gate netlists and simulation](../reference/gate-level.md)
