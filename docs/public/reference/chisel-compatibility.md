---
title: "Chisel 7.17 compatibility"
tags:
  - reference
  - ruby
  - verification
---

# Chisel 7.17 compatibility

This page covers the opt-in [typed Ruby generators](../basics/typed-generators.md)
on the `codex/chisel-parity` branches. It describes equivalent hardware
and testing capabilities. Ruby program structure, names and overloads
differ from Scala. Existing `CIRCT::Component` designs keep their original
semantics. The published gems predate these changes.

## Reading the evidence

Each key groups source files in `circt-conformance/chisel/surface.tsv`.
The reference job verifies the SHA-256 and the exact file inventory of
the Chisel 7.17.0 source archive. It includes public API aliases even when
the implementation is filed under `experimental`. The inventory records
exclusions for private code, experimental and deprecated APIs, Scala
macros and ScalaTest or ChiselTest compatibility adapters. Supporting
a hardware capability does not imply source compatibility with a Scala
library, a third-party IP ecosystem or vendor synthesis software.

All Ruby names start at `CIRCT`. A `.` denotes a class or module method.
A `#` denotes an instance method. Calls on `Typed::Definition` are available
inside `behavior`. The API column gives entry points. The checks column
names executable scripts in `circt-rb/test/typed`, the `packet_router`
example test or independent `oracle/` traces.

* **Portable** exercises two-state designs through Ruby and compiled sessions
  using the interpreter, JIT, native compiler, Arcilator and Verilator.
* **Ruby** checks generator behavior, reflection or diagnostics before simulation.
* **Compiler** checks compilation through the native builder and pinned CIRCT.
* **MLIR** inspects an exported dialect or its lowering. **RTL** checks
  generated SystemVerilog with a suitable external tool. These targets
  include features beyond the portable simulator interface.
* **BMC** runs bounded verification and checks known counterexamples.
  A passing bound supplies no guarantee about cycles beyond that bound.

The independent oracle covers the rows that cite it. Other tests check
specific invariants, expected outputs, rejection paths or compiler output.
The matrix tracks capabilities, without asserting that every possible
combination of calls or compiler flags has been exercised.

## Data and generators

| Key | Chisel capability | Ruby entry points | Target | Checks |
| --- | --- | --- | --- | --- |
| `data` | Data, Wire, literals, Const, casts and invalidation | `Typed::Definition#wire`, `Typed::Definition#lit`, `Typed::Types#const`, `Typed::Value#as_type_of`, `Typed::Value#invalidate` | Portable | `aggregates`, `diagnostics`, `advanced` |
| `integers` | UInt, SInt, Bool, explicit and inferred widths, arithmetic and bit selection | `Typed::Types#uint`, `Typed::Types#sint`, `Typed::Types#bool`, `Typed::Value#add_full`, `Typed::Value#sub_full` | Portable | `oracle/arithmetic`, `arithmetic`, `inference`, `wide` |
| `enumeration` | Named encodings, legality, safe conversion and iteration | `Typed::Types#enum`, `Typed::Type#safe`, `Typed::Value#one_of`, `Typed::Value#next_enum` | Portable | `oracle/records`, `interfaces` |
| `aggregates` | Bundle, Vec, MixedVec, recursive packing, literals and indexed selection | `Typed::Types#bundle`, `Typed::Types#vec`, `Typed::Types#mixed_vec`, `Typed::Definition#vec_tabulate`, `Typed::Value#as_uint` | Portable | `oracle/records`, `aggregates`, `generators` |
| `direction` | Input, Output, Flipped, FlatIO, connection operators, exclusions and truncation checks | `TypedRawComponent.io`, `TypedRawComponent.flat_io`, `Typed::Types#flipped`, `Typed::Value#connect`, `Typed::Definition#without_io` | Portable | `interfaces`, `composition`, `diagnostics` |
| `selection` | Mux, AndEach, one-hot, priority and lookup tables | `Typed::Definition#mux`, `Typed::Definition#and_each`, `Typed::Definition#mux_1h`, `Typed::Definition#priority_mux`, `Typed::Definition#list_lookup` | Portable | `oracle/utilities`, `decode`, `composition` |
| `conditionals` | Priority connects, when, elsewhen, otherwise and switch | `Typed::Definition#when_`, `Typed::Definition#switch`, `Typed::Definition#on` | Portable | `oracle/accumulate`, `oracle/records`, `aggregates` |
| `module` | RawModule and Module, parameters, nested generators and specialization | `TypedRawComponent`, `TypedComponent`, `TypedRawComponent.parameter`, `Typed::Definition#instance` | Portable | `aggregates`, `generators`, `packet_router` |
| `interface` | Fixed interfaces, contract checking, wrappers, stubs and external definitions | `Typed::Interface#validate!`, `Typed::Interface#wrap`, `Typed::Interface#stub`, `TypedRawComponent.implements` | Portable | `generators`, `interfaces` |
| `naming` | Module names, prefix scopes and named intermediate values | `TypedRawComponent.module_name`, `Typed::Definition#with_module_prefix`, `Typed::Value#named` | Compiler | `exports`, `reflection` |
| `reflection` | DataMirror and Select queries for instances, directions, drivers and guards | `TypedRawComponent.mirror`, `Typed::Mirror#instances`, `Typed::Mirror#drivers`, `Typed::Type#equivalent?` | Ruby | `reflection`, `composition` |

