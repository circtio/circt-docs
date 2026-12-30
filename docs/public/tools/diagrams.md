---
title: "Diagrams"
tags:
  - tools
  - diagrams
  - ruby
---

You can draw any component from the command line or from Ruby. The first step is to choose the view that answers your question.

<a id="pick-the-smallest-useful-view"></a>

## Choose a view

| Question | View | `--level` |
| --- | --- | --- |
| What are this component's pins? | Component | `component` |
| Which components are inside it? | Hierarchy | `hierarchy` |
| Which wire leads to this input? | Netlist | `netlist` |
| Which gates produce this output? | Gates | `gate` |
| When did this signal change? | A [waveform](./debugging.md) instead of a diagram | — |

<a id="generate-svg-and-dot-diagrams"></a>

## Draw a component from the command line

Run these in a [configured workspace](../installation/dev-environment.md). Some formats also need the `dot` program from Graphviz. Each command prints the path of the file it creates.

```sh
bundle exec circt diagram CIRCT::HDL::FullAdder --level component --format svg --out build/views
bundle exec circt diagram CIRCT::HDL::FullAdder --level gate --bit-blasted --format dot --out build/views
```

| Option | What it does |
| --- | --- |
| `--depth 2` or `--depth all` | Also draws the components inside this one |
| `--bit-blasted` | Draws each bit of a bus as a separate wire in a gate diagram |
| `--format` | `svg` for a scalable drawing, `png` for an image, `dot` for a graph that other programs can process |
| `--all --mode hierarchical` | Draws the hierarchy of every component. This batch form uses `--mode` instead of `--level`. |

<a id="trace-a-carry-through-two-graph-formats"></a>

## Draw a component from Ruby

Drawing from Ruby is useful when a diagram belongs in a code review, because anyone can create it again from the same source. Save this as `views.rb` in the workspace and run `bundle exec ruby views.rb`. It also prints a text version of the diagram.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'

part = CIRCT::HDL::FullAdder.new('add')
graph = part.to_dot
drawing = part.to_svg
raise 'missing graph' unless graph.include?('digraph')
raise 'missing SVG' unless drawing.include?('<svg')
File.write('add.dot', graph)
File.write('add.svg', drawing)
puts part.to_diagram
```

```text
     ┌────────────────────┐
     │        add         │
     │    (FullAdder)     │
     ├────────────────────┤
────▶├a               sum ┤▶────
────▶├b              cout ┤▶────
────▶├cin                 │     
     └────────────────────┘
```

Open `add.svg` to check the pins. `add.dot` describes the same diagram as a graph.

`CIRCT::Diagram` has methods for the other views. `component`, `hierarchy` and `netlist` take a component, while `gate_level` takes a [gate netlist](../synthesis/gate-synthesis.md).

<a id="compare-carry-generation-and-propagation"></a>

## Follow a signal in the simulator

A drawing shows how things are connected, but not what is happening on the wires. The simulator shows both. In this full adder, the carry output can be 1 for two different reasons.

1. Under **Probe**, select `cout`.
2. Set `a` and `b` to 1 and switch `cin` on and off. The two operands produce a carry by themselves, so `cout` stays high.
3. Clear `b` and switch `cin` again. Now `cout` follows `cin`, because the carry is only passing through.

<div data-lab="adder"><a hidden href="https://circt.io/embed/v1/index.html?demo=adder&view=inspect">Open this circuit on circt.io</a></div>

Choose **Mark** to compare two moments, or **Ruby** to see the source code. To put a circuit like this in your own page, see [Embedding circuits in a web page](./embedding.md).

<a id="generate-a-schematic-bundle-in-ruby"></a><a id="simulator-schematic"></a>

## Create data for an interactive schematic

If you are building your own viewer, you can export a schematic as structured data. It contains the component hierarchy and a name for each signal that you can use to look up its live value. Save this as `schematic.rb` and run `bundle exec ruby schematic.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
schematic = CIRCT::Codegen::Schematic.bundle(design: design)
puts "top module: #{schematic.fetch(:top_path)}"
raise 'empty hierarchy' if schematic.fetch(:components).empty?
```

```text
top module: top
```

The top of the hierarchy is always called `top`, whatever the module's own name is.

The [browser simulator](../simulation/browser-simulation.md) uses this format for its **Schematic** tab. [Diagram and schematic formats](../reference/diagrams.md) describes the fields.

**Reference** · [Diagram and schematic formats](../reference/diagrams.md)
