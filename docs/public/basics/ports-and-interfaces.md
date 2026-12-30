---
title: "Ports and interfaces"
tags:
  - basics
  - ruby
  - interfaces
---

A port is a pin on a component, with a direction and a width. This guide shows how to connect components through their ports, how to group signals that belong together, and how to declare several identical ports at once.

## Connect an AND gate to an inverter

A NAND gate gives the opposite of AND, so you can build one from an AND gate followed by an inverter. The component below contains one of each. Save it as `nand.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby nand.rb`.

```ruby
require 'circt/components'
require 'circt/test'

class NandPair < CIRCT::Component
  input :left
  input :right
  output :value
  instance :both, CIRCT::HDL::AndGate
  instance :invert, CIRCT::HDL::NotGate
  port :left => [:both, :a0]
  port :right => [:both, :a1]
  port [:both, :y] => [:invert, :a]
  port [:invert, :y] => :value
end

dut = NandPair.new('pair')
vectors = [0, 1].product([0, 1]).map do |a, b|
  { inputs: { left: a, right: b }, outputs: { value: 1 ^ (a & b) } }
end
results = CIRCT::Test.check(dut, vectors)
puts "NAND outputs: #{results.map { |row| row[:value] }.join(' ')}"
```

```text
NAND outputs: 1 1 1 0
```

Each `instance` line places a component inside this one. Each `port` line is a wire, read from left to right. A single name such as `:left` is one of this component's own pins, and a pair such as `[:both, :a0]` is a pin on an instance. The third `port` line connects one gate directly to the other, so that signal never appears on the outside.

To set an instance's parameters, add them after the class name in `instance`. Every input must have exactly one driver, so if two signals could supply it, use a `mux` to choose between them.

## Group ready/valid signals

Hardware blocks often pass data using a **ready/valid handshake**. The sender drives `data` and raises `valid` when it has something to send. The receiver raises `ready` when it has room. A byte moves on each clock edge where both are high.

A **bundle** declares those three signals once so that you can reuse them. Its directions are written from the sender's side.

```ruby
require 'circt/dsl'

class Stream < CIRCT::Sim::Bundle
  field :data, width: 8, direction: :output
  field :valid, width: 1, direction: :output
  field :ready, width: 1, direction: :input
end

class Sink < CIRCT::Component
  output_bundle :rx, Stream
  input :space
  output :accept

  behavior do
    rx_ready <= space
    accept <= rx_valid & space
  end
end

sink = Sink.new('sink')
sink.set_input(:rx_data, 42)
sink.set_input(:rx_valid, 1)
[0, 1].each do |space|
  sink.set_input(:space, space)
  sink.propagate
  accepted = sink.get_output(:accept)
  raise 'handshake' unless accepted == space
  puts "space #{space}: accept #{accepted}"
end
```

```text
space 0: accept 0
space 1: accept 1
```

The receiver uses `output_bundle`, which flips every direction, so `rx_valid` becomes an input and `rx_ready` an output. A sender would use `input_bundle`, which keeps the directions as declared. The names are easy to mix up, so check the resulting pins when you connect two components. The [bundle tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/hdl/bundle_spec.rb) cover nested fields and direction changes.

While `valid` is high and `ready` is low, the sender must keep its data unchanged. The bundle doesn't enforce this, so it's worth testing.

<a id="index-repeated-pins"></a>

## Declare several identical ports

Use `input_vec` and `output_vec` to declare a numbered group of ports, and `vec` for internal signals. This example takes two byte-wide inputs and joins them into a 16-bit word.

```ruby
require 'circt/dsl'

class JoinBytes < CIRCT::Component
  input_vec :lane, count: 2, width: 8
  output :word, width: 16
  behavior { word <= cat(lane_1, lane_0) }
end

joiner = JoinBytes.new('pack')
joiner.set_input(:lane_0, 0x34)
joiner.set_input(:lane_1, 0x12)
joiner.propagate
raise 'byte order' unless joiner.get_output(:word) == 0x1234
puts format('0x%04X', joiner.get_output(:word))
```

```text
0x1234
```

`input_vec :lane, count: 2` creates two pins named `lane_0` and `lane_1`. Bundle fields are named the same way, such as `rx_data`. A compiled model uses these joined names too, so check them before writing a test for it. A [hierarchy diagram](../tools/diagrams.md) can help you spot crossed connections.

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md)