## State and reusable IP

| Key | Chisel capability | Ruby entry points | Target | Checks |
| --- | --- | --- | --- | --- |
| `clocks` | Clock, reset kinds, clock scopes and simultaneous edges | `Typed::Definition#with_clock_and_reset`, `Typed::Types#async_reset`, `TypedComponent.require_reset` | Portable | `oracle/clocks`, `aggregates`, `composition` |
| `domains` | Clock and custom domains, relationships, domain selection and explicit crossings | `Typed::Definition#clock_domain`, `Typed::Domain#synchronous`, `Typed::Definition#domain_mux`, `Typed::Definition#unsafe_domain_cast` | Compiler | `domains` |
| `registers` | Reg, RegInit, RegNext, RegEnable, priority, presets and reset | `Typed::Definition#reg`, `Typed::Definition#reg_init`, `Typed::Definition#reg_next`, `Typed::Definition#reg_enable` | Portable | `oracle/accumulate`, `inference`, `power_on` |
| `memory` | Mem, SyncReadMem, per-lane writes, read latency, collisions and initialization | `Typed::Definition#memory`, `Typed::Definition#sync_read_mem`, `Typed::Definition#hex_file`, `Typed::Definition#binary_file` | Portable | `oracle/storage`, `memory`, `images` |
| `sram` | SRAM with read, write and shared ports, masks and separate clocks | `IP::SRAM` | Portable | `ip`, `images`, `metadata` |
| `bits` | Cat, Fill, bit reversal, prefix scans and population predicates | `Typed::Definition#cat`, `Typed::Definition#fill`, `Typed::Definition#reverse`, `Typed::Definition#scan_left_or`, `Typed::Definition#scan_right_or`, `Typed::Definition#pop_count` | Portable | `oracle/utilities`, `generators`, `composition` |
| `math` | Logarithms, power-of-two sizing and carry-save addition | `Typed::Types#log2_ceil`, `Typed::Types#power_of_two?`, `Typed::Definition#carry_save_add` | Portable | `decode`, `ip` |
| `patterns` | BitPat, wildcard matching, bit sets and programmable logic arrays | `Typed::Types#bit_pat`, `Typed::BitSet`, `Typed::Definition#pla` | Portable | `oracle/utilities`, `decode` |
| `sparse` | SparseVec selectors and missing entries | `Typed::Definition#sparse_vec` | Portable | `decode` |
| `coding` | Gray codes, priority, one-hot encoding and decoding | `Typed::Definition#binary_to_gray`, `Typed::Definition#gray_to_binary`, `Typed::Definition#priority_encoder_oh`, `Typed::Definition#oh_to_uint` | Portable | `oracle/utilities`, `decode` |
| `counter` | Counter range, stride, enable and wrap | `IP::Counter` | Portable | `oracle/burst`, `ip` |
| `handshake` | Valid, Decoupled, Irrevocable, fire, enqueue and dequeue | `Typed::Types#valid_io`, `Typed::Types#decoupled`, `Typed::Types#irrevocable`, `Typed::Value#fire` | Portable | `oracle/records`, `interfaces`, `packet_router` |
| `arbiter` | Priority, round robin, locking and release | `IP::Arbiter`, `IP::RRArbiter`, `IP::LockingRRArbiter`, `IP::LockUntilReleaseRRArbiter` | Portable | `oracle/fifo`, `oracle/burst`, `ip`, `packet_router` |
| `queue` | Queue, bypass, flow, pipe, flush, synchronous storage and shadow tags | `IP::Queue` | Portable | `oracle/fifo`, `oracle/bypass`, `oracle/sram`, `generators`, `ip`, `packet_router` |
| `pipeline` | Pipe and enabled shift registers | `IP::Pipe`, `IP::ShiftRegister`, `Typed::Definition#shift_registers` | Portable | `oracle/burst`, `ip`, `verification` |
| `random` | PRNG, Fibonacci and Galois LFSRs, seeds and taps | `IP::PRNG`, `IP::LFSR` | Portable | `ip` |

