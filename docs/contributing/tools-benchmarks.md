# Reproducing toolchain and simulator measurements

Run the commands below from an initialized [workspace](./verification.md#dependencies). Use the [performance reference](../public/reference/performance.md) for benchmark arguments, timing boundaries and results. This page records the checks behind those measurements. Run and job IDs refer to the original `skryl/rhdl` Actions archive, as recorded in `circt-docs` revision `8e891ea`. Older job logs may have expired.

## Export and diagram checks

The [export regression](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/export_verilog_spec.rb) generates Verilog and a testbench for a multiplexer, adder and register. Install Icarus Verilog (`iverilog` and `vvp`) and the [pinned compiler](../public/installation/dev-environment.md#install-the-compiler). Without Icarus, the simulation comparisons are skipped.

```sh
iverilog -V
vvp -V
bundle exec rspec spec/rhdl/codegen/export_verilog_spec.rb \
  spec/rhdl/cli/config_spec.rb spec/rhdl/cli/export_command_spec.rb \
  spec/rhdl/cli/import_spec.rb
```

The test writes each module and testbench to `tmp/hdl_export/<top>/verilog/`. Reproduce a failure with `iverilog -g2012 -o sim.out tb.v <top>.v` in that directory and inspect the first cycle where `vvp sim.out` differs from the Ruby output. Check port width, clock polarity, reset timing and the input vector before comparing generated names.

The [gate equivalence suite](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/gate_level_equivalence_spec.rb) also runs a bound full adder on all three native gate engines. Install each before running the suite. The schematic tests compare source annotations, connectivity and live signal bindings. For image tests, verify that `dot -V` runs in the same shell.

```sh
bundle exec rake 'native:build[netlist_interpreter]'
bundle exec rake 'native:build[netlist_jit]'
bundle exec rake 'native:build[netlist_compiler]'
bundle exec rspec spec/rhdl/codegen/gate_level_equivalence_spec.rb \
  spec/rhdl/codegen/schematic_live_signals_spec.rb \
  spec/rhdl/codegen/source_schematic_spec.rb spec/rhdl/diagram
```

Use [browser tests](./tools-web.md#browser-tests) to verify that routed wires still identify the correct probe in a running circuit.

## Cold and cached model loads

Keep a copy of [the benchmark](https://github.com/circtio/circt-workspace/blob/main/script/benchmark_circt.rb) outside the competing checkouts so the harness stays fixed. In each checkout, use its own bundle and rebuilt native compiler. Run the [three designs](../public/reference/performance.md#measure-starting-and-loading-times) in fresh processes and temporary directories. Alternate revision order between pairs. Pin to the same available CPU for both revisions and preserve every sample, including initialization and compiler diagnostics. On Linux, `taskset -c N` before a command selects logical CPU `N`.

The [published medians](../public/reference/benchmark-results.md#model-formats-json-and-binary) compare `0fc3d6f8` with `ff604f1a`. A separate host profile investigated the cold path. Treat the following as distinct experiments.

| Run / job | Experiment and interpretation |
| --- | --- |
| `52217020642` / `161473906279` | Twelve paired trials of saved JSON and binary plans. The tick loop resets the hardware without a guest workload. Peak resident memory covers the Ruby process. Child compiler peaks require separate measurements. |
| `52219256252` / `161481038862` | Nine fresh processes per model. Host read includes startup and construction of Ruby objects. For storage comparisons include the manifest, which occupied 1,680 of the counter's 2,413 bytes. Count optional maps and native libraries separately. |
| `52215583436` / `161469306525` | Inspecting a simple module took a median 25 ms with 141 libraries loaded. The conversion host took 109 ms and loaded 394 libraries. Use the latter for passes requiring control flow or initializer conversion. |
| `52215920155` / `161470371769` | Eight pairs isolated a first-load regression. Parent CPU time fell from 33.1 to 6.5 ms. Compilation of generated code rose from 1,011 to 1,193 ms. The native tick and instruction loops both forced inlining of register sampling. |
| `52216663630` | Five trials per board on Rust 1.100.1. Letting the compiler choose inlining cut median compilation time 27% on Apple II, 8% on MOS 6502 and 5% on RISC-V. Game Boy used a separate sampler as a control. All 50 samples per board matched. RISC-V and Game Boy checked only PC. |

## Register sampling and trace allocation

The [scheduled sampler](https://github.com/circtio/circt-runtime/blob/main/ir/ir_compiler/src/core.rs) must preserve slot numbers across host and generated code, evaluate shared inputs on the correct edges and commit every register from the same old state. The targeted compiler tests include a shared expression on both sides of a chunk boundary. The native ABI tests exercise memory ownership on success and failure.

```sh
cargo test --locked --manifest-path packages/circt-runtime/Cargo.toml \
  -p circt-compiler --lib scheduled_sample
bundle exec rspec spec/rhdl/sim/native/abi_spec.rb
```

For a full compiler comparison, initialize the [SPARC64 reference source](./verification.md#reference-sources). Keep the verified MLIR constant across variants and start each compiler with an empty cache. Record compiler flags, worker count, memory peaks and signal snapshots alongside the [sampler size results](../public/reference/benchmark-results.md#compile-time-for-many-registers).

| Run / job | Observation |
| --- | --- |
| `52238214636` / `161541402284` | A single generated function in the original SPARC64 matrix occupied 100,609 lines. |
| `52235527958` / `161532849983` | Three workers ran concurrently. In a 25-second interval immediately before shutdown, one compiler grew from 1,196 to 12,538 MiB resident. |
| `52239472926` / `161545408381` | The fixed input had 6,914 compiled register samples. With a 256-input limit, repeated expressions raised source size by 24% while the compilation peak fell to 1.05 GiB. |
| `52240996414` / `161550195299` | All 37 integration examples passed. The three cold builds in this workload sampled 6,929 inputs in 28 functions. Peaks were 1.23, 1.41 and 1.74 GiB. |
| `52236462600` / `161535793840` and `161535793769` | [Trace growth](../public/reference/performance.md#what-recording-a-waveform-costs) on Ruby 3.3 and 3.1. Replay a one-MiB callback result for each `trace_to_vcd` call in a fresh process per wrapper. Check all 128 copies and collect garbage every four reads. Use the ABI tests to distinguish allocation ownership from allocator behavior. |

## Game Boy measurements

Start with a [verified production bundle](./tools-web.md#build-pipeline) and the [live and tab benchmarks](../public/reference/performance.md#measure-the-game-boy-display). Record Chromium version, logical CPU allocation, backend, selected tab, tracing and warmup periods. Compare the hardware state and LCD hash at every observation. Preserve arrival times separately from frame IDs. A run can present every frame and still miss the native clock target.

- The [browser throughput report](https://github.com/circtio/circt-workspace/blob/main/prd/2026_12_27_gameboy_browser_performance_prd.md) records 45.01 displayed FPS over 600 periods with simulation on the page and two reserved logical CPUs of an AMD EPYC 9V74. Direct replay reached 74.20 FPS. A separate trial restricted to one logical CPU presented 29.57 FPS.
- The [worker timing report](https://github.com/circtio/circt-workspace/blob/main/prd/2026_12_27_gameboy_native_clock_prd.md) records two three-CPU trials at 58.84 and 56.87 displayed FPS with direct rates of 99.48 and 95.25 FPS. The longest callback gaps were 84 and 165 ms. Four direction changes reached a clock call in 0.99–29.93 ms. The guest response at `FF8B` became visible after 66.39–66.60 ms, including polling and vertical blank.
- A later trial presented all 600 frames at 59.41 FPS with 114.05 direct FPS, finishing 54 ms late. Repeats at `337cbc9b` reached 59.80, 59.51 and 58.83 FPS. Only the first met the native timing bound. The other two finished 37 and 153 ms late despite matching all observations.
- Run `52217020642`, job `161480655174`, supplied the 600-frame comparison on the AMD EPYC 9V45 and the per-tab measurements. The same build's short six-frame UI samples reached 60.02 FPS on scheduled Verilator, 6.32 on Arcilator and 1.61 on the compiler. All three agreed at four checkpoints. Earlier run `52187684281`, job `161385183756`, observed 56.61 FPS with schematic tracing on another host. Repeat both trace settings on the same host before attributing a change to the renderer.
