---
title: "Debug a circuit"
tags:
  - tools
  - debug
  - simulation
---

When a circuit gives a wrong answer, look for the **first** moment a signal goes wrong and work back to whatever drives it. This page shows four ways to do that: recording a waveform, watching one signal from Ruby, stepping in a terminal, and using a simulator in the browser.

The example is a register with an enable input. Suppose it seems to change while `en` is low. Looking at `d`, `en`, `clk` and `q` together tells you whether the inputs arrived at the wrong time or the register itself is wrong.

<a id="record-a-register-trace-in-vcd"></a>

## Record a waveform

A waveform shows how each signal changes over time. This program saves one as a VCD (Value Change Dump) file, which any waveform viewer can open. In the middle step it offers the value 99 while `en` is low, so the output should stay at 42.

[Build the native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines) first, then save this as `trace.rb` and run `bundle exec ruby trace.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/rust'

design = CIRCT.compile(CIRCT::HDL::Register, frontend: :ruby, top: 'Reg')
CIRCT::Session.open(design, backend: :interpreter, debug: true) do |sim|
  raise 'trace unavailable' unless sim.capabilities.include?(:trace)
  sim.reset(:rst, clock: :clk)
  vcd = sim.trace do |dut|
    dut.poke(:en, 1).poke(:d, 42).step(:clk).expect(:q, 42)
    dut.poke(:en, 0).poke(:d, 99).step(:clk).expect(:q, 42)
    dut.poke(:en, 1).step(:clk).expect(:q, 99)
  end
  raise 'invalid VCD' unless vcd.include?('$enddefinitions')
  File.write('register.vcd', vcd)
  puts 'Wrote register.vcd'
end
```

```text
Wrote register.vcd
```

Open the file in a waveform viewer and line up `clk`, `en` and `q`. The times in the file only show the order of events. They don't tell you how long a signal would take to travel through a real chip.

- The recording stops when the block ends, even if a check fails.
- To start and stop it yourself, call `trace` without a block and `finish_trace` later.
- `debug: true` makes the compiler remember [where each signal came from](../architecture/artifacts.md), so a failed check can name the Ruby file and line.

<a id="attach-a-signal-probe-in-ruby"></a>

## Watch one signal from Ruby

If you only care about one signal, attach a **probe** to it. This works directly on a Ruby component. Save this as `probe.rb` and [run it](../installation/getting-started.md#run-the-examples) with `bundle exec ruby probe.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/debug'

adder = CIRCT::HDL::FullAdder.new('add')
capture = CIRCT::Debug::WaveformCapture.new
probe = capture.add_probe(adder.outputs.fetch(:sum), name: 'sum')
capture.start_recording
[0, 1, 0].each do |bit|
  adder.set_input(:a, bit)
  adder.propagate
  capture.capture_snapshot
  raise 'wrong sum' unless probe.current_value == bit
end
capture.stop_recording
File.write('sum.vcd', capture.to_vcd)
changes = probe.history.map(&:last).chunk_while { |a, b| a == b }.map(&:first)
puts "sum went #{changes.join(' -> ')}"
```

```text
sum went 0 -> 1 -> 0
```

A probe can tell you the signal's current value, its history and its value at an earlier time with `value_at(time)`. For more control, `DebugSimulator` can run a block when a signal changes (`watch`) or stop when a condition is true (`add_breakpoint`). Record only the cycles around the failure, so that the output stays easy to read.

<a id="terminal-debugger-controls"></a>

## Step through a circuit in the terminal

Run `bundle exec circt tui sequential/counter` to see a component's pins in a terminal. To step a circuit with a clock, [start the debugger from Ruby](../reference/debugging.md#terminal-controls) so that you can tell it which signal is the clock.

| Key | Action |
| --- | --- |
| **Space** | Run one clock cycle |
| **n** | Run half a cycle |
| **r** or **c** | Run continuously |
| **s** | Stop |
| **R** | Reset |
| **:** | Type a command |
| **?** and **q** | Show help, and quit |

After pressing the colon key, start with `list` to see the full name of each signal. Then you can use these commands.

| Command | Action |
| --- | --- |
| `set <path> 0x2A` | Change an input |
| `print <path>` | Show a value |
| `watch <path> change` | Notice changes. `rising_edge` and `falling_edge` also work. |
| `break 20` | Add a breakpoint at a cycle number |
| `delete <id>` | Remove a breakpoint |
| `export trace.vcd` | Save the recording |

> [!NOTE]
> The terminal records when a breakpoint was hit, but doesn't stop at that exact point. If you need an exact stop, pause the simulator from an `on_break` callback in Ruby.

<a id="check-a-register-in-the-browser"></a>

## Debug a register in the browser

You can try the same techniques on this register.

1. Set `rst=0`, `en=1` and `d=42`, and step once.
2. In **Waveforms**, select **Mark** and then **Live**, so that you can compare this moment with later ones.
3. Set `en=0` and `d=99`, and step again. In **Trace**, `d` has changed but `q` is still 42.
4. Under **Probe**, select `q`, enter `42` and choose **Check**.
5. Set `en=1`, enter `99` and choose **Run until**. The next clock edge loads the byte and stops the simulation.

<div data-lab="register"><a hidden href="https://circt.io/embed/v1/index.html?demo=register&view=inspect">Open this circuit on circt.io</a></div>

**Tests** runs the register's own test suite on a separate copy, so it doesn't disturb your session. The larger [browser simulator](../simulation/browser-simulation.md) has breakpoints and recordings for whole computers.

**Reference** · [Debugging API](../reference/debugging.md)