## Verification and integration

| Key | Chisel capability | Ruby entry points | Target | Checks |
| --- | --- | --- | --- | --- |
| `simulation` | ChiselSim flow, automatic or manual reset, backend and configuration selection | `Test.simulate`, `Test.simulate_raw` | Portable | `verification`, `advanced` |
| `control` | Clock control, poke, peek, partial checks and waveform capture | `Typed::PortAccess#step`, `Typed::PortAccess#poke`, `Typed::PortAccess#peek`, `Typed::PortAccess#expect_partial`, `Typed::PortAccess#enable_waves` | Portable | `composition`, `harness` |
| `randomization` | Seeded input stimulus, register and memory startup, preserved explicit initial state | `Typed::PortAccess#randomize_inputs`, `Typed::PortAccess#seed`, `Test.simulate_raw` | Portable | `power_on`, `harness` |
| `stimulus` | Reset procedure, run until successful or finished, timeout and replay | `Typed::PortAccess#reset`, `Typed::PortAccess#step_until`, `Typed::PortAccess#run_until_success`, `Typed::PortAccess#run_until_finished` | Portable | `verification`, `harness` |
| `verification` | Assertion, assumption, coverage, stop, source labels and failure details | `Typed::Definition#assert`, `Typed::Definition#assume`, `Typed::Definition#cover`, `Typed::Definition#stop` | Portable | `verification` |
| `disable` | Scoped disable signals, never disable and disable until reset | `Typed::Definition#with_disable`, `Typed::Definition#disable` | Portable | `controls`, `properties` |
| `logging` | Formatted logging, signal-dependent destinations and flushes | `Typed::Definition#printf`, `Typed::Definition#sim_log`, `Typed::SimLog#flush` | Portable | `controls`, `exports` |
| `harness` | Hardware unit tests, configured suites, simulation and formal markers | `Test::Harness`, `Test.simulate_tests`, `Test.run_test`, `Typed::Definition#simulation_test`, `Typed::Definition#formal_test` | Portable | `harness`, `exports`, `advanced` |
| `filecheck` | Isolated test directories and LLVM FileCheck | `Test.with_directory`, `Test.file_check` | RTL | `properties`, `exports` |
| `temporal` | Sequences, implication, delay, repetition, past, until, disable and clock scopes | `Typed::Definition#ltl`, `Typed::Temporal#clocked_by`, `Typed::Definition#assert_property`, `Typed::Definition#assert_eventually` | RTL | `properties`, `verification` |
| `formal` | Contracts, assumptions, guarantees, bounded proofs and counterexamples | `Typed::Definition#contract`, `Typed::Definition#requires`, `Typed::Definition#ensures`, `TypedRawComponent.prove` | BMC | `advanced` |
| `public` | Public child modules and separate RTL entry points | `TypedRawComponent.public_module` | RTL | `exports` |
| `external` | ExtModule, inline or file-based SystemVerilog, typed and raw parameters | `TypedExternal.external`, `TypedExternal.inline_rtl`, `TypedExternal.rtl_file`, `TypedExternal.raw_param` | RTL | `advanced`, `exports` |
| `choice` | Instance choices, compatible alternatives and simulation selection | `Typed::Definition#instance_choice`, `Test.simulate_raw` | MLIR | `advanced` |
| `layers` | Nested verification layers, inline and bind styles, enabled subsets | `Typed::Definition#layer`, `Typed::Definition#layer_enabled?` | RTL | `advanced`, `generators` |
| `annotations` | Attributes, preservation, hierarchy transforms and deduplication groups | `Typed::Definition#attribute`, `Typed::Definition#dont_touch`, `Typed::Definition#dedup_group`, `Typed::Definition#inline_module` | MLIR | `advanced`, `exports` |
| `probes` | Probe, RWProbe, read, define, force and release | `Typed::Definition#probe`, `Typed::Definition#read_probe`, `Typed::Definition#force`, `Typed::Definition#release` | RTL | `advanced` |
| `properties` | OM classes, expressions, assertions, hardware paths and SRAM descriptions | `Typed::Definition#prop`, `Typed::Definition#property_object`, `Typed::Definition#property_path`, `Typed::Property#contains`, `Typed::Property#assert` | MLIR | `advanced`, `metadata` |
| `intrinsics` | CIRCT intrinsic calls, clock gate, plusargs, mux cells, size and unknown detection | `Typed::Definition#intrinsic`, `Typed::Definition#clock_gate`, `Typed::Definition#plusarg_value`, `Typed::Definition#is_unknown`, `Typed::Definition#mux_cell` | RTL | `advanced`, `properties` |
| `dpi` | Foreign function calls, named arguments and linked implementations | `Typed::Definition#dpi` | RTL | `advanced` |
| `emission` | Elaboration, construction data, FIRRTL, HW MLIR and Verilog emission | `TypedRawComponent.elaborate`, `Typed::Definition#native_graph`, `TypedRawComponent.to_firrtl`, `TypedRawComponent.to_verilog` | Compiler | `images`, `advanced`, `exports` |
| `compiler` | Stage selection, pinned lowering, verified hardware and diagnostics | `TypedRawComponent.export`, `Typed::Definition#compile` | Compiler | `oracle/arithmetic`, `domains`, `properties` |

