---
title: "Documentation"
---

CIRCT is a toolkit for designing digital circuits in Ruby. You can test a circuit on your computer, export it as Verilog for an FPGA, and even run complete processors with it.

These pages are for programmers who are curious about hardware, and for hardware engineers who want to use Ruby. To begin, you need to know a little Ruby. You don't need any experience with circuits.

> [!TIP]
> Not ready to install anything? [Open a computer in your browser](./simulation/browser-simulation.md) and watch its signals.

## New here? Start with these five steps

1. **[Get started](./installation/getting-started.md).** Install the Ruby package and run your first circuit, which takes a few minutes.
2. **[Build your first circuit](./installation/first-circuit.md).** Make a register that stores a value, and test it.
3. **[Learn the basics](./basics/ruby-dsl-fundamentals.md).** See how to describe logic, numbers and connections in Ruby.
4. **[Test your circuit](./basics/testing-with-rspec.md).** Write tests that check it automatically.
5. **[Export it as Verilog](./synthesis/verilog-export.md).** Use your circuit in other hardware tools.

After that, look at a [complete eight-bit processor](./showcase/8bit-cpu.md), or choose a topic below. The [glossary](./reference/glossary.md) explains technical terms.

## All topics

<div class="topics-grid">

<div class="topic-card">
<h2><a href="./installation/index.md">Installation</a></h2>
<p class="topic-desc">Install Ruby packages, the command line and the simulation engines.</p>
<ul>
<li><a href="./installation/getting-started.md">Getting started</a></li>
<li><a href="./installation/first-circuit.md">Build your first circuit</a></li>
<li><a href="./installation/dev-environment.md">Development environment</a></li>
<li><a href="./installation/ruby-sdk.md">Ruby SDK</a></li>
</ul>
</div>

<div class="topic-card">
<a id="hardware-development-model"></a>
<h2><a href="./introduction/index.md">Introduction</a></h2>
<p class="topic-desc">Find out what CIRCT does and how it works with Verilog.</p>
<ul>
<li><a href="./introduction/what-is-circt.md">What is CIRCT?</a></li>
<li><a href="./introduction/why-ruby-for-hardware.md">Generate circuit variants with Ruby</a></li>
<li><a href="./introduction/circt-vs-traditional-hdl.md">Convert between Ruby and Verilog</a></li>
<li><a href="./introduction/migration.md">Migrate from RHDL</a></li>
</ul>
</div>

<div class="topic-card">
<a id="ruby-hardware-dsl"></a>
<h2><a href="./basics/index.md">Ruby hardware basics</a></h2>
<p class="topic-desc">Describe a circuit in Ruby and test it.</p>
<ul>
<li><a href="./basics/ruby-dsl-fundamentals.md">Ruby DSL basics</a></li>
<li><a href="./basics/signals-and-types.md">Signals, widths and signed values</a></li>
<li><a href="./basics/ports-and-interfaces.md">Ports and interfaces</a></li>
<li><a href="./basics/testing-with-rspec.md">Test circuits with RSpec</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./components/index.md">Component library</a></h2>
<p class="topic-desc">Use 57 ready-made parts, from gates to memories.</p>
<ul>
<li><a href="./components/combinational-logic.md">Combinational logic</a></li>
<li><a href="./components/sequential-logic.md">Registers, counters and clock edges</a></li>
<li><a href="./components/memory-components.md">RAM, ROM and queues</a></li>
<li><a href="./components/state-machines.md">State machines</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./simulation/index.md">Simulation</a></h2>
<p class="topic-desc">Run a circuit and look at its signals.</p>
<ul>
<li><a href="./simulation/browser-simulation.md">Browser simulator</a></li>
<li><a href="./simulation/interactive-graphs.md">Replay a clocked circuit in IRB</a></li>
<li><a href="./simulation/rtl-simulation.md">Simulate a compiled circuit</a></li>
<li><a href="./simulation/gate-level-simulation.md">Simulate a circuit as gates</a></li>
<li><a href="./simulation/performance-tuning.md">Measure and improve speed</a></li>
</ul>
</div>

