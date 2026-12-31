---
title: "Documentation"
---

Design hardware in Ruby, simulate a circuit and export Verilog. [Get started](./installation/getting-started.md) with a local interpreter, [open a processor in the browser](./simulation/browser-simulation.md) or look up an interface in the [technical reference](./reference/index.md).

<div class="topics-grid">

<div class="topic-card">
<h2><a href="./installation/index.md">Installation</a></h2>
<p class="topic-desc">Install the Ruby SDK, CLI and simulation engines.</p>
<ul>
<li><a href="./installation/getting-started.md">Getting started</a></li>
<li><a href="./installation/first-circuit.md">Register enable and reset</a></li>
<li><a href="./installation/dev-environment.md">Development environment</a></li>
<li><a href="./installation/ruby-sdk.md">Ruby SDK entry points</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./introduction/index.md">Hardware development model</a></h2>
<p class="topic-desc">Distinguish elaboration, compilation and simulation.</p>
<ul>
<li><a href="./introduction/what-is-circt.md">CIRCT overview</a></li>
<li><a href="./introduction/why-ruby-for-hardware.md">Hardware generation in Ruby</a></li>
<li><a href="./introduction/circt-vs-traditional-hdl.md">Ruby and Verilog interoperability</a></li>
<li><a href="./introduction/migration.md">Migrating from RHDL</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./basics/index.md">Ruby hardware DSL</a></h2>
<p class="topic-desc">Define component ports, signal widths and test vectors.</p>
<ul>
<li><a href="./basics/ruby-dsl-fundamentals.md">DSL fundamentals</a></li>
<li><a href="./basics/signals-and-types.md">Signals and widths</a></li>
<li><a href="./basics/ports-and-interfaces.md">Ports and interfaces</a></li>
<li><a href="./basics/testing-with-rspec.md">Test vectors and RSpec</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./components/index.md">Component library</a></h2>
<p class="topic-desc">Look up pin names, widths and timing for 57 components.</p>
<ul>
<li><a href="./components/combinational-logic.md">Combinational logic</a></li>
<li><a href="./components/sequential-logic.md">Registers and counters</a></li>
<li><a href="./components/memory-components.md">RAM, ROM and queues</a></li>
<li><a href="./components/state-machines.md">State machines</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./simulation/index.md">Simulation</a></h2>
<p class="topic-desc">Run a design on a selected backend and compare traces.</p>
<ul>
<li><a href="./simulation/browser-simulation.md">Browser simulator</a></li>
<li><a href="./simulation/rtl-simulation.md">RTL sessions</a></li>
<li><a href="./simulation/gate-level-simulation.md">Gate simulation</a></li>
<li><a href="./simulation/performance-tuning.md">Measuring performance</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./synthesis/index.md">HDL integration and synthesis</a></h2>
<p class="topic-desc">Import existing HDL, generate Verilog or inspect a gate netlist.</p>
<ul>
<li><a href="./synthesis/verilog-export.md">Verilog export</a></li>
<li><a href="./synthesis/legacy-ip-integration.md">Import HDL and regenerate Ruby</a></li>
<li><a href="./synthesis/gate-synthesis.md">Gate synthesis</a></li>
<li><a href="./synthesis/fpga-workflows.md">FPGA workflow</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./tools/index.md">Developer tools</a></h2>
<p class="topic-desc">Reproduce failures locally and run regressions in CI.</p>
<ul>
<li><a href="./tools/cli.md">Command-line reference</a></li>
<li><a href="./tools/debugging.md">Debugging and VCD</a></li>
<li><a href="./tools/diagrams.md">Diagrams and visualizer</a></li>
<li><a href="./tools/embedding.md">Circuit embeds</a></li>
<li><a href="./tools/desktop.md">Desktop simulator</a></li>
<li><a href="./tools/verification.md">Verification and conformance</a></li>
<li><a href="./tools/coding-agents.md">Agent instructions</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./architecture/index.md">Compiler architecture</a></h2>
<p class="topic-desc">Inspect MLIR, cache compiled models and register backends.</p>
<ul>
<li><a href="./architecture/circt-ir-overview.md">CIRCT and MLIR</a></li>
<li><a href="./architecture/compilation-pipeline.md">Compilation pipeline</a></li>
<li><a href="./architecture/dialects-and-passes.md">Dialects and passes</a></li>
<li><a href="./architecture/frontends-and-backends.md">Frontends and backends</a></li>
<li><a href="./architecture/artifacts.md">Artifacts and caches</a></li>
<li><a href="./architecture/custom-frontends.md">Custom frontends</a></li>
<li><a href="./architecture/backend-plugins.md">Backend plugins</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./showcase/index.md">Systems and processors</a></h2>
<p class="topic-desc">Run handwritten Ruby models and compare imported RTL.</p>
<ul>
<li><a href="./showcase/8bit-cpu.md">CPU8</a></li>
<li><a href="./showcase/building-a-6502.md">MOS 6502</a></li>
<li><a href="./showcase/apple-ii-system.md">Apple II</a></li>
<li><a href="./showcase/game-boy-implementation.md">Game Boy</a></li>
<li><a href="./showcase/risc-v-rv32i.md">RISC-V</a></li>
<li><a href="./showcase/ao486.md">AO486 DOS boot and CPU import</a></li>
<li><a href="./showcase/sparc64.md">SPARC64 import</a></li>
<li><a href="./showcase/open-sparc-t1.md">Eight-core OpenSPARC T1</a></li>
<li><a href="./reference/processor-examples.md">OpenSPARC T2, IBM A2O and SonicBOOM</a></li>
<li><a href="./showcase/riscv-mini.md">Chisel riscv-mini import</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./reference/index.md">Technical reference</a></h2>
<p class="topic-desc">Check APIs, timing, command options and system interfaces.</p>
<ul>
<li><a href="./reference/index.md#ruby-and-components">Ruby and components</a></li>
<li><a href="./reference/index.md#compiler-and-runtime">Compiler and runtime</a></li>
<li><a href="./reference/index.md#tools-and-debugging">Tools and debugging</a></li>
<li><a href="./reference/index.md#processors-and-systems">Processors and systems</a></li>
</ul>
</div>

</div>

## Implementation guides

The [implementation guides](https://circt.io/blog/) pair browser experiments with local Ruby tests. Compare [logic gates and adders](https://circt.io/blog/series/foundations/), trace [CPU8 writeback](https://circt.io/blog/series/cpu8/) or inspect [MOS 6502 bus cycles](https://circt.io/blog/series/mos-6502/). System examples cover [Apple II text memory](https://circt.io/blog/series/apple-ii/), [Game Boy LCD timing](https://circt.io/blog/series/game-boy/) and [RISC-V address translation](https://circt.io/blog/series/risc-v/).
