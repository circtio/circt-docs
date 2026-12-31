---
title: "Agent instructions"
tags:
  - tools
  - ruby
  - testing
---

This page is written for a coding agent that is changing an existing design. Share it with your agent, along with the name of the component or board, the behavior you expect and any failing command or recording. The instructions below are addressed to the agent.

<a id="identify-the-design-and-its-environment"></a>

## Learn about the design first

Read the project's own instructions. Then find the Ruby class, the places that use it and the tests that cover it. Write down its ports, with their directions and widths, whether values are signed, and which clock each part uses. For a processor or board, also note the program it runs, its reset address, its memory map and its inputs. Keep these interfaces the same unless the change you were asked for requires otherwise.

Use the dependency versions already selected by the project.

- **Ruby project** — Check the Gemfile and lockfile. Run project commands through `bundle exec` when the project uses Bundler. The [Ruby SDK](../installation/ruby-sdk.md) lists the require paths and board packages.
- **CIRCT workspace** — From the workspace root, run `ruby packages/circt-workspace/verify.rb` to check the pinned projects and `bundle check` to check the installed gems. Follow [workspace setup](../installation/getting-started.md#get-the-workspace) for a new checkout. A mismatch in an existing checkout can mean a component has local changes. Inspect its diff before updating anything.
- **Book example** — Clone [circt-books](https://github.com/circtio/circt-books) next to the workspace. From the workspace root, run `ruby ../circt-books/run.rb 02 --list` to list the examples of Volume 2, and `ruby ../circt-books/run.rb 02 05_sum.rb` to run one.

<a id="establish-the-expected-behavior"></a>

## Run a test before you change anything

Run the smallest relevant test before editing. Keep the exact command, the random seed, the engine and the first failure, so that you can repeat the same test afterwards. For the library counter, the [component spec](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/hdl/sequential/counter_spec.rb) checks counting, rollover and synthesis.

```sh
bundle exec rspec spec/rhdl/hdl/sequential/counter_spec.rb
```

If no test covers the problem, add a small one. Work out the expected values from the specification or a separate calculation, and not by copying what the circuit currently does. When you fix a bug, leave the existing checks as they are. If the specification itself has changed, say which expected values changed and why.

<a id="trace-the-first-incorrect-signal"></a>

## Find the first wrong signal

Use the same starting state and the same inputs for every comparison. In [Ruby test vectors](../basics/testing-with-rspec.md#write-vectors-for-clocked-circuits), an input you leave out keeps its previous value, so always set the reset and enable inputs yourself.

| Design | What to record |
| --- | --- |
| Combinational logic | Set the inputs, call `propagate` on the Ruby component and compare every relevant output. Include the smallest and largest values for each width. |
| Clocked component | Sample data, controls and outputs before and after the active edge. Include reset, a cycle where the value should hold, and several controls active at once. In a compiled session, use `commit: true` on steps that change state. |
| Processor or board | Record the clock cycle where the results first differ, with the program counter, instruction, bus address, write enable and data. Then check that the memory or device changed as that bus activity says it should. |

Use a [probe or a recorded waveform](./debugging.md) to follow the first wrong value back to the logic that drives it. If the problem was reported from the browser simulator, keep the checkpoint, inputs and time. The browser runs compiled models, so rebuild the model before using it to check a change to the Ruby source.

<a id="change-the-ruby-design-and-verify-it"></a>

## Make the change and test it

Change the [Ruby component](../basics/ruby-dsl-fundamentals.md) that is responsible for the behavior. A Ruby `if` runs only while the circuit is being built, so use `mux` for a decision that depends on an input signal. Check the widths of intermediate values, whether reset is active high or low, and which write wins when several happen together.

Run the original command again, followed by the [test suite](./verification.md) around it. If a compiled engine is involved, run the same vectors on both engines and compare them at the same points in the clock cycle.

<a id="check-verilog-output"></a>

## Check the exported Verilog

If the change affects exported hardware, export it with the project's own command and [compiler](../installation/dev-environment.md#install-the-compiler). For the library counter, export into a fresh directory from the workspace root.

```sh
out=$(mktemp -d)
bundle exec circt export --lang verilog --top Counter --out "$out" CIRCT::HDL::Counter
```

Inspect `$out/Counter.v`. The default counter has eight-bit `d` and `q` ports, a rising-edge clock and an asynchronous active-high reset. For other designs, compare the [exported module](../synthesis/verilog-export.md) with the ports and timing you wrote down at the start. If the project has tests for its Verilog, run them.

## Report the result

Say what caused the problem, which files you changed and what is different now. List the commands you ran with their results, and name the signal or check that used to fail and now passes. If a missing engine, disk image or tool stopped you from testing something, say so.
