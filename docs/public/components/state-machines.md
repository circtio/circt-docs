---
title: "State machines"
tags:
  - components
  - sequential
  - ruby
---

A finite state machine turns a protocol into a small set of transitions. Consider a controller with a request and a completion pulse. Once busy, it must ignore later requests until the transaction completes. The initial state is idle.

| Current state | Inputs at the rising edge | Next state |
| --- | --- | --- |
| Idle | `start = 1` | Busy |
| Idle | `start = 0` | Idle |
| Busy | `done = 1` | Idle |
| Busy | `done = 0` | Busy |

## Describe the transition table

The state machine helper connects named states, outputs and transitions. A transition tests its input on the edge. The first satisfied transition wins. Outputs belong to the current state, so every state here sets `busy`.

```ruby
# transaction.rb
require 'circt/dsl'
require 'circt/test'

class Transaction < CIRCT::SequentialComponent
  include CIRCT::DSL::StateMachine
  input :clk
  input :rst
  input :start
  input :done
  output :busy

  state_machine clock: :clk, reset: :rst do
    state :idle, value: 0 do
      output busy: 0
      transition to: :active, when_cond: :start
    end
    state :active, value: 1 do
      output busy: 1
      transition to: :idle, when_cond: :done
    end
    initial_state :idle
  end
end

def check_transaction(dut)
  rows = [[1, 0, 0, 0], [0, 1, 0, 1], [0, 1, 0, 1], [0, 1, 1, 0]]
  vectors = rows.flat_map do |rst, start, done, busy|
    pins = { rst: rst, start: start, done: done }
    [{ inputs: pins.merge(clk: 0), outputs: {} },
     { inputs: pins.merge(clk: 1), commit: true, outputs: { busy: busy } }]
  end
  CIRCT::Test.check(dut, vectors)
end

check_transaction(Transaction.new('table'))
```

Save this as `transaction.rb`. Run it with the [Ruby interpreter](../installation/getting-started.md). The final row asserts both `start` and `done`. Because the controller was already busy, only `done` decides the next state.

`output_state` can expose the encoding on an output. For a simulation model, `after: n` counts rising edges in a state and `when_cond:` also accepts a Ruby predicate. Model delays explicitly as counters when you intend to export. Arbitrary Ruby predicates cannot travel through the compiler.

## Make the state register explicit

For a compiled controller, express the table as a register and next-state logic. Save this second file beside the first. Both implementations use an active-high asynchronous reset and the same tests.

```ruby
require_relative 'transaction'

class BusyBit < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :clk
  input :rst
  input :start
  input :done
  output :busy

  sequential clock: :clk, reset: :rst, reset_kind: :async,
             reset_values: { busy: 0 } do
    busy <= mux(busy, ~done, start)
  end
end

check_transaction(BusyBit.new('register'))
```

For a controller with more states, declare a wider state register. Use `case_select` to choose the next value and set a default recovery state. Check reset during a transaction, a completion that arrives early and a request held across the return to idle.

The [CPU8 control unit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/control_unit.rb) makes similar decisions during fetch, decode, execution and memory access. [Step through its first program](../showcase/8bit-cpu.md) and compare retired instructions with clock cycles.

## One pulse per request

A one-bit controller can turn a long request into a single event. The key is remembering whether the current high level has already been accepted.

If a producer holds request high for three clocks, a simple level check observes three requests. Remembering the previous level makes the first sampled high level special. A low level arms the controller again.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Sample</span><small>Current request bit</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Remember</span><small>Previous level in a register</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Report</span><small>One registered pulse</small></div>
  </div>
</figure>

Both assignments read the old state at the active edge. The output pulse is one only when the new input is high and the previous sample was low.

Set up the [workspace](../installation/getting-started.md). Save `pulse.rb` at the workspace root and run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib pulse.rb`.

```ruby
require 'circt/dsl'

class OnePulse < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :clk
  input :rst
  input :request
  output :previous
  output :pulse

  sequential clock: :clk, reset: :rst, reset_kind: :sync,
             reset_values: { previous: 0, pulse: 0 } do
    previous <= request
    pulse <= request & ~previous
  end
end

dut = OnePulse.new('edge')
actual = [0, 1, 1, 1, 0, 1, 0].each_with_index.map do |bit, n|
  dut.set_input(:request, bit)
  dut.set_input(:rst, n.zero? ? 1 : 0)
  [0, 1].each do |clk|
    dut.set_input(:clk, clk)
    dut.propagate
  end
  dut.get_output(:pulse)
end
raise 'pulse width' unless actual == [0, 1, 0, 0, 0, 1, 0]
```

The input was high on four edges. Two pulses emerged. The first low sample between requests returns the controller to the armed state.

### Write the transition table first

| Previous | Request | Next previous | Pulse |
| --- | --- | --- | --- |
| 0 | 0 | 0 | 0 |
| 0 | 1 | 1 | 1 |
| 1 | 0 | 0 | 0 |
| 1 | 1 | 1 | 0 |

This design assumes the request is synchronous to the input clock. Mechanical switches and asynchronous inputs require additional conditioning. For a controller that waits for a completion signal, see the [transaction example](#describe-the-transition-table).

**Reference** · [Ruby DSL](../reference/ruby-dsl.md) · [Component behavior](../reference/components.md)
