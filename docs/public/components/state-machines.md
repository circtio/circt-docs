---
title: "State machines"
tags:
  - components
  - sequential
  - ruby
---

A state machine is a circuit that is always in one of a few named states, and moves between them when its inputs meet a condition. It's the usual way to control anything that happens in steps.

This guide uses a controller that handles one job at a time. It starts idle. A `start` signal makes it busy, and it then ignores further `start` signals until `done` arrives.

| Current state | Input at the clock edge | Next state |
| --- | --- | --- |
| Idle | `start = 1` | Busy |
| Idle | `start = 0` | Idle |
| Busy | `done = 1` | Idle |
| Busy | `done = 0` | Busy |

It helps to write this table before any code, because it makes you decide what every state does with every input. You can [run every example](../installation/getting-started.md#run-the-examples) here with plain Ruby.

<a id="describe-the-transition-table"></a>

## Write the states in Ruby

The state machine helper lets you write the table almost directly. Each `state` lists its output values and the transitions that leave it. If more than one transition applies, the first one wins. Save this as `transaction.rb` and run `ruby transaction.rb`.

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
  results = CIRCT::Test.check(dut, vectors)
  puts "busy: #{results.values_at(1, 3, 5, 7).map { |row| row[:busy] }.join(' ')}"
end

check_transaction(Transaction.new('table'))
```

```text
busy: 0 1 1 0
```

The last test sets `start` and `done` together. The controller was already busy, so only `done` matters and it returns to idle.

Use `output_state` to expose the current state and `after: n` to wait for a number of clock edges. The workspace compiler generates a counter for the delay. It also preserves the priority of transitions and retains any output omitted by a state. Use a signal for `when_cond:` when you plan to compile. A Ruby `Proc` can still run in the reference interpreter.

With the [native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines) built, run the same checks on generated hardware.

<!-- test:compiled -->
```ruby
require_relative 'transaction'
require 'circt/sim/rust'

design = CIRCT.compile(Transaction, frontend: :ruby, fresh: true)
CIRCT::Session.open(design, backend: :interpreter) { |sim| check_transaction(sim) }
```

<a id="make-the-state-register-explicit"></a>

## Write a state machine you can compile

You can also describe the same controller with a register and ordinary logic. With only two states, one bit is enough. Save this second file as `busy_bit.rb` beside the first one and run `ruby busy_bit.rb`. It reuses the same checks.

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

```text
busy: 0 1 1 0
busy: 0 1 1 0
```

Loading `transaction.rb` runs its check first, so you see two matching lines, one for each version.

With more states, use a wider register and choose the next state with `case_select`. Its default is a good place to recover to a safe state. Besides the normal sequence, test a reset in the middle of a job, a `done` that arrives early and a `start` that stays high after the job ends.

The [CPU8 control unit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/control_unit.rb) is a larger example that steps through fetching, decoding and running each instruction. You can [watch it run a program](../showcase/8bit-cpu.md).

<a id="one-pulse-per-request"></a><a id="write-the-transition-table-first"></a>

## Turn a long signal into one pulse

If a request signal stays high for three clock edges, a circuit that only checks its level sees three requests. To count it once, remember what the signal was on the previous edge and react only when it changes from low to high.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Sample</span><small>Current request bit</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Remember</span><small>Previous level in a register</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Report</span><small>One registered pulse</small></div>
  </div>
</figure>

| Previous | Request now | Pulse | Remembered for next time |
| --- | --- | --- | --- |
| 0 | 0 | 0 | 0 |
| 0 | 1 | 1 | 1 |
| 1 | 0 | 0 | 0 |
| 1 | 1 | 0 | 1 |

Save this as `pulse.rb` and run `ruby pulse.rb`.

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
puts "pulse: #{actual.join(' ')}"
```

```text
pulse: 0 1 0 0 0 1 0
```

The request was high on four edges but produced only two pulses, one for each time it went high. Both assignments use the values from before the edge, so `pulse` still sees the old `previous`.

This circuit assumes that the request changes in step with the same clock. A push button or a signal from another clock needs extra circuitry to synchronize it first.

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md) · [Component behavior](../reference/components.md)
