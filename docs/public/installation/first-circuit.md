---
title: "Build your first circuit"
date: 2025-02-05
tags:
  - installation
  - tutorial
---

A register is a circuit that remembers a value. In this tutorial you build an eight-bit register that stores a new value only when you allow it to, and that clears when you reset it. You then test it over four clock edges.

You need only the [Ruby interpreter](./getting-started.md#install-the-interpreter). The optional export step at the end also needs the compiler.

## Define the register in Ruby

Save this as `byte_register.rb`.

```ruby
# byte_register.rb
require 'circt/dsl'

class ByteRegister < CIRCT::SequentialComponent
  include CIRCT::DSL::Behavior
  include CIRCT::DSL::Sequential

  input :clk
  input :rst
  input :en
  input :d, width: 8
  output :q, width: 8

  sequential clock: :clk, reset: :rst, reset_kind: :sync,
             reset_values: { q: 0 } do
    q <= mux(en, d, q)
  end
end
```

Everything in the `sequential` block happens on a rising edge of `clk`, the moment the clock goes from 0 to 1. On that edge, `mux` picks the new data `d` when `en` is high and the current value `q` when `en` is low. Feeding the old value back in is how the register holds its byte. Reset is checked first, so it wins over both choices.

## Test four rising edges

Save this as `check_register.rb` beside the first file.

```ruby
require_relative 'byte_register'

reg = ByteRegister.new('demo')
# reset, enable, data, expected output
[
  [1, 0, 0x00, 0x00],
  [0, 1, 0x42, 0x42],
  [0, 0, 0xff, 0x42],
  [1, 1, 0xff, 0x00]
].each do |reset, enable, data, expected|
  reg.set_input(:rst, reset)
  reg.set_input(:en, enable)
  reg.set_input(:d, data)
  [0, 1].each do |clk|
    reg.set_input(:clk, clk)
    reg.propagate
  end

  actual = reg.get_output(:q)
  printf "rst=%d en=%d d=%02X q=%02X\n", reset, enable, data, actual
  raise "expected #{expected}, got #{actual}" unless actual == expected
end
```

```sh
ruby check_register.rb
```

```text
rst=1 en=0 d=00 q=00
rst=0 en=1 d=42 q=42
rst=0 en=0 d=FF q=42
rst=1 en=1 d=FF q=00
```

Each row drives the clock low and then high, calling `propagate` after each change. Both calls matter: if the simulator only ever sees a high clock, there is no new rising edge and nothing is stored.

The last two rows are the interesting ones. In row three, `d` changes to `0xFF` but `q` keeps `0x42` because `en` is low. In row four, `q` goes to zero even though `en` is high, because reset has priority.

<a id="inspect-the-enable-signal"></a>

## Try the enable signal in the browser

This simulator uses the register from the component library. Turn writes off, change `d` and step the clock, and the output keeps its previous value. Turn writes on and step again to load `d`.

<div data-lab="register"><a hidden href="https://circt.io/embed/v1/index.html?demo=register&view=inspect">Open this circuit on circt.io</a></div>

The library register differs from yours in one way. Its reset takes effect immediately, while `ByteRegister` waits for the next clock edge. [Registers, counters and clock edges](../components/sequential-logic.md) shows how to test the difference.

<a id="export-the-register"></a>

## Export the register as Verilog

This step is optional. [Install the compiler](./dev-environment.md#install-the-compiler), save `byte_register.rb` at the workspace root and print its Verilog.

```sh
bundle exec ruby -r./byte_register -e 'puts ByteRegister.to_verilog(top_name: "ByteRegister")'
```

In the output, find `module ByteRegister` and the `posedge clk` block. The reset branch comes first, followed by the choice between the new data and the previous value.

Next, learn more of the language in [Ruby DSL basics](../basics/ruby-dsl-fundamentals.md), or see how the [CPU8 book](https://circt.io/books/cpu8/) builds a whole processor out of registers like this one.

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md) · [Component behavior](../reference/components.md)
