---
title: "Web simulator reference"
tags:
  - reference
  - simulation
  - browser
---

This page describes the controls of the [web simulator](https://circt.io/simulator/), and the systems you can open in it. If you haven't used it before, start with [Browser simulator](../simulation/browser-simulation.md).

See also [Run historical hardware](./historical-systems.md), [Game Boy in the browser](./web-simulator-game-boy.md) and [How the web simulator works](./web-simulator-internals.md). To put a circuit in a page of your own, see [Embedding circuits in a web page](../tools/embedding.md).

<a id="load-a-ruby-circuit"></a>

## Open your own circuit

You can load any compiled circuit. This example uses one with a single output that changes on every clock cycle.

Save it as `toggle.rb` and run `bundle exec ruby toggle.rb`. It needs the [compiler](../installation/dev-environment.md), but no native engine.

<!-- test:compiled -->
```ruby
require 'circt/dsl'
require 'circt/sim/rust'

class Toggle < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :clk
  output :q

  sequential clock: :clk do
    q <= ~q
  end
end

design = CIRCT.compile(Toggle, frontend: :ruby, top: 'Toggle')
plan = CIRCT::Sim::Native::IR::Plan.compile(
  design, backend: :interpreter, target: 'wasm32-unknown-unknown'
)
File.binwrite('toggle.rhdp', plan.bytes)
puts plan.model_id
```

The program writes `toggle.rhdp` and prints the ID of the model. Now open the simulator.

1. In **Projects**, choose **Custom design**. This opens **Settings → IR source**. Select `toggle.rhdp`, wait until its details appear and choose **Initialize simulator**.
2. Set **Clock** to `clk`, **Step size** to 1 and **Cycles per frame** to 100. In **Waveforms**, add `q` to **Watches**. Under **Breakpoints**, enter `q` with the value `1` and choose **Add**.
3. In **Trace settings**, choose **Start**, and then **Run**. The simulation stops at cycle 1, where `q` is 1.
4. Under **Breakpoints**, choose **Clear**, and then **Step**. At cycle 2, `q` is 0 again.
5. Choose **Stop** and **Save VCD** to download the recording.

Your own circuit shows signals and waveforms. Source code and schematics are available only for the included systems.

<a id="runner-presets"></a>

## Included systems

Use [Projects](../simulation/browser-simulation.md#control-a-machine) to find a system by name or add `?runner=` and an ID to the simulator address. The hosted simulator opens on the Apple II. Standalone builds list the packaged projects and start with the five-stage RISC-V pipeline if the Apple II is missing.

For the [twelve historical systems](./historical-systems.md), **Projects → Hardware archive** opens a live preview. Append `#archive/<id>` to the simulator address to link to a specific machine. For example, [preview the Atari 2600](https://circt.io/simulator/#archive/atari2600) or [open Orbit Harvest in the full simulator](https://circt.io/simulator/?runner=atari2600&demo=harvest).

The full simulator defaults to **Verilator** at **Max** for every included system. Max runs without a pacing limit. For a slower demonstration, add `&speed=normal` or `&speed=slow` to a runner link. Select **Step** on a paused machine to advance by the configured step size.

In the archive, **Original** corresponds to **Normal** on the [seven machines with calibrated clocks](./historical-systems.md#compare-board-and-hardware-clocks). **Open in simulator** keeps the selected speed and the current clock count.

| ID | What it runs | Engines, default first |
| --- | --- | --- |
| Custom design | Your own `.rhdp` file, or an example such as CPU8 | Interpreter |
| [`cpu`](https://circt.io/simulator/?runner=cpu) | CPU8 with Conway's Game of Life | Verilator, Compiler, Interpreter |
| [`mos6502`](https://circt.io/simulator/?runner=mos6502) | The 6502 processor with the game Karateka, already started | Verilator, Compiler, Interpreter |
| [`apple2`](https://circt.io/simulator/?runner=apple2) | The whole Apple II with the same game, in color | Verilator, Compiler, Interpreter, Arcilator |
| [`gameboy`](https://circt.io/simulator/?runner=gameboy) | The [Game Boy](./web-simulator-game-boy.md) with Prince of Persia. Starts by itself. | Verilator, Compiler, Interpreter, Arcilator |
| [`ao486`](https://circt.io/simulator/?runner=ao486&demo=dos) | A [PC](../showcase/ao486.md#boot-dos-in-your-browser) that starts MS-DOS 6.22 from a disk | Verilator |
| [`ao486_cpu`](https://circt.io/simulator/?runner=ao486_cpu&demo=dos-cpu) | The same disk, but only the processor is a circuit. The other devices are software. Links with `?runner=ao486&board=cpu` also open this. | Verilator |
| [`sparc64`](https://circt.io/simulator/?runner=sparc64&demo=triangle) | [Two processors](../showcase/sparc64.md) that draw a Sierpiński triangle together | Verilator |
| [`riscv_pipeline`](https://circt.io/simulator/?runner=riscv_pipeline&demo=pipeline) | The pipelined RISC-V processor. Type a line at `Echo >` and it comes back. | Verilator, Interpreter |
| [`riscv`](https://circt.io/simulator/?runner=riscv) | RISC-V with the operating system xv6 | Verilator, Compiler, Interpreter, Arcilator |
| [`riscv_linux`](https://circt.io/simulator/?runner=riscv_linux) | RISC-V with Linux | Verilator, Compiler, Interpreter, Arcilator |
| [`sparc_t1`](https://circt.io/simulator/?runner=sparc_t1&demo=barrier) | [Eight cores and a 32-strand barrier](../showcase/open-sparc-t1.md#watch-all-32-strands) | Verilator |
| [`sparc_t2`](https://circt.io/simulator/?runner=sparc_t2&demo=strands) | One OpenSPARC T2 core draws and inverts rows on up to eight strands | Verilator |
| [`a2o`](https://circt.io/simulator/?runner=a2o&demo=chains) | IBM A2O runs one or four multiply chains | Verilator |
| [`boom`](https://circt.io/simulator/?runner=boom&demo=pixels) | SonicBOOM counts set bits and reports branch recoveries | Verilator |
| [`nvdla`](https://circt.io/simulator/?runner=nvdla&demo=mnist) | [NVIDIA NVDLA](../showcase/nvdla.md) runs a five-layer CNN on an MNIST sample or your drawing | Verilator |
| [`atari2600`](https://circt.io/simulator/?runner=atari2600&demo=harvest) | 6502, TIA, PIA and RAM run Orbit Harvest | Verilator |
| [`apollo`](https://circt.io/simulator/?runner=apollo&demo=luminary) | Apollo Guidance Computer starts Luminary 099 | Verilator |
| [`cray1`](https://circt.io/simulator/?runner=cray1&demo=wake) | Cray VI doubles a 64-word vector | Verilator |
| [`pdp1`](https://circt.io/simulator/?runner=pdp1&demo=figures) | PDP-1 draws a figure on a point display | Verilator |
| [`amiga`](https://circt.io/simulator/?runner=amiga&demo=cove) | Minimig-AGA runs Copper Cove on an FX68K | Verilator |
| [`i4004`](https://circt.io/simulator/?runner=i4004&demo=fibonacci) | 4004, 4001 and 4002 compute Fibonacci terms | Verilator |
| [`ym2151`](https://circt.io/simulator/?runner=ym2151&demo=operators) | JT51 emits an isolated four-operator test tone | Verilator |
| [`pdp11`](https://circt.io/simulator/?runner=pdp11&demo=rule90) | W11a sends a Rule 90 pattern through the DL11 | Verilator |
| [`psx`](https://circt.io/simulator/?runner=psx&demo=prism) | MiSTer PSX projects and shades a crystal | Verilator |
| [`hp35`](https://circt.io/simulator/?runner=hp35&demo=hypotenuse) | HP-35 computes a hypotenuse and accepts key presses | Verilator |
| [`altair8800`](https://circt.io/simulator/?runner=altair8800&demo=ribbon) | 8080, front panel and 88-2SIO print a moving ribbon | Verilator |
| [`snes`](https://circt.io/simulator/?runner=snes&demo=grove) | MiSTer SNES runs Firefly Grove from a LoROM cartridge | Verilator |

When you switch projects, the engine you chose stays selected if the new system supports it. Check **Settings → Backend** before you compare speeds. Changing the engine reloads the project.

If a system doesn't start, open **System** and then **Runner signals and event log**. A file may be missing.

These IDs aren't the same as the [`preset`](../tools/embedding.md#settings) of an embedded circuit.

### Run a fixed experiment

The [processor experiments](./processor-examples.md#compare-programs-in-the-browser),
T1 and NVDLA include their workload in the model. A link with just the
runner ID opens the board paused. Adding its demo starts the run. Choose
another variant in **System** to reset the model and run the new input.
For example, [BOOM with alternating pixels](https://circt.io/simulator/?runner=boom&demo=pixels&variant=alternating)
starts the same loop with a regular pattern.

**Verified** means the board observed the expected results. Memory is
read-only for these experiments. **Assembly**, **CNN code** or **Layer code** opens
the program. Use **Model source** for the complete, rebuildable source.
The T1 **Recorded run** slider shows a separate native run and leaves
the live simulation paused.

On [NVDLA](../showcase/nvdla.md), **Draw** opens a handwriting pad.
Select **Classify** to run the CNN. **Hardware verified** checks the
arithmetic for that image. Compare the predicted digit with what you
wrote. Use [Inspect filters](https://circt.io/simulator/?runner=nvdla&demo=filters)
for a single convolution with editable channel selections.

<a id="clock-and-run-control"></a>

## Run and stop

| Control | What it does |
| --- | --- |
| **Run** | Runs until you pause. If there are breakpoints, they are checked after every cycle. |
| **Pause** | Stops. Cycles that were already requested are finished first, so read the counter again before changing memory. |
| **Step** | Runs the number of cycles in **Step size**. It doesn't stop at breakpoints. |
| **Reset** | Starts again, and clears the recording |

| Setting | What it changes |
| --- | --- |
| **Step size** | Cycles for each **Step** |
| **Cycles per frame** | The most cycles to run at once. More is faster, but takes longer to pause. |
| **UI interval (cycles)** | How often the display is updated. Less often is faster. |

None of these set a real clock speed. The simulator adjusts the number of cycles to stay responsive, and never runs more than you set.

For your own circuit, **Clock** lists the possible clocks. With `forced`, the simulator moves the clock directly. With `driven`, it changes the input pin, so that clocks calculated from it also move. Choose `(none)` if the circuit has no clock input.

<a id="watches-and-trace-timing"></a>

## Signals and recordings

- **Watches** show the current values. They work without recording.
- **Breakpoints** stop **Run** when a signal has a certain value. To stop at a line of your own program, see [Write a program](#write-a-program).
- **Recordings** keep the history. **Start** begins one, **Stop** ends it, **Clear** deletes it and **Save VCD** downloads it as a [VCD file](./glossary.md#vcd).

To find a signal, type part of its name. Recording continues when you open another panel.

> [!WARNING]
> With Arcilator and Verilator, only the pins of the board are recorded, and only between batches of cycles. A short pulse can be missing. To see it, run fewer cycles at once, set a breakpoint, or step through single cycles.

| Engine | What is recorded |
| --- | --- |
| Interpreter, Compiler | Changes of the chosen signals. There can be several within one clock cycle. |
| Arcilator, Verilator | [Pins](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/sampled_pin_trace.ts) of up to 32 bits, after each batch |
| Game Boy | Pins, with the buttons as they were at that moment |

With Arcilator and Verilator, the time in the file is only the number of the sample. It isn't a time in nanoseconds, even if the viewer shows it as one.

<a id="schematics-and-signal-identity"></a>

## Hierarchy and schematic

**Hierarchy** shows the parts of the system as blocks inside blocks. The diagram in **System** shows the same blocks. Search for a part or a signal, or select a block to open it.

| In Hierarchy | What it shows |
| --- | --- |
| Wave icon | The signals of the selected part and their current values. They're updated even when you aren't recording. |
| **Source** | The code of the part, or the place where it's used, in Ruby and, if available, Verilog. Select a signal to go to the line that defines it. |
| **Show in schematic** | The wires of the part |

In **Schematic**, search for a part or a signal, or click one to highlight its connections. If a connection has no value, the engine doesn't make it available.

| To | Use |
| --- | --- |
| See everything | **Fit** |
| See which parts belong together | **Group outlines**, with a switch each for the system and for smaller groups. The circuit itself doesn't move. |
| Go back to the selection | **Center** |
| Restore the first view | **Reset** in the toolbar of the schematic. The **Reset** at the top of the page restarts the system. |
| Look inside a part | Double-click it, or **Open module** |
| Go back out | **Up** or **Top** |

The [guide](../simulation/browser-simulation.md#look-inside-a-machine) lists the keyboard and touch controls.

Signals inside a part have longer names in the list of signals. For example, `debug_pc` in the Apple II's processor is called `cpu__debug_pc`.

<a id="tell-an-address-from-a-transfer"></a>

### Example: when does an instruction really begin?

The program counter can point at the next instruction while the previous one is still writing to memory. You can see this in the Apple II with the **Compiler (AOT)** engine:

| Cycle | `pc_debug` | `cpu_addr` | `cpu_we` | What happens |
| --- | --- | --- | --- | --- |
| 65 | `0xB7EF` | `0x0046` | 1 | The previous instruction, `STA $46`, still writes |
| 66 | `0xB7EF` | `0xB7EF` | 0 | The next instruction, `LDA $C062`, is read |

So to find the start of an instruction, look at the address and `cpu_we`, and not only at the program counter. You can reproduce this in the [simulator's terminal](#commands) with a newly opened Apple II:

```text
watch add cpu_addr
watch add cpu_we
bp add pc_debug 0xB7EF
trace start
run
```

When it stops at cycle 65, enter `step 1` and `trace save`.

There are pictures of the panels for [the screen](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/io.png), [waveforms](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/signals.png), [memory](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/memory.png), [components](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/explorer.png) and [schematic](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/schematic.png).

<a id="memory-and-snapshots"></a>

## Memory

Enter **Start** and **Length** and choose **Refresh** to show up to 64 KiB, as numbers and as instructions. Turn off **Follow PC** if the view should stay where it is. **Write** changes a single byte. Pause first.

For the Apple II, you can also save and load memory.

| Control | What it does |
| --- | --- |
| **Save dump** | Downloads the memory, and keeps a copy in the browser |
| **Load last saved** | Loads that copy |
| **Download snapshot** | Saves a `.rhdlsnap` file, which can include the address to start from |
| **Load dump or snapshot** | Loads a file. For a plain dump, also enter its **Offset**. |
| **Reset to vector** | Starts at an address such as `0xB82A` or `$B82A` |
| **Load Karateka dump** | Loads the game that comes with the simulator |

Saved memory doesn't include the registers or the state of the devices. The [Game Boy](./web-simulator-game-boy.md#start-and-restart) saves its state in a different way.

<a id="browser-terminal"></a>

## Commands

Open **Terminal** at the top of the page, and enter one command per line. Put quotation marks around text with spaces. (The [terminal debugger](./debugging.md#terminal-controls) that you start with `circt tui` is a different program.)

**General**

| Command | What it does |
| --- | --- |
| `help`, `status` | Lists the commands, or shows what is running |
| `runner ID` | Opens a system. With `select` at the end, only selects it. |
| `backend ID` | Changes the engine: `interpreter`, `compiler`, `verilator` or `arcilator` |
| `sample [path]`, `init` | Loads an example, or starts the selected source |

**Run and look at signals**

| Command | What it does |
| --- | --- |
| `run`, `pause`, `reset`, `step [N]` | The same as the buttons. `step N` also changes the step size. |
| `clock NAME`, `clock none` | Chooses the clock |
| `batch N`, `ui_every N` | Changes **Cycles per frame** and **UI interval** |
| `watch add NAME`, `watch remove NAME`, `watch list`, `watch clear` | Changes the watches |
| `bp add NAME VALUE`, `bp remove NAME`, `bp list`, `bp clear` | Changes the breakpoints |
| `trace start`, `trace stop`, `trace clear`, `trace save` | Controls the recording |

**Memory and devices**

| Command | What it does |
| --- | --- |
| `memory view [START] [LENGTH]`, `memory write ADDR VALUE` | Shows memory, or changes a byte |
| `memory followpc on` | Follows the program counter. Also `off` and `toggle`. |
| `memory reset [VECTOR]`, `memory karateka` | Restarts the Apple II at an address, or loads the game |
| `memory load_selected`, `memory load_last`, `memory save_dump`, `memory save_snapshot` | The same as the buttons for loading and saving |
| `io hires on`, `io color on`, `io sound on` | Changes the Apple II's display and sound. Also `off` and `toggle`. |
| `key A`, `key enter`, `key backspace` | Presses a key on the Apple II, or a button on the Game Boy, such as `key right` |
| `terminal uart on` | Sends what you type to the running system, such as Linux. Press Ctrl+U to stop. Also `off`, `toggle` and `status`. |

**Page and Ruby**

| Command | What it does |
| --- | --- |
| `tab NAME` | Opens `system`, `hierarchy`, `schematic`, `memory`, `waveforms` or `editor`. The older names `io`, `components` and `vcd` also work. |
| `config show`, `terminal show` | Shows the settings or the terminal. Also `hide` and `toggle`. |
| `terminal clear` | Clears the output |
| `theme shenzhen`, `theme original` | Dark or light colors |
| `mirb`, `mirb CODE`, `irb CODE` | Starts Ruby, or runs a single line of it. Leave with `exit`. |
| `set ID VALUE`, `click ID` | Uses any other control by its ID. These can change between versions. |

<a id="editor-and-ruby-runtime"></a>

## Ruby

Enter `mirb` in the terminal to use Ruby. You can open other tabs, or hide the terminal, and continue later. See [Run Ruby in the terminal](../simulation/browser-simulation.md#run-ruby-in-the-terminal).

If Ruby doesn't start on your own copy of the simulator, the server may be missing the [required headers](../tools/desktop.md#fix-a-version-mismatch). Everything else works without them.

<a id="machine-programs-and-source-maps"></a>

## Write a program

**Editor** turns an assembly program into bytes and runs them on the selected machine. For a first program, follow [Write and debug a program](../simulation/browser-simulation.md#write-and-debug-a-program). The [syntax](https://github.com/circtio/circt-web/blob/main/app/components/editor/assembler/README.md) is described in the source repository.

| Machine | The example starts at | Where to see the result |
| --- | --- | --- |
| CPU8 | `$0020` | The text display |
| MOS 6502, Apple II | `$0800` | The text display, which starts at `$0400` |
| Game Boy | `$0150` | The LCD |
| RISC-V, all three versions | `0x80000000` | The serial console at `0x10000000` |
| SPARC64 | `0x10000` | The shared screen memory. Both processors run the program. |
| AO486, both versions | `2000:0100` | The VGA text display at `B800:0000` |

- **Limits:** a program is one file, and at most 65,536 bytes when built. Some machines allow less. Not every instruction is supported, and there are no includes or macros.
- **No operating system:** the program replaces DOS, xv6 or Linux until you load the machine again.
- **Downloads:** select a filename to download the source, the program or the line map. The map is a JSON file that connects each line to its address and bytes.

| Control | What it does |
| --- | --- |
| **Build .bin**, or Ctrl/⌘+Enter | Builds the program |
| **Load into memory** | Starts the machine again with your program, paused |
| Line number, or F9 | Sets a breakpoint. It has to be on an instruction, and not on data or a label. |
| **Next instruction**, or F10 | Runs until the next instruction of your program. It gives up after 8,192 cycles. In a loop, it can stop at the same line again. |
| **Follow source** | Scrolls to the line that is running |
| **Memory → Source** | Shows your lines next to their bytes, and marks bytes that have changed. For xv6, it shows the C code. |

**Step** at the top of the page still runs clock cycles, not instructions. If you change the program, its breakpoints stop working until you build and load it again. On SPARC64, a breakpoint on one processor stops both.

<a id="game-boy-runner"></a>
<a id="start-and-reset-behavior"></a>
<a id="inputs-and-media"></a>
<a id="playback-and-debugging"></a>

## Game Boy

Starting points, buttons, cartridges and playback are described in [Game Boy in the browser](./web-simulator-game-boy.md).

<a id="troubleshooting-startup"></a>

## If something doesn't work

| Problem | What to do |
| --- | --- |
| An included system doesn't start | Look for missing files in the event log. If you host the simulator yourself, `simulation_worker.js` and `gameboy_worker.js` have to come from the same address as the page. |
| The page reports "main thread fallback" | The simulation runs more slowly, because a background process couldn't start. If the system has stopped, reload the page. |
| The schematic is slow or disappears | Open the panel again. The simulation isn't affected. |
| The system runs, but Ruby doesn't | See [Ruby](#ruby). You can also [run the simulator locally](../simulation/browser-simulation.md#run-the-simulator-locally) or use the [desktop version](../tools/desktop.md). |

<a id="runtime-architecture"></a>
<a id="artifact-compatibility"></a>

For the parts of the program and the files it needs, see [How the web simulator works](./web-simulator-internals.md).
