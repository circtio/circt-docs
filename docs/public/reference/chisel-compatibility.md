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

The colors describe where the corresponding Ruby feature runs. Use the
**Target** column to decide which tools a design or test will need.

| Rating | Tracked groups | What you can run |
| --- | ---: | --- |
| 🟢 Green | 37 | The standard Ruby workflow covers portable simulation, elaboration and compiler operations. |
| 🟡 Yellow | 12 | The documented check needs an RTL tool, a specific MLIR export or bounded model checking. |
| 🔴 Red | 0 | No tracked group is wholly absent. The [additional gaps](#additional-gaps) list separate migration and runtime limits. |

The 49 groups describe hardware capabilities at the scope stated in each
row. A green rating for a generator or compiler operation only covers
that stage. For example, declaring clock domains does not establish the
safety of a physical clock crossing.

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

Seventeen groups cite at least one independent ChiselSim trace. Ten
reference designs exercise 2,210 vectors per engine. The remaining rows
cite checks of specific invariants, expected outputs, rejection paths or
compiler output. A trace checks particular behaviors within a group.
The [test commands](#reproduce-the-checks) run the evidence for these rows.

## Data and generators

| Key | Target | Chisel capability | Ruby entry points | Checks |
| --- | --- | --- | --- | --- |
| `data` | 🟢 Portable | Data, Wire, literals, Const, casts and invalidation | `Typed::Definition#wire`, `Typed::Definition#lit`, `Typed::Types#const`, `Typed::Value#as_type_of`, `Typed::Value#invalidate` | `aggregates`, `diagnostics`, `advanced` |
| `integers` | 🟢 Portable | UInt, SInt, Bool, explicit and inferred widths, arithmetic and bit selection | `Typed::Types#uint`, `Typed::Types#sint`, `Typed::Types#bool`, `Typed::Value#add_full`, `Typed::Value#sub_full` | `oracle/arithmetic`, `arithmetic`, `inference`, `wide` |
| `enumeration` | 🟢 Portable | Named encodings, legality, safe conversion and iteration | `Typed::Types#enum`, `Typed::Type#safe`, `Typed::Value#one_of`, `Typed::Value#next_enum` | `oracle/records`, `interfaces` |
| `aggregates` | 🟢 Portable | Bundle, Vec, MixedVec, recursive packing, literals and indexed selection | `Typed::Types#bundle`, `Typed::Types#vec`, `Typed::Types#mixed_vec`, `Typed::Definition#vec_tabulate`, `Typed::Value#as_uint` | `oracle/records`, `aggregates`, `generators` |
| `direction` | 🟢 Portable | Input, Output, Flipped, FlatIO, connection operators, exclusions and truncation checks | `TypedRawComponent.io`, `TypedRawComponent.flat_io`, `Typed::Types#flipped`, `Typed::Value#connect`, `Typed::Definition#without_io` | `interfaces`, `composition`, `diagnostics` |
| `selection` | 🟢 Portable | Mux, AndEach, one-hot, priority and lookup tables | `Typed::Definition#mux`, `Typed::Definition#and_each`, `Typed::Definition#mux_1h`, `Typed::Definition#priority_mux`, `Typed::Definition#list_lookup` | `oracle/utilities`, `decode`, `composition` |
| `conditionals` | 🟢 Portable | Priority connects, when, elsewhen, otherwise and switch | `Typed::Definition#when_`, `Typed::Definition#switch`, `Typed::Definition#on` | `oracle/accumulate`, `oracle/records`, `aggregates` |
| `module` | 🟢 Portable | RawModule and Module, parameters, nested generators and specialization | `TypedRawComponent`, `TypedComponent`, `TypedRawComponent.parameter`, `Typed::Definition#instance` | `aggregates`, `generators`, `packet_router` |
| `interface` | 🟢 Portable | Fixed interfaces, contract checking, wrappers, stubs and external definitions | `Typed::Interface#validate!`, `Typed::Interface#wrap`, `Typed::Interface#stub`, `TypedRawComponent.implements` | `generators`, `interfaces` |
| `naming` | 🟢 Compiler | Module names, prefix scopes and named intermediate values | `TypedRawComponent.module_name`, `Typed::Definition#with_module_prefix`, `Typed::Value#named` | `exports`, `reflection` |
| `reflection` | 🟢 Ruby | DataMirror and Select queries for instances, directions, drivers and guards | `TypedRawComponent.mirror`, `Typed::Mirror#instances`, `Typed::Mirror#drivers`, `Typed::Type#equivalent?` | `reflection`, `composition` |

## State and reusable IP

| Key | Target | Chisel capability | Ruby entry points | Checks |
| --- | --- | --- | --- | --- |
| `clocks` | 🟢 Portable | Clock, reset kinds, clock scopes and simultaneous edges | `Typed::Definition#with_clock_and_reset`, `Typed::Types#async_reset`, `TypedComponent.require_reset` | `oracle/clocks`, `aggregates`, `composition` |
| `domains` | 🟢 Compiler | Clock and custom domains, relationships, domain selection and explicit crossings | `Typed::Definition#clock_domain`, `Typed::Domain#synchronous`, `Typed::Definition#domain_mux`, `Typed::Definition#unsafe_domain_cast` | `domains` |
| `registers` | 🟢 Portable | Reg, RegInit, RegNext, RegEnable, priority, presets and reset | `Typed::Definition#reg`, `Typed::Definition#reg_init`, `Typed::Definition#reg_next`, `Typed::Definition#reg_enable` | `oracle/accumulate`, `inference`, `power_on` |
| `memory` | 🟢 Portable | Mem, SyncReadMem, per-lane writes, read latency, collisions and initialization | `Typed::Definition#memory`, `Typed::Definition#sync_read_mem`, `Typed::Definition#hex_file`, `Typed::Definition#binary_file` | `oracle/storage`, `memory`, `images` |
| `sram` | 🟢 Portable | SRAM with read, write and shared ports, masks and separate clocks | `IP::SRAM` | `ip`, `images`, `metadata` |
| `bits` | 🟢 Portable | Cat, Fill, bit reversal, prefix scans and population predicates | `Typed::Definition#cat`, `Typed::Definition#fill`, `Typed::Definition#reverse`, `Typed::Definition#scan_left_or`, `Typed::Definition#scan_right_or`, `Typed::Definition#pop_count` | `oracle/utilities`, `generators`, `composition` |
| `math` | 🟢 Portable | Logarithms, power-of-two sizing and carry-save addition | `Typed::Types#log2_ceil`, `Typed::Types#power_of_two?`, `Typed::Definition#carry_save_add` | `decode`, `ip` |
| `patterns` | 🟢 Portable | BitPat, wildcard matching, bit sets and programmable logic arrays | `Typed::Types#bit_pat`, `Typed::BitSet`, `Typed::Definition#pla` | `oracle/utilities`, `decode` |
| `sparse` | 🟢 Portable | SparseVec selectors and missing entries | `Typed::Definition#sparse_vec` | `decode` |
| `coding` | 🟢 Portable | Gray codes, priority, one-hot encoding and decoding | `Typed::Definition#binary_to_gray`, `Typed::Definition#gray_to_binary`, `Typed::Definition#priority_encoder_oh`, `Typed::Definition#oh_to_uint` | `oracle/utilities`, `decode` |
| `counter` | 🟢 Portable | Counter range, stride, enable and wrap | `IP::Counter` | `oracle/burst`, `ip` |
| `handshake` | 🟢 Portable | Valid, Decoupled, Irrevocable, fire, enqueue and dequeue | `Typed::Types#valid_io`, `Typed::Types#decoupled`, `Typed::Types#irrevocable`, `Typed::Value#fire` | `oracle/records`, `interfaces`, `packet_router` |
| `arbiter` | 🟢 Portable | Priority, round robin, locking and release | `IP::Arbiter`, `IP::RRArbiter`, `IP::LockingRRArbiter`, `IP::LockUntilReleaseRRArbiter` | `oracle/fifo`, `oracle/burst`, `ip`, `packet_router` |
| `queue` | 🟢 Portable | Queue, bypass, flow, pipe, flush, synchronous storage and shadow tags | `IP::Queue` | `oracle/fifo`, `oracle/bypass`, `oracle/sram`, `generators`, `ip`, `packet_router` |
| `pipeline` | 🟢 Portable | Pipe and enabled shift registers | `IP::Pipe`, `IP::ShiftRegister`, `Typed::Definition#shift_registers` | `oracle/burst`, `ip`, `verification` |
| `random` | 🟢 Portable | PRNG, Fibonacci and Galois LFSRs, seeds and taps | `IP::PRNG`, `IP::LFSR` | `ip` |

## Verification and integration

| Key | Target | Chisel capability | Ruby entry points | Checks |
| --- | --- | --- | --- | --- |
| `simulation` | 🟢 Portable | ChiselSim flow, automatic or manual reset, backend and configuration selection | `Test.simulate`, `Test.simulate_raw` | `verification`, `advanced` |
| `control` | 🟢 Portable | Clock control, poke, peek, partial checks and waveform capture | `Typed::PortAccess#step`, `Typed::PortAccess#poke`, `Typed::PortAccess#peek`, `Typed::PortAccess#expect_partial`, `Typed::PortAccess#enable_waves` | `composition`, `harness` |
| `randomization` | 🟢 Portable | Seeded input stimulus, register and memory startup, preserved explicit initial state | `Typed::PortAccess#randomize_inputs`, `Typed::PortAccess#seed`, `Test.simulate_raw` | `power_on`, `harness` |
| `stimulus` | 🟢 Portable | Reset procedure, run until successful or finished, timeout and replay | `Typed::PortAccess#reset`, `Typed::PortAccess#step_until`, `Typed::PortAccess#run_until_success`, `Typed::PortAccess#run_until_finished` | `verification`, `harness` |
| `verification` | 🟢 Portable | Assertion, assumption, coverage, stop, source labels and failure details | `Typed::Definition#assert`, `Typed::Definition#assume`, `Typed::Definition#cover`, `Typed::Definition#stop` | `verification` |
| `disable` | 🟢 Portable | Scoped disable signals, never disable and disable until reset | `Typed::Definition#with_disable`, `Typed::Definition#disable` | `controls`, `properties` |
| `logging` | 🟢 Portable | Formatted logging, signal-dependent destinations and flushes | `Typed::Definition#printf`, `Typed::Definition#sim_log`, `Typed::SimLog#flush` | `controls`, `exports` |
| `harness` | 🟢 Portable | Hardware unit tests, configured suites, simulation and formal markers | `Test::Harness`, `Test.simulate_tests`, `Test.run_test`, `Typed::Definition#simulation_test`, `Typed::Definition#formal_test` | `harness`, `exports`, `advanced` |
| `filecheck` | 🟡 RTL | Isolated test directories and LLVM FileCheck | `Test.with_directory`, `Test.file_check` | `properties`, `exports` |
| `temporal` | 🟡 RTL | Sequences, implication, delay, repetition, past, until, disable and clock scopes | `Typed::Definition#ltl`, `Typed::Temporal#clocked_by`, `Typed::Definition#assert_property`, `Typed::Definition#assert_eventually` | `properties`, `verification` |
| `formal` | 🟡 BMC | Contracts, assumptions, guarantees, bounded proofs and counterexamples | `Typed::Definition#contract`, `Typed::Definition#requires`, `Typed::Definition#ensures`, `TypedRawComponent.prove` | `advanced` |
| `public` | 🟡 RTL | Public child modules and separate RTL entry points | `TypedRawComponent.public_module` | `exports` |
| `external` | 🟡 RTL | ExtModule, inline or file-based SystemVerilog, typed and raw parameters | `TypedExternal.external`, `TypedExternal.inline_rtl`, `TypedExternal.rtl_file`, `TypedExternal.raw_param` | `advanced`, `exports` |
| `choice` | 🟡 MLIR | Instance choices, compatible alternatives and simulation selection | `Typed::Definition#instance_choice`, `Test.simulate_raw` | `advanced` |
| `layers` | 🟡 RTL | Nested verification layers, inline and bind styles, enabled subsets | `Typed::Definition#layer`, `Typed::Definition#layer_enabled?` | `advanced`, `generators` |
| `annotations` | 🟡 MLIR | Attributes, preservation, hierarchy transforms and deduplication groups | `Typed::Definition#attribute`, `Typed::Definition#dont_touch`, `Typed::Definition#dedup_group`, `Typed::Definition#inline_module` | `advanced`, `exports` |
| `probes` | 🟡 RTL | Probe, RWProbe, read, define, force and release | `Typed::Definition#probe`, `Typed::Definition#read_probe`, `Typed::Definition#force`, `Typed::Definition#release` | `advanced` |
| `properties` | 🟡 MLIR | OM classes, expressions, assertions, hardware paths and SRAM descriptions | `Typed::Definition#prop`, `Typed::Definition#property_object`, `Typed::Definition#property_path`, `Typed::Property#contains`, `Typed::Property#assert` | `advanced`, `metadata` |
| `intrinsics` | 🟡 RTL | CIRCT intrinsic calls, clock gate, plusargs, mux cells, size and unknown detection | `Typed::Definition#intrinsic`, `Typed::Definition#clock_gate`, `Typed::Definition#plusarg_value`, `Typed::Definition#is_unknown`, `Typed::Definition#mux_cell` | `advanced`, `properties` |
| `dpi` | 🟡 RTL | Foreign function calls, named arguments and linked implementations | `Typed::Definition#dpi` | `advanced` |
| `emission` | 🟢 Compiler | Elaboration, construction data, FIRRTL, HW MLIR and Verilog emission | `TypedRawComponent.elaborate`, `Typed::Definition#native_graph`, `TypedRawComponent.to_firrtl`, `TypedRawComponent.to_verilog` | `images`, `advanced`, `exports` |
| `compiler` | 🟢 Compiler | Stage selection, pinned lowering, verified hardware and diagnostics | `TypedRawComponent.export`, `Typed::Definition#compile` | `oracle/arithmetic`, `domains`, `properties` |

## Additional gaps

These needs fall outside the 49 groups. Some belong to separate Scala
projects or experimental APIs. Others depend on the execution environment.

| Status | Need | Impact on a Ruby project |
| --- | --- | --- |
| 🔴 | Run existing Chisel Scala source directly | Import elaborated FIRRTL for a specific configuration. Restoring arbitrary Scala generator logic still requires manual work. |
| 🔴 | Reuse ScalaTest or ChiselTest suites unchanged | Run the Scala tests separately or port them to the Ruby testing API. |
| 🔴 | Use Rocket Chip, Diplomacy and Chipyard as Ruby libraries | Those projects have their own generators and build systems. Their Scala APIs need a separate integration. |
| 🔴 | General experimental DataView and inverse mappings | Typed interfaces and wrappers cover common adaptations. The general mapping API is absent. |
| 🔴 | Experimental Espresso and Quine–McCluskey minimizers | Bit patterns and PLA generation are available. The Ruby SDK lacks both minimizers. |
| 🔴 | Rely on X and Z across all six engines | The portable contract is two-state. Use a capable RTL simulator for four-state behavior. Chisel also depends on its simulator for this. |
| 🔴 | Run typed generators in the browser terminal | The embedded mruby build lacks regular expressions. Use `CIRCT::Component` there and standard Ruby or IRB for typed designs. |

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
