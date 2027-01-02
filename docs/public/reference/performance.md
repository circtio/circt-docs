---
title: "Simulation performance"
tags:
  - reference
  - simulation
  - performance
---

This page helps you choose an engine, run the project's benchmarks and understand their results. To measure and speed up your own simulation step by step, see [Measure and improve speed](../simulation/performance-tuning.md). For results that were measured earlier, see [Past benchmark results](./benchmark-results.md).

<a id="execution-backends"></a>

## Choose an engine

Engines that run faster usually take longer to start. For a short test, a quick start matters more. For millions of cycles, the running speed does.

| Engine | What happens before the first clock cycle | Good for |
| --- | --- | --- |
| Ruby component | Almost nothing | Small tests where you look at many signals |
| Native interpreter | Loads the model | Short runs |
| Native JIT | Creates machine code in memory | Medium runs |
| Native compiler | Compiles a library, and reuses it in later runs | Long runs, or many runs of one design |
| Gate engines | Convert the design to gates | [Many small tests at once](./gate-level.md#how-values-are-packed) |
| Verilator | Exports Verilog, and compiles a C++ program | Long runs, and checking the exported Verilog |
| Arcilator | Compiles the design with LLVM | Long runs, and comparing with another engine |

<a id="choose-a-backend-by-total-time"></a>

### Compare the total time

The time for a run is roughly the starting time plus the number of cycles divided by the speed.

> **Example:** one engine saves 3 microseconds in every cycle, but needs 3 seconds longer to start. It becomes worthwhile after about one million cycles.

If you run the same model many times, use the starting time of the later runs, because the compiled library is reused.

Make sure that you compare the same unit. One step can be a clock cycle, a whole processor instruction or, in the gate engines, one cycle in each of 64 copies.

### Install the engines

[Development environment](../installation/dev-environment.md) explains how to install the compiler, Verilator 5.048 and the native engines. To build and check only one native engine, name it, as in this example:

```sh
bundle exec rake 'native:build[ir_compiler]' 'native:check[ir_compiler]'
```

| Name | Engine |
| --- | --- |
| `ir_interpreter`, `ir_jit`, `ir_compiler` | The native engines |
| `netlist_interpreter`, `netlist_jit`, `netlist_compiler` | The gate engines |
| `isa_simulator` | The MOS 6502 emulator |

Without a name, all of them are built or checked.

<a id="benchmarks"></a>

## Run the benchmarks

Run these in the [workspace](https://github.com/circtio/circt-workspace/blob/main/Rakefile). Keep the quotation marks, because some shells treat square brackets as special.

```sh
RHDL_BENCH_LANES=8 RHDL_BENCH_CYCLES=1000 bundle exec rake 'bench:native[gates]'
RHDL_BENCH_BACKENDS=interpreter bundle exec rake 'bench:native[mos6502,1000]'
RHDL_BENCH_BACKENDS=interpreter bundle exec rake 'bench:native[apple2,1000]'
```

The form is `bench:native[name,count]`. `RHDL_BENCH_BACKENDS` chooses the engines, separated by commas. The names differ from the ones on the [command line](./cli.md#run-an-example-system), so copy them from this table.

| Name | What it runs | Default count | Engines you can choose |
| --- | --- | --- | --- |
| `gates` (default) | A tiny circuit in the gate interpreter | `RHDL_BENCH_CYCLES`, or 100,000 cycles, with `RHDL_BENCH_LANES`, or 64 lanes | None |
| `cpu8bit` | An endless loop on CPU8 | 5,000,000 cycles | `compiler`, `arcilator_gpu` |
| `mos6502` | A game on the 6502 processor | 5,000,000 cycles | `interpreter`, `jit`, `compiler`, `verilator` |
| `apple2` or `ir` | The same game on the whole Apple II | 5,000,000 cycles | `interpreter`, `jit`, `compiler`, `verilator`, `arcilator` |
| `gameboy` | A game on the Game Boy, with `pop.gb` | 1,000 frames | None. Compares the compiler with Verilator. |
| `riscv` | The start of xv6 | 100,000 cycles | `compiler`, `verilator`, `circt` |

> [!NOTE]
> An engine can be skipped if it isn't installed, or if a file is missing. The interpreter is also skipped above 100,000 cycles in `mos6502` and `apple2`. Check the status of each engine before you compare the speeds, and check that they all stopped in the same state.

<a id="saved-execution-plans"></a>

### Measure starting and loading times

[This benchmark](https://github.com/circtio/circt-workspace/blob/main/script/benchmark_circt.rb) measures how long it takes to create and load a model. It needs the native compiler. Each run uses an empty temporary directory, so that nothing is reused from an earlier one.

```sh
for design in counter cpu8 mos6502; do
  cache=$(mktemp -d) || exit 1
  TMPDIR="$cache" bundle exec ruby script/benchmark_circt.rb "$design" || exit 1
  rm -rf "$cache"
done
```

| Result | What it measures |
| --- | --- |
| `format`, `input_bytes`, `mlir_bytes` | The format and size of the model, and the size of the MLIR |
| `cold_ms`, `warm_ms` | Time to create the model, the first time and when repeated |
| `first_load_ms`, `cached_load_ms` | Time to load it, the first time and when repeated |
| `ticks_ms` | Time for 100,000 cycles without a program |
| `peak_mib` | Most memory used by the Ruby process, not including the compiler. Linux only. |

<a id="historical-comparison"></a>
<a id="compiling-large-register-banks"></a>

For numbers measured earlier, see [Past benchmark results](./benchmark-results.md).

<a id="native-trace-buffers"></a>

## What recording a waveform costs

Recording slows a simulation down, and the finished waveform takes up memory. Measure the two separately. This program runs a counter twice, first without and then with recording. It needs the [native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines).

<!-- test:native -->
```ruby
require 'benchmark'
require 'circt/components'
require 'circt/sim/rust'

design = CIRCT.compile(CIRCT::HDL::Counter, frontend: :ruby, top: 'Count')
model = CIRCT::Backends.default.build(design, backend: :interpreter)
n = 64
CIRCT::Session.open(model) do |sim|
  raise 'trace unavailable' unless sim.capabilities.include?(:trace)
  sim.poke(:en, 1).poke(:up, 1).poke(:load, 0).poke(:d, 0)
  [false, true].each do |capture|
    sim.reset(:rst, clock: :clk)
    sim.trace if capture
    seconds = Benchmark.realtime { n.times { sim.step(:clk) } }
    vcd = nil
    finish = capture ? Benchmark.realtime { vcd = sim.finish_trace } : nil
    sim.expect(:q, n & 255)
    raise 'trace missing' if capture && !vcd.include?('$enddefinitions')
    p traced: capture, ticks: n, run_s: seconds, finish_s: finish, bytes: vcd&.bytesize
  end
end
```

Your times will be different. If a waveform is very large, record only the part you need, and let go of the text as soon as you've written it to a file.

## Browser benchmarks

These measure the [web simulator](./web-simulator.md). The Apple II and RISC-V benchmarks use Bun. The Game Boy benchmark uses Chromium without a window.

```sh
bundle exec rake 'bench:web[apple2,10000]'
RHDL_BENCH_BACKENDS=compiler,arcilator,verilator bundle exec rake 'bench:web[riscv,100000]'
bundle exec rake 'bench:web[gameboy,3]'
```

| Name | What it runs | Default |
| --- | --- | --- |
| `apple2` | A game on the Apple II | 5,000,000 cycles |
| `riscv` | The start of xv6 | 100,000 cycles |
| `gameboy` | Level 1 of a game, with the display | 3 samples |

If you choose engines with `RHDL_BENCH_BACKENDS` and one of them is missing or fails, the benchmark ends with an error.

The Game Boy benchmark reports two speeds. `rawFps` is the simulation alone. `uiFps` also includes drawing the screen, so it's what someone using the simulator would see.

### Compare Apple II runs at a bus event

Two engines can report the same number of cycles and still be at different points in the program. They don't start counting at the same moment: Verilator and Arcilator run some extra clock cycles during reset that the compiler skips. After 10,000 cycles, for example, the compiler was at address `0xB816` and the other two at `0xB822`. When the compiler was given the same extra cycles, all three agreed.

To check that two engines behave the same, begin at an event that you can recognize in both, such as the first instruction read from `0xB82A`. From there, compare the address, direction and data of each bus transfer.

<a id="game-boy-presentation-timing"></a>

## Measure the Game Boy display

A real Game Boy shows about 59.73 frames per second. [This benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_live_bench.ts) selects **Normal** speed to check whether the web simulator keeps up. The separate throughput benchmark uses **Max**. Build the web application and install Chromium first.

```sh
(cd web && bun run bench:gameboy:live 180 24 30)
(cd web && bun run bench:gameboy:live 600 24 native)
(cd web && bun run bench:gameboy:tabs 600 24 01)
```

| Command | What it checks |
| --- | --- |
| First | 180 frames at 30 frames per second, after a warm-up of 24 |
| Second | 600 frames at the original speed, and whether the clock drifts |
| Third | What each panel of the simulator costs, with recording off and on |

A fourth argument chooses the engine: `verilator` (the default), `arcilator` or `compiler`. A target of `0` only reports the speed, without requiring one.

| Result | What it means |
| --- | --- |
| `modelFps` | Frames simulated per second |
| `submittedFps`, `observedFps` | Different frames sent to the screen, and actually shown |
| `directFps` | Speed of the same game without waiting for the screen |
| `simulatedMs`, `clockSpanMs` | Time spent simulating, and the total time |
| `clockLagMs`, `display.waitingForClock` | If the first is positive, or the second is high, the simulation was too slow for the screen |
| `display.afterClock`, `idleCallbacks` | Screen updates that had nothing new to show. Normal on a screen faster than the Game Boy. |
| `stats.intervalsMs`, `p95FrameMs`, `longestFrameMs` | Time between new frames. High values mean that playback isn't smooth, even if the average is good. |
| `latency` | Time from pressing a key until the hardware, and then the game, notices |

For the third command, `01` measures with recording off and then on. `0110` and `01101001` repeat this in different orders, which makes the result more reliable. To measure only some panels, add their names, such as `vcdTab`.

<a id="profiling"></a>

## Find out what is slow

1. **Keep everything else the same.** Use the same model, tool versions, computer, program and stopping point. Make sure that the final state proves that the work was really done.
2. **Separate starting from running.** If the first start is slow, look at the compiler. If every start is slow, look at the size of the model and whether it's reused.
3. **Measure without looking.** Run many cycles without reading any signals, then again with your usual checks and recording. If the difference is large, the checks are the slow part.
4. **Include conversion.** With the gate engines, count the time needed to pack and unpack the values.
5. **In the browser,** try closing panels, turning off recording and changing how many cycles run between updates.
