---
title: "Browser simulator"
tags:
  - simulation
  - browser
---

The [browser simulator](https://circt.io/simulator/) runs complete computers and processors in your browser, with nothing to install. You can type into them, look inside the hardware, set breakpoints and record signals. It opens on the Apple II.

A demo link starts a fresh machine. The small circuits embedded in these docs are separate, and each keeps its own memory and history.

## Watch a system run

Choose **Demos** to start a board with a program already loaded. To boot MS-DOS on a 486:

1. Open the [486 demo](https://circt.io/simulator/?runner=ao486&demo=dos). The BIOS and the MS-DOS 6.22 floppy load automatically.
2. Leave the speed at **Max** and wait. Booting can take a few minutes. The screen stays blank at first, but you can see memory requests and video frames counting up, followed by disk sectors.
3. When `A:\>` appears, click the display, type `VER` and press Enter. You can also type in the box below the display and choose **Send line**.

The **System** tab shows a map of the machine. Charts on the blocks show the last six seconds of running time. On the full 486 board, each device also counts events since reset.

- **Select a block** to see what it does, what its count means and what is inside it. During a DOS boot, try **Floppy** and **DMA**, then **PS/2** while you type.
- **Choose the panels** you want to see together: **Diagram**, **Schematic**, **Memory** and **Waveforms**. Most machines can also show the **Display**, **Controller** and **Sound**. All panels show the same machine at the same moment. For example, open the [486 with its display, diagram and memory](https://circt.io/simulator/?runner=ao486&demo=dos&panels=display,diagram,memory).
- **Activity** shows where signals change. Open **Hierarchy** to see the history of individual blocks. In **Schematic**, active groups light up on the outlines and minimap. **Pause** keeps the history in place and **Reset** clears it.
- Blocks without a signal to sample have no chart. A short pulse can fall between samples. Use **Slow** or step a clock at a time to look more closely. See [recording signals](#set-breakpoints-and-record-signals) for the differences between engines.
- **Share** copies a link that starts the same board with the same panels, view and speed. It doesn't include your code, breakpoints, anything you typed or the contents of memory.

When you open another tab, the display stays visible in a small window. **← System** takes you back.

There are two versions of the 486. **AO486 · Full system** simulates the disk, keyboard and video controllers as hardware. **AO486 · CPU only** replaces them with software and starts up faster.

<a id="runner-controls-and-settings"></a>

## Control a machine

1. Select the current project name in the header to open the **Projects** sidebar. You can also press `Ctrl+K` (`⌘K` on a Mac) or `/` outside a text field or terminal.
2. Type a name, model number or demo title in **Search projects**. Select a result to load that project, or use the up and down arrows and press **Enter**. Press **Escape** in the search box to clear it and see recent projects.
3. Use **Run**, **Pause**, **Step** and **Reset**. The header shows whether the machine is running and how many cycles it has completed. If you prefer typing, open **Terminal** and enter `help` to list the commands.

The full simulator defaults to **Verilator** and **Max** speed for the included machines. Max lets the browser run as fast as it can. Choose **Normal** or **Slow** if you want more time to see each change. The speed selector also works on a paused machine.

To try another machine while keeping your project open, choose **Projects → Hardware archive**. Select **DEC PDP-1** and hold **Trace** to change the figure. Choose **Pause** and then **Open in simulator** to inspect that exact clock in **System**, or press **Escape** to return to your project. You can also [open the PDP-1 directly](https://circt.io/simulator/#archive/pdp1).

The gear beside **Terminal** opens **Settings** even when the sidebar is closed. You can also use the button at the bottom of **Projects** or press `Ctrl+,` (`⌘,` on a Mac). Change the engine (**Backend**), **Clock**, **Step size** or **Theme** here. **Back to Projects** returns to your search. **Escape** closes Settings.

From the keyboard, move to the row of tabs and use the left and right arrow keys to switch between them. **Home** goes to **System** and **End** goes to **Editor**.

<a id="supported-runners-and-engines"></a>

## Available machines

| Machine | Default engine | Other engines |
| --- | --- | --- |
| Custom design, for a saved `.rhdp` plan or older runtime JSON | Interpreter | — |
| [CPU8](https://circt.io/simulator/?runner=cpu) | Verilator | Compiler, Interpreter |
| [MOS 6502](https://circt.io/simulator/?runner=mos6502) | Verilator | Compiler, Interpreter |
| [Apple II](https://circt.io/simulator/?runner=apple2) | Verilator | Compiler, Interpreter, Arcilator |
| [Game Boy](https://circt.io/simulator/?runner=gameboy) | Verilator | Interpreter, Compiler, Arcilator |
| [AO486 full system with MS-DOS](https://circt.io/simulator/?runner=ao486&demo=dos) | Verilator | — |
| [AO486 CPU only with MS-DOS](https://circt.io/simulator/?runner=ao486_cpu&demo=dos-cpu) | Verilator | — |
| [SPARC64 dual-core triangle](https://circt.io/simulator/?runner=sparc64&demo=triangle) | Verilator | — |
| [Five-stage RISC-V pipeline](https://circt.io/simulator/?runner=riscv_pipeline&demo=pipeline) | Verilator | Interpreter |
| [RISC-V xv6](https://circt.io/simulator/?runner=riscv) or [Linux](https://circt.io/simulator/?runner=riscv_linux) | Verilator | Compiler, Interpreter, Arcilator |
| [OpenSPARC T1 barrier](https://circt.io/simulator/?runner=sparc_t1&demo=barrier) | Verilator | — |
| [OpenSPARC T2 strands](https://circt.io/simulator/?runner=sparc_t2&demo=strands) | Verilator | — |
| [IBM A2O multiply chains](https://circt.io/simulator/?runner=a2o&demo=chains) | Verilator | — |
| [SonicBOOM branch prediction](https://circt.io/simulator/?runner=boom&demo=pixels) | Verilator | — |
| [NVDLA digit recognition](https://circt.io/simulator/?runner=nvdla&demo=mnist) | Verilator | — |
| [NVDLA image filters](https://circt.io/simulator/?runner=nvdla&demo=filters) | Verilator | — |
| [Twelve historical systems](../reference/historical-systems.md), from the PDP-1 to the PlayStation | Verilator | — |

Compiled engines are built for one particular machine, which is why some choices are disabled. Some copies of the simulator also leave out the operating system images. If a kernel or disk is reported missing, the hardware model itself can still be fine.

<a id="breakpoints-and-signal-traces"></a>

## Set breakpoints and record signals

A breakpoint pauses the machine when a signal reaches a value. These two examples use one to stop at an exact moment.

<a id="trace-a-6502-store-and-instruction-fetch"></a>

### Stop the Apple II at an instruction

1. Open a fresh [Apple II](https://circt.io/simulator/?runner=apple2) with the bundled RAM image. In **Settings → Backend**, choose **Compiler (AOT)**.
2. In **Waveforms**, add `cpu_addr` and `cpu_we` to **Watches**.
3. Under **Breakpoints**, enter `pc_debug` and `0xB7EF`, then choose **Add**.
4. Start recording in **Trace settings** and choose **Run**. The processor stops at cycle 65.
5. Find `pc_debug` in **Schematic** and choose **Step** once.

At cycle 65, **Memory** shows that the next instruction is `LDA $C062`, but the processor is still finishing the one before it, `STA $46`. That is why `cpu_addr` is `0x0046` and `cpu_we` is high. After the step, `cpu_addr` is `0xB7EF` and `cpu_we` is low, because the processor is now reading the next instruction.

You may notice that the memory's own write signal, `ram_we`, is low at cycle 65. The Apple II shares its memory between the processor and the display, and the processor can write only during [its half of the clock](../showcase/apple-ii-system.md).

### Stop the Game Boy after one dot

The simulator runs many cycles between screen updates, but a breakpoint can stop it after any one of them. To see this, use the `joystick` input of the [Game Boy](https://circt.io/simulator/?runner=gameboy). It is 255 while no button is pressed, so a breakpoint on that value triggers immediately.

1. Pause the board, release all buttons and note the cycle count. In **System**, expand **Runner signals and event log** and locate `joystick`.
2. Open **Waveforms**. Under **Watches**, type part of the name to filter the suggestions. Select `joystick` and press **Enter** or choose **Add**. **Watch values** shows the last completed sample.
3. Under **Breakpoints**, enter `joystick` and the target value `255`, then choose **Add**.
4. Select **Trace settings** and choose **Start** under **Trace**. Choose **Run**. The machine pauses again, and the cycle count should have increased by one.
5. Choose **Stop** and **Save VCD** to download the recording. **Clear** discards it. Remove the breakpoint before continuing.

**Cycles per frame** sets how many cycles run in each batch, and **UI interval (cycles)** sets how often the screen is updated. **Pause** waits for the current batch to finish.

<a id="schematic-navigation"></a>

## Look inside a machine

Large machines are made of parts inside parts. Start in **Hierarchy**, which shows them as blocks:

1. Open the [hierarchy of the 486](https://circt.io/simulator/?runner=ao486&view=hierarchy) and go to **AO486 CPU → Pipeline → Execute → Shift**. The path at the top takes you back up. You can also search for a part or a signal.
2. When a part has no smaller parts, its **Source** opens. **Definition** shows its code and **Instance** shows the place where it's used. Many parts have both Ruby and Verilog. The wave icon below the blocks shows the current values of its signals.
3. Close the source with **×**, then choose **Show in schematic** to see the wires. While the source is open, this button is only an icon under the blocks.

In the **Schematic** tab, enter the name of a part or signal and select **Find** to go to it.

- **Follow a wire:** select a wire or pin to highlight where it goes and see its width and current value. **Center** returns to your selection. The colors show activity, even when you aren't recording.
- **Go inside a part:** double-click it, or select it and choose **Open module**. **Up** returns to the part that contains it and **Top** returns to the whole circuit.
- **See which wires belong together:** switch on **Group outlines**. **System component** and **Microarchitecture** show larger and smaller groups.
- **Move around:** drag to pan, and scroll or pinch to zoom. In a large diagram, use the overview at the lower right.

| Action | Shortcut with the schematic focused |
| --- | --- |
| Pan | Arrow keys |
| Zoom | `+` or `-` |
| Fit the entire diagram | `F` |
| Reset the view | `0` |
| Open the selected child module | **Enter** |
| Clear the selection | **Escape** |

There are two **Reset** buttons. The one on the schematic toolbar only resets the view. The one in the header resets the machine.

<a id="memory-dumps-and-checkpoints"></a>

## Save and restore memory

On the Apple II, open **Memory** and choose one of these:

- **Save dump** exports the contents of RAM and keeps a copy in the browser.
- **Download snapshot** saves a `.rhdlsnap` file, which can also record where the program should start.
- **Load dump or snapshot** restores either one. After loading a dump, check the reset vector before restarting the machine, because it decides where the processor begins.

Game Boy checkpoints save the whole state of the machine, so they work only with the engine and version that created them.

How much detail a recording has depends on the engine. The interpreter and compiler record every change. Arcilator and Verilator record only the machine's outer pins, and only at intervals, so don't use them to measure how long a pulse lasted.

## Run the simulator locally

To run your own copy, [set up the development environment](../installation/dev-environment.md) and install [Bun](https://bun.sh/). Then run these commands from the workspace root.

```sh
(cd web && bun install --frozen-lockfile)
bundle exec rake web:check
bundle exec rake web:start
```

Open the URL that the server prints. It rebuilds when you change a file. Set `WEB_WATCH=0` to turn that off, or `SKIP_WEB_BUNDLE=1` to serve a build you already have.

If a machine doesn't start, the most likely cause is an old build that mixes files from two versions. Run `bundle exec rake web:check` again to verify them. To package the simulator as an application, see [Desktop simulator](../tools/desktop.md). To put one circuit in your own page, see [Embedding circuits in a web page](../tools/embedding.md).

<a id="follow-a-program-and-stop-at-a-line"></a>

## Write and debug a program

The **Editor** tab holds a small assembly program for each included machine. You can change it, run it on the simulated hardware and stop at any line.

1. Open the [Apple II program](https://circt.io/simulator/?runner=apple2&view=editor). It copies a message to the screen. Replace `HELLO, CIRCT!` with your own text.
2. Choose **Build .bin**, then **Load into memory**. Your program replaces the one that was running, and the machine is paused.
3. Click the line number next to `sta $0400,x`, or put the cursor on that line and press **F9**. This sets a breakpoint.
4. Choose **Run**. The machine stops at that line, before the first character is written.
5. Open **System** and choose **Run** again. The first character appears on the display. Select the breakpoint notice to go back to your program.
6. Press **F10** in the program, or choose **Next instruction**, to continue one instruction at a time.

**Clear stops** removes the breakpoints. After you edit the program, build and load it again. **Settings → Reload project** brings back the original program. The editor keeps your changes until you reload the page.

To see the bytes that each line became, open **Memory** and switch on **Source**. If you want to read another part of the program while it runs, switch off **Follow source**.

> [!NOTE]
> These programs run directly on the hardware, without DOS, Linux or xv6. The [reference](../reference/web-simulator.md#write-a-program) lists the limits and the starting address of each machine.

<a id="run-ruby-in-terminal"></a>
<a id="run-a-ruby-regression-in-the-editor"></a>

## Run Ruby in the terminal

1. Open **Terminal** at the top of the page and enter `mirb`.
2. Enter `n = 10`, and then `n + 5`. The result is `15`.
3. Enter `exit` to go back to the simulator's own commands.

To run a single line, enter `mirb 6 * 7`. The result is `42`. If Ruby doesn't start, your browser may be blocking the [isolation settings](../tools/desktop.md#fix-a-version-mismatch) it needs.

To test a circuit written in Ruby, install the gem and follow [Test a library half adder](../installation/ruby-sdk.md#test-a-library-half-adder).

**Reference** · [Web simulator reference](../reference/web-simulator.md) · [Debugging API](../reference/debugging.md)
