# Documentation map

The [public tree](../public/index.md) contains the guide and reference sources. The [website](https://circt.io/docs/) builds that tree under `/docs/`. This map records the migration from docs revision `8e891ea` and site revision `2f2aa86`.

## Manual sections

The previous 19 manual paths and the hardware reference remain as link indexes. Each index preserves the old GitHub heading anchors and links each topic to its current section. Use the destination to edit the material. The [offline link check](../../test/links.rb) checks those destinations and incoming links from the workspace.

| Former source | Headings | Primary destination |
| --- | ---: | --- |
| [reference.md](../../reference.md) | 30 | [Technical reference](../public/reference/index.md) |
| [8bit_cpu.md](../8bit_cpu.md) | 33 | [CPU8 instruction set and bus cycles](../public/reference/cpu8.md) |
| [apple2.md](../apple2.md) | 61 | [Apple II bus, display and Disk II](../public/reference/apple-ii.md) |
| [chisel_feature_gap_analysis.md](../chisel_feature_gap_analysis.md) | 56 | [Chisel HDL Feature Gap Analysis for RHDL](chisel-review.md) |
| [circt.md](../circt.md) | 22 | [Compiler API and source maps](../public/reference/compiler.md) |
| [cli.md](../cli.md) | 61 | [CLI options and board runners](../public/reference/cli.md) |
| [components.md](../components.md) | 44 | [Component behavior and timing](../public/reference/components.md) |
| [debugging.md](../debugging.md) | 18 | [Probes, breakpoints and trace timing](../public/reference/debugging.md) |
| [diagrams.md](../diagrams.md) | 37 | [Diagram graphs and schematic bundles](../public/reference/diagrams.md) |
| [dsl.md](../dsl.md) | 81 | [Ruby DSL syntax and semantics](../public/reference/ruby-dsl.md) |
| [export.md](../export.md) | 20 | [Verilog exchange and gate netlists](../public/reference/export.md) |
| [gameboy.md](../gameboy.md) | 47 | [Game Boy processor, cartridge and display timing](../public/reference/game-boy.md) |
| [gate_level_backend.md](../gate_level_backend.md) | 28 | [Gate netlists and parallel simulation](../public/reference/gate-level.md) |
| [mos6502_cpu.md](../mos6502_cpu.md) | 28 | [MOS 6502 datapath, opcodes and bus timing](../public/reference/mos-6502.md) |
| [overview.md](../overview.md) | 13 | [CIRCT overview](../public/introduction/what-is-circt.md) |
| [performance.md](../performance.md) | 28 | [Simulation benchmarks and trace costs](../public/reference/performance.md) |
| [repo_hygiene.md](../repo_hygiene.md) | 4 | [Repository Hygiene](repository-hygiene.md) |
| [riscv.md](../riscv.md) | 44 | [RISC-V RV32 cores, devices and operating system boot](../public/reference/risc-v.md) |
| [simulation.md](../simulation.md) | 46 | [Simulation semantics and backend APIs](../public/reference/simulation.md) |
| [web_simulator.md](../web_simulator.md) | 36 | [Web simulator runtime and controls](../public/reference/web-simulator.md) |

## Guide paths

The 55 original Markdown paths keep their published addresses and heading anchors. A file named `index.md` is served at the folder URL. Other Markdown filenames lose the extension. The site tests check the original bookmark list and all current internal links.

| Guide source | Published path |
| --- | --- |
| [Artifacts, source maps and caches](../public/architecture/artifacts.md) | `/docs/architecture/artifacts` |
| [Register a simulator backend](../public/architecture/backend-plugins.md) | `/docs/architecture/backend-plugins` |
| [CIRCT and MLIR](../public/architecture/circt-ir-overview.md) | `/docs/architecture/circt-ir-overview` |
| [Compilation pipeline](../public/architecture/compilation-pipeline.md) | `/docs/architecture/compilation-pipeline` |
| [Register a custom frontend](../public/architecture/custom-frontends.md) | `/docs/architecture/custom-frontends` |
| [Dialects and passes](../public/architecture/dialects-and-passes.md) | `/docs/architecture/dialects-and-passes` |
| [Frontends and backends](../public/architecture/frontends-and-backends.md) | `/docs/architecture/frontends-and-backends` |
| [Compiler architecture](../public/architecture/index.md) | `/docs/architecture/` |
| [Ruby hardware DSL](../public/basics/index.md) | `/docs/basics/` |
| [Ports and interfaces](../public/basics/ports-and-interfaces.md) | `/docs/basics/ports-and-interfaces` |
| [The Ruby hardware DSL](../public/basics/ruby-dsl-fundamentals.md) | `/docs/basics/ruby-dsl-fundamentals` |
| [Signals, widths and signed values](../public/basics/signals-and-types.md) | `/docs/basics/signals-and-types` |
| [Test vectors and RSpec](../public/basics/testing-with-rspec.md) | `/docs/basics/testing-with-rspec` |
| [Combinational logic](../public/components/combinational-logic.md) | `/docs/components/combinational-logic` |
| [Component library](../public/components/index.md) | `/docs/components/` |
| [RAM, ROM and queues](../public/components/memory-components.md) | `/docs/components/memory-components` |
| [Registers, counters and clock edges](../public/components/sequential-logic.md) | `/docs/components/sequential-logic` |
| [State machines](../public/components/state-machines.md) | `/docs/components/state-machines` |
| [Documentation](../public/index.md) | `/docs/` |
| [Development environment](../public/installation/dev-environment.md) | `/docs/installation/dev-environment` |
| [Register enable and reset](../public/installation/first-circuit.md) | `/docs/installation/first-circuit` |
| [Getting started](../public/installation/getting-started.md) | `/docs/installation/getting-started` |
| [Installation](../public/installation/index.md) | `/docs/installation/` |
| [Ruby SDK](../public/installation/ruby-sdk.md) | `/docs/installation/ruby-sdk` |
| [Ruby and Verilog interoperability](../public/introduction/circt-vs-traditional-hdl.md) | `/docs/introduction/circt-vs-traditional-hdl` |
| [Hardware development model](../public/introduction/index.md) | `/docs/introduction/` |
| [Migrating from RHDL](../public/introduction/migration.md) | `/docs/introduction/migration` |
| [CIRCT overview](../public/introduction/what-is-circt.md) | `/docs/introduction/what-is-circt` |
| [Hardware generation in Ruby](../public/introduction/why-ruby-for-hardware.md) | `/docs/introduction/why-ruby-for-hardware` |
| [CPU8 instruction timing](../public/showcase/8bit-cpu.md) | `/docs/showcase/8bit-cpu` |
| [AO486 import and parity](../public/showcase/ao486.md) | `/docs/showcase/ao486` |
| [Apple II system](../public/showcase/apple-ii-system.md) | `/docs/showcase/apple-ii-system` |
| [MOS 6502 core](../public/showcase/building-a-6502.md) | `/docs/showcase/building-a-6502` |
| [Game Boy system](../public/showcase/game-boy-implementation.md) | `/docs/showcase/game-boy-implementation` |
| [Systems and processors](../public/showcase/index.md) | `/docs/showcase/` |
| [RISC-V cores and operating systems](../public/showcase/risc-v-rv32i.md) | `/docs/showcase/risc-v-rv32i` |
| [SPARC64 and shared memory](../public/showcase/sparc64.md) | `/docs/showcase/sparc64` |
| [Browser simulator](../public/simulation/browser-simulation.md) | `/docs/simulation/browser-simulation` |
| [Gate-level simulation](../public/simulation/gate-level-simulation.md) | `/docs/simulation/gate-level-simulation` |
| [Simulation](../public/simulation/index.md) | `/docs/simulation/` |
| [Measure simulation performance](../public/simulation/performance-tuning.md) | `/docs/simulation/performance-tuning` |
| [RTL simulation](../public/simulation/rtl-simulation.md) | `/docs/simulation/rtl-simulation` |
| [FPGA workflow](../public/synthesis/fpga-workflows.md) | `/docs/synthesis/fpga-workflows` |
| [Gate synthesis](../public/synthesis/gate-synthesis.md) | `/docs/synthesis/gate-synthesis` |
| [HDL integration and synthesis](../public/synthesis/index.md) | `/docs/synthesis/` |
| [Import HDL and regenerate Ruby](../public/synthesis/legacy-ip-integration.md) | `/docs/synthesis/legacy-ip-integration` |
| [Verilog export](../public/synthesis/verilog-export.md) | `/docs/synthesis/verilog-export` |
| [Command-line reference](../public/tools/cli.md) | `/docs/tools/cli` |
| [Agent instructions](../public/tools/coding-agents.md) | `/docs/tools/coding-agents` |
| [Debugging, probes and VCD](../public/tools/debugging.md) | `/docs/tools/debugging` |
| [Desktop simulator](../public/tools/desktop.md) | `/docs/tools/desktop` |
| [Diagrams and visualizer](../public/tools/diagrams.md) | `/docs/tools/diagrams` |
| [Circuit embeds](../public/tools/embedding.md) | `/docs/tools/embedding` |
| [Developer tools](../public/tools/index.md) | `/docs/tools/` |
| [Verification and conformance](../public/tools/verification.md) | `/docs/tools/verification` |

## Standalone examples

The 19 old HTML pages now redirect to runnable examples in the public guides. Each redirect has a canonical URL, an immediate HTML refresh and a direct link. The website checks navigation with scripts disabled and excludes the old pages from its sitemap and search results.

| Old address | Example source |
| --- | --- |
| `/architecture.html` | [Compilation pipeline · Specializing an interface at elaboration](../public/architecture/compilation-pipeline.md#specializing-an-interface-at-elaboration) |
| `/features/ruby-dsl.html` | [The Ruby hardware DSL · Parity from a parameterized loop](../public/basics/ruby-dsl-fundamentals.md#parity-from-a-parameterized-loop) |
| `/features/component-library.html` | [Component library · Cross-checking zero detection with population count](../public/components/index.md#cross-checking-zero-detection-with-population-count) |
| `/features/verilog-import.html` | [Import HDL and regenerate Ruby · Round-trip an XOR gate](../public/synthesis/legacy-ip-integration.md#round-trip-an-xor-gate) |
| `/features/verilog-export.html` | [Verilog export · Export a synchronous register](../public/synthesis/verilog-export.md#export-a-synchronous-register) |
| `/features/gate-synthesis.html` | [Gate synthesis · Find the drivers of sum and carry](../public/synthesis/gate-synthesis.md#find-the-drivers-of-sum-and-carry) |
| `/features/simulation.html` | [RTL simulation · Replay full-adder vectors on two engines](../public/simulation/rtl-simulation.md#replay-full-adder-vectors-on-two-engines) |
| `/features/circuit-diagrams.html` | [Diagrams and visualizer · Trace a carry through two graph formats](../public/tools/diagrams.md#trace-a-carry-through-two-graph-formats) |
| `/components/combinational.html` | [Combinational logic · Priority encoding and the valid bit](../public/components/combinational-logic.md#priority-encoding-and-the-valid-bit) |
| `/components/sequential.html` | [Registers, counters and clock edges · Reset between clock edges](../public/components/sequential-logic.md#reset-between-clock-edges) |
| `/components/memory.html` | [RAM, ROM and queues · Two register reads in one cycle](../public/components/memory-components.md#two-register-reads-in-one-cycle) |
| `/components/state-machines.html` | [State machines · One pulse per request](../public/components/state-machines.md#one-pulse-per-request) |
| `/examples/alu.html` | [Combinational logic · Check ALU flags against integer arithmetic](../public/components/combinational-logic.md#check-alu-flags-against-integer-arithmetic) |
| `/examples/counter.html` | [Registers, counters and clock edges · Counter rollover and load priority](../public/components/sequential-logic.md#counter-rollover-and-load-priority) |
| `/examples/memory.html` | [RAM, ROM and queues · RAM readback at both address boundaries](../public/components/memory-components.md#ram-readback-at-both-address-boundaries) |
| `/showcase/6502.html` | [MOS 6502 core · Trace an absolute jump and a store](../public/showcase/building-a-6502.md#trace-an-absolute-jump-and-a-store) |
| `/showcase/apple2.html` | [Apple II system · Keyboard input and text memory addressing](../public/showcase/apple-ii-system.md#keyboard-input-and-text-memory-addressing) |
| `/showcase/gameboy.html` | [Game Boy system · Decode eight pixels from two tile bytes](../public/showcase/game-boy-implementation.md#decode-eight-pixels-from-two-tile-bytes) |
| `/showcase/riscv.html` | [RISC-V cores and operating systems · Forwarding priority for consecutive writes](../public/showcase/risc-v-rv32i.md#forwarding-priority-for-consecutive-writes) |
