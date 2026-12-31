---
title: "Generate circuit variants with Ruby"
date: 2025-01-22
tags:
  - introduction
  - ruby
  - dsl
---

Hardware projects often need the same circuit in several sizes. Because a component here is a Ruby class, an ordinary Ruby method can build each size from a single definition, and the same test can check all of them. That is the main reason to describe hardware in Ruby.

This example builds a two-bit counter and a three-bit counter from one method. The two-bit counter starts again from zero after four counts, and the three-bit counter after eight.

<a id="parameterize-the-counter-width"></a>

## Build two counters from one method

Save this as `counter.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby counter.rb`.

```ruby
require 'circt/dsl'

def counter(bits)
  Class.new(CIRCT::SequentialComponent) do
    include CIRCT::DSL::Behavior
    include CIRCT::DSL::Sequential

    input :clk
    input :rst
    output :q, width: bits

    sequential clock: :clk, reset: :rst, reset_kind: :sync,
               reset_values: { q: 0 } do
      q <= q + lit(1, width: bits)
    end
  end
end

[2, 3].each do |bits|
  dut = counter(bits).new('counter')
  samples = 6.times.map do |cycle|
    dut.set_input(:rst, cycle.zero? ? 1 : 0)
    [0, 1].each do |level|
      dut.set_input(:clk, level)
      dut.propagate
    end
    dut.get_output(:q)
  end
  puts "#{bits} bits  #{samples.join(' ')}"
end
```

```text
2 bits  0 1 2 3 0 1
3 bits  0 1 2 3 4 5
```

The first rising clock edge resets both counters. Four counts later the two-bit counter wraps from `11` to `00`, while the three-bit counter still has room and moves on to `100`.

<a id="elaboration-and-simulation"></a>

## What Ruby decides and what the circuit decides

Ruby runs first and builds the circuit. This step is called **elaboration**, and it is where `bits` fixes the width of the output and of the constant 1. Once the circuit exists, its width can't change.

The circuit then runs one clock edge at a time. The `sequential` block describes what happens on each edge, and the loop at the end of the program is the testbench that supplies those edges. Run ten cycles instead of six and you will see the three-bit counter wrap too.

The Ruby SDK uses this pattern in its own [counter tests](https://github.com/circtio/circt-rb/blob/main/test/counter_vectors.rb), which record the inputs and expected outputs so that the same cases can also check compiled models.

<a id="counter-rollover-in-the-simulator"></a>

## Watch a counter wrap in the browser

This counter has four bits, so it goes from `1111` back to `0000` on the sixteenth count. Compare the samples just before and after that edge.

<div data-lab="counter"><a hidden href="https://circt.io/embed/v1/index.html?demo=counter&view=inspect">Open this circuit on circt.io</a></div>

Next, add an enable input in [Build your first circuit](../installation/first-circuit.md), or see how a processor uses a counter to [step through a program](https://circt.io/books/digital-logic/boxes-full-of-instructions/#keeping-your-place).

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md)
