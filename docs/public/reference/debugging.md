---
title: "Debugging API"
tags:
  - reference
  - simulation
  - debugging
---

This page describes the Ruby debugger: breakpoints, probes that remember a signal's values, and waveform files. Load it with `require 'circt/debug'`. It works with components that run directly in Ruby. For a first example, see [Debug a circuit](../tools/debugging.md).

For a compiled model, use [`trace`](#waveforms-and-text-output) on the simulation session instead. [Run the examples](../installation/getting-started.md#run-the-examples) explains how to run the code below.

## Stop on a counter value

This program runs a counter and stops when it reaches 3, which is just after the third time the clock rises. Cycles are numbered from 0, so `current_cycle` is 2 at that point, and the clock is still high.

```ruby
require 'circt/components'
require 'circt/debug'

sim = CIRCT::Debug::DebugSimulator.new
clk = sim.add_clock(CIRCT::Sim::Clock.new('clk'))
dut = sim.add_component(CIRCT::HDL::Counter.new('count'))
CIRCT::Component.connect(clk, dut.inputs.fetch(:clk))
dut.set_input(:en, 1)
dut.set_input(:up, 1)
dut.set_input(:rst, 1)
dut.propagate
dut.set_input(:rst, 0)

q = sim.probe(dut, :q)
stop = sim.watch(q.wire, type: :equals, value: 3)
sim.on_break = lambda do |s, point|
  raise 'unexpected stop' unless point == stop
  s.pause
end

sim.run(10)
raise 'no stop' unless sim.paused? && stop.hit_count == 1
raise 'wrong phase' unless [sim.time, sim.current_cycle, clk.get] == [2, 2, 1]
raise 'wrong value' unless sim.get_signal('count.q') == 3
puts sim.dump_state

sim.remove_breakpoint(stop)
sim.step_half_cycle
sim.resume
sim.run(1)
raise 'failed to advance' unless q.current_value == 4
```

```text
=== Simulation State ===
Time: 2  Cycle: 2  Paused: true

count:
  Inputs:
    clk: 1 (0b1)
    rst: 0 (0b0)
    en: 1 (0b1)
    up: 1 (0b1)
    load: 0 (0b0)
    d: 0x00 (0)
  Outputs:
    q: 0x03 (3)
    tc: 0 (0b0)
    zero: 0 (0b0)

Breakpoints: 1
  #1: count.q == 3 (enabled, hits: 1)
```

A breakpoint doesn't stop the simulation by itself. It calls your `on_break` handler, and `pause` is what stops `run`. To continue, the program first finishes the current cycle with `step_half_cycle`, so that the clock is low again. `resume` only allows the simulator to run again and doesn't run anything.

<a id="scheduler-and-signal-lookup"></a>

## Run and step

[`DebugSimulator`](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/debug_simulator.rb) works like the [ordinary Ruby simulator](./simulation.md#run-components-with-a-clock), with these ways to move forward.

| Method | What it does | When breakpoints are checked |
| --- | --- | --- |
| `run(n)` | Runs `n` cycles, or until something calls `pause` | While the clock is high |
| `step_cycle` | Runs one whole cycle | At the end, when the clock has gone low and high once |
| `step_half_cycle` | Changes the clock once | After the change |
| `step` | Lets the logic settle without moving the clock | Never |
| `reset` | Sets the simulator's time and clocks to zero | Never |

`reset` doesn't reset your circuit, and it keeps breakpoint counts and recorded values. Use the circuit's reset pin, and create a new clock if you want to start again completely.

### What happens in each cycle of `run`

1. `current_cycle` is set to the number of the cycle, starting from 0.
2. The clock changes for the first time, and the logic settles.
3. The waveform recorder takes a sample.
4. Breakpoints are checked. If one matches, `on_break` is called.
5. If the simulation is now paused, `run` stops here, with the clock still high.
6. Otherwise `on_step` is called, if you have turned it on, and then the block you passed to `run`, with the simulator and the cycle number.
7. The clock changes back, and the logic settles.
8. The recorder takes a second sample.
9. `time` goes up by one.

Only `run` calls `on_break` and `on_step`. To use `on_step`, call `enable_step_mode` first. The two manual step methods do check breakpoints, and call a watch's own block, even while the simulation is paused.

### Read signals

| Method | What it returns |
| --- | --- |
| `get_signal('count.q')` | The value of one pin, or `nil` if there is no such component or pin |
| `signal_state` | The values of all pins, by name |
| `dump_state` | Text with all pins, breakpoints and counters |
| `probe(dut, :name)`, `probe(wire)` | A [probe](#remember-a-signals-values) that remembers the signal's values. Raises `ArgumentError` if the signal isn't found. |

## Breakpoints and watchpoints

A **breakpoint** tests any condition you write, such as `add_breakpoint { |s| s.current_cycle >= 5 }`. Without a block, it matches every time.

A **watch** tests one wire: `watch(wire, type: …, value: …)`. If you give it a block, the block runs on every match.

| `type:` | Matches when the wire |
| --- | --- |
| `:change` (default) | Is different from the last check |
| `:rising_edge`, `:falling_edge` | Has gone from 0 to 1, or from 1 to 0 |
| `:equals`, `:not_equals` | Equals `value:`, or doesn't |
| `:greater`, `:less` | Is above or below `value:`, as an unsigned number |

Three things can make a watch behave differently from what you expect:

- **Signals are checked only at certain moments.** If a signal changes and changes back between two checks, the watch doesn't notice. `run` checks only while the clock is high, so watching the clock itself for an edge won't work.
- **Only the first match counts.** Breakpoints are checked in the order you added them, and checking stops at the first match.
- **`:equals` can match many times.** It matches on every check for as long as the signal keeps that value.

A misspelled `type:` isn't an error, and never matches.

| To | Use |
| --- | --- |
| See all breakpoints | `sim.breakpoints`. Each has an `id`, `enabled`, `hit_count` and, for a watch, a `description`. |
| Turn one off or on | `point.disable!`, `point.enable!` |
| Set its count to zero | `point.reset!` |
| Remove one, or all | `sim.remove_breakpoint(point)`, `sim.clear_breakpoints` |

<a id="probe-history-and-snapshots"></a>

## Remember a signal's values

A [probe](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/signal_probe.rb) keeps a list of a wire's values in `history`. Each entry is a time and a value. Where the time comes from depends on how the value was recorded.

| Recorded by | Time |
| --- | --- |
| The wire changing | The time of day, in seconds |
| `record_at(time, value)` | The time you pass |
| `capture_snapshot` on a `WaveformCapture` | The number of the sample: 0, 1, 2 and so on |

> [!WARNING]
> Don't mix the time of day with sample numbers. The entries end up in the wrong order, and `value_at` and the exported waveform are then wrong. To record only samples, call `disable!` on the probe while signals change and `enable!` just before each sample, as in this example.

```ruby
require 'circt/debug'

bus = CIRCT::Sim::Wire.new('addr', width: 8)
capture = CIRCT::Debug::WaveformCapture.new
probe = capture.add_probe(bus, name: 'ram.addr')
probe.disable!
capture.start_recording
[4, 4, 7].each do |address|
  bus.set(address)
  probe.enable!
  capture.capture_snapshot
  probe.disable!
end
capture.stop_recording

raise 'sample ordering' unless probe.history == [[0, 4], [1, 4], [2, 7]]
raise 'hold' unless probe.value_at(1) == 4
vcd = capture.to_vcd(timescale: '1ps')
raise 'sample interval' unless vcd.lines.map(&:chomp).include?('#2000')
File.write('address.vcd', vcd)
```

A probe has these methods.

| Method | What it does |
| --- | --- |
| `current_value`, `name`, `width`, `wire` | Describe the wire as it is now |
| `value_at(t)` | Returns the recorded value at time `t`, or 0 if nothing was recorded by then |
| `transitions` | Counts the entries, including samples that repeat a value |
| `disable!`, `enable!` | Stop and start recording |
| `clear!` | Erases the recorded values |

A [`WaveformCapture`](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/waveform_capture.rb) records several probes together.

| Method | What it does |
| --- | --- |
| `add_probe(wire, name:)` | Adds a probe. Give each a different name. |
| `start_recording`, `stop_recording` | Allow samples or stop them. Starting begins again from sample 0, but keeps the old entries. |
| `capture_snapshot` | Takes a sample of every probe |
| `clear_all` | Erases everything. Call it before starting a new recording. |
| `remove_probe(name)` | Removes a probe. It goes on recording by itself, so call `disable!` on it as well. |

<a id="vcd-and-text-output"></a>

## Waveforms and text output

For a quick look in the terminal, `probe.to_waveform(width: 60, time_range: 0..10)` draws one signal and `capture.display(width: 80)` draws them all.

`capture.to_vcd(timescale: '1ns')` returns a waveform in the [VCD](./glossary.md#vcd) format. Write it to a file and open it in a viewer, for example with `gtkwave address.vcd`. The signals are under `top`, and a dot in a name becomes an underscore, so the example's signal is called `ram_addr`.

Each sample is 1,000 time units apart. In the example the unit is `1ps`, so samples appear 1 ns apart. That is only a choice of scale for the display, because the simulator doesn't model real delays.

With a compiled model, call `trace` on the session. It records every `evaluate` and `commit` inside its block and returns the VCD text. Not every engine can do this, so check `sim.capabilities.include?(:trace)`. For a complete example see [Record a waveform](../tools/debugging.md#record-a-waveform).

## Terminal controls

The terminal debugger shows a component's signals, waveforms and breakpoints in a text window. There are two ways to open it.

**From the command line.** `bundle exec circt tui sequential/counter` opens a library component. `bundle exec circt tui --list` shows which ones you can open. This only displays the signals. The component has no clock, and commands that name a signal don't work.

**From Ruby.** This gives you all the features. Take the [counter example](#stop-on-a-counter-value) up to and including `dut.set_input(:rst, 0)`, add the lines below and run it in a terminal.

```text
require 'circt/tui'

ui = CIRCT::TUI::SimulatorTUI.new(sim)
ui.add_component(dut, signals: :all)
ui.run
```

`signals:` can also be `:inputs`, `:outputs` or a list of names. The debugger replaces any `on_break` and `on_step` handlers you have set.

| Key | What it does |
| --- | --- |
| **Space** | Run one cycle |
| **n** | Run half a cycle |
| **r** or **c** | Run continuously |
| **s** | Stop |
| **R** | Set the simulator's time to zero and erase the waveforms |
| **j**, **k** or the arrow keys | Scroll the list of signals |
| **w**, **b** | Begin typing a watch or breakpoint command |
| **:** | Begin typing any [command](https://github.com/circtio/circt-rb/blob/main/gems/circt-tui/lib/rhdl/tui/simulator_tui.rb). Enter runs it and Escape cancels. |
| **h** or **?** | Help |
| **q** | Quit |

| Command | What it does |
| --- | --- |
| `list` | List all pins |
| `print count.q` | Show a value in decimal, hexadecimal and binary |
| `set count.en 1` | Change an input. You can write numbers such as `0x1f` and `0b101`. |
| `run 20`, `step` | Run a number of cycles (100 if you leave it out), or one |
| `watch count.q change` | Watch a signal. The other types are `rising_edge` and `falling_edge`. To compare with a value, use Ruby. |
| `break 20` | Match from cycle 20 onwards. Without a number, it always matches. |
| `delete 2`, `clear breaks` | Remove one breakpoint or all of them |
| `clear waves`, `clear log` | Erase the waveforms or the messages |
| `export count.vcd` | Save a waveform. The default name is `waveform.vcd`. |
| `help`, `quit` | Open help or leave |

Always use the full name of a component. A partial name can match the wrong one.

> [!NOTE]
> In the terminal, a breakpoint counts its matches but doesn't stop the simulation. If you need it to stop at an exact point, call `pause` from Ruby as in the [counter example](#stop-on-a-counter-value).