## Reproduce the checks

Run these commands in `circt-workspace` with its matching package revisions.
The source matrix check uses only the Ruby standard library and the local
Ruby source tree. The first simulation command runs without compiler tools.

```sh
ruby --disable-gems packages/circt-workspace/verify_chisel.rb
BACKENDS=ruby bundle exec rake packages:chisel
bundle exec rake packages:chisel packages:chisel_advanced
```

Use `BACKENDS=ruby,verilator` to narrow a comparison, or run
`BACKENDS=ruby bundle exec ruby packages/circt-workspace/chisel.rb fifo`
to check one reference design. Refresh the oracle only in the separate
`circt-conformance` checkout with `chisel/reference --write` and review
every changed vector. Its `--check` mode recomputes the traces with
ChiselSim, Scala 2.13.18, the matching Chisel compiler plugin and Verilator.
The regular SDK and integration checks consume the committed TSV files.

## Interpretation and boundaries

The portable path models two-state digital hardware. Check `unknown_startup`
before relying on data from a design without reset or initialization.
Sample a synchronous read only after the required clock edge. An undefined
collision or an invalid payload supplies no portable test expectation.
Use an explicit collision mode, a valid bit or a startup sequence.
Four-state checks require RTL simulation. A request for an unsupported
session raises `CIRCT::Typed::Unsupported` during setup.

The compiled test harness samples checks before an edge and exposes clock
controls so a settle-only evaluation cannot accidentally clock storage.
Those additions exist only in the test model. The independent comparison
uses ordinary, uninstrumented FIRRTL exports. Bounded temporal helpers use
portable hardware. General temporal sequences go to CIRCT LTL and
SystemVerilog assertions. Inspect object expressions in `:hw_mlir`.
Use `:object_model` to evaluate public classes with final hardware names.
The pinned compiler lacks `list_contains`. The builder uses a balanced
OR of typed comparisons for statically constructed lists. It also evaluates
integer operands before emitting bitwise metadata operations so they fold
before CIRCT lowers FIRRTL to OM.
For a property or probe, inspect the target listed above before choosing
a simulator. The [compiler reference](./compiler.md) describes the
lower-level compilation tools.
