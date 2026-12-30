# Documentation map

The [Documentation](../public/index.md) contains the guide and reference sources. The [website](https://circt.io/docs/) builds that tree under `/docs/`. This map records the migration from docs revision `8e891ea` and site revision `2f2aa86`.

## Manual sections

The 19 old manual pages and the old hardware reference still exist, but contain only a table that links each old section to its new location. Edit the new page, not the old one. The [offline link check](../../test/links.rb) checks those destinations and incoming links from the workspace.

| Former source | Headings | Primary destination |
| --- | ---: | --- |
| [reference.md](../../reference.md) | 30 | [Technical reference](../public/reference/index.md) |
| [8bit_cpu.md](../8bit_cpu.md) | 33 | [CPU8 reference](../public/reference/cpu8.md) |
| [apple2.md](../apple2.md) | 61 | [Apple II reference](../public/reference/apple-ii.md) |
| [chisel_feature_gap_analysis.md](../chisel_feature_gap_analysis.md) | 56 | [Archived Chisel comparison](archive/chisel-review.md) |
| [circt.md](../circt.md) | 22 | [Compiler API](../public/reference/compiler.md) |
| [cli.md](../cli.md) | 61 | [Command-line reference](../public/reference/cli.md) |
| [components.md](../components.md) | 44 | [Component behavior](../public/reference/components.md) |
| [debugging.md](../debugging.md) | 18 | [Debugging API](../public/reference/debugging.md) |
| [diagrams.md](../diagrams.md) | 37 | [Diagram and schematic formats](../public/reference/diagrams.md) |
| [dsl.md](../dsl.md) | 81 | [Ruby DSL reference](../public/reference/ruby-dsl.md) |
| [export.md](../export.md) | 20 | [Import and export formats](../public/reference/export.md) |
| [gameboy.md](../gameboy.md) | 47 | [Game Boy reference](../public/reference/game-boy.md) |
| [gate_level_backend.md](../gate_level_backend.md) | 28 | [Gate netlists and simulation](../public/reference/gate-level.md) |
| [mos6502_cpu.md](../mos6502_cpu.md) | 28 | [MOS 6502 reference](../public/reference/mos-6502.md) |
| [overview.md](../overview.md) | 13 | [What is CIRCT?](../public/introduction/what-is-circt.md) |
| [performance.md](../performance.md) | 28 | [Simulation performance](../public/reference/performance.md) |
| [repo_hygiene.md](../repo_hygiene.md) | 4 | [Repository Hygiene](repository-hygiene.md) |
| [riscv.md](../riscv.md) | 44 | [RISC-V reference](../public/reference/risc-v.md) |
| [simulation.md](../simulation.md) | 46 | [Simulation API](../public/reference/simulation.md) |
| [web_simulator.md](../web_simulator.md) | 36 | [Web simulator reference](../public/reference/web-simulator.md) |

## Guide paths

The 55 original Markdown files keep their addresses. Where a heading was renamed, the old anchor still works. A file named `index.md` is served at the folder URL. Other Markdown filenames lose the extension. The site tests check the original bookmark list and all current internal links.

| Guide source | Published path |
| --- | --- |
| [Compiled models and other build files](../public/architecture/artifacts.md) | `/docs/architecture/artifacts` |
| [Write a simulation backend](../public/architecture/backend-plugins.md) | `/docs/architecture/backend-plugins` |
| [Read a compiled design](../public/architecture/circt-ir-overview.md) | `/docs/architecture/circt-ir-overview` |
| [How a design is compiled](../public/architecture/compilation-pipeline.md) | `/docs/architecture/compilation-pipeline` |
| [Write a compiler frontend](../public/architecture/custom-frontends.md) | `/docs/architecture/custom-frontends` |
| [Dialects and passes](../public/architecture/dialects-and-passes.md) | `/docs/architecture/dialects-and-passes` |
| [Frontends and backends](../public/architecture/frontends-and-backends.md) | `/docs/architecture/frontends-and-backends` |
| [Compiler architecture](../public/architecture/index.md) | `/docs/architecture/` |
| [Ruby hardware basics](../public/basics/index.md) | `/docs/basics/` |
| [Ports and interfaces](../public/basics/ports-and-interfaces.md) | `/docs/basics/ports-and-interfaces` |
| [Ruby DSL basics](../public/basics/ruby-dsl-fundamentals.md) | `/docs/basics/ruby-dsl-fundamentals` |
| [Signals, widths and signed values](../public/basics/signals-and-types.md) | `/docs/basics/signals-and-types` |
| [Test circuits with RSpec](../public/basics/testing-with-rspec.md) | `/docs/basics/testing-with-rspec` |
| [Combinational logic](../public/components/combinational-logic.md) | `/docs/components/combinational-logic` |
| [Component library](../public/components/index.md) | `/docs/components/` |
| [RAM, ROM and queues](../public/components/memory-components.md) | `/docs/components/memory-components` |
| [Registers, counters and clock edges](../public/components/sequential-logic.md) | `/docs/components/sequential-logic` |
| [State machines](../public/components/state-machines.md) | `/docs/components/state-machines` |
| [Documentation](../public/index.md) | `/docs/` |
| [Development environment](../public/installation/dev-environment.md) | `/docs/installation/dev-environment` |
| [Build your first circuit](../public/installation/first-circuit.md) | `/docs/installation/first-circuit` |
| [Getting started](../public/installation/getting-started.md) | `/docs/installation/getting-started` |
| [Installation](../public/installation/index.md) | `/docs/installation/` |
| [Ruby SDK](../public/installation/ruby-sdk.md) | `/docs/installation/ruby-sdk` |
| [Convert between Ruby and Verilog](../public/introduction/circt-vs-traditional-hdl.md) | `/docs/introduction/circt-vs-traditional-hdl` |
| [Introduction](../public/introduction/index.md) | `/docs/introduction/` |
| [Migrate from RHDL](../public/introduction/migration.md) | `/docs/introduction/migration` |
| [What is CIRCT?](../public/introduction/what-is-circt.md) | `/docs/introduction/what-is-circt` |
| [Generate circuit variants with Ruby](../public/introduction/why-ruby-for-hardware.md) | `/docs/introduction/why-ruby-for-hardware` |
| [CPU8: an 8-bit processor](../public/showcase/8bit-cpu.md) | `/docs/showcase/8bit-cpu` |
| [AO486: boot DOS on a 486](../public/showcase/ao486.md) | `/docs/showcase/ao486` |
| [Apple II system](../public/showcase/apple-ii-system.md) | `/docs/showcase/apple-ii-system` |
| [MOS 6502 processor](../public/showcase/building-a-6502.md) | `/docs/showcase/building-a-6502` |
| [Game Boy system](../public/showcase/game-boy-implementation.md) | `/docs/showcase/game-boy-implementation` |
| [Example systems](../public/showcase/index.md) | `/docs/showcase/` |
| [RISC-V cores and operating systems](../public/showcase/risc-v-rv32i.md) | `/docs/showcase/risc-v-rv32i` |
| [SPARC64: two cores sharing memory](../public/showcase/sparc64.md) | `/docs/showcase/sparc64` |
| [Browser simulator](../public/simulation/browser-simulation.md) | `/docs/simulation/browser-simulation` |
| [Simulate a circuit as gates](../public/simulation/gate-level-simulation.md) | `/docs/simulation/gate-level-simulation` |
| [Simulation](../public/simulation/index.md) | `/docs/simulation/` |
| [Measure and improve speed](../public/simulation/performance-tuning.md) | `/docs/simulation/performance-tuning` |
| [Simulate a compiled circuit](../public/simulation/rtl-simulation.md) | `/docs/simulation/rtl-simulation` |
| [Run a design on an FPGA](../public/synthesis/fpga-workflows.md) | `/docs/synthesis/fpga-workflows` |
| [Gate synthesis](../public/synthesis/gate-synthesis.md) | `/docs/synthesis/gate-synthesis` |
| [Import, export and synthesis](../public/synthesis/index.md) | `/docs/synthesis/` |
| [Import Verilog and VHDL](../public/synthesis/legacy-ip-integration.md) | `/docs/synthesis/legacy-ip-integration` |
| [Export Verilog](../public/synthesis/verilog-export.md) | `/docs/synthesis/verilog-export` |
| [Command-line guide](../public/tools/cli.md) | `/docs/tools/cli` |
| [Agent instructions](../public/tools/coding-agents.md) | `/docs/tools/coding-agents` |
| [Debug a circuit](../public/tools/debugging.md) | `/docs/tools/debugging` |
| [Desktop simulator](../public/tools/desktop.md) | `/docs/tools/desktop` |
| [Diagrams](../public/tools/diagrams.md) | `/docs/tools/diagrams` |
| [Embedding circuits in a web page](../public/tools/embedding.md) | `/docs/tools/embedding` |
| [Developer tools](../public/tools/index.md) | `/docs/tools/` |
| [Regression and compatibility tests](../public/tools/verification.md) | `/docs/tools/verification` |

## Pages split from the reference

These pages were split off from longer ones. The old anchors on the original page link to them.

| New page | Split from |
| --- | --- |
| [Past benchmark results](../public/reference/benchmark-results.md) | [Simulation performance](../public/reference/performance.md) |
| [Game Boy display and sound](../public/reference/game-boy-display-and-sound.md) | [Game Boy reference](../public/reference/game-boy.md) |
| [Game Boy cartridges](../public/reference/game-boy-cartridges.md) | [Game Boy reference](../public/reference/game-boy.md) |
| [RISC-V devices and operating systems](../public/reference/risc-v-systems.md) | [RISC-V reference](../public/reference/risc-v.md) |
| [Game Boy in the browser](../public/reference/web-simulator-game-boy.md) | [Web simulator reference](../public/reference/web-simulator.md) |
| [How the web simulator works](../public/reference/web-simulator-internals.md) | [Web simulator reference](../public/reference/web-simulator.md) |

## Standalone examples

The 19 old HTML pages now redirect to runnable examples in the public guides. Each redirect has a canonical URL, an immediate HTML refresh and a direct link. The website checks navigation with scripts disabled and excludes the old pages from its sitemap and search results.

| Old address | Example source |
| --- | --- |
| `/architecture.html` | [How a design is compiled · Compile one class at two widths](../public/architecture/compilation-pipeline.md#compile-one-class-at-two-widths) |
| `/features/ruby-dsl.html` | [Ruby DSL basics · Build logic with a Ruby loop](../public/basics/ruby-dsl-fundamentals.md#build-logic-with-a-ruby-loop) |
| `/features/component-library.html` | [Component library · Use two components together](../public/components/index.md#use-two-components-together) |
| `/features/verilog-import.html` | [Import Verilog and VHDL · Import a small module](../public/synthesis/legacy-ip-integration.md#import-a-small-module) |
| `/features/verilog-export.html` | [Export Verilog · Export a register for another project](../public/synthesis/verilog-export.md#export-a-register-for-another-project) |
| `/features/gate-synthesis.html` | [Gate synthesis · Find the gate behind each output](../public/synthesis/gate-synthesis.md#find-the-gate-behind-each-output) |
| `/features/simulation.html` | [Simulate a compiled circuit · Run the same test on two engines](../public/simulation/rtl-simulation.md#run-the-same-test-on-two-engines) |
| `/features/circuit-diagrams.html` | [Diagrams · Draw a component from Ruby](../public/tools/diagrams.md#draw-a-component-from-ruby) |
| `/components/combinational.html` | [Combinational logic · Choose the highest-priority request](../public/components/combinational-logic.md#choose-the-highest-priority-request) |
| `/components/sequential.html` | [Registers, counters and clock edges · Store a byte and reset it](../public/components/sequential-logic.md#store-a-byte-and-reset-it) |
| `/components/memory.html` | [RAM, ROM and queues · Read two registers at once](../public/components/memory-components.md#read-two-registers-at-once) |
| `/components/state-machines.html` | [State machines · Turn a long signal into one pulse](../public/components/state-machines.md#turn-a-long-signal-into-one-pulse) |
| `/examples/alu.html` | [Combinational logic · Read the carry and overflow flags](../public/components/combinational-logic.md#read-the-carry-and-overflow-flags) |
| `/examples/counter.html` | [Registers, counters and clock edges · Counter rollover and load priority](../public/components/sequential-logic.md#counter-rollover-and-load-priority) |
| `/examples/memory.html` | [RAM, ROM and queues · Write and read back a byte](../public/components/memory-components.md#write-and-read-back-a-byte) |
| `/showcase/6502.html` | [MOS 6502 processor · Load a value and store it](../public/showcase/building-a-6502.md#load-a-value-and-store-it) |
| `/showcase/apple2.html` | [Apple II system · Find a character's address](../public/showcase/apple-ii-system.md#find-a-characters-address) |
| `/showcase/gameboy.html` | [Game Boy system · Turn two bytes into eight pixels](../public/showcase/game-boy-implementation.md#turn-two-bytes-into-eight-pixels) |
| `/showcase/riscv.html` | [RISC-V cores and operating systems · Use a result before it has been saved](../public/showcase/risc-v-rv32i.md#use-a-result-before-it-has-been-saved) |
