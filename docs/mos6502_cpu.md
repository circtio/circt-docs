# MOS 6502 CPU Implementation

> [!NOTE]
> **This page has moved.** Read [MOS 6502 reference](public/reference/mos-6502.md) instead.

This old address is kept so that existing links still work. If you followed a link to a section, find its new location in the table.

| Old section | New location |
| --- | --- |
| <a name="architecture-overview"></a>Architecture Overview | [MOS 6502 reference · Pins](public/reference/mos-6502.md#pins) |
| <a name="components"></a>Components | [MOS 6502 reference · Flags and arithmetic](public/reference/mos-6502.md#flags-and-arithmetic) |
| <a name="cpu-hdlcpurb"></a><a name="alu-hdlalurb"></a>CPU (hdl/cpu.rb) | [MOS 6502 reference · Pins](public/reference/mos-6502.md#pins) |
| <a name="control-unit-hdlcontrol_unitrb"></a>Control Unit (hdl/control_unit.rb) | [MOS 6502 reference · Timing](public/reference/mos-6502.md#timing) |
| <a name="instruction-decoder-hdlinstruction_decoderrb"></a>Instruction Decoder (hdl/instruction_decoder.rb) | [MOS 6502 reference · Instruction codes](public/reference/mos-6502.md#instruction-codes) |
| <a name="address-generator-hdladdress_genrb"></a><a name="datapath-hdldatapathrb"></a>Address Generator (hdl/address_gen.rb) | [MOS 6502 reference · How instructions find their data](public/reference/mos-6502.md#how-instructions-find-their-data) |
| <a name="memory-hdlmemoryrb"></a>Memory (hdl/memory.rb) | [MOS 6502 reference · Pins](public/reference/mos-6502.md#pins) |
| <a name="simulation-backends"></a><a name="isa-simulator-utilitiessimulatorsisa_simulatorrb"></a><a name="native-rust-extension-utilitiessimulatorsisa_simulator_nativerb"></a><a name="ruby-isa-runner"></a><a name="ir-simulator"></a>Simulation Backends | [MOS 6502 reference · Ways to run it](public/reference/mos-6502.md#ways-to-run-it) |
| <a name="assembler"></a>Assembler | [MOS 6502 reference · Assemble and run a program](public/reference/mos-6502.md#assemble-and-run-a-program) |
| <a name="test-programs"></a><a name="algorithms-algorithms_specrb"></a>Test Programs | [MOS 6502 reference · Tests and speed](public/reference/mos-6502.md#tests-and-speed) |
| <a name="instructions-instructions_specrb"></a>Instructions (instructions_spec.rb) | [MOS 6502 reference · Instruction codes](public/reference/mos-6502.md#instruction-codes) |
| <a name="addressing-modes-addressing_modes_specrb"></a>Addressing Modes (addressing_modes_spec.rb) | [MOS 6502 reference · How instructions find their data](public/reference/mos-6502.md#how-instructions-find-their-data) |
| <a name="file-structure"></a>File Structure | [MOS 6502 reference · Tests and speed](public/reference/mos-6502.md#tests-and-speed) |
| <a name="testing"></a>Testing | [MOS 6502 reference · Tests and speed](public/reference/mos-6502.md#tests-and-speed) |
| <a name="performance-benchmarks"></a>Performance Benchmarks | [MOS 6502 reference · Tests and speed](public/reference/mos-6502.md#tests-and-speed) |
| <a name="debugging"></a><a name="disassembly"></a><a name="breakpoints"></a>Debugging | [MOS 6502 reference · Assemble and run a program](public/reference/mos-6502.md#assemble-and-run-a-program) |
| <a name="references"></a>References | [MOS 6502 reference · Instruction codes](public/reference/mos-6502.md#instruction-codes) |
| <a name="see-also"></a>See Also | [MOS 6502 processor](public/showcase/building-a-6502.md) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
