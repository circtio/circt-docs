---
title: "Write a compiler frontend"
tags:
  - architecture
  - compiler
  - ruby
---

A frontend turns some kind of input into hardware. You can add your own if your program has its own way to describe a circuit, such as a configuration object, and you want to compile it directly.

You may not need one. If your tool can already write [FIRRTL](../reference/compiler.md#compile-firrtl) or MLIR, pass that text to the built-in `:firrtl` or `:mlir` frontend.

## Use the native compiler

The [Rust compiler](https://github.com/circtio/circt-host) can run independently of Ruby. Pick the input closest to what your language produces.

| Start with | Rust input for `Context::compile` | C format for `circtio_compile` |
| --- | --- | --- |
| A [typed circuit](https://github.com/circtio/circt-host/blob/main/crates/circt-builder/README.md) with ports, expressions, registers and hierarchy | `Input::Typed` | `CIRCTIO_BUILDER` with `format: "circt.construction.v2"` |
| FIRRTL text | `Input::Firrtl` | `CIRCTIO_FIRRTL` |
| Hardware MLIR text or bytecode | `Input::Mlir` | `CIRCTIO_MLIR` |

Resolve generator parameters in the frontend and attach source locations to the operations you produce. The native builder accepts typed construction v2, checks the circuit and emits FIRRTL 7. You can also submit existing FIRRTL or hardware MLIR directly. Each backend chooses how to prepare the verified design for execution.

The [Rust adder](https://github.com/circtio/circt-host/blob/main/crates/circt-core/examples/compile.rs) shows how to construct a design and replay its FIRRTL. The [C examples](https://github.com/circtio/circt-host/blob/main/test/design.c) submit complete [typed circuits](https://github.com/circtio/circt-contracts/blob/main/schemas/construction-v2.schema.json) and query the compiled hardware through [ABI 2](https://github.com/circtio/circt-host/blob/main/ABI.md). For large designs, use the [batch requests](https://github.com/circtio/circt-host/blob/main/ABI.md#build) to submit children first and pass their interfaces to the parents. For an extension inside a Ruby application, use the registration API below.

<a id="register-a-parameterized-inverter-frontend"></a>

## Compile from a number

This frontend takes a width and returns an inverter of that size. After [setting up the compiler](../installation/dev-environment.md), save it as `emitter.rb` and run `bundle exec ruby emitter.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

compiler = CIRCT::Compiler.new
compiler.register(:invert_width) do |bits, top:|
  raise ArgumentError, 'expected 1..32' unless bits.is_a?(Integer) && bits.between?(1, 32)
  raise ArgumentError, 'choose a top' if top.to_s.empty?

  CIRCT::HDL::BitwiseNot.to_mlir_hierarchy(
    top_name: top, parameters: { width: bits }
  )
end

design = compiler.compile(6, frontend: :invert_width, top: 'Invert6')
raise 'wrong pins' unless design.interface.map(&:width) == [6, 6]
puts "#{design.top_name}: #{design.interface.map(&:width).join(' and ')} bits"
```

```text
Invert6: 6 and 6 bits
```

`register` belongs to this one `compiler` object, so it doesn't affect other compilers in your program. Checking the input first gives a clear message for a mistake such as a width of 0.

<a id="emitter-contract"></a>

## What a frontend returns

`register` takes a name and a block. The block receives the input, `top:` and any other keyword options from the call. Using the same name twice on one compiler raises an error. The block must return one of these.

| Return | What the compiler does |
| --- | --- |
| A string of hardware MLIR or bytecode | Checks it and finds the top module |
| `CIRCT::Compiler::Emission` | The same, and also keeps the source files, history and a suggested top module |
| `CIRCT::Design` | Uses this design, after checking that its top module matches |

`Emission` is the best choice for a real frontend, because it records where the hardware came from. In this second example, `__FILE__` is the Ruby file that generated it. Save it as `emission.rb` and run `bundle exec ruby emission.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

compiler = CIRCT::Compiler.new
compiler.register(:library_part) do |part, top:|
  CIRCT::Compiler::Emission.new(
    mlir: part.to_mlir_hierarchy(top_name: top),
    top: top,
    files: [__FILE__],
    provenance: { emitter: 'library_part', version: 1 }
  )
end
design = compiler.compile(CIRCT::HDL::HalfAdder, frontend: :library_part, top: 'Half')
raise 'missing output' unless design.interface.map(&:name).include?('cout')
puts "made by #{design.provenance.inspect[/library_part/]}"
```

```text
made by library_part
```

If the caller passes `top:`, it is used instead of the one you suggest. To test your frontend, compare its output with a component you trust by running [the same test vectors](../tools/verification.md) on both. To add a simulator instead, see [Write a simulation backend](./backend-plugins.md).

**Reference** · [Compiler API](../reference/compiler.md)
