---
title: "Test circuits with RSpec"
tags:
  - basics
  - testing
  - ruby
---

A small circuit has few enough input combinations that you can test every one of them. A full adder, which adds three one-bit numbers, has only eight. This guide lists those eight cases once, runs them directly and then runs them again as an RSpec test.

## Generate all eight input vectors

A **test vector** is one set of inputs together with the outputs you expect. Save this as `adder_vectors.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby adder_vectors.rb`.

```ruby
# adder_vectors.rb
require 'circt/components'
require 'circt/test'

VECTORS = [0, 1].repeated_permutation(3).map do |a, b, cin|
  total = a + b + cin
  { inputs: { a: a, b: b, cin: cin },
    outputs: { sum: total & 1, cout: total >> 1 } }
end

if $PROGRAM_NAME == __FILE__
  adder = CIRCT::HDL::FullAdder.new('add')
  results = CIRCT::Test.check(adder, VECTORS)
  raise 'missed a case' unless results.size == 8
  puts "#{results.size} cases passed"
end
```

```text
8 cases passed
```

The expected answers come from ordinary Ruby addition, not from copying the circuit's logic, so the test would still catch a mistake in how the gates are arranged. When a case fails, `CIRCT::Test.check` reports its position in the list (counting from zero), the inputs, the name of the wrong output, and the expected and actual values.

## Run the vectors with RSpec

RSpec comes with the workspace, so [set up the development environment](../installation/dev-environment.md) first. Save this as `adder_spec.rb` beside the first file and run `bundle exec rspec adder_spec.rb --format documentation`.

<!-- test:compiled -->
```ruby
require 'rspec/autorun'
require_relative 'adder_vectors'

RSpec.describe CIRCT::HDL::FullAdder do
  it 'matches all three-input sums' do
    dut = described_class.new('dut')
    results = CIRCT::Test.check(dut, VECTORS)
    expect(results.size).to eq(8)
    expect(results.last).to eq(sum: 1, cout: 1)
  end
end
```

The last case adds three ones. The answer is 3, or `11` in binary, so both the sum and the carry are 1. You can check that case in the simulator: set A and B to 1, then switch the carry input `cin` on and off. The sum follows `cin` while the carry output stays high.

<div data-lab="adder"><a hidden href="https://circt.io/embed/v1/index.html?demo=adder&view=inspect">Open this circuit on circt.io</a></div>

<a id="vector-fields-and-clock-semantics"></a>

## Write vectors for clocked circuits

`CIRCT::Test.check` works with a Ruby component or with a compiled [simulation session](../simulation/rtl-simulation.md). Each vector can have three fields.

| Field | Meaning |
| --- | --- |
| `inputs` | Pin names and the values to set. Pins you leave out keep their previous values. |
| `outputs` | The pins to check. Pins you leave out are not checked, so include every output that matters. |
| `commit` | For a compiled session, set this to `true` on each vector where a clock edge should update state. A Ruby component doesn't need it. |

To test a register, counter or memory, use one vector for the low clock level and another for the high level, so that each pair produces a rising edge. Cover reset, a cycle where the value should hold, and cases where two controls are active at once. [Regression and compatibility tests](../tools/verification.md) has a complete example that compares two engines.

**Reference** · [Simulation API](../reference/simulation.md) · [Debugging API](../reference/debugging.md)
