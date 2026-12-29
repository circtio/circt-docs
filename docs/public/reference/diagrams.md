---
title: "Diagram graphs and schematic bundles"
tags:
  - reference
  - diagrams
  - ruby
---

The same full adder has one instance, five external ports and a network of internal gates. Its **instance netlist** can be a single rectangle even when its **gate graph** contains several operators. Choose the representation according to what you need to inspect.

## Diagram levels

| `circt diagram --level` | Ruby entry point on `CIRCT::Diagram` | What the graph records |
| --- | --- | --- |
| `component` | `component(instance)` | One block, its sorted inputs and outputs, and an edge per port. Scalars use the port name. Vectors include the high and low indices. |
| `hierarchy` | `hierarchy(instance, depth: 1)` | Top-level ports, registered subcomponents in scope and connections between their wires. Depth 1 includes immediate children. Pass `:all` in Ruby to descend recursively. |
| `netlist` | `netlist(instance)` | Instances at all depths with driver-to-sink connections. A leaf falls back to one node. |
| `gate` | `gate_level(ir, bit_blasted: false, collapse_buses: true)` | Lowered gates, their input and output nets, ports and D flip-flops. Use the gate IR from [synthesis](../synthesis/gate-synthesis.md). |

Hierarchy and netlist builders follow registered wire drivers. An expression inside a behavioral block can contribute no edges to these views. Inspect a compiled schematic for the operations inside the block. For an observable signal and its timing, use the [simulator](./web-simulator.md).

## CLI output and paths

