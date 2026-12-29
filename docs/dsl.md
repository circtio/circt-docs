# Synthesizable DSL Guide

Current manual · [Ruby DSL syntax and semantics](public/reference/ruby-dsl.md)

Use this index to find a section from an earlier edition.

| Previous section | Current location |
| --- | --- |
| <a name="table-of-contents"></a>Table of Contents | [Ruby DSL syntax and semantics](public/reference/ruby-dsl.md) |
| <a name="overview"></a>Overview | [Ruby DSL syntax and semantics](public/reference/ruby-dsl.md) |
| <a name="port-and-signal-dsl"></a><a name="input-ports"></a><a name="output-ports"></a><a name="internal-wires"></a><a name="complete-port-example"></a>Port and Signal DSL | [Ruby DSL syntax and semantics · Ports and internal wires](public/reference/ruby-dsl.md#ports-and-internal-wires) |
| <a name="parameter-dsl"></a><a name="simple-parameters"></a><a name="computed-parameters"></a><a name="using-parameters-in-ports"></a><a name="accessing-parameters"></a>Parameter DSL | [Ruby DSL syntax and semantics · Parameter binding](public/reference/ruby-dsl.md#parameter-binding) |
| <a name="behavior-dsl"></a><a name="basic-syntax"></a>Behavior DSL | [Ruby DSL syntax and semantics · Combinational behavior](public/reference/ruby-dsl.md#combinational-behavior) |
| <a name="operators"></a><a name="bitwise-operators"></a><a name="arithmetic-operators"></a><a name="shift-operators"></a><a name="comparison-operators-return-1-bit"></a>Operators | [Ruby DSL syntax and semantics · Operators and widths](public/reference/ruby-dsl.md#operators-and-widths) |
| <a name="conditional-selection-mux"></a><a name="case-selection-case_select"></a>Conditional Selection (mux) | [Ruby DSL syntax and semantics · Multiplexers and decode tables](public/reference/ruby-dsl.md#multiplexers-and-decode-tables) |
| <a name="literals-with-explicit-width"></a><a name="local-variables-intermediate-wires"></a>Literals with Explicit Width | [Ruby DSL syntax and semantics · Combinational behavior](public/reference/ruby-dsl.md#combinational-behavior) |
| <a name="bit-selection-and-slicing"></a><a name="concatenation"></a><a name="replication"></a>Bit Selection and Slicing | [Ruby DSL syntax and semantics · Slices, concatenation and replication](public/reference/ruby-dsl.md#slices-concatenation-and-replication) |
| <a name="reduction-operators"></a>Reduction Operators | [Ruby DSL syntax and semantics · Operators and widths](public/reference/ruby-dsl.md#operators-and-widths) |
| <a name="port-width-query"></a>Port Width Query | [Ruby DSL syntax and semantics · Parameter binding](public/reference/ruby-dsl.md#parameter-binding) |
| <a name="complete-behavior-example-alu"></a>Complete Behavior Example (ALU) | [Component behavior and timing · ALU flag contract](public/reference/components.md#alu-flag-contract) |
| <a name="sequential-dsl"></a><a name="basic-syntax-1"></a>Sequential DSL | [Ruby DSL syntax and semantics · Clocked behavior](public/reference/ruby-dsl.md#clocked-behavior) |
| <a name="clocked-cases-and-priority-selection"></a>Clocked cases and priority selection | [Ruby DSL syntax and semantics · Clocked cases and priority](public/reference/ruby-dsl.md#clocked-cases-and-priority) |
| <a name="d-flip-flop"></a>D Flip-Flop | [Component behavior and timing · Flip-flops and latches](public/reference/components.md#flip-flops-and-latches) |
| <a name="register-with-parameters"></a><a name="counter"></a>Register with Parameters | [Component behavior and timing · Registers and counters](public/reference/components.md#registers-and-counters) |
| <a name="program-counter"></a>Program Counter | [Ruby DSL syntax and semantics · Clocked cases and priority](public/reference/ruby-dsl.md#clocked-cases-and-priority) |
| <a name="shift-register"></a>Shift Register | [Component behavior and timing · Registers and counters](public/reference/components.md#registers-and-counters) |
| <a name="jk-flip-flop"></a>JK Flip-Flop | [Component behavior and timing · Flip-flops and latches](public/reference/components.md#flip-flops-and-latches) |
| <a name="non-blocking-assignment-semantics"></a>Non-Blocking Assignment Semantics | [Ruby DSL syntax and semantics · Clocked behavior](public/reference/ruby-dsl.md#clocked-behavior) |
| <a name="structure-dsl"></a><a name="instance-declaration"></a><a name="port-connections"></a><a name="complete-hierarchical-example"></a>Structure DSL | [Ruby DSL syntax and semantics · Instances and connections](public/reference/ruby-dsl.md#instances-and-connections) |
| <a name="generated-verilog"></a>Generated Verilog | [Ruby DSL syntax and semantics · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="memory-dsl"></a><a name="memory-declaration"></a><a name="synchronous-write"></a><a name="asynchronous-read"></a><a name="synchronous-read"></a>Memory DSL | [Ruby DSL syntax and semantics · Memory ports](public/reference/ruby-dsl.md#memory-ports) |
| <a name="complete-ram-example"></a>Complete RAM Example | [Ruby DSL syntax and semantics · Read and write on the same edge](public/reference/ruby-dsl.md#read-and-write-on-the-same-edge) |
| <a name="rom-with-initial-data"></a>ROM with Initial Data | [Ruby DSL syntax and semantics · Read-only images and computed addresses](public/reference/ruby-dsl.md#read-only-images-and-computed-addresses) |
| <a name="dual-port-ram"></a>Dual-Port RAM | [Component behavior and timing · RAM, ROM and register files](public/reference/components.md#ram-rom-and-register-files) |
| <a name="memory-read-expression-in-behavior"></a>Memory Read Expression in Behavior | [Ruby DSL syntax and semantics · Read-only images and computed addresses](public/reference/ruby-dsl.md#read-only-images-and-computed-addresses) |
| <a name="lookup-table"></a>Lookup Table | [Ruby DSL syntax and semantics · Lookup tables](public/reference/ruby-dsl.md#lookup-tables) |
| <a name="state-machine-dsl"></a><a name="basic-syntax-2"></a><a name="transition-types"></a><a name="complete-traffic-light-example"></a>State Machine DSL | [Ruby DSL syntax and semantics · State machines](public/reference/ruby-dsl.md#state-machines) |
| <a name="vec-dsl-hardware-arrays"></a><a name="declaration"></a><a name="accessing-elements"></a>Vec DSL (Hardware Arrays) | [Ruby DSL syntax and semantics · Vectors](public/reference/ruby-dsl.md#vectors) |
| <a name="register-file-example"></a>Register File Example | [RAM, ROM and queues · Two register reads in one cycle](public/components/memory-components.md#two-register-reads-in-one-cycle) |
| <a name="vec-properties"></a>Vec Properties | [Ruby DSL syntax and semantics · Vectors](public/reference/ruby-dsl.md#vectors) |
| <a name="bundle-dsl-aggregate-interfaces"></a><a name="defining-a-bundle"></a><a name="using-bundles"></a><a name="direction-flipping"></a><a name="axi-lite-interface-example"></a>Bundle DSL (Aggregate Interfaces) | [Ruby DSL syntax and semantics · Bundles](public/reference/ruby-dsl.md#bundles) |
| <a name="code-generation"></a>Code Generation | [Ruby DSL syntax and semantics · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="verilog-export"></a>Verilog Export | [Verilog exchange and gate netlists · Verilog export](public/reference/export.md#verilog-export) |
| <a name="module-naming"></a>Module Naming | [Ruby DSL syntax and semantics · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="intermediate-representation"></a>Intermediate Representation | [Compiler API and source maps · Top selection and verified views](public/reference/compiler.md#top-selection-and-verified-views) |
| <a name="circtfirrtl-export"></a>CIRCT/FIRRTL Export | [Ruby DSL syntax and semantics · Compilation and export](public/reference/ruby-dsl.md#compilation-and-export) |
| <a name="circt-import-and-raise-apis"></a>CIRCT Import and Raise APIs | [Ruby DSL syntax and semantics · Regenerate and test a class](public/reference/ruby-dsl.md#regenerate-and-test-a-class) |
| <a name="best-practices"></a>Best Practices | [Ruby DSL syntax and semantics · Cross-engine checks](public/reference/ruby-dsl.md#cross-engine-checks) |
| <a name="use-explicit-widths"></a>Use Explicit Widths | [Ruby DSL syntax and semantics · Operators and widths](public/reference/ruby-dsl.md#operators-and-widths) |
| <a name="prefer-dsl-over-manual-propagate"></a>Prefer DSL Over Manual Propagate | [Ruby DSL syntax and semantics · Cross-engine checks](public/reference/ruby-dsl.md#cross-engine-checks) |
| <a name="use-local-variables-for-clarity"></a>Use Local Variables for Clarity | [Ruby DSL syntax and semantics · Combinational behavior](public/reference/ruby-dsl.md#combinational-behavior) |
| <a name="document-non-synthesizable-features"></a><a name="test-both-simulation-and-synthesis"></a>Document Non-Synthesizable Features | [Ruby DSL syntax and semantics · Cross-engine checks](public/reference/ruby-dsl.md#cross-engine-checks) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
