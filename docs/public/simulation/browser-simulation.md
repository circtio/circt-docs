---
title: "Browser simulator"
tags:
  - simulation
  - browser
---

The [browser simulator](https://circt.io/simulator/) opens on the Apple II in the **System** tab. Each board runs in a worker while the browser handles input, rendering and signal inspection. Opening a board starts a fresh machine. An [embedded circuit](../tools/embedding.md) keeps its own RAM and trace history.

## Watch a system run

Choose **Demos** to start a board with a program already loaded. In the [486 demo](https://circt.io/simulator/?runner=ao486&demo=dos), the BIOS and MS-DOS 6.22 floppy load automatically. Leave the speed at **Max**. Boot can take a few minutes. Look for DDR requests and VGA frames while the screen is blank. The sector count advances when the BIOS reads the floppy. The [board](../showcase/ao486.md#boot-the-board) sends a single Backspace to skip the DOS startup wait. At `A:\>`, click the display, type `VER` and press Enter. You can also type a command beneath the display and choose **Send line**.

Choose **AO486 · Full system** to watch each controller work. In **System**, numbers count events since reset and bars show the last six seconds of running time. Select a block to see what drives its counter. Try **Floppy** and **DMA** during boot, then **PS/2** while typing. Open the device to inspect its blocks and signals, then choose **Show in schematic** for the wiring. **AO486 · CPU only** runs the same DOS image with simulated PC devices and a shorter boot sequence.

In **System**, choose any combination of **Diagram**, **Schematic**, **Memory** and **Waveforms**. **Controller**, **Display** and **Sound** have separate switches where the machine supports them. Try the [486 display, diagram and memory](https://circt.io/simulator/?runner=ao486&demo=dos&panels=display,diagram,memory). All panels share one machine. Expanding a panel keeps the same clock position. With the display enabled, opening the diagram or schematic keeps a live display inset. Choose **← System** to return.

**Activity** and compact waveforms sample changes between batches, so they can miss short pulses. Use **Waveforms** and **Trace settings** for a recording. **Share** copies a link that starts a fresh run with the selected panels, view and speed. Source edits, breakpoints, typed input and memory contents stay in this tab.

## Runner controls and settings

Choose a runner in the header and select **Load**. **Run**, **Pause**, **Step** and **Reset** control the active model. The header reports the execution state and cycle count. Open **Terminal** and enter `help` for commands that control the runner, memory, watches and breakpoints.

The icon next to **CIRCT** opens **Settings**. Select a **Backend**, configure the **Clock** and **Step size**, or change the **Theme**. Dark is the default. The browser remembers a switch to Light. On narrow screens, **Escape** closes the settings drawer.

With the tab bar focused, use the left and right arrow keys to switch views. **Home** selects **System** and **End** selects **Editor**.

## Supported runners and engines

| Runner | Default engine | Other engine choices |
| --- | --- | --- |
| Generic IR | Interpreter | Use for a saved `.rhdp` plan or legacy runtime JSON |
| [CPU8](https://circt.io/simulator/?runner=cpu) | Compiler | Interpreter |
| [MOS 6502](https://circt.io/simulator/?runner=mos6502) | Compiler | Interpreter |
| [Apple II](https://circt.io/simulator/?runner=apple2) | Compiler | Interpreter, Arcilator, Verilator |
| [Game Boy](https://circt.io/simulator/?runner=gameboy) | Verilator | Interpreter, Compiler, Arcilator |
| [AO486 full system with MS-DOS](https://circt.io/simulator/?runner=ao486&demo=dos) | Verilator | — |
| [AO486 CPU only with MS-DOS](https://circt.io/simulator/?runner=ao486_cpu&demo=dos-cpu) | Verilator | — |
| [SPARC64 dual-core triangle](https://circt.io/simulator/?runner=sparc64&demo=triangle) | Verilator | — |
| [Five-stage RISC-V pipeline](https://circt.io/simulator/?runner=riscv_pipeline&demo=pipeline) | Interpreter | — |
| [RISC-V xv6](https://circt.io/simulator/?runner=riscv) or [Linux](https://circt.io/simulator/?runner=riscv_linux) | Compiler | Interpreter, Arcilator, Verilator |

Compiled engines are tied to a particular design. If a choice is disabled, select an engine offered for that runner. Some builds omit optional operating system images. A missing guest kernel or disk is a separate issue from a missing simulation model.

## Breakpoints and signal traces

### Trace a 6502 store and instruction fetch

Open a fresh [Apple II runner](https://circt.io/simulator/?runner=apple2) with **Compiler (AOT)** and the bundled RAM image. In **Waveforms**, add `cpu_addr` and `cpu_we` to **Watches**. Under **Breakpoints**, enter `pc_debug` and `0xB7EF`, then choose **Add**. Start recording in **Trace settings** and choose **Run**.

The CPU stops at cycle 65. **Memory** shows `LDA $C062` at the program counter while the preceding `STA $46` drives the CPU bus. At this sample `cpu_addr` is `0x0046` and `cpu_we` is high. The shared RAM's `ram_we` is low because the [Apple II memory controller](../showcase/apple-ii-system.md) gates writes by clock phase.

Find `pc_debug` in **Schematic** and choose **Step** once. At cycle 66 the PC remains at `0xB7EF`, `cpu_addr` changes to `0xB7EF` and `cpu_we` drops to zero for the opcode read.

### Stop the Game Boy after one dot

The [Game Boy runner](https://circt.io/simulator/?runner=gameboy) exposes the active-low `joystick` input. With all eight buttons released, the circuit reads `0xff` (255). Use that state to verify that a breakpoint can stop a batch after one dot.

1. Pause the board, release all buttons and note the cycle count. In **System**, expand **Runner signals and event log** and locate `joystick`.
2. Open **Waveforms**. Under **Watches**, type part of the name to filter the suggestions. Select `joystick` and press **Enter** or choose **Add**. **Watch values** shows the last completed sample.
3. Under **Breakpoints**, enter `joystick` and the target value `255`, then choose **Add**.
4. Select **Trace settings** and choose **Start** under **Trace**. Choose **Run**. The worker checks the input after the next dot and pauses. The cycle count should increase by one.
5. Choose **Stop** and **Save VCD** to download the recording. Remove the breakpoint before continuing. **Clear** discards the recording.

The worker checks breakpoints during execution, so it can stop between screen refreshes. **Cycles per frame** limits the batch size and **UI interval (cycles)** controls refresh frequency. **Pause** prevents new batches while the current batch finishes.

## Schematic navigation

Start in [Hierarchy on the full 486](https://circt.io/simulator/?runner=ao486&view=hierarchy). Follow **AO486 CPU → Pipeline → Execute → Shift**. Select a parent in the path to go back up. Search the whole model for an instance, module or signal. The **Signals** panel shows sampled values where a binding exists. **Source** opens the selected component's definition or the point where its parent instantiates it. Some components have both a Ruby file and a Verilog or SystemVerilog file. A host device may expose only its hardware interface.

Choose **Show in schematic** to see the wires. In **Schematic**, switch **Group outlines** on. Use **System component** and **Microarchitecture** to control the two layers independently. Circuits stay grouped even when the outlines are hidden. Enter a module or signal name and select **Find**.

Select a wire or pin to highlight its route and inspect the bus width and current value. Selecting a routed name in **Live Signals** centers its wire. **Center** returns to the selection. Wire colors follow sampled activity even with recording off. **Start trace** and **Stop trace** control VCD capture.

Double-click a child module or select it and choose **Open module**. Use **Up** to return to the parent and **Top** to return to the root. Drag to pan, use the mouse wheel or pinch to zoom, or move through a large diagram with the overview at the lower right.

| Action | Shortcut with the schematic focused |
| --- | --- |
| Pan | Arrow keys |
| Zoom | `+` or `-` |
| Fit the entire diagram | `F` |
| Reset the view | `0` |
| Open the selected child module | **Enter** |
| Clear the selection | **Escape** |

The schematic toolbar’s **Reset** restores the initial viewport. The **Reset** control in the main header resets the machine.

## Memory dumps and checkpoints

In **Memory** on Apple II, **Save dump** exports RAM and stores a local copy. **Download snapshot** saves a portable `.rhdlsnap` file that can include a starting PC. Use **Load dump or snapshot** to restore either file. Check the reset vector before restarting from a dump.

Game Boy checkpoints include machine state tied to a model and layout. Use a compatible checkpoint for the selected engine. The [Game Boy guide](../showcase/game-boy-implementation.md) includes synthetic programs that run without an external cartridge.

With the native plan engines, tracing can capture live VCD. Arcilator and Verilator expose sampled board pins. Compare sample intervals before inferring the duration of a pulse. The terminal includes runner, memory, watch and breakpoint commands. Ruby execution requires a cross-origin-isolated browser. The hosted simulator enables isolation with a service worker.

## Run the simulator locally

Start from the [workspace bundle](../installation/dev-environment.md). Install Bun, use the pinned web dependencies and verify the built artifacts before serving them.

```sh
(cd web && bun install --frozen-lockfile)
bundle exec rake web:check
bundle exec rake web:start
```

Use the URL printed by the server. `WEB_WATCH=0` disables live rebuilding. `SKIP_WEB_BUNDLE=1` serves an existing production bundle. If the worker fails to start, verify the selected runner's plan, model ID, WebAssembly binary and guest assets together. A stale build can pair valid files from different revisions. See [desktop packaging](../tools/desktop.md) for the full verifier and [embedding](../tools/embedding.md) for a single interactive circuit.

## Follow a program and stop at a line

1. Open the [Apple II program editor](https://circt.io/simulator/?runner=apple2&view=editor). The example copies a message to screen memory. Replace `HELLO, CIRCT!` with your own text.
2. Choose **Build .bin**, then **Load into memory**. This replaces the software on the simulated machine and leaves the clock paused. You can download the source, binary and line map by selecting their filenames.
3. Click the line number beside `sta $0400,x` or put the caret there and press **F9**. Select **Run**. The clock stops on that instruction. Open **System** and choose **Run** again. Look for the first character on the display and select the breakpoint notice to return to the source.
4. Clear **Follow source** to read another part of the program while it runs. Re-enable it to scroll to the executing line without moving the caret. **Memory → Follow PC** has its own setting. **Clear stops** removes the program's line breakpoints.
5. Choose **Next instruction** or press **F10** in the source to see which instruction runs next. Open **Memory**, enable **Source** and compare the lines with their bytes in memory.
6. Edit the source and build and load again to bind the new line addresses. **Load** in the header restores the preset. The page retains one draft per machine until you reload it.

All ten built-in machines have an assembly example. Generic IR lacks a defined instruction set. These programs run directly on the target hardware. See the [program limits and source maps](../reference/web-simulator.md#machine-programs-and-source-maps) before porting an existing program.

## Run a Ruby regression in the editor

Open the [half-adder exercise](https://circt.io/simulator/?example=half-adder) or select **Editor** and **Half-adder regression**. Run the starter design with **Run tests**. For the input pair `11`, inspect the sum and carry in the waveform. Replace `a | b` with `a ^ b` and repeat the test. All four pairs should pass.

Each execution evaluates the Ruby component in a fresh mruby worker. The toolbar clock and VCD trace belong to the loaded board. Switch back to **Ruby workspace** for Vim and the interactive terminal. For a local truth table check, see [Test a library half adder](../installation/ruby-sdk.md#test-a-library-half-adder).

**Reference** · [Web simulator](../reference/web-simulator.md) · [Probes and breakpoints](../reference/debugging.md)
