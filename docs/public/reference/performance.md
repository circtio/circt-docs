---
title: "Simulation benchmarks and trace costs"
tags:
  - reference
  - simulation
  - performance
---

A ten-cycle regression and a guest operating system boot spend time in different parts of the simulator. Measure model preparation, session startup, execution and result collection independently. Keep the final state or a short trace with the timing results. A faster run that skipped work has no useful speedup.

## Execution backends

| Path | Work before the first clock | What to measure |
| --- | --- | --- |
| Ruby component | Construct an instance and wire it into the reference simulator | Input propagation, callbacks and debugging overhead. Suitable for a small test with frequent Ruby access. |
| Native IR interpreter | Load a word-level execution plan into a native interpreter | Dispatch cost and calls across the Ruby boundary. Useful for short runs on an existing model. |
| Native IR JIT | Generate machine code with Cranelift | Generation time and warm throughput for the actual design. |
| Native IR compiler | Generate specialized code, compile it and load the library | First and cached loads separately. A series of runs can reuse the compiled result. |
| Gate interpreter, JIT or compiler | Lower the circuit, schedule primitive gates and initialize packed lanes | Clocks per second, lanes per clock and packing overhead. Record the [SIMD mode](./gate-level.md). |
| Verilator | Export RTL and compile a C++ simulation | Build time, host-to-device data exchange and sustained clocks. Useful for checking an exported design. |
| Arcilator | Prepare the CIRCT representation and compile the lowered model with LLVM | Lowering and link time, followed by execution of the same vectors as another RTL engine. |

[Install the compiler and native runtimes](../installation/dev-environment.md). A workspace can build one extension and verify that it loads, for example `bundle exec rake 'native:build[ir_compiler]' 'native:check[ir_compiler]'`. The target names are `ir_interpreter`, `ir_jit`, `ir_compiler`, `netlist_interpreter`, `netlist_jit`, `netlist_compiler` and `isa_simulator`. The last target runs the MOS 6502 instruction model. Omitting the target builds or checks all extensions.

