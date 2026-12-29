---
title: "Probes, breakpoints and trace timing"
tags:
  - reference
  - simulation
  - debugging
---

For a Ruby component, `circt/debug` exposes the wire objects, their transitions and a scheduler with callbacks. For a compiled model, [`CIRCT::Session`](./simulation.md) records evaluations and commits through the backend. For an embedded model, [inspect a waveform sample](../tools/embedding.md) to read past values while retaining the live state.

## Stop on a counter value

This example stops just after the third rising edge. The clock starts low. At the breakpoint the first two clock periods are complete, `current_cycle` is 2, `clk` is still high and `q` has already reached 3.

Run the examples with `ruby example.rb` after installing the [SDK](../installation/ruby-sdk.md), or run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib example.rb` from the workspace root.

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

A breakpoint reports a match. Calling `pause` in the handler stops `run`. The final half step returns the clock to zero before the next run. Calling `resume` only clears the pause flag.

## Scheduler and signal lookup

[`DebugSimulator`](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/debug_simulator.rb) inherits the Ruby simulator's component list, clocks, dependency graph and `time`. Each registered clock toggles once per half step. `current_cycle` has different meanings in a bounded run and manual stepping.

| Call | Sample and breakpoint timing |
| --- | --- |
| `run(n)` | Starts snapshot recording. Sets `current_cycle` to the zero-based loop index. After the first tick, propagates, takes a snapshot and checks breakpoints. Calls `on_break` on a hit. If still running, invokes the optional step callback and yields `sim, index` to the run block. Performs the second tick, propagates, captures again and increments `time`. Stops snapshot recording on normal return. |
| `step_cycle` | Increments `current_cycle`, performs two ticks with propagation, advances `time` and checks breakpoints at the end. |
| `step_half_cycle` | Performs one tick with propagation and checks breakpoints. Leaves both counters unchanged. |
| `step` | Inherited propagation step. Initializes the dependency graph and settles dirty components without toggling clocks. |
| `reset` | Sets simulator time and clock wires to zero. Component state, breakpoint counts and histories survive. Drive the design's reset pin explicitly. Create a fresh clock for a known initial phase and edge count. |

Manual half and full steps check breakpoint predicates even while paused. They can invoke a watch's own callback. Only `run` dispatches `on_break` and `on_step`. Call `enable_step_mode` to receive `on_step.call(sim)` after the breakpoint check in each uninterrupted iteration. `disable_step_mode` suppresses that callback.

- `signal_state` returns an integer for every registered input and output, keyed by `"component.pin"`. `dump_state` includes the scheduler counters, pause status, ports and breakpoint list.
- `get_signal(path)` splits at the last dot, matches the component's exact instance name and returns an output or input value. A missing component or port returns `nil`.
- `probe(dut, :name)` searches outputs, inputs and internal signals in that order. `probe(wire)` takes a wire directly. Both return a `SignalProbe` and register it with `sim.waveform`. An unresolved wire raises `ArgumentError`.

## Breakpoints and watchpoints

`add_breakpoint { |s| s.current_cycle >= 5 }` installs a predicate. Passing a callable as the first argument selects that callable. With no arguments or block the predicate always succeeds. `watch(wire, type: ..., value: ...)` installs a [wire predicate](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/watchpoint.rb). An optional watch block receives the simulator immediately upon a match.

| Type | Predicate on the sampled wire |
| --- | --- |
| `:change` (default) | Differs from the previous check |
| `:rising_edge`, `:falling_edge` | Exactly 0 to 1 or 1 to 0 |
| `:equals`, `:not_equals` | Equal or unequal to `value:` |
| `:greater`, `:less` | Strict unsigned comparison with `value:` |

A watch exposes `wire`, `watch_type`, `watch_value` and a human-readable `description`. An unknown type never matches. Change and edge watches start from the value at registration and remember the value each time they are checked. A pulse entirely between checks goes unseen. In particular, `run` samples a clock that starts low only in its high phase. A level condition can match repeatedly while a signal holds its value.

The first match in registration order ends the scan. Later watches miss that sample. Inspect `sim.breakpoints`, `point.id`, `point.enabled` and `point.hit_count`. `disable!` and `enable!` suspend and restore a predicate. `reset!` clears only its hit count. Remove a point by object or numeric ID with `remove_breakpoint`, or remove all with `clear_breakpoints`.

## Probe history and snapshots

[`SignalProbe.new(wire, name: 'data')`](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/signal_probe.rb) attaches a listener immediately. It exposes `name`, `width`, `wire` and `current_value`. Its `history` is an append-ordered array of time and integer pairs.

| Event | Stored time |
| --- | --- |
| A wire change calls `record_change(value)` | Wall-clock seconds from `Time.now.to_f` |
| `record_at(time, value)` | Caller-supplied time. Omitting the value reads the wire. |
| `WaveformCapture#capture_snapshot` | Integer sample number, starting at zero and increasing by `time_step` (1) |

