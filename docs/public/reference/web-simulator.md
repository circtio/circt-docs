---
title: "Web simulator reference"
tags:
  - reference
  - simulation
  - browser
---

This page describes the controls of the [web simulator](https://circt.io/simulator/), and the systems you can open in it. If you haven't used it before, start with [Browser simulator](../simulation/browser-simulation.md).

There are two more pages: [Game Boy in the browser](./web-simulator-game-boy.md) and [How the web simulator works](./web-simulator-internals.md). To put a circuit in a page of your own, see [Embedding circuits in a web page](../tools/embedding.md).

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

1. Choose **Generic IR Runner**. In **Settings → IR source**, select `toggle.rhdp`, wait until its details appear and choose **Load**.
2. Set **Clock** to `clk`, **Step size** to 1 and **Cycles per frame** to 100. In **Waveforms**, add `q` to **Watches**. Under **Breakpoints**, enter `q` with the value `1` and choose **Add**.
3. In **Trace settings**, choose **Start**, and then **Run**. The simulation stops at cycle 1, where `q` is 1.
4. Under **Breakpoints**, choose **Clear**, and then **Step**. At cycle 2, `q` is 0 again.
5. Choose **Stop** and **Save VCD** to download the recording.

Your own circuit shows signals and waveforms. Source code and schematics are available only for the included systems.

<a id="runner-presets"></a>

## Included systems

Add `?runner=` and an ID to the address to open a system directly. Without it, or with an unknown ID, the Apple II opens.

| ID | What it runs | Engines, default first |
| --- | --- | --- |
| Generic IR | Your own `.rhdp` file, or an example such as CPU8 | Interpreter |
| [`cpu`](https://circt.io/simulator/?runner=cpu) | CPU8 with Conway's Game of Life | Compiler, Interpreter |
| [`mos6502`](https://circt.io/simulator/?runner=mos6502) | The 6502 processor with the game Karateka, already started | Compiler, Interpreter |
| [`apple2`](https://circt.io/simulator/?runner=apple2) | The whole Apple II with the same game, in color | Compiler, Interpreter, Arcilator, Verilator |
| [`gameboy`](https://circt.io/simulator/?runner=gameboy) | The [Game Boy](./web-simulator-game-boy.md) with Prince of Persia. Starts by itself. | Verilator, Compiler, Interpreter, Arcilator |
| [`ao486`](https://circt.io/simulator/?runner=ao486&demo=dos) | A [PC](../showcase/ao486.md#boot-dos-in-your-browser) that starts MS-DOS 6.22 from a disk | Verilator |
| [`ao486_cpu`](https://circt.io/simulator/?runner=ao486_cpu&demo=dos-cpu) | The same disk, but only the processor is a circuit. The other devices are software. Links with `?runner=ao486&board=cpu` also open this. | Verilator |
| [`sparc64`](https://circt.io/simulator/?runner=sparc64&demo=triangle) | [Two processors](../showcase/sparc64.md) that draw a Sierpiński triangle together | Verilator |
| [`riscv_pipeline`](https://circt.io/simulator/?runner=riscv_pipeline&demo=pipeline) | The pipelined RISC-V processor. Type a line at `Echo >` and it comes back. | Interpreter |
| [`riscv`](https://circt.io/simulator/?runner=riscv) | RISC-V with the operating system xv6 | Compiler, Interpreter, Arcilator, Verilator |
| [`riscv_linux`](https://circt.io/simulator/?runner=riscv_linux) | RISC-V with Linux | Compiler, Interpreter, Arcilator, Verilator |

If you change the system, the engine you chose stays selected if the new system supports it. Check it before you compare speeds.

If a system doesn't start, open **System** and then **Runner signals and event log**. A file may be missing.

These IDs aren't the same as the [`preset`](../tools/embedding.md#settings) of an embedded circuit.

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
- **Breakpoints** stop **Run** when a signal has a certain value.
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

## Components and schematic

**Components** lists the parts of the system with their live values, and for included systems the Ruby and Verilog code.

In **Schematic**, search for a part or a signal, or click one to highlight its connections. If a connection has no value, the engine doesn't make it available.

| To | Use |
| --- | --- |
| See everything | **Fit** |
| Go back to the selection | **Center** |
| Restore the first view | **Reset** in the toolbar of the schematic. The **Reset** at the top of the page restarts the system. |
| Look inside a part | Double-click it, or **Open module** |
| Go back out | **Up** or **Top** |

The [guide](../simulation/browser-simulation.md#explore-the-schematic) lists the keyboard and touch controls.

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
| `tab NAME` | Opens `io`, `vcd`, `memory`, `components`, `schematic` or `editorTab` |
| `config show`, `terminal show` | Shows the settings or the terminal. Also `hide` and `toggle`. |
| `terminal clear` | Clears the output |
| `theme shenzhen`, `theme original` | Dark or light colors |
| `mirb`, `mirb CODE`, `irb CODE` | Starts Ruby, or runs a single line of it. Leave with `exit`. |
| `set ID VALUE`, `click ID` | Uses any other control by its ID. These can change between versions. |

<a id="editor-and-ruby-runtime"></a>

## Ruby editor

**Editor → Ruby workspace** contains an editor (Vim), a terminal and the recording. **Execute in mirb** runs what is in the editor, even if you haven't saved it. If exporting a design fails, the reason appears in the editor's terminal.

The [half adder example](https://circt.io/simulator/?example=half-adder) runs a test written in Ruby. Its waveform belongs to the test, and the controls at the top of the page still belong to the system. See [Fix a circuit in the browser](../simulation/browser-simulation.md#fix-a-circuit-in-the-browser).

If Ruby doesn't start on your own copy of the simulator, the server may be missing the [required headers](../tools/desktop.md#fix-a-version-mismatch).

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
| The system runs, but Ruby doesn't | See [Ruby editor](#ruby-editor). You can also [run the simulator locally](../simulation/browser-simulation.md#run-the-simulator-locally) or use the [desktop version](../tools/desktop.md). |

<a id="runtime-architecture"></a>
<a id="artifact-compatibility"></a>

For the parts of the program and the files it needs, see [How the web simulator works](./web-simulator-internals.md).
