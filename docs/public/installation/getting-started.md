---
title: "Getting started"
tags:
  - installation
  - quickstart
---

In this guide you install the Ruby interpreter, describe a one-bit circuit and check its output. You need Ruby 3.1 or later. You don't need a hardware compiler.

## Install the interpreter

In the [current workspace](#get-the-workspace), run `irb -Ilib -rcirct/sim/ruby` or [install the standalone interpreter](./ruby-sdk.md#install-the-standalone-interpreter). The `circt-sim-ruby` package includes the DSL as a dependency. The full SDK includes both.

For the older [RubyGems preview](https://rubygems.org/gems/circt-dsl), the interpreter ships inside the DSL gem.

```sh
gem install circt-dsl -v 0.1.0.pre.1
```

## Test a one-bit inverter

An inverter outputs the opposite of its input. Select NOT in the simulator and switch input A on and off. The output is high only when A is low.

<div data-lab="gates"><a hidden href="https://circt.io/embed/v1/index.html?demo=gates&view=inspect">Open this circuit on circt.io</a></div>

To build the same circuit yourself, save this as `inverter.rb` in a new directory.

```ruby
require 'circt/dsl'

class Inverter < CIRCT::Component
  input :a
  output :y

  behavior { y <= ~a }
end

gate = Inverter.new('demo')
[0, 1].each do |value|
  gate.set_input(:a, value)
  gate.propagate
  actual = gate.get_output(:y)
  puts "#{value} -> #{actual}"
  raise 'inverter failed' unless actual == 1 - value
end
```

Then run it.

```sh
ruby inverter.rb
```

```text
0 -> 1
1 -> 0
```

Inside `behavior`, `<=` connects an output to an expression. The rest of the program is the test. It sets a pin with `set_input`, lets the circuit settle with `propagate` and reads the result with `get_output`. If you replace `~a` with `a`, the first check fails because the output is 0 for a low input.

To try other inputs interactively, run `irb -r ./inverter.rb` in the same directory. Create a new gate with `gate = Inverter.new('shell')`, then call `set_input`, `propagate` and `get_output` on it. For a standalone session with the workspace packages installed, run `irb -rcirct/sim/ruby`.

This is the **Ruby reference interpreter**. It runs without Cargo, `libcirctio` or LLVM CIRCT. The [native interpreter](./dev-environment.md#build-the-native-simulation-engines) runs a compiled design. You can [test both](../tools/verification.md) with the same inputs.

## Run the examples

Each example in these docs is a complete Ruby file. How you run it depends on what it loads, and the page tells you when an example needs the compiler.

| The example loads | Install | Run |
| --- | --- | --- |
| `circt/sim/ruby` | [Local interpreter packages](./ruby-sdk.md#install-the-standalone-interpreter) | `ruby example.rb` |
| `circt/dsl` only in the public preview | `gem install circt-dsl -v 0.1.0.pre.1` | `ruby example.rb` |
| `circt/components` or `circt/test` | `gem install circt --pre` | `ruby example.rb` |
| `circt/examples/…` | `gem install circt-examples --pre` | `ruby example.rb` |
| Anything that needs the compiler or a native engine | [Development environment](./dev-environment.md) | `bundle exec ruby example.rb` in the workspace |

If you have a [workspace checkout](#get-the-workspace), you can run all pure Ruby examples without installing any gems. Save the example at the workspace root and replace `ruby example.rb` with this command.

```sh
RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib example.rb
```

It runs the example against the workspace's own source code. `-Ilib` tells Ruby to load the libraries from the checkout, `--disable-gems` keeps installed gems from being used by accident, and `RHDL_MINIMAL_RUNTIME=1` loads only the small interpreter. The variable starts with `RHDL` because that was the toolkit's [earlier name](../introduction/migration.md).

## Get the workspace

The workspace is a Git repository that brings together matching versions of the SDK, compiler tools, simulators and example boards. You need it to export Verilog, use compiled engines, run the full systems or change the SDK.

Before cloning, make sure Git is configured to preserve symbolic links. On Windows, use a Linux filesystem inside WSL.

```sh
git clone https://github.com/circtio/circt-workspace.git
cd circt-workspace
git submodule update --init --recursive -- packages
ruby packages/circt-workspace/verify.rb
```

The last command checks that all 14 component projects are at the expected versions. Repeat it, along with the submodule command, whenever you switch to another revision. Some [system guides](../showcase/index.md) also need reference hardware sources, operating systems or ROMs, which you download separately.

To confirm that the checkout works, save `inverter.rb` at the workspace root and run it against the local packages.

```sh
RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib inverter.rb
```

If you plan to export Verilog or use a compiled engine, continue with [Development environment](./dev-environment.md).

<a id="verification-workflows"></a>

## Next steps

1. [Build your first circuit](./first-circuit.md), a register with a clock, an enable and a reset.
2. Learn the [Ruby DSL basics](../basics/ruby-dsl-fundamentals.md).
3. [Test a full adder with RSpec](../basics/testing-with-rspec.md) against all eight input combinations.
4. If hardware is new to you, read the book [Building Digital Logic](https://circt.io/books/digital-logic/). It begins with a single gate.

**Reference** · [Command-line reference](../reference/cli.md) · [Glossary](../reference/glossary.md)
