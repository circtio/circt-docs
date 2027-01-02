---
title: "Ruby SDK"
tags:
  - installation
  - ruby
  - packages
---

The Ruby SDK is made up of small gems, so a program can load only the parts it uses. This page shows how to install them, and lists what each one provides.

## Install from RubyGems

You need Ruby 3.1 or later. The [`circt` gem](https://rubygems.org/gems/circt/versions/0.2.0.pre.1) installs all 19 SDK gems, including the test library and the command-line tool. One of its dependencies, `fiddle`, is compiled during installation, so you also need a C compiler, Make and the development headers for libffi and Ruby. If you use the system Ruby on Debian or Ubuntu, install `build-essential`, `ruby-dev` and `libffi-dev`.

```sh
gem install circt -v 0.2.0.pre.1
ruby -rcirct -e 'puts CIRCT::VERSION'
circt --help
```

To fix the published version in a Bundler project, add `gem 'circt', '0.2.0.pre.1'` to your Gemfile, run `bundle install` and start your Ruby commands with `bundle exec`. The [native compiler](./dev-environment.md#source-and-prebuilt-compilers) builds from packaged sources on first use. For hardware compilation, install the pinned CIRCT tools and a Rust toolchain.

## Install the standalone interpreter

Use the [reference simulator](https://rubygems.org/gems/circt-sim-ruby/versions/0.2.0.pre.1) for interactive development. RubyGems also installs `circt-dsl` and `circt-support`. All three packages are pure Ruby and need no compiler, FFI library or native extensions.

```sh
gem install circt-sim-ruby -v 0.2.0.pre.1
irb -rcirct/sim/ruby
```

You can also start `irb -Ilib -rcirct/sim/ruby` from the workspace root without installing anything. Try the [one-bit inverter](./getting-started.md#test-a-one-bit-inverter) there. To compile with optional type annotations, install `circt-core` alongside `circt-dsl` and [set up the CIRCT tools](./dev-environment.md). The full `circt` gem includes the frontend, interpreter and compiler.

<a id="ruby-entry-points"></a>

## What each package provides

The `0.2.0.pre.1` distribution includes 19 SDK gems. The source preview adds
`circt-graph-interpreter` for [interactive simulation in IRB](../simulation/interactive-graphs.md).
Load a part of the SDK with `require`. [Run the examples](./getting-started.md#run-the-examples) explains which command to use for each kind of program.

| Require path | What it provides |
| --- | --- |
| `circt/support` | Shared version, workspace and language utilities |
| `circt/dsl` | Declarations, optional hardware types and elaboration for `CIRCT::Component` and `CIRCT::SequentialComponent` |
| `circt/sim/ruby` | The pure Ruby reference interpreter, clock scheduler and interactive simulation |
| `circt/graph_interpreter` | The shared Rust interpreter for uncompiled hardware, available in the source preview |
| `circt/components` | Reusable `CIRCT::HDL` gates, arithmetic units, registers and storage |
| `circt/test` | `CIRCT::Test.check` for input vectors and assertions |
| `circt/core` | `CIRCT.compile`, `CIRCT::Compiler`, verified designs and code generation through the native compiler |
| `circt/import` | Typed import reports, mixed sources and staged VHDL |
| `circt/raise` | Regeneration of supported MLIR as Ruby components |
| `circt/synth` | Gate-level lowering |
| `circt/sim` | Model loading, sessions and the backend registry |
| `circt/sim/rust` | Native interpreter, JIT and ahead-of-time compiler |
| `circt/sim/arcilator` | LLVM-based simulation |
| `circt/sim/verilator` | Verilator simulation of generated SystemVerilog |
| `circt/sim/gates` | Parallel gate-level simulation |
| `circt/debug` | Probes, watchpoints, breakpoints and waveform capture |
| `circt/tui` | Terminal debugger |
| `circt/diagram` | Schematics, hierarchy and graph output |
| `circt/cli` | CLI and task implementations |
| `circt` | SDK umbrella, built-in session adapters and compatibility layer |

To install one part on its own, turn its require path into a gem name by replacing each slash or underscore with a dash. For example, `circt/sim/gates` is in the gem `circt-sim-gates`. The exception is `circt/verifier`, a smaller entry point inside `circt-core`. The [entry point tests](https://github.com/circtio/circt-rb/blob/main/test/entrypoints.rb) load each part separately.

## Test a library half adder

A half adder adds two one-bit numbers. The answer can need two bits, so it comes out as a sum and a carry. Save this as `half_adder.rb` and run `ruby half_adder.rb`.

```ruby
require 'circt/components'
require 'circt/test'

adder = CIRCT::HDL::HalfAdder.new('half')
vectors = [0, 1].product([0, 1]).map do |a, b|
  { inputs: { a: a, b: b },
    outputs: { sum: (a + b) & 1, cout: (a + b) >> 1 } }
end
p CIRCT::Test.check(adder, vectors).last
```

```text
{:sum=>0, :cout=>1}
```

The program prints the last case, where 1 + 1 gives a sum of 0 and a carry of 1. Newer Ruby versions print the same result as `{sum: 0, cout: 1}`. If any pin had the wrong value, [`CIRCT::Test.check`](../basics/testing-with-rspec.md) would have stopped with an error.

<a id="board-packages"></a>

## Install the example boards

The processors and computer systems in these docs come as [seven more libraries](https://rubygems.org/gems/circt-examples/versions/0.2.0.pre.1). To check the installation, the second command below assembles a 6502 instruction. It should print `[169, 42]`.

```sh
gem install circt-examples -v 0.2.0.pre.1
ruby -rcirct/examples -e 'p CIRCT::Examples::MOS6502::Assembler.new.assemble(%q(LDA #$2A))'
```

In a Bundler project, add `gem 'circt-examples', '0.2.0.pre.1'` to the same Gemfile. The gems contain the hardware only. To run a full system with its display and controls, use the [workspace](./getting-started.md#get-the-workspace), and supply any ROM images or disks yourself.

`require 'circt/examples'` loads each board when you first use it. To load a single board directly, add its name, as in `require 'circt/examples/cpu8'`.

| Name after `circt/examples/` | Main class inside `CIRCT::Examples` |
| --- | --- |
| [cpu8](../showcase/8bit-cpu.md) | `CPU8::Harness` |
| [mos6502](../showcase/building-a-6502.md) | `MOS6502::CPU`, `MOS6502::Assembler` |
| [apple2](../showcase/apple-ii-system.md) | `Apple2::Apple2` |
| [gameboy](../showcase/game-boy-implementation.md) | `GameBoy::Gameboy` |
| [riscv](../showcase/risc-v-rv32i.md) | `RISCV::CPU`, `RISCV::Pipeline::CPU` |
| [ao486](../showcase/ao486.md) | `AO486::Import::CpuImporter` |
| [sparc64](../showcase/sparc64.md) | `SPARC64::Import::SystemImporter` |

The first five are handwritten in Ruby, so they run in the Ruby interpreter. The last two are importers for existing hardware and need the [full compiler setup](./dev-environment.md). The Game Boy also has a separate importer, `circt/examples/gameboy/import`. If a runner's files are outside the usual workspace layout, set `CIRCT_EXAMPLES_ROOT` before loading the gem.

<a id="package-isolation-checks"></a>

## Check the packages after a change

If you change the SDK, run `bundle exec rake packages:check` in the workspace. It builds and tests each gem on its own, which catches a gem that uses another one without declaring it. If you use native engines, [build them](./dev-environment.md#build-the-native-simulation-engines) before starting the Ruby process that loads them.

<a id="frontend-roadmap"></a>

## Other languages

The [`circt` crate](https://crates.io/crates/circt) verifies hardware MLIR and generates bytecode with the pinned `circt-opt`. Add `circt = "=0.1.0-alpha.2"` to the `[dependencies]` section in `Cargo.toml`.

The workspace provides a [Rust library and C API](../architecture/custom-frontends.md#use-the-native-compiler) for programs that want the same compiler without embedding Ruby. These are compiler interfaces. Each language can supply its own component syntax, generators and interactive shell. Tools that already emit FIRRTL or hardware MLIR can pass those formats directly to the compiler.

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md) · [Command-line reference](../reference/cli.md)
