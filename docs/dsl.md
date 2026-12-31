# Synthesizable DSL Guide

> [!NOTE]
> **This page has moved.** Read [Ruby DSL reference](public/reference/ruby-dsl.md) instead.

This old address is kept so that existing links still work. If you followed a link to a section, find its new location in the table.

| Old section | New location |
| --- | --- |
| <a name="table-of-contents"></a>Table of Contents | [Ruby DSL reference](public/reference/ruby-dsl.md) |
| <a name="overview"></a>Overview | [Ruby DSL reference](public/reference/ruby-dsl.md) |
| <a name="port-and-signal-dsl"></a><a name="input-ports"></a><a name="output-ports"></a><a name="internal-wires"></a><a name="complete-port-example"></a>Port and Signal DSL | [Ruby DSL reference · Ports and internal wires](public/reference/ruby-dsl.md#ports-and-internal-wires) |
| <a name="parameter-dsl"></a><a name="simple-parameters"></a><a name="computed-parameters"></a><a name="using-parameters-in-ports"></a><a name="accessing-parameters"></a>Parameter DSL | [Ruby DSL reference · Parameters](public/reference/ruby-dsl.md#parameters) |
| <a name="behavior-dsl"></a><a name="basic-syntax"></a>Behavior DSL | [Ruby DSL reference · Combinational behavior](public/reference/ruby-dsl.md#combinational-behavior) |
| <a name="operators"></a><a name="bitwise-operators"></a><a name="arithmetic-operators"></a><a name="shift-operators"></a><a name="comparison-operators-return-1-bit"></a>Operators | [Ruby DSL reference · Operators and widths](public/reference/ruby-dsl.md#operators-and-widths) |
| <a name="conditional-selection-mux"></a><a name="case-selection-case_select"></a>Conditional Selection (mux) | [Ruby DSL reference · Choose between values](public/reference/ruby-dsl.md#choose-between-values) |
| <a name="literals-with-explicit-width"></a><a name="local-variables-intermediate-wires"></a>Literals with Explicit Width | [Ruby DSL reference · Combinational behavior](public/reference/ruby-dsl.md#combinational-behavior) |
| <a name="bit-selection-and-slicing"></a><a name="concatenation"></a><a name="replication"></a>Bit Selection and Slicing | [Ruby DSL reference · Select, join and repeat bits](public/reference/ruby-dsl.md#select-join-and-repeat-bits) |
| <a name="reduction-operators"></a>Reduction Operators | [Ruby DSL reference · Operators and widths](public/reference/ruby-dsl.md#operators-and-widths) |
| <a name="port-width-query"></a>Port Width Query | [Ruby DSL reference · Parameters](public/reference/ruby-dsl.md#parameters) |
| <a name="complete-behavior-example-alu"></a>Complete Behavior Example (ALU) | [Component behavior · ALU operations and flags](public/reference/components.md#alu-operations-and-flags) |
| <a name="sequential-dsl"></a><a name="basic-syntax-1"></a>Sequential DSL | [Ruby DSL reference · Clocked behavior](public/reference/ruby-dsl.md#clocked-behavior) |
| <a name="clocked-cases-and-priority-selection"></a>Clocked cases and priority selection | [Ruby DSL reference · Choose between values in a clocked block](public/reference/ruby-dsl.md#choose-between-values-in-a-clocked-block) |
| <a name="d-flip-flop"></a>D Flip-Flop | [Component behavior · Flip-flops and latches](public/reference/components.md#flip-flops-and-latches) |
| <a name="register-with-parameters"></a><a name="counter"></a>Register with Parameters | [Component behavior · Registers and counters](public/reference/components.md#registers-and-counters) |
| <a name="program-counter"></a>Program Counter | [Ruby DSL reference · Choose between values in a clocked block](public/reference/ruby-dsl.md#choose-between-values-in-a-clocked-block) |
| <a name="shift-register"></a>Shift Register | [Component behavior · Registers and counters](public/reference/components.md#registers-and-counters) |
| <a name="jk-flip-flop"></a>JK Flip-Flop | [Component behavior · Flip-flops and latches](public/reference/components.md#flip-flops-and-latches) |
| <a name="non-blocking-assignment-semantics"></a>Non-Blocking Assignment Semantics | [Ruby DSL reference · Clocked behavior](public/reference/ruby-dsl.md#clocked-behavior) |
| <a name="structure-dsl"></a><a name="instance-declaration"></a><a name="port-connections"></a><a name="complete-hierarchical-example"></a>Structure DSL | [Ruby DSL reference · Instances and connections](public/reference/ruby-dsl.md#instances-and-connections) |
| <a name="generated-verilog"></a>Generated Verilog | [Ruby DSL reference · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="memory-dsl"></a><a name="memory-declaration"></a><a name="synchronous-write"></a><a name="asynchronous-read"></a><a name="synchronous-read"></a>Memory DSL | [Ruby DSL reference · Memory ports](public/reference/ruby-dsl.md#memory-ports) |
| <a name="complete-ram-example"></a>Complete RAM Example | [Ruby DSL reference · Read and write on the same edge](public/reference/ruby-dsl.md#read-and-write-on-the-same-edge) |
| <a name="rom-with-initial-data"></a>ROM with Initial Data | [Ruby DSL reference · Read-only memory and calculated addresses](public/reference/ruby-dsl.md#read-only-memory-and-calculated-addresses) |
| <a name="dual-port-ram"></a>Dual-Port RAM | [Component behavior · RAM, ROM and register files](public/reference/components.md#ram-rom-and-register-files) |
| <a name="memory-read-expression-in-behavior"></a>Memory Read Expression in Behavior | [Ruby DSL reference · Read-only memory and calculated addresses](public/reference/ruby-dsl.md#read-only-memory-and-calculated-addresses) |
| <a name="lookup-table"></a>Lookup Table | [Ruby DSL reference · Lookup tables](public/reference/ruby-dsl.md#lookup-tables) |
| <a name="state-machine-dsl"></a><a name="basic-syntax-2"></a><a name="transition-types"></a><a name="complete-traffic-light-example"></a>State Machine DSL | [Ruby DSL reference · State machines](public/reference/ruby-dsl.md#state-machines) |
| <a name="vec-dsl-hardware-arrays"></a><a name="declaration"></a><a name="accessing-elements"></a>Vec DSL (Hardware Arrays) | [Ruby DSL reference · Vectors](public/reference/ruby-dsl.md#vectors) |
| <a name="register-file-example"></a>Register File Example | [RAM, ROM and queues · Read two registers at once](public/components/memory-components.md#read-two-registers-at-once) |
| <a name="vec-properties"></a>Vec Properties | [Ruby DSL reference · Vectors](public/reference/ruby-dsl.md#vectors) |
| <a name="bundle-dsl-aggregate-interfaces"></a><a name="defining-a-bundle"></a><a name="using-bundles"></a><a name="direction-flipping"></a><a name="axi-lite-interface-example"></a>Bundle DSL (Aggregate Interfaces) | [Ruby DSL reference · Bundles](public/reference/ruby-dsl.md#bundles) |
| <a name="code-generation"></a>Code Generation | [Ruby DSL reference · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="verilog-export"></a>Verilog Export | [Import and export formats · Export Verilog from Ruby](public/reference/export.md#export-verilog-from-ruby) |
| <a name="module-naming"></a>Module Naming | [Ruby DSL reference · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="intermediate-representation"></a>Intermediate Representation | [Compiler API · Choose the top module](public/reference/compiler.md#choose-the-top-module) |
| <a name="circtfirrtl-export"></a>CIRCT/FIRRTL Export | [Ruby DSL reference · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="circt-import-and-raise-apis"></a>CIRCT Import and Raise APIs | [Ruby DSL reference · Turn a design back into Ruby](public/reference/ruby-dsl.md#turn-a-design-back-into-ruby) |
| <a name="best-practices"></a>Best Practices | [Ruby DSL reference · Compare Ruby with the compiled design](public/reference/ruby-dsl.md#compare-ruby-with-the-compiled-design) |
| <a name="use-explicit-widths"></a>Use Explicit Widths | [Ruby DSL reference · Operators and widths](public/reference/ruby-dsl.md#operators-and-widths) |
| <a name="prefer-dsl-over-manual-propagate"></a>Prefer DSL Over Manual Propagate | [Ruby DSL reference · Compare Ruby with the compiled design](public/reference/ruby-dsl.md#compare-ruby-with-the-compiled-design) |
| <a name="use-local-variables-for-clarity"></a>Use Local Variables for Clarity | [Ruby DSL reference · Combinational behavior](public/reference/ruby-dsl.md#combinational-behavior) |
| <a name="document-non-synthesizable-features"></a><a name="test-both-simulation-and-synthesis"></a>Document Non-Synthesizable Features | [Ruby DSL reference · Compare Ruby with the compiled design](public/reference/ruby-dsl.md#compare-ruby-with-the-compiled-design) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