Run `bundle exec rake deps:verilator` from the workspace and [select the pinned release](../installation/dev-environment.md#install-verilator-5048). Confirm that `verilator --version` reports **5.048**. Arcilator comparisons need `firtool`, `arcilator` and `llc` on the executable path. Use the matched versions from `bundle exec rake deps:circt`. Record the versions, CPU, available SIMD instructions and host load before comparing revisions.

### Choose a backend by total time

For `N` clocks, estimate `total = setup + N / rate`. If one engine saves 3 microseconds per clock and adds 3 seconds of setup, the extra setup pays for itself after about one million clocks. Recompute with cached setup time when several runs share a model. The [measurement guide](../simulation/performance-tuning.md) shows how to check the final count and collect a median.

Timing units matter. A gate tick can evaluate many independent lanes. A CPU instruction can require many ticks. A board runner can batch a fixed number of peripheral clocks per CPU cycle. Preserve that ratio when comparing boards and report the unit counted by the harness.

## Benchmarks

Run the [workspace Rake tasks](https://github.com/circtio/circt-workspace/blob/main/Rakefile) at the repository root. Quote the whole task name to prevent the shell from expanding brackets. In these examples the interpreter runs the selected native workloads.

```sh
RHDL_BENCH_LANES=8 RHDL_BENCH_CYCLES=1000 bundle exec rake 'bench:native[gates]'
RHDL_BENCH_BACKENDS=interpreter bundle exec rake 'bench:native[mos6502,1000]'
RHDL_BENCH_BACKENDS=interpreter bundle exec rake 'bench:native[apple2,1000]'
```

The native form is `bench:native[scope,count]`. The [benchmark task](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/benchmark_task.rb) uses a comma-separated `RHDL_BENCH_BACKENDS` filter only on the scopes indicated below. Use the filter keys exactly as shown. In particular, the [board CLI](./cli.md#runner-modes) uses different spellings for several engines.

| Scope | Default count and workload | Filter keys |
| --- | --- | --- |
| `gates` | Default scope. Inverter feeding a D flip-flop with feedback. Uses `RHDL_BENCH_CYCLES` (100,000) and `RHDL_BENCH_LANES` (64) in place of the positional count. Reports ticks per second. | Fixed gate interpreter |
| `cpu8bit` | 5,000,000 cycles of a jump to address zero in `FastHarness`. Default batch size 4,096. | `compiler`, `arcilator_gpu` or its alias `gpu` where supported |
| `mos6502` | 5,000,000 cycles of the CPU with a memory bridge, AppleIIGo ROM and the Karateka memory dump. | `interpreter`, `jit`, `compiler`, `verilator` |
| `apple2` or `ir` | 5,000,000 cycles on the Apple II system with the same guest workload. | `interpreter`, `jit`, `compiler`, `verilator`, `arcilator` |
| `gameboy` | 1,000 frames of the local `pop.gb` fixture. Each frame is 154 lines of 456 dots. | Fixed compiler and Verilator comparison |
| `riscv` | 100,000 cycles of a single-cycle core booting xv6 with a filesystem image. | `compiler`, `verilator`, `circt` |

The MOS 6502 and Apple II tasks skip the interpreter above 100,000 cycles. Missing fixtures may produce an early diagnostic, and unavailable engines can be skipped. Read the status of every requested engine before comparing the rate column. Separate initialization from execution and verify that the terminal PC or other observed state agrees at the same stopping point.

## Saved execution plans

The [plan benchmark](https://github.com/circtio/circt-workspace/blob/main/script/benchmark_circt.rb) accepts `counter`, `cpu8` or `mos6502`. Build `ir_compiler` first. Give each run an empty temporary directory to isolate the generated native libraries. The benchmark creates its own model cache inside that directory.

```sh
for design in counter cpu8 mos6502; do
  cache=$(mktemp -d) || exit 1
  TMPDIR="$cache" bundle exec ruby script/benchmark_circt.rb "$design" || exit 1
  rm -rf "$cache"
done
```

| JSON field | Measurement |
| --- | --- |
| `format`, `input_bytes`, `mlir_bytes` | Runtime payload format and size, plus source MLIR size. `rhdp` identifies the binary plan. The payload size excludes the manifest, debug maps and native library. |
| `cold_ms`, `warm_ms` | First export and median of five repeats. The script checks each repeat against the original MLIR and payload. |
| `first_load_ms`, `cached_load_ms` | First native load and median of three cached loads with the payload already in memory. |
| `ticks_ms` | Median of five runs. Each includes a reset and 100,000 ticks without loading a program or ROM. |
| `peak_mib` | Parent process high-water resident memory from Linux `/proc/self/status`, when available. Compiler child processes have their own peaks. |

### Historical comparison

The following medians compare JSON at `0fc3d6f8` with a binary plan at `ff604f1a` in the original RHDL benchmark. The experiment alternated revisions for 12 pairs on one pinned AMD EPYC 7763 CPU with Ubuntu 24.04, Ruby 3.3.14, Rust 1.101.0 and CIRCT `firtool-1.143.0`. Every invocation had a fresh temporary directory. The arrows give the two medians in that order.

| Design | Input bytes | Cold export ms | Repeat export ms | First load ms | Cached load ms | 100k ticks ms | Peak MiB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Counter | 2,561 → 733 | 208 → 244 | 1.31 → 0.69 | 80 → 80 | 0.32 → 0.19 | 1.43 → 1.40 | 48.8 → 47.3 |
| CPU8 | 82,272 → 22,600 | 270 → 306 | 30.98 → 8.48 | 211 → 187 | 3.96 → 1.64 | 14.40 → 14.44 | 52.0 → 49.6 |
| MOS 6502 | 513,395 → 86,695 | 581 → 621 | 207.06 → 47.55 | 1,313 → 1,392 | 21.57 → 6.92 | 58.59 → 54.34 | 74.3 → 65.7 |

The binary plan reduced payload size by 71–83%. Cold export took another 36–40 ms. It included reading the verified hierarchy in a host process, writing a plan and manifest and checking their hashes. Repeat export and cached load were substantially cheaper. CPU8 tick time barely changed. On the MOS 6502, waiting for the first native load cost an additional 79 ms.

A separate profile on an AMD EPYC 9V74 measured nine fresh processes per design. The host read includes process startup and conversion to Ruby objects. Source locations added by the emitter account for part of the MLIR size difference. For small designs, include the manifest in storage estimates.

| Design | MLIR bytes, earlier → later | Location bytes | Median host read ms | Plan plus manifest bytes |
| --- | --- | ---: | ---: | ---: |
| Counter | 1,352 → 1,527 | 175 | 32.3 | 2,413 |
| CPU8 | 57,969 → 65,059 | 3,968 | 48.1 | 24,748 |
| MOS 6502 | 495,626 → 511,674 | 11,976 | 138.5 | 90,573 |

## Compiling large register banks

Every register must sample its inputs from the same pre-edge state. The [native compiler](https://github.com/circtio/circt-runtime/blob/main/ir/ir_compiler/src/core.rs) divides the scheduled sampler into functions of at most 256 inputs. They fill their original slots in the next-state buffer. The simulator commits after all samples are ready. Shared expressions may be repeated in several functions, so a larger source file can require less memory to compile.

The [SPARC64 matrix](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc64/runners/ir_runner_mlir_opt_matrix_spec.rb) exercised a regenerated design with 6,914 compiled register inputs. The host handled the remaining slots, including wide values. The following historical trial used one AMD EPYC 7763, the same MLIR, empty compiler caches, optimization level 2 and 64 code generation units. Compile time and memory cover a single cold compiler process for each variant. Clock time is the median of three runs.

| Inputs per function | Functions | Source bytes | Compile s | Peak GiB | 4,096 clocks s |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 1 | 6,347,605 | 881.74 | 14.78 | 2.093 |
| 256 | 28 | 7,891,935 | 219.10 | 1.05 | 2.071 |
| 512 | 14 | 7,287,677 | 201.22 | 1.17 | 2.076 |
| 1,024 | 7 | 7,043,559 | 345.47 | 1.68 | 2.075 |

The 256-input limit gave the lowest peak memory. All variants agreed at eight snapshots of 7,401 signals and across 1,321 bus transactions. These are startup measurements. The [dual-core integration test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc64/integration/multicore_spec.rb) checks workload completion and acknowledged transfers against the staged RTL.

## Native trace buffers

Measure clock execution and VCD extraction separately. This run enables capture on the second pass, then checks both results against the same count. The trace data stays in memory only for the duration of the script. Use the [native interpreter](../installation/dev-environment.md#add-native-simulation).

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

The low-level [IR wrapper](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-rust/lib/rhdl/sim/native/ir/simulator.rb) and [ABI adapter](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim/lib/rhdl/sim/native/abi.rb) first query the blob length, allocate a temporary buffer, copy the returned bytes into Ruby and free the temporary allocation. Exceptions and early returns also release it. A retained VCD string still occupies Ruby heap space. Limit the capture window and release unused strings before diagnosing a native leak.

At revisions `333013ac` and `4ce2c05e`, a regression experiment supplied a one-MiB trace per read to each wrapper in a fresh process. After three warmups it read 128 traces, checked every result and collected garbage every fourth read. Resident growth fell from 130 to 2 MiB on Ruby 3.3 and from 132 MiB to zero on Ruby 3.1. The [ABI tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/abi_spec.rb) check ownership directly. For typical recording and analysis, see [probes and VCD output](./debugging.md#vcd-and-text-output).

## Browser benchmarks

Use the [web simulator](./web-simulator.md) with the matching WebAssembly modules, fixture images and runtime plans. The Apple II and RISC-V tasks run the modules under Bun. The Game Boy task builds the production application and measures the worker and display in headless Chromium.

```sh
bundle exec rake 'bench:web[apple2,10000]'
RHDL_BENCH_BACKENDS=compiler,arcilator,verilator bundle exec rake 'bench:web[riscv,100000]'
bundle exec rake 'bench:web[gameboy,3]'
```

- `apple2` defaults to 5,000,000 cycles of the Apple II fixture. `riscv` defaults to 100,000 cycles of xv6 boot. Both discover backends unless `RHDL_BENCH_BACKENDS` specifies a required set. The tasks check runner kind, loaded bytes, warmup and completed cycles. Missing requested engines or failed runs cause an error after the summary.
- `gameboy` takes a sample count, default 3. Each backend restores the Level 1 checkpoint. Warmup checks the Down input and expected LCD image. The [browser benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_wasm_bench.ts) checks PC, frame counter and a digest of the 160 × 144 display against the reference backend.
- `rawFps` is the median of six-frame samples while the debugger and rendering are paused. Each WebAssembly call advances up to 4,096 dots. `uiFps` counts completed hardware frames through the first repaint after at least six frames of ordinary playback. The task verifies that the worker remains active.

### Compare Apple II runs at a bus event

The Apple II benchmark reports throughput. An `OK` result verifies that the runner loaded the fixture and completed the requested work. The engines can reach different instructions at the same reported cycle count.

For example, with the bundled fixture the 10,000-cycle command above ended at `pc_debug = 0xB816` on the compiler and `0xB822` on both Verilator and Arcilator. The [benchmark](https://github.com/circtio/circt-web/blob/main/bench/apple2_wasm_bench.ts#L182-L205) warms up for three cycles after reset. The [Verilator](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/utilities/web_apple2_verilator_build.rb#L455-L461) and [Arcilator](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/utilities/web_apple2_arcilator_build.rb#L563-L569) wrappers run 14 master ticks with reset asserted and 140 more after release before zeroing their counters. The [compiler reset](https://github.com/circtio/circt-runtime/blob/main/ir/ir_compiler/src/ffi.rs#L1714-L1734) restores [core state](https://github.com/circtio/circt-runtime/blob/main/ir/ir_compiler/src/core.rs#L1466-L1494) without running those Apple II ticks.

Repeating the 10,000-cycle benchmark with the same 14 asserted and 140 deasserted master ticks on the compiler gave `0xB822` on all three engines. A separate replay advanced one master tick at a time and matched all 140,304 sampled PCs. This comparison covers the program counter for this fixture and interval.

For a parity check, align traces at a known bus event, such as the first opcode fetch at the fixture's reset target `0xB82A`. Compare address, read/write direction and data at each subsequent transfer. A fixed clock offset alone does not establish equivalence.

## Game Boy presentation timing

The display clock is 4,194,304 dots per second, or about 59.7275 Hz at 70,224 dots per frame. A 600-frame interval lasts about 10.046 seconds. Use the [live benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_live_bench.ts) to distinguish compute capacity from delivery to the canvas.

After a production build and Chromium installation, run these commands from the workspace. The first measures 180 frame periods after 24 warmup periods with a target of 30 FPS. The second checks physical clock drift. The third compares panel costs with signal tracing off and on.

```sh
(cd web && bun run bench:gameboy:live 180 24 30)
(cd web && bun run bench:gameboy:live 600 24 native)
(cd web && bun run bench:gameboy:tabs 600 24 01)
```

The live task accepts a fourth argument, `verilator` (default), `arcilator` or `compiler`. A target of `0` keeps correctness checks and reports achieved rates. A positive target checks for missing or repeated presentations. `native` requires at least 600 measured periods, at least 60 FPS of direct simulation capacity and live timing within one refresh of the hardware clock.

| Metric | Interpretation |
| --- | --- |
| `modelFps` | Actual dots divided by 70,224 and elapsed seconds. |
| `submittedFps`, `observedFps` | Distinct frame IDs submitted to the canvas and observed by animation callbacks. An idle guest can have identical pixels on successive frames. |
| `simulatedMs`, `clockSpanMs` | Total time spent inside clock calls and wall time between boundary clocks. Gaps include worker stalls. `workerDots` includes warmup. |
| `idleCallbacks` | Browser callbacks with no fresh image. A display that refreshes faster than the hardware can have idle callbacks during correct playback. |
| `display.waitingForClock`, `display.afterClock` | Idle polls before the next frame finished computing and polls after it completed. Set `RHDL_GAMEBOY_IDLE_TRACE=1` for individual records. Positive `clockLagMs` means the worker was still computing. |
| `display.intervalsMs`, `stats.intervalsMs` | Interval buckets for all callbacks and for fresh images respectively. Read `p95FrameMs` and `longestFrameMs` alongside average throughput. |
| `latency` | Key event to first matching hardware input and guest response at `FF8B`. The latter includes guest polling and sampling at vertical blank. |
| `directFps` | Unpaced replay of the same controls at the same clock offsets. Comparisons check LCD, frame ID, PC and button state. Restores and image hashing run outside live timing. |

The [tab benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_tabs_bench.ts) accepts trace orders `01`, `0110` and `01101001`. Append one or more distinct tab IDs to limit the comparison. The following historical measurements used Chromium 145 on an AMD EPYC 9V45 with the scheduled Verilator worker. One 600-frame run per setting measured average work per displayed frame. The main and worker threads overlap, so adding their times overstates the critical path.

| Tab and ID | Main ms, off → on | Worker ms, off → on |
| --- | --- | --- |
| I/O `ioTab` | 1.28 → 1.78 | 6.37 → 6.49 |
| Components `componentTab` | 2.02 → 2.29 | 6.32 → 6.55 |
| Waveform `vcdTab` | 1.61 → 2.54 | 6.72 → 6.75 |
| Schematic `componentGraphTab` | 2.41 → 5.27 | 6.59 → 9.20 |
| Memory `memoryTab` | 1.42 → 1.71 | 6.31 → 6.42 |
| Editor `editorTab` | 1.29 → 1.54 | 6.62 → 6.55 |

The live trial presented all 600 frames once each in 10.033 seconds with a 16.725 ms 95th-percentile interval. The replay matched all 601 observations including the initial state. Unpaced rates were 180.55 FPS for scheduled Verilator, 14.59 for plain Verilator and 6.67 for Arcilator. Use these numbers to identify the measurement boundaries. Host scheduling, browser version and trace settings affect reproducibility.

## Profiling

1. Keep the model ID, tool versions, engine, host, program, input events and stop condition fixed. Choose a final state that proves the workload reached its target.
2. Compare cold and cached preparation. If first load dominates, time the compiler child separately. If repeated loading dominates, inspect payload size and model reuse.
3. Time a block of clocks with no intermediate reads, then repeat with probes and tracing. A large difference localizes the cost to observation, data transfer or rendering.
4. For combinational tests compare packed lanes with serial vectors and include time to pack and unpack the values. For large systems isolate the CPU from memory and I/O work.
5. In the browser, check worker activity, batch size, refresh cadence and hidden panels. Reduce a discrepancy to the first divergent edge or display frame before optimizing. See the [simulation contract](./simulation.md#session-contract) and [artifact formats](../architecture/artifacts.md).
