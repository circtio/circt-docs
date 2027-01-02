---
title: "How the web simulator works"
tags:
  - reference
  - simulation
  - browser
---

Read this page if you change the [web simulator](https://github.com/circtio/circt-web) or host your own copy. To use it, see the [web simulator reference](./web-simulator.md).

<a id="runtime-architecture"></a>

## Parts of the program

The page handles input and shows the results. The heavy work happens in separate background programs, called workers, so that the page stays responsive.

| Part | What it does |
| --- | --- |
| [Page](https://github.com/circtio/circt-web/blob/main/app/core/bootstrap.ts) | Connects the controls, and [keeps the latest values](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/worker_simulator.ts). Only the open panel asks for its data. |
| [Simulation worker](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/simulation_worker.ts) | Runs the model as WebAssembly, and holds its memory, disks and recording. Commands are answered [in order](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/worker_channel.ts). |
| Layout worker | Arranges the parts of a schematic, using ELK. It's loaded when you first open one. |
| [Drawing worker](https://github.com/circtio/circt-web/blob/main/app/components/explorer/workers/schematic_render_worker.ts) | Draws the schematic with [WebGL or Canvas](https://github.com/circtio/circt-visualizer/blob/main/src/index.ts) |

If a worker can't start, layout and drawing can continue in the page itself, and so can your own circuits. The included systems can't, and need the page to be reloaded.

The simulation runs in batches of up to 4,096 cycles at first, or 64 with breakpoints. The [size changes](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/machine.ts) so that each batch takes about 12 ms. It can at most double each time, up to 65,536 cycles.

The [Game Boy](./web-simulator-game-boy.md) has its own [worker for playback](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/clock.ts) and its own [debugger](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/debugger.ts).

<a id="artifact-compatibility"></a>

## Files that belong together

| Files | Location |
| --- | --- |
| Model of a system, its description, source code and schematic | `assets/fixtures/<runner>/ir/`, for example `apple2.rhdp` and `apple2.json` |
| Compiled engines (WebAssembly) | `assets/pkg/` |
| Programs for RISC-V | `assets/fixtures/riscv/software/bin/` |
| Processor and [historical system](./historical-systems.md) signals, programs, hierarchy, notices and source | `assets/processors/<runner>/` |

> [!WARNING]
> Always update these files together, along with the worker scripts. An engine compiled for another system can load without an error and then run the wrong circuit.

Before it starts, the simulator [checks the model](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/execution_plan.ts): format, version, ID, size and checksum. For the browser it expects ABI 1, the target `wasm32-unknown-unknown` and the profile `hw-comb-seq-1`. The largest size is 512 MiB. [Compiled models and other build files](../architecture/artifacts.md) explains these terms.

The interactive Ruby interpreter needs special [server headers](../tools/desktop.md#fix-a-version-mismatch). The simulation works without them.

Saved Apple II memory is a [JSON file](https://github.com/circtio/circt-web/blob/main/app/components/apple2/lib/snapshot.ts) of the kind `rhdl.apple2.ram_snapshot` or `rhdl.memory.snapshot`, version 1. It contains `dataB64`, `offset`, `length`, `label`, timestamps and, if known, `startPc`.

## Fixed processor and accelerator models

Each of the [fixed experiments](./web-simulator.md#run-a-fixed-experiment)
loads one Verilator WebAssembly module on selection. The worker advances
it by a bounded number of clocks and stops on completion, error or a
board-specific timeout. The hardware and its board memory are recreated
when you reset or choose another input.

The System tab uses the board signals. The NVDLA display reads a copy of
AXI memory from the same worker frame. For MNIST, the worker copies
the 28 × 28 input on reset and programs five successive convolutions.
The display reads the ten signed class scores from `0x7000`. The worker
retains a custom image only until the user chooses another input or
leaves the board. The share link contains no drawing data.

T1 exposes progress during reset
as pad events and counts monitored clocks once the chip starts. Its
recorded timeline is a separate table of native trace events.

The structure view shows two instance levels from the exported FIRRTL.
The complete hierarchy is in the source download. The signal directory
identifies which values the board exposes at runtime.

Run the following from the workspace to compare the checked-in designs,
board inputs and fresh RTL exports. See the
[rebuild guide](https://github.com/circtio/circt-web/tree/main/tools/processors)
for the source archives and compiler versions.

```sh
bundle exec ruby web/tools/processors/verify.rb --fresh "$PWD" sparc_t1 sparc_t2 a2o boom nvdla
```

## Interactive historical systems

The [twelve historical boards](./historical-systems.md) use the processor worker
with an extra output buffer. Each update transfers a copy of the pixels,
terminal bytes, audio samples or instrument data alongside the current pins.
The UI never writes into the model's memory. The panel sends controller and
switch values back through a worker command. The host holds short button
presses through the next simulated poll.

The [hardware archive](./historical-systems.md#try-a-machine-in-the-hardware-archive)
uses the current worker when you open the same machine. Previewing a different
machine pauses your project and starts a separate worker. **Open in simulator**
waits for the pending clocks to finish and uses that worker in **System**.
Returning to your project closes the preview worker.

The host validates local media before replacing a board. Reset retains the
active image in the worker. Eject requests a new board with its built-in
image. Share links and the **Demos** gallery omit local media.

The structural view follows direct connections in the top two levels of
Verilator's elaborated design. Repeated gate arrays show representative
instances. Clock and memory timing, FPGA substitutions and host peripherals
are documented in the corresponding source archive.

## Check the AO486 and SPARC64 models

These two are compiled with Verilator from the Ruby code in the workspace: [54 modules for AO486](https://github.com/circtio/circt-workspace/tree/main/examples/ao486/raised) and [490 for SPARC64](https://github.com/circtio/circt-workspace/tree/main/examples/sparc64/raised/s1_top). The browser runs the SPARC64 processors and their bridge. The rest of the board is only in the [full test](../showcase/sparc64.md).

Each model has a record of the files it was made from: [AO486](https://github.com/circtio/circt-web/blob/main/assets/ao486/provenance.json) and [SPARC64](https://github.com/circtio/circt-web/blob/main/assets/sparc64/provenance.json). It includes the C++ code that connects the processor to the page. A change there can affect the keyboard or memory, even if the processor is the same.

To check that the models still match the Ruby code, run this in the workspace. Without `--fresh`, it only compares files and doesn't need the compiler.

```sh
bundle exec ruby packages/circt-web/tools/raised_board.rb "$PWD" --fresh
```
