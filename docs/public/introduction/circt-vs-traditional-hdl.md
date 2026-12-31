---
title: "Convert between Ruby and Verilog"
tags:
  - introduction
  - comparison
---

You can export a Ruby component as Verilog, and turn Verilog back into Ruby. This guide does both with a one-bit multiplexer, a circuit that uses a select input to choose between two data inputs. Running the same test before and after the round trip shows whether the conversion kept the behavior.

<a id="define-and-test-the-multiplexer"></a>

## Write the multiplexer and its test

Save this as `choose.rb` in the [workspace](../installation/getting-started.md#get-the-workspace), because the second step needs the compiler. You can already [run it](../installation/getting-started.md#run-the-examples) with `ruby choose.rb`.

```ruby
# choose.rb
require 'circt/dsl'

class Choose < CIRCT::Component
  input :select_b
  input :a
  input :b
  output :y
  behavior { y <= mux(select_b, b, a) }
end

def check_selector(component)
  dut = component.new('choice')
  [0, 1].repeated_permutation(3) do |select_b, a, b|
    dut.set_input(:select_b, select_b)
    dut.set_input(:a, a)
    dut.set_input(:b, b)
    dut.propagate
    expected = select_b == 1 ? b : a
    raise [select_b, a, b].inspect unless dut.get_output(:y) == expected
  end
  puts '8 input combinations passed'
end

check_selector(Choose)
```

```text
8 input combinations passed
```

The circuit and its test make the same choice in different ways. Inside `behavior`, `mux` builds hardware with two data paths. In the test, a plain Ruby conditional picks the expected value for one set of inputs. A Ruby conditional wouldn't work inside the circuit, because it runs only once, while the circuit is being built.

<a id="export-verilog-and-regenerate-ruby"></a>

## Export to Verilog and import it again

[Install the compiler](../installation/dev-environment.md), save this second program as `round_trip_mux.rb` beside `choose.rb` and run `bundle exec ruby round_trip_mux.rb`. It writes `choice.v` in the current directory, so use a fresh directory if you already have a file with that name.

<!-- test:compiled -->
```ruby
require_relative 'choose'
require 'circt/import'
require 'circt/raise'

original = CIRCT.compile(Choose, frontend: :ruby, top: 'Choose')
File.write('choice.v', CIRCT::Codegen.verilog(original))
imported = CIRCT.compile('choice.v', frontend: :systemverilog, top: 'Choose')
raised = CIRCT::Raise.to_components(imported.mlir, top: 'Choose', strict: true)
raise 'Could not raise selector' unless raised.success?
check_selector(raised.components.fetch('Choose'))
```

<a id="check-the-regenerated-component"></a>

```text
8 input combinations passed
8 input combinations passed
```

The first line comes from `choose.rb`, which runs its own check when it is loaded. The second is the regenerated component.

## What the round trip checks

The program writes a Verilog module, reads it back with LLVM CIRCT's `circt-verilog` and then **raises** the result, which means converting it into a Ruby class you can edit. The test only looks at input and output pins, so it doesn't matter that the regenerated class uses different names internally. A swapped data input or an inverted select bit would fail it.

For a larger project, [import the source files](../synthesis/legacy-ip-integration.md) and read the import report before deciding which modules to turn into Ruby. To use several copies of the multiplexer in one design, see [Ports and interfaces](../basics/ports-and-interfaces.md).

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md) · [Import and export formats](../reference/export.md)
