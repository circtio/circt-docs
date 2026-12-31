---
title: "Measure and improve speed"
tags:
  - simulation
  - performance
  - ruby
---

A simulation spends time in two places: preparing the model, and running it. Preparation takes longest in a short test, while running takes longest when you boot an operating system. Measure the two separately, so that you improve the part that matters.

## Measure a repeatable workload

This program builds a counter, warms up with 32 cycles and then times 1,000 cycles, five times over. After each one it checks the counter's final value, so a fast but wrong run can't go unnoticed. Save it as `measure.rb` and run `bundle exec ruby measure.rb` after [building the native engines](../installation/dev-environment.md#build-the-native-simulation-engines).

<!-- test:native -->
```ruby
require 'benchmark'
require 'circt/components'
require 'circt/sim/rust'

design = CIRCT.compile(CIRCT::HDL::Counter, frontend: :ruby, top: 'Count')
backend = :interpreter
model = nil
build_s = Benchmark.realtime do
  model = CIRCT::Backends.default.build(design, backend: backend)
end

n = 1_000
runs = CIRCT::Session.open(model) do |sim|
  sim.poke(:en, 1).poke(:up, 1).poke(:load, 0).poke(:d, 0)
  sim.reset(:rst, clock: :clk)
  32.times { sim.step(:clk) }
  Array.new(5) do
    sim.reset(:rst, clock: :clk)
    seconds = Benchmark.realtime { n.times { sim.step(:clk) } }
    sim.expect(:q, n & 255)
    seconds
  end
end
puts "#{backend}, model #{model.model_id[0, 8]}"
puts format('build: %.3f s', build_s)
puts "run: #{(n / runs.sort[2]).round} cycles per second (median)"
```

One run printed this. Your numbers will differ.

```text
interpreter, model c7edcf4e
build: 0.106 s
run: 30845 cycles per second (median)
```

The running speed includes the Ruby calls made for each clock cycle.

To get a fair comparison between `:interpreter`, `:jit` and `:compiler`, change only `backend:`. Keep the design, inputs, number of cycles, computer and tracing settings the same. Also check whether the model was built from scratch, because a second build can reuse cached files. Use a new temporary directory if you want to measure a build with no cache.

<a id="identify-simulation-bottlenecks"></a>

## Find out what is slow

| What you notice | What to try |
| --- | --- |
| Most of the time goes into starting up | Reopen a [saved model](../architecture/artifacts.md) instead of building it again. |
| The test reads every pin on every clock edge | Check only the final value and a few signals, then measure again. |
| Many independent inputs go through the same logic | Test them together in [gate simulation lanes](./gate-level-simulation.md). |
| The browser is slow to draw | Close the waveform and memory panels, and increase **UI interval (cycles)** to redraw less often. |
| A board is slow to respond to **Pause** | Reduce **Cycles per frame**, so that each batch finishes sooner. |

When you report a speed, say what you counted. One processor instruction can take several clock cycles, and one Game Boy frame covers thousands. [Embedded circuits](../tools/embedding.md) may step by instruction, memory access or frame, so their step counts can't be compared with clock cycles.

If a faster engine gives a wrong answer, find the first clock edge where it differs. Before changing the design, save the inputs, the model IDs and a short [waveform](../tools/debugging.md).

**Reference** · [Simulation performance](../reference/performance.md)