<div class="topic-card">
<a id="hdl-integration-and-synthesis"></a>
<h2><a href="./synthesis/index.md">Import, export and synthesis</a></h2>
<p class="topic-desc">Exchange designs with Verilog, or turn them into gates.</p>
<ul>
<li><a href="./synthesis/verilog-export.md">Export Verilog</a></li>
<li><a href="./synthesis/legacy-ip-integration.md">Import Verilog and VHDL</a></li>
<li><a href="./synthesis/gate-synthesis.md">Gate synthesis</a></li>
<li><a href="./synthesis/fpga-workflows.md">Run a design on an FPGA</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./tools/index.md">Developer tools</a></h2>
<p class="topic-desc">Debug, draw, share and test your circuits.</p>
<ul>
<li><a href="./tools/cli.md">Command-line guide</a></li>
<li><a href="./tools/debugging.md">Debug a circuit</a></li>
<li><a href="./tools/diagrams.md">Diagrams</a></li>
<li><a href="./tools/embedding.md">Embedding circuits in a web page</a></li>
<li><a href="./tools/desktop.md">Desktop simulator</a></li>
<li><a href="./tools/verification.md">Regression and compatibility tests</a></li>
<li><a href="./tools/coding-agents.md">Agent instructions</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./architecture/index.md">Compiler architecture</a></h2>
<p class="topic-desc">Look inside the compiler, or extend it.</p>
<ul>
<li><a href="./architecture/compilation-pipeline.md">How a design is compiled</a></li>
<li><a href="./architecture/circt-ir-overview.md">Read a compiled design</a></li>
<li><a href="./architecture/dialects-and-passes.md">Dialects and passes</a></li>
<li><a href="./architecture/frontends-and-backends.md">Frontends and backends</a></li>
<li><a href="./architecture/artifacts.md">Compiled models and other build files</a></li>
<li><a href="./architecture/custom-frontends.md">Write a compiler frontend</a></li>
<li><a href="./architecture/backend-plugins.md">Write a simulation backend</a></li>
</ul>
</div>

<div class="topic-card">
<a id="systems-and-processors"></a>
<h2><a href="./showcase/index.md">Example systems</a></h2>
<p class="topic-desc">Run complete computers, and see how they are built.</p>
<ul>
<li><a href="./showcase/8bit-cpu.md">CPU8: an 8-bit processor</a></li>
<li><a href="./showcase/building-a-6502.md">MOS 6502 processor</a></li>
<li><a href="./showcase/apple-ii-system.md">Apple II system</a></li>
<li><a href="./showcase/game-boy-implementation.md">Game Boy system</a></li>
<li><a href="./showcase/risc-v-rv32i.md">RISC-V cores and operating systems</a></li>
<li><a href="./showcase/ao486.md">AO486: boot DOS on a 486</a></li>
<li><a href="./showcase/sparc64.md">SPARC64: two cores sharing memory</a></li>
<li><a href="./showcase/open-sparc-t1.md">OpenSPARC T1: an eight-core processor</a></li>
<li><a href="./reference/processor-examples.md">OpenSPARC T2, IBM A2O and SonicBOOM</a></li>
<li><a href="./showcase/nvdla.md">Recognize handwritten digits with NVIDIA NVDLA</a></li>
<li><a href="./showcase/riscv-mini.md">riscv-mini: import a Chisel processor</a></li>
</ul>
</div>

<div class="topic-card">
<h2><a href="./reference/index.md">Technical reference</a></h2>
<p class="topic-desc">Look up methods, pins, options and timing.</p>
<ul>
<li><a href="./reference/index.md#ruby-and-components">Ruby and components</a></li>
<li><a href="./reference/index.md#compiler-and-simulation">Compiler and simulation</a></li>
<li><a href="./reference/index.md#tools-and-debugging">Tools and debugging</a></li>
<li><a href="./reference/index.md#processors-and-systems">Processors and systems</a></li>
<li><a href="./reference/glossary.md">Glossary</a></li>
</ul>
</div>

</div>

<a id="implementation-guides"></a>

## Books

Six free [books](https://circt.io/books/) teach digital design from the beginning. Each one builds on the one before: [logic gates and adders](https://circt.io/books/digital-logic/), [an 8-bit processor](https://circt.io/books/cpu8/), the [MOS 6502](https://circt.io/books/mos-6502/), the [Apple II](https://circt.io/books/apple-ii/), the [Game Boy](https://circt.io/books/game-boy/) and [a RISC-V computer that runs Linux](https://circt.io/books/risc-v-linux/).