Run these commands from the [workspace](../installation/dev-environment.md). The same component references work in the [terminal debugger](./cli.md#terminal-debugger).

```sh
bundle exec circt diagram arithmetic/full_adder --out build/views
bundle exec circt diagram arithmetic/full_adder --level netlist --format dot --out build/views
bundle exec circt diagram sequential/register_8bit --level gate --format dot --out build/views
bundle exec circt diagram sequential/register_8bit --level gate --bit-blasted --format png --out build/bits
```

A single invocation writes `<instance>_<level>.<format>`. Defaults are `--level component --format svg --out diagrams`. The register commands produce `build/views/reg8_gate.dot` and `build/bits/reg8_gate.png`. Use separate directories to keep variants of the same level and format. Factory names such as `arithmetic/full_adder` give portable filenames. A class reference can leave `::` in the output name.

- `--depth N` limits a `hierarchy` graph. The default is 1. `--depth all` visits every child.
- `--bit-blasted` creates a node for each port bit in a `gate` graph. By default a bus has one node with labels such as `q[3]` on the individual edges. Internal gates still operate on single-bit nets.
- `--format dot` saves the graph directly. `svg` and `png` use [Graphviz](#graphviz-and-file-formats). JSON is available from Ruby.

For a catalog build, `bundle exec circt diagram --all` selects all three batch modes. `--all --mode hierarchical` limits the batch to one mode. The batch writer uses the configured workspace directory, its own set of file formats and the component catalog. Single-component `--out`, `--format` and `--level` settings do not select batch outputs.

| Batch mode | Files below `diagrams/` |
| --- | --- |
| `component` | `component/<category>/<name>.txt`, `.svg` and `.dot` |
| `hierarchical` | `hierarchical/<category>/<name>.txt`, `.svg` and `.dot` |
| `gate` | `gate/<category>/<name>.txt` and `.dot` for the configured synthesis subset |

The batch also regenerates `diagrams/README.md`. Inspect per-component errors before using the index. `circt diagram --clean` recursively removes the three batch directories and this index. Keep hand-edited files elsewhere.

## Ruby graph API

The builders return a `CIRCT::Diagram::IR`. Use its node IDs to traverse edges. Labels can repeat, especially when multiple gates have the same operation. This example finds the gate driving the carry output and saves both the graph and its DOT representation.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'
require 'circt/synth'

adder = CIRCT::HDL::FullAdder.new('adder')
instances = CIRCT::Diagram.netlist(adder)
p instances.nodes.values.map(&:label)

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
netlist = CIRCT::Synth::Lower.from_components(design)
graph = CIRCT::Diagram.gate_level(netlist)
carry = graph.nodes.values.find { |n| n.kind == :port && n.label.end_with?('.cout') }
edge = graph.edges.find { |e| e.to == carry.id }
driver = graph.nodes.fetch(edge.from)
raise 'missing carry gate' unless driver.kind == :gate
p [driver.label, carry.label]

File.write('adder-gates.dot', graph.to_dot)
File.write('adder-graph.json', graph.to_json)
```

| Field | In memory and on disk |
| --- | --- |
| `name` | Graph name. The lowered design can have a different name from the Ruby instance. |
| `nodes` | In memory a hash indexed by ID. `to_h` and `to_json` serialize a list with `id`, `kind`, `label` and `metadata`. |
| `edges` | Ordered list with `from` and `to` IDs and an optional `label`. Use the endpoints for connectivity. |
| `clusters` | Groups with `id`, `label`, member node IDs and nested clusters. |

In the gate view, an internal wire labeled `n23` carries net index 23. A `DFF` receives the D net and drives Q. Additional `EN` and `RST` edges appear when the cell exposes these inputs. The node metadata includes `async_reset`. Consult the [lowered IR](./gate-level.md) for clock selection, initialization, latch state and evaluation order. The drawing omits some of these details.

## Graphviz and file formats

Install the `graphviz` package with your system package manager. On macOS use `brew install graphviz`. On Debian or Ubuntu use `sudo apt install graphviz`. On Windows add the Graphviz `bin` directory to `PATH`. Verify `dot` in the shell that runs the CLI.

```sh
dot -V
dot -Tsvg -Gbgcolor=transparent -Nfontname=Helvetica adder-gates.dot -o adder-gates.svg
dot -Tpng -Gdpi=144 adder-gates.dot -o adder-gates.png
```

`CIRCT::Diagram::RenderSVG.render(graph, format: 'svg')` returns the rendered data. Use `format: 'png'` and `File.binwrite` for raster output. A missing executable or unsuccessful render returns `nil`. The single-component CLI falls back to DOT with a warning. Check which file exists even if the final line prints the requested extension. Running `dot` directly on the saved file exposes layout errors.

For quick inspection, `require 'circt/diagram'` also installs methods on component **instances**. These use the component renderer. Its SVG writer runs in Ruby without a Graphviz subprocess.

| Instance method | Result |
| --- | --- |
| `to_diagram`, `to_schematic` | Text block and detailed text view. Use `style: :ascii` on a limited terminal, `show_values: true` for current values or `show_widths: false` to hide bus widths. |
| `to_hierarchy(max_depth: 3)` | Indented instance tree. |
| `print_diagram`, `print_schematic`, `print_hierarchy` | Print the corresponding text view to standard output. |
| `to_dot`, `to_svg` | Return a string. `save_dot(path)` and `save_svg(path)` write the corresponding file. |

## Interactive schematic format

The viewer needs a stable identity for each signal and its endpoints. `CIRCT::Codegen::Schematic.bundle` takes the compiled design. Its `rhdl.web.schematic.v1` payload includes `generated_at`, `top_path` and a list of components ordered by path. Find the current component by `path`, follow `children` to descend and use `parent_path` on nested components to return. Each component includes its own `schematic`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
bundle = CIRCT::Codegen::Schematic.bundle(design: design)
top = bundle.fetch(:components).find { |c| c[:path] == bundle.fetch(:top_path) }
drawing = top.fetch(:schematic)
carry = drawing.fetch(:nets).find { |net| net[:name] == 'cout' }
pins = drawing.fetch(:pins).to_h { |pin| [pin.fetch(:id), pin] }
p carry.fetch(:live_name)
p carry.fetch(:endpoint_pin_ids).map { |id| pins.fetch(id).fetch(:symbol_id) }
```

- `symbols` identify blocks, operators and interface elements. Each `pin` names its `symbol_id`, side, direction, order and width.
- `nets` associate signals with endpoint, driver and load pin IDs. A bus can have a group and a width.
- `wires` describe individual connections by `net_id`, `from_pin_id` and `to_pin_id`. Several wires can belong to the same net.
- `live_name` is the runtime lookup key when a binding exists. Resolve it against the [signal map from the same build](../architecture/artifacts.md). A missing binding leaves the drawing useful for connectivity but gives no sampled value. Treat it as unavailable.

## Troubleshooting the drawing

| Symptom | Inspect |
| --- | --- |
| A hierarchy has ports and no children | The [hierarchy builder](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/diagram/hierarchy.rb) walks the instance's registered `@subcomponents` down to the requested depth. Check `inputs` and `outputs` on the constructed instance. Behavioral operators appear in the compiled schematic. |
| A connection is absent | The [instance netlist](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/diagram/netlist.rb) follows a wire's `driver` and looks up its owner. Check that the source drives an actual wire and both endpoints are in scope. |
| A gate appears to be missing | Inspect `gates`, `dffs` and `sr_latches` on the lowered netlist. Optimizations can merge expressions. Inspect the [gate records](./gate-level.md#ports-and-serialized-netlists) for storage elements the [gate renderer](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/diagram/gate_level.rb) omits. |
| Layout takes too long | Locate the instance with `--level hierarchy --depth 1`. Render just that module with grouped buses. Inspect the DOT or graph JSON before expanding individual bits. A small number of gates with many overlapping connections can still be expensive to place. |
| The file is blank or opens as text | Confirm the extension and content. Run `dot -Tsvg` on the saved graph and inspect the exit status and error stream. Open the SVG directly to distinguish a render failure from an embedding or sizing problem. |

See the [diagram and visualizer guide](../tools/diagrams.md) for an interactive carry trace, the [Ruby graph builders](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/diagram.rb) for traversal, and the [schematic builder](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/codegen/schematic/schematic.rb) for live signal resolution.