`transitions` counts stored entries including repeated snapshots. `value_at(t)` scans forward until the first timestamp greater than `t` and returns the last value seen, initially zero. It assumes ordered timestamps. Mixing wall-clock events with snapshot numbers violates that assumption.

`disable!` suspends writes to history, `enable!` resumes writes and `clear!` erases the entries. `current_value` still reads the wire when disabled. For a deterministic trace, disable recording during the updates and enable it only for explicit samples.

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

[`WaveformCapture`](https://github.com/circtio/circt-rb/blob/main/gems/circt-debug/lib/rhdl/debug/waveform_capture.rb) keeps a `probes` hash keyed by name. Pick unique names. `remove_probe(name)` removes that entry. The wire still has its listener, so disable a discarded probe to stop further recording. `start_recording` resets the sample number. `stop_recording` stops explicit snapshots. Neither operation erases history or disables change listeners. Call `clear_all` before a new run to empty the current probes and reset the sample number.

## VCD and text output

`probe.to_waveform(width: 60, time_range: 0..10)` draws a single bit as levels, or a bus as change markers and hexadecimal values. `capture.display(width: 80)` labels every trace. With no samples or zero duration the probe reports that condition.

`capture.to_vcd(timescale: '1ns')` returns a Value Change Dump string. It declares wires under `top`, replaces dots in names with underscores and uses the first stored value or zero for each initial value. Event times are sorted, multiplied by 1,000 and truncated to integers. With `1ps` in the example, consecutive snapshots appear 1 ns apart. This is a chosen display scale. No physical delays were simulated.

Open `address.vcd` with `gtkwave address.vcd`, expand `top` and add `ram_addr`. Sample 1 retains the previous address. The next sample changes it to seven.

For a compiled model, check `sim.capabilities.include?(:trace)`. A `trace` block clears prior events, enables signal capture, records each `evaluate` and `commit` and stops capture on exit. Without a block, pair `trace` with `finish_trace`. See the [register trace](../tools/debugging.md#record-a-register-trace-in-vcd) for a complete compiled run with source locations.

## Terminal controls

The [terminal debugger](./cli.md#terminal-debugger) command `bundle exec circt tui --list` lists components. `bundle exec circt tui sequential/counter --signals outputs` opens a display with signal and waveform panels, a console and breakpoint counts. The [CLI launcher](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/tasks/tui_task.rb) adds the component to the display. To schedule a clock and resolve signal paths, supply a simulator with the clock and component registered.

In the counter example, keep the setup through `dut.set_input(:rst, 0)`. In an interactive terminal, load `circt/tui`, create `ui = CIRCT::TUI::SimulatorTUI.new(sim)`, call `ui.add_component(dut, signals: :all)` and then `ui.run`. The display also accepts `:inputs`, `:outputs` or an array of signal symbols. The UI installs its own break and step callbacks.

| Key | Operation |
| --- | --- |
| **Space**, **n** | Full step, half step |
| **r**, **c**, **s** | Start or continue automatic full steps, or stop them |
| **R** | Reset scheduler time and clear waveform history |
| **j**, **k**, down or up | Scroll the signal list |
| **w**, **b** | Start entering a watch or breakpoint command |
| **h**, **?**, **q** | Help or quit |

The terminal resolves a signal against the first registered component whose name matches the supplied path or ends with its component portion. Use full instance names to avoid ambiguous suffixes. Press the colon key for [command mode](https://github.com/circtio/circt-rb/blob/main/gems/circt-tui/lib/rhdl/tui/simulator_tui.rb). Enter submits the line and Escape cancels.

| Command | Operation |
| --- | --- |
| `list`, `print count.q` | List registered ports or read a path in decimal, hexadecimal and binary |
| `set count.en 1` | Write and propagate. Integers accept decimal and the `0x`, `0b` and `0o` prefixes. |
| `run 20`, `step` | Bounded run (default 100 cycles) or one full step |
| `watch count.q change` | Watch a change. For one-bit signals use `rising_edge` or `falling_edge`. The parser passes the type only. Use the Ruby API for a comparison value. |
| `break 20`, `break` | Match a cycle index of at least 20 or add an unconditional match |
| `delete 2`, `clear breaks` | Remove an ID or the full set of predicates |
| `clear waves`, `clear log` | Clear probe history or console output |
| `export count.vcd` | Write VCD. The default filename is `waveform.vcd`. |
| `help`, `quit` | Open help or exit the interface |

Automatic full steps update hit counts. A bounded `run` also logs matches through the UI's callback. For a guaranteed stop at the matching sample, use the explicit `pause` callback in the [counter test](#stop-on-a-counter-value).
