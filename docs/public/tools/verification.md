---
title: "Regression and compatibility tests"
tags:
  - tools
  - testing
  - ruby
---

After you change a design or switch engines, you want to know that everything still works as before. A **regression test** repeats checks that used to pass. A **parity test** runs the same inputs on two engines and checks that the results are equal. This page shows how to write a parity test, and how to run the project's own test suites.

<a id="compare-register-behavior-across-backends"></a>

## Compare two engines on a clocked circuit

For a circuit with a clock, compare the outputs twice per cycle: once while the clock is low and once after the rising edge. If you compared only after the edge, you would miss a register that updates half a cycle too early.

This program checks a register in the Ruby interpreter, then in the native interpreter, and compares the two sets of results. [Build the native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines) first, then save it as `register_parity.rb` and run `bundle exec ruby register_parity.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/test'
require 'circt/sim/rust'

steps = [
  { inputs: { clk: 0, rst: 1, en: 0, d: 0 }, outputs: { q: 0 } },
  { inputs: { clk: 1 }, commit: true, outputs: { q: 0 } },
  { inputs: { clk: 0, rst: 0, en: 1, d: 37 }, outputs: { q: 0 } },
  { inputs: { clk: 1 }, commit: true, outputs: { q: 37 } },
  { inputs: { clk: 0, en: 0, d: 99 }, outputs: { q: 37 } },
  { inputs: { clk: 1 }, commit: true, outputs: { q: 37 } }
]
part = CIRCT::HDL::Register
reference = CIRCT::Test.check(part.new('reference'), steps)
design = CIRCT.compile(part, frontend: :ruby, top: 'Reg')
CIRCT::Session.open(design, backend: :interpreter) do |sim|
  raise 'parity failure' unless CIRCT::Test.check(sim, steps) == reference
end
puts "#{steps.size} samples match"
```

```text
6 samples match
```

The fourth row stores 37. The last two rows offer 99 while the enable is off, so the output must stay at 37. If a check fails, the error shows which row it was, with the inputs, the pin, and the expected and actual values.

To check a different engine, change `backend:` and keep the rows the same.

<a id="run-the-reference-tests-in-ci"></a>

## Run basic checks without a compiler

In an [initialized workspace](../installation/getting-started.md#get-the-workspace), two checks need only Ruby. The project's [CI job](https://github.com/circtio/circt-workspace/blob/main/.github/workflows/tests.yml) runs them first, before it installs anything. In your own CI, make them separate steps so that a failure stops the job.

```sh
ruby --disable-gems packages/circt-workspace/verify.rb
RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib -rcirct/dsl spec/fixtures/circt/accumulator.rb
```

The first checks that the workspace packages are at the right versions. The second runs a small [accumulator circuit](https://github.com/circtio/circt-workspace/blob/main/spec/fixtures/circt/accumulator.rb) for 256 cycles and compares it with ordinary Ruby arithmetic. If it fails, save the commit, random seed, cycle, inputs and results, so that you can repeat the same run.

<a id="select-a-regression-suite"></a>

## Choose a test suite

Start with the test for the component you changed. Larger suites take longer and may need extra tools, native engines, reference designs or operating system images. After [setting up the workspace](../installation/dev-environment.md), run `bundle exec rake deps:check` to see what is missing.

| Command | What it tests |
| --- | --- |
| `bundle exec rspec spec/rhdl/hdl/arithmetic/full_adder_spec.rb` | One component |
| `bundle exec rspec spec/rhdl/sim/session_spec.rb` | The session API |
| `bundle exec rake 'spec:short[gameboy]'` | Quick checks for one board |
| `bundle exec rake 'pspec:med[riscv]'` | Component and integration tests for RISC-V, in parallel |
| `bundle exec rake pspec:full` | Everything, including imports, firmware, other simulators and complete boots |
| `bundle exec rake spec:bench:quick` | How long the tests take, to help you choose |

- The complete short suite also needs Icarus Verilog and the Apple II reference design. Download the design with `git submodule update --init --recursive -- examples/apple2/reference`.
- Tests that lack something they need are normally skipped. Set `RHDL_FAIL_ON_PENDING=1` to make them fail instead.
- To see which tests a command would run, set `SPEC_OPTS=--dry-run`.

<a id="verify-sdk-packages-and-artifact-formats"></a>

## Check packages and file formats

Run these after changing how the SDK is packaged, or how it saves models. Put `bundle exec rake` in front of each one.

| Task | What it checks |
| --- | --- |
| `packages:verify` | Package versions, links and documentation |
| `packages:check` | Each gem builds and loads on its own |
| `packages:native` | The same, plus the installed engines on a [shared set of counter tests](https://github.com/circtio/circt-conformance/blob/main/counter.json). It also [reopens a saved model](https://github.com/circtio/circt-rb/blob/main/test/conformance.rb) without the compiler. |
| `packages:contracts` | Generated files follow the published [file formats](https://github.com/circtio/circt-contracts) |
| `web:check` | The browser engines and the web build. Also run `bun run verify:bundle` in `web` to check its workers and assets. |

The formats are described in [Compiled models and other build files](../architecture/artifacts.md).

<a id="investigate-board-specific-failures"></a>

## Investigate a board that doesn't boot

Compare the failing run with one that works, and find the first difference between them. It will usually be a program counter, a bus access or a write to a device. Along with it, save the versions of the operating system image and model, the state after reset, the unit of time in the recording and the engine.

CPU8 also has an optional comparison that runs on a GPU. `bundle exec rake deps:check_gpu` tells you whether your computer supports it. If it does, set `RHDL_ENABLE_ARCILATOR_GPU=1` to make the [GPU test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/8bit/hdl/cpu/arcilator_gpu_parity_spec.rb) run.

**Reference** · [Simulation API](../reference/simulation.md) · [Debugging API](../reference/debugging.md)
