# CIRCT web simulator

The browser runs compiled hardware models with WebAssembly. Step a
design, follow its signals on a schematic or inspect the waveform over
several clock edges.

[Open the simulator](https://circt.io/simulator/) for the default Apple II
or [start Prince of Persia](https://circt.io/simulator/?runner=gameboy)
on the [Game Boy runner](#game-boy-runner). The hosted app uses precompiled
simulators. See [Build pipeline](#build-pipeline) to work from a checkout.

## Features

The simulator starts on **I/O** for the default Apple II runner. In the
header, choose a runner and select **Load**. **Run**, **Pause**, **Step**
and **Reset** control the current simulation. The header reports the
execution state and cycle count. **Terminal** opens the command drawer.
Enter `help` for runner, backend, memory, watch and breakpoint commands.

### Settings and navigation

The icon next to **CIRCT** shows or hides **Settings**. On screens up to
900 pixels wide, settings open in a drawer. Close it with **Escape**,
the close button or a click outside it. The browser stores the desktop
sidebar preference and the selected **Dark** or **Light** theme locally.
Dark is the default. The schematic follows the same theme.

| Setting | Function |
| --- | --- |
| **Backend** | Choose a compatible Interpreter, Compiler (AOT), Arcilator or Verilator engine. **Generic IR** also exposes **IR source** for saved `.rhdp` plans and legacy JSON. |
| **Simulation** | Choose **Clock** and **Step size**. **Cycles per frame** limits a batch. **UI interval (cycles)** controls the refresh interval. |
| **Trace** | **Start** records signal changes. **Stop** retains them, **Clear** discards them and **Save VCD** downloads the recording. **Open waveforms** switches to the trace view. |

With focus on the tab bar, use **Left** and **Right** to select adjacent
views. **Home** selects **I/O** and **End** selects **Editor**.

| View | Controls and data |
| --- | --- |
| **I/O** | Board display, runner signals, event log and input. The Apple II provides **Hi-res**, **Color**, **Sound** and a keyboard. Game Boy provides an LCD and joypad, and RISC-V provides a UART console. |
| **Waveforms** | Type part of a signal name under **Watches** or **Breakpoints** to filter the available names. For a breakpoint, enter a target value. Press **Enter** or choose **Add**. **Watch values** lists measured values and **Trace settings** opens the recording controls. |
| **Memory** | Inspect RAM and disassembly, load a dump or write a byte. The available controls depend on the board. |
| **Schematic** | [Find a signal or module](#schematic-renderer), select a routed wire and inspect its live value. |
| **Components** | Select a module in **Component hierarchy**. Source bundles can include Ruby and Verilog. The **Signals** table lists values for the selected component. |
| **Editor** | Edit source and use **Execute in mirb** to run a Ruby buffer when the terminal runtime is available. |

In **Memory** on Apple II, **Save dump** exports RAM to a `.bin` file and
stores a local copy. **Download snapshot** exports a portable `.rhdlsnap`
file with `startPc` when available. **Load dump or snapshot** accepts either
format. **Load last saved** restores the most recent local dump.
**Reset to vector** accepts an optional address such as `$B82A` or `0xB82A`.

### Trace an Apple II store and the next instruction fetch

Open a fresh [Apple II runner](https://circt.io/simulator/?runner=apple2)
with **Compiler (AOT)** and the bundled RAM image. At cycle 0, open
**Waveforms** and add `cpu_addr` and `cpu_we` to the default watches.
Add a breakpoint on `pc_debug` with value `0xB7EF`. Under **Trace**, choose
**Start**, then **Run**. The worker checks the breakpoint on every cycle.

| Cycle | `pc_debug` | `cpu_addr` | `cpu_we` | Bus operation |
| --- | --- | --- | --- | --- |
| 65 | `0xB7EF` | `0x0046` | `1` | The 6502 finishes `STA $46`. |
| 66 | `0xB7EF` | `0xB7EF` | `0` | The CPU reads the next opcode. |

At the stop, **I/O** reports cycle 65. In **Memory**, **Follow PC**
highlights `AD 62 C0`, the bytes for `LDA $C062`. The program counter
already points to this instruction while the bus completes the store.
The shared RAM has its own write enable. At the cycle 65 sample
`cpu_we` is high and `ram_we` is low. The [Apple II RAM diagram](https://circt.io/docs/showcase/apple-ii-system)
shows how the clock phase routes access between the CPU and video.

In **Components**, select `cpu` to compare the Ruby `debug_pc` output
with the measured `cpu__debug_pc` signal. In **Schematic**, find
`pc_debug` and **Step** once. The address changes while the PC holds.

![Apple II schematic with the 16-bit pc_debug signal selected after one step](screenshots/schematic.png)

Compare the [waveforms](screenshots/signals.png) with the
[memory view](screenshots/memory.png), [I/O](screenshots/io.png) and
[component hierarchy](screenshots/explorer.png) at the breakpoint.

The [screenshot tool](https://github.com/circtio/circt-web/blob/main/tools/take_screenshots.ts)
replays this sequence against the built simulator. From `circt-web`,
run `bun run screenshots --main-only`. Set `CIRCT_WORKSPACE_ROOT` to a
temporary directory to inspect the five PNGs under `docs/screenshots/`
before replacing the published files.

## Embeddable widgets

Use the [embed builder](https://circt.io/#embed) to select a compiled
model, program and initial inputs. Serve the generated HTML over HTTPS or
localhost. Load the module once per page. Each instance runs in a separate
worker and pauses automatic clocks offscreen. The [blog](https://circt.io/blog/)
pairs the browser models with Ruby tests you can run locally.

```html
<script type="module" src="https://circt.io/embed/v1/embed.js"></script>
<circt-widget demo="counter" view="inspect"></circt-widget>
<circt-widget demo="alu" view="inspect" inputs="a=127,b=1"></circt-widget>
<circt-widget demo="riscv" view="inspect" preset="store"></circt-widget>
```

The default `compact` view exposes the circuit controls. The Game Boy
`cutaway` view adds a live LCD to an exploded diagram of the handheld
and requires the optional board media. For a host that accepts only an
iframe, select **Embed** and copy the iframe markup. Presets select fixed
programs. The widget accepts scalar controls and runs precompiled hardware.

### Replay a chapter

The [engineering books](https://circt.io/blog/) use six program presets.
Each chapter supplies a named checkpoint, a set of probes and expected
pin values. The widget loads the Ruby-generated program image and drives
the compiled hardware from reset to the requested time. The host can
override a stimulus without supplying executable code.

| Demo and preset | Example checkpoint | Measurement |
| --- | --- | --- |
| `cpu` / `wrap` | `sum` | Address wrap at clock 3 |
| `cpu` / `checksum` | `store` | Write enable at clock 32 |
| `mos6502` / `checksum` | `stack` | Return address pushed at clock 6 |
| `apple2` / `echo` | `write` | Text RAM store at master tick 564 |
| `gameboy` / `palette` | `joypad` | P1 read at LCD dot 66115 |
| `riscv` / `echo` | `fault` | Store page fault at clock 21 |

```html
<circt-widget demo="apple2" preset="echo" checkpoint="write"
  view="inspect" inputs="first=50"></circt-widget>
```

This selects scan code `0x32` (B). At tick 564, the 6502 writes `0xC2`
to `0x0427`. Choose A in **First key**. The address stays fixed and the
data changes to `0xC1`. **Back** and **Step** move the live model one
tick. Selecting a waveform sample moves the inspection cursor. **Restore**
replays the opening experiment with B. **Reset** boots the default program.

The [catalog](https://circt.io/embed/v1/catalog.json) lists the allowed
inputs, checkpoint IDs, time units and observation limits under `programs`.
Use `tick` to override the checkpoint time. In a program embed, **Embed**
includes the current inputs, time and probe selection. **Tests** runs the
selected reference checkpoint and additional cases on a second instance.
Chapter pages also provide editable expectations against the live run.

### Select a probe and a sample

Open a CPU8 instance with the memory interface in view. The first row
shows the address bus. The second shows whether the CPU is writing.

```html
<circt-widget demo="cpu" view="inspect"
  probes="mem_addr,mem_write_en,mem_data_out"
  probe="mem_write_en"></circt-widget>
```

The optional `probes` attribute accepts one to eight distinct IDs from
the [catalog](https://circt.io/embed/v1/catalog.json), in display order.
The first is active unless `probe` selects another ID in the list.
Use `probe` alone on fixed gate, adder and counter diagrams.
**Embed** preserves the active selection and channel order. The default
CPU8 example starts a new run with the original inputs. Export a CSV for the trace.

In `view="inspect"`, **Schematic**, **Waveforms** and **Trace** share a
signal and a sample cursor. Click a wire or choose a signal under **Probe**.
With a keyboard, tab to a wire's **Inspect** button and press Enter. Each tap shows the
value sampled by the model. A slash marks the bus width. A dashed wire
and a dash in the trace mean that the sample is unavailable.

Select a waveform cell to set both the signal and the time. In **Trace**,
select a timestamp in the first column, then a signal heading. The
history slider moves one observation at a time. **Previous change** and
**Next change** skip to a different reading of the selected signal.
**Mark** retains a value for comparison and **Clear** removes the mark.
Selecting a past sample pauses playback. **Live** returns to the newest
sample. The next **Step** advances the live machine.

Outside the book programs, trace rows can span several clocks. The default Apple II records text RAM writes
with clock timestamps. MOS 6502 counts bus reads and Game Boy uses LCD
dots. Logic gates, the adder, ALU and pipeline units record input vectors.
Use the displayed timestamp when comparing a trace with a Ruby test.

### Follow a CPU8 addition from the ALU to RAM

1. Load `demo="cpu" view="inspect"` with the default operands 5 and 3.
   Open **Probes**, add `alu__result` to the initial signals and select
   **Apply**. The dialog accepts one to eight available probes. Its
   choices control the schematic, waveform lanes and trace columns.
   Use **Defaults** followed by **Apply** to restore the preset.
2. Select `mem_addr` under **Probe**, enter `15` and choose **Run until**.
   At clock 18 the CPU drives `mem_addr = 0x000F`, `mem_data_out = 0x08`
   and `mem_write_en = 1`. The asserted write enable distinguishes a
   store from a read of the same address.
3. Open **Trace** and select clock 15. The schematic shows `alu__result`
   at `0x08` on the connection from `alu.result` to `acc_mux.a`. The
   accumulator still drives `0x03` from `acc.q` to `alu.a`. Select
   `acc_out`, choose **Mark** and move to clock 16 to see the register
   capture `0x08`. **Ruby** opens the source for the selected probe.

Each system probe identifies one connection on the measured net. When
the probe ID differs from the HDL name, the readout shows both. For
example, Apple II `pc` reads the 16-bit `pc_debug` net from `cpu.debug_pc`.
MOS 6502 `addr` and `nextAddr` sample the same address pin before and after
the edge. On wider layouts, **Signals** compares available pins at the
cursor with the previous or marked sample.

### Read gate and component symbols

The gates widget shows the selected gate and its truth table. In the
full adder, select **Truth table**, choose `a=1, b=0, cin=1` and return
to **Circuit**. Probe the final OR gate. Its inputs are `generate_bit = 0`
and `carry_in_bit = 1`, so the incoming carry propagates to `cout`.

The ALU symbol shows the selected operands, operation, result and flags.
The register and RAM have a rising-edge triangle. With `en = 1` and
`rst = 0`, the register captures `d` on the next edge. RAM writes `din`
when `we = 1` at the edge. Changing `addr` updates `dout` immediately.
The clock symbol describes the trigger. Select a clock in the trace to
inspect the sampled pins at that edge.

### Check a counter transition

1. Open `demo="counter" view="inspect"`. The initial sample is `count = 9`
   at clock 9. The four-bit register feeds Q through the incrementer
   back to D. Select Q to inspect `count`. The four bit lanes in
   **Waveforms** split the same sampled bus into individual bits.
2. Select `count` under **Probe**, enter `15` and choose **Run until**.
   Use **Mark** at clock 15 and select **Live** to follow the next edge.
3. Step once. In **Trace**, the count wraps to zero at clock 16. Enter
   `0` and select **Check** to compare the observed and expected values.
   **Ruby** opens the source for the selected signal.
4. Open **Tests**. On first use the suite automatically checks a full
   count period, rollover and reset. **Run tests** repeats the checks on
   a fresh instance in a separate worker. Both runs preserve the current
   machine, input pins and trace.

In **Tests**, **CSV** exports the case, time, signal, expected value, actual
value and pass status. In **Waveforms** or **Trace**, it exports up to 64
retained observations. The first column records time in clocks, reads,
input vectors or LCD dots. Blank cells indicate missing measurements.
The [Ruby trace check](https://circt.io/docs/tools/embedding#verify-a-csv-trace-in-ruby)
verifies consecutive counter values. For a [coding agent](https://circt.io/docs/tools/coding-agents),
include the preset, input sequence, reset state, first divergent sample
and a command that reproduces the failure locally.

### Host controls and results

Listen on the `circt-widget` element. `ready` signals that the model has
loaded. `sample` reports live state. In Inspect view, `inspect` reports the
selected pin and row. Selecting an earlier sample pauses playback without
rewinding the model. Methods are asynchronous. Read results from
`event.detail`.

| Method | Result |
| --- | --- |
| `action(name)` | Request `run`, `pause`, `step` or `reset` on a clocked model. Program presets also accept `back` and `restore`. |
| `control('checkpoint', id)` | Seek to a named execution point and load its probes. Use `control('seek', tick)` to move the live machine within the program. |
| `control(name, value)` | In Inspect view, use `probe` with a probe ID or `cursor` with a retained row index. Zero selects the oldest observation and `-1` returns to live data. Read `inspect` for the selected `signal`, `index`, `ticks`, `unit`, `pins` and `live` status. |
| `runUntil(signal, expected)` | On a clocked model in Inspect view, advance from the next sample until the unsigned value matches, the processor halts or 64 observations elapse. Verify the resulting `sample` pins and ticks. |
| `requestTrace()` | In Inspect view, start `trace` events containing `unit` and `rows`. Each row carries measured `pins` and a `ticks` timestamp. |
| `runTests()` | Run the built-in cases for the demo and preset in isolation. `testresult` reports `passed`, `total` and per-pin `results` with expected and actual values. Execution errors emit `testerror`. |
| `compareFrames()` | Replay the default Game Boy checkpoint with idle input and Right held. Each `frames` event contains the two pixel arrays, `neutral` and `right`, plus `frame`, `offset` and `ticks`. This requires board media. Failures emit `frameerror`. |

The [embedding guide](https://circt.io/docs/tools/embedding) lists the
supported presets and inputs. The [web package](https://github.com/circtio/circt-web#embeddable-widgets)
documents host commands, build instructions and optional media.

### Models and verification cases

| Widget | Behavior to verify |
| --- | --- |
| `adder` | [Check all eight input vectors](https://circt.io/blog/full-adder/) against `sum` and `cout`. |
| `gates` | [Compare six Boolean outputs](https://circt.io/blog/gates/) across all four input pairs. |
| `counter` | [Inspect the rollover](https://circt.io/blog/counter/) from 15 to 0. |
| `register` | Load a byte, disable the register and verify that `q` holds through the next edge. |
| `alu` | [Compare carry and signed overflow](https://circt.io/blog/cpu8-alu/) for two additions. |
| `ram` | Store a byte, disable writes and change the read address. |
| `pipeline` | [Select a dependency](https://circt.io/blog/risc-v-pipeline/) and inspect the bypass, stall and flush pins. |
| `cpu` | [Add 253 and 3](https://circt.io/blog/cpu8/) and check the checksum store at clock 32. |
| `mos6502` | [Trace JMP ($12FF)](https://circt.io/blog/mos-6502/) and verify the high-byte read at `$1200`. |
| `apple2` | [Trace text stores](https://circt.io/blog/apple-ii/) and identify addresses outside the visible rows. |
| `riscv` | [Trace the polling loop](https://circt.io/blog/risc-v/) and check the branch target before a byte arrives. |
| `gameboy` | [Compare frames](https://circt.io/blog/game-boy/) before a press, while held and after release. |

## Build pipeline

The [web project](https://github.com/circtio/circt-web/blob/main/README.md) owns the simulator
and workers. It consumes the [visualizer](https://github.com/circtio/circt-visualizer/blob/main/README.md)
through a local npm dependency. The [desktop project](https://github.com/circtio/circt-desktop/blob/main/README.md)
packages the verified web output. In the [workspace](circt.md#set-up-the-workspace),
`web/` and `web/desktop/` link to `packages/circt-web` and
`packages/circt-desktop`. Run the commands below from the workspace root.

Each project is a separate Git submodule. The workspace can export the
committed UI sources for type checks and unit tests. Selecting the desktop
project includes the browser simulator and its visualizer. The
[exporter](https://github.com/circtio/circt-workspace/blob/main/packages/circt-workspace/README.md#test-an-isolated-component)
uses local Git objects. Generating board assets and verifying the complete
production bundle require the full workspace and its hardware designs.

```bash
out=$(mktemp -d)
ruby packages/circt-workspace/verify.rb --snapshot circt-desktop "$out/ui"
(cd "$out/ui/circt-web" && bun install --frozen-lockfile && bun run typecheck && bun run test:short)
(cd "$out/ui/circt-desktop" && bun install --frozen-lockfile && bun run typecheck && bun run test)
```

On Windows, enable Developer Mode or grant symlink privileges. In Git
Bash, use these checkout commands before running `bundle install`.

```bash
git clone -c core.symlinks=true https://github.com/circtio/circt-workspace.git
cd circt-workspace
git -c core.symlinks=true submodule update --init --recursive -- packages
```

With `core.symlinks=false`, Git checks out the links as plain files.
If you only need the UI type checks, builds and unit tests, run the Bun
commands in `packages/circt-web` and `packages/circt-desktop` directly.
Keep `packages/circt-visualizer` beside them. The workspace Rake commands
and board tools rely on working links. A checkout on the Linux filesystem
inside WSL also supports them.

The web project ships twelve simulator binaries under `web/assets/pkg`.
To use them locally, install [CIRCT](circt.md#install-the-compiler), then run
the following from the workspace root.

```bash
(cd web && bun install --frozen-lockfile)
bundle exec rake web:check
```

`web:verify` compiles all five designs and compares the inputs and binaries
to `web/assets/pkg/.web_build_stamp`. It loads the interpreter and the matching
ahead-of-time compiler for each design through the web runtime. It also
exercises the Apple II, Game Boy and RISC-V Verilator and Arcilator backends.
For Game Boy it checks boot, joypad input, LCD output, memory, reset and
[checkpoint continuation](#game-boy-checkpoints). The
verification task fails on missing or stale binaries. `web:generate` writes
the runner inputs, source bundles, memory assets and schematics.
`web:bundle:prod` packages them into `web/dist`. The `web:check` task runs
all three steps, then checks each packaged simulator against the recorded
SHA-256 digest and compares the packaged Game Boy ROMs and checkpoints
with the source assets. The integration tests and the optional
[Pages workflow](#deploy-to-github-pages) use the same task.

### Refreshing binaries

To rebuild, install Rust with `wasm32-unknown-unknown`, the pinned CIRCT tools,
Verilator, the LLVM tools and Emscripten. Activate Emscripten in the shell.
Use Verilator 5.032 for the Game Boy build. Its `--json-only --flatten`
tree and generated C++ fields drive the optimized clock schedule. Checking
or using the shipped binaries does not require Verilator's JSON exporter.

```bash
bundle exec rake web:build
```

If the Game Boy design or its saved state format changed, [refresh the
checkpoints](#game-boy-checkpoints) before verifying the new binaries.

```bash
bundle exec rake web:check
(
  cd packages/circt-web || exit 1
  git add -- assets/pkg/.web_build_stamp
  git add -- assets/pkg/{ir_*,apple2_*,gameboy_*,riscv_*}.wasm
  git add -- app/components/runner/config/generated_presets.{mjs,ts}
)
```

Commit the stamp, binaries and generated presets in `circt-web`. Commit
any input changes in their owning projects, then update the workspace
submodule pins together. CI checks source hashes, regenerated execution
plans, the three auxiliary HDL hierarchies and each binary. The stamp covers the native
CIRCT host and its headers because they transform Arcilator inputs after
hierarchy export. CI also checks that regenerating both preset lists
leaves their tracked contents unchanged. Each preset's JSON descriptor identifies
its model, port directory and compatible binaries. The worker validates
the plan ID, ABI, length and hashes before creating the simulator. The
Pages workflow also checks the packaged file hashes.

The checked-in builds used Rust 1.101.0, CIRCT `firtool-1.143.0-30-gb8898a3b4`,
Verilator 5.032, Clang 24.0.0git and Emscripten 7.0.5 on Linux. Toolchain
upgrades can change binary hashes. To check repeatability with the same
tools, save a copy of `.web_build_stamp`, run `web:build` a second time
and compare the stamps. The builders remap local source paths and use
fresh model directories. The verification task also checks for local paths
in diagnostics embedded in the shipped binaries.

For the optional Ruby terminal, run `bundle exec rake web:mruby` before
bundling. This builds mruby, mirb and the worker locally. The terminal
embeds the Ruby sources under `packages/circt-rb/gems/*/lib` at their
installed require paths. Both `require 'circt'` and `require 'rhdl'` load
the dependency-free interpreter. Rebuild after editing a gem. The terminal
test clocks a Ruby register through reset and checks the sampled outputs
in Chromium.

## Run Web UI

Build and serve the development bundle with live reload.

```bash
bundle exec rake web:start
```

The server adds the reload script to index responses. Files in `web/dist`
can still be served separately without polling the development server.
Use `WEB_WATCH=0` to disable watching or `SKIP_WEB_BUNDLE=1` to serve an
existing production build unchanged. Both modes use the cross-origin
isolation headers required for `SharedArrayBuffer`.

- `Cross-Origin-Opener-Policy: same-origin`
- `Cross-Origin-Embedder-Policy: require-corp`
- `Cross-Origin-Resource-Policy: same-origin`

A custom host needs equivalent headers to run the mirb terminal.
To try just the simulation workers, serve the built files as static
assets and open [http://localhost:8080](http://localhost:8080).

```bash
cd web/dist
python3 -m http.server 8080
```

## Simulation workers

The browser runs the hardware clock in a dedicated Web Worker for each
active simulation. The page handles keyboard and touch events, the
debugger controls and presentation. Look for **worker** next to the
backend name. Large steps and simulation batches leave the page free
to process input. A device that simulates slowly can still respond to
a click.

| Runner | Default | Other available backends |
| --- | --- | --- |
| Generic IR | Interpreter | None |
| 8-bit CPU and MOS 6502 | Compiler | Interpreter |
| Apple II | Compiler | Interpreter, Arcilator, Verilator |
| RISC-V xv6 and Linux | Compiler | Interpreter, Arcilator, Verilator |
| Game Boy | Verilator | Interpreter, Compiler, Arcilator |

A compiled board includes a particular hardware design. The selector
disables incompatible choices. Use **Generic IR** for a saved `.rhdp`
plan or a legacy JSON design. An explicit backend choice carries over to another
runner when the selected runner supports it.

### Run, Pause and Step

Generic IR, CPU, MOS 6502, Apple II and both RISC-V presets keep the live
machine in the worker until the runner is replaced. It loads the ROMs
and guest assets, clocks the circuit, checks breakpoints and executes
memory operations in order. **Run** sends one batch at a time, with a
size limit that adapts to measured execution time. **Pause** stops new
batches. The last one can still finish. A breakpoint stops on the first
matching edge. **Step** executes the requested count in fragments so
**Reset** or a runner switch can interrupt a long step.

The page reads signals at the last completed batch boundary. **I/O**
requests the visible text or graphics page when it needs to draw.
Switching to **Components** or another tab stops these reads. Reopening
**I/O** refreshes the screen even when paused. The worker sends changed
UART output independently so the serial terminal keeps working.

Opening **Memory** reads a window of at most 64 KiB and uses it for both
the hex view and disassembly. Saving a dump requests the configured
guest memory range separately. Closing the tab stops live reads.

Game Boy has a full state-transfer interface. It uses a separate
[playback and debugger protocol](#game-boy-runner) to keep its LCD and
debugger on the same accepted hardware state.

### Troubleshooting worker startup

Serve the production bundle and its matching `assets/pkg/` directory
together. Check that the browser can load `simulation_worker.js` and
`gameboy_worker.js` as scripts from the same origin. A Content Security
Policy must allow these workers. They use private WebAssembly memory
and require no cross-origin isolation. The optional mirb terminal has
separate requirements.

If a worker cannot start, the simulator reports **main thread fallback**
and logs the cause. Performance and responsiveness may suffer. If a
worker that owns the only copy of a running machine fails, the UI stops
and asks you to reload the runner. Game Boy can continue on the page
from the last published checkpoint.

## Game Boy runner

After [building the site](#build-pipeline), run `bundle exec rake web:start`
and open [the local Game Boy runner](http://127.0.0.1:8080/?runner=gameboy).
You can also select **Game Boy System Runner** under **Runners** and click
**Load**. The [preset](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/config.json) loads the 256-byte
DMG firmware and Prince of Persia (`pop.gb`), opens **I/O** and runs
from the **New game menu** when a matching checkpoint is available.

Hold **Right** to enter the game or choose **Level 1** under **Start from**.
Use the arrow keys, **Z** or **A** for A, **X** or **S** for B, **Enter**
for Start and **Shift** or **Backspace** for Select. The on-screen buttons
support the mouse and simultaneous touches. See [joypad input](gameboy.md#joypad-input)
for key combinations and the active-low input bits. In the web terminal,
`key right`, `key start` and `key a` send individual button presses.

All backends run the [handwritten RHDL board](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gameboy.rb)
in DMG mode. The [builder](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/utilities/web_gameboy_build.rb)
exports one fresh RHDL MLIR hierarchy for Verilator and Arcilator. The Rust
backends consume the flattened design. Each drives the same cartridge bus
and renders the circuit's 160 × 144 four-shade LCD. The browser panel has
no Game Boy audio output.

| Backend | WebAssembly module | Prince of Persia start |
| --- | --- | --- |
| Verilator (Game Boy default) | `gameboy_verilator.wasm` | New game menu |
| Compiler (AOT), Rust | `ir_compiler_gameboy.wasm` | New game menu |
| Arcilator (CIRCT) | `gameboy_arcilator.wasm` | New game menu |
| Interpreter, Rust | `ir_interpreter.wasm` | DMG boot |

**Scheduled Verilator** is enabled by default. The
[clock generator](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/utilities/gameboy_schedule/scheduler.rb)
uses the same Verilator input, registers and memories as the ordinary
model. At each dot it selects a path through the hardware expressions
using the current clock enables and CPU decoder. It evaluates the full
transition for events such as I/O writes and DMA, then settles the ordinary
model for debugger access at every batch boundary. The Ruby generator
rejects unrecognized clock and memory layouts during the build.
Uncheck **Scheduled Verilator** to use Verilator's ordinary `eval()` on
every edge. The switch preserves the exact current board state. Single-dot
steps and reset use ordinary evaluation in both modes.

All four backends run the circuit in a dedicated worker. The page handles
input, the debugger controls and the LCD. Each playback batch transfers the
current hardware state and the LCD in order. At each animation callback
the page can present one new hardware frame. It follows the DMG clock at
4,194,304 dots/s, or about 59.73 Hz for 70,224 dots per frame. The simulation
slows down on machines that cannot keep up. A higher display refresh rate
does not speed up the guest.

The scheduled clock starts with one spare packet ready. The worker can
run at most three frame periods ahead, about 50 ms at full speed. New
button levels reach the next request after that queue. Tap timing counts only clocks when the
guest received the requested input. Hiding the tab suspends execution.
Pausing discards unpublished work and leaves the most recent complete
batch immediately available to the debugger. Edits, cartridge changes,
resets and backend switches invalidate queued work. If the browser blocks
worker creation, the page continues from the published state on the main
thread. Turning on tracing keeps the worker clock running.

The [debugger](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/debugger.ts) starts a
worker from the last accepted state. A step can span VBlank. During a
breakpoint run, the worker checks the pins after every dot and returns
at the first match. Reset uses a cold-start state captured by the worker
for the current cartridge or restores the selected saved checkpoint.
The page keeps a local copy of the board so the display, memory inspector
and watches can read the same completed state.

Changing **Backend** reloads the preset with its bundled cartridge.
**Pause** and **Resume** retain the current simulation. **Restart**
restores the selected starting point and runs. The global **Reset**
restores it and pauses. One **Step** tick advances one DMG dot. Set
**Step size** to `70224` for one ordinary LCD frame. Inspect `debug_pc`
and `joystick` in **Runner signals**. [Capture a VCD](#panel-visibility-and-tracing)
to inspect the active-low joypad levels sampled by the circuit.

**Open .gb** loads a local cartridge from DMG boot. Supply a complete
ROM-only or MBC1 image (header types `0x00`–`0x03`) up to 2 MiB. The
file must contain all banks declared by the header. Color-only games,
other mappers and persistent cartridge saves are unsupported. Choose
**Prince of Persia** to restore the bundled cartridge.

**Memory** can follow the PC, inspect the selected cartridge banks
and read or write VRAM, work RAM and high RAM. Other addresses outside
the debugger map read as `0xFF`. The Apple II dump, snapshot and reset
vector controls are disabled for Game Boy.

### Maintaining the Game Boy worker

The [simulation worker transport](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/simulation_worker.ts)
pairs a loaded WebAssembly instance with its compiled module. The
[worker host](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/simulation_host.ts)
instantiates a private copy, then handles typed commands in order.
It needs neither shared WebAssembly memory nor cross-origin isolation.
The [Game Boy adapter](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/clock.ts) owns
the hardware batches, input levels and pace. Only the adapter publishes
a returned sample to the foreground model. Destroying the transport
terminates pending calls and rejects late results. Reinitialize from
the foreground state before resuming after a debugger edit.

The [Rust state format](https://github.com/circtio/circt-runtime/blob/main/ir/common/gameboy_core_checkpoint.rs)
stores the signal words, memory cells, previous clock levels, bus and LCD
for a single engine. The compiler and interpreter use different format
identifiers and memory layouts. The interpreter can pause and resume the
live board but starts a new session from firmware. It has no bundled
Prince of Persia checkpoint.

### Game Boy checkpoints

**Start from** offers **Title**, **New game menu**, **Level 1** and
**DMG boot**. The first three restore actual hardware state captured
during a cold replay. The loader checks the bundle checksum, the design
and ROM hashes, the PC, frame, scanline, input levels and LCD digest.
If the file is unavailable or rejected, the event log records the reason
and the board boots from reset. Custom cartridges always use DMG boot.

Each compiled backend has a separate state format. To regenerate the
tracked bundles after `web:build`, run the [checkpoint generator](https://github.com/circtio/circt-web/blob/main/tools/generate_gameboy_checkpoints.ts)
from the workspace root with the web dependencies installed.

```bash
bun web/tools/generate_gameboy_checkpoints.ts verilator
bun web/tools/generate_gameboy_checkpoints.ts compiler
bun web/tools/generate_gameboy_checkpoints.ts arcilator
git -C packages/circt-web add -u -- assets/fixtures/gameboy/roms/
```

The generator follows the [gameplay test](gameboy.md#prince-of-persia-gameplay)
through Level 1, restores each scene into a second simulator and compares
the resulting hardware state after 1,024 more dots. It writes
`pop.verilator.checkpoints`, `pop.checkpoints` and `pop.arcilator.checkpoints`
respectively. Run `bundle exec rake web:check` to verify the bundles
and package them with the ROMs.

## Desktop app (Electrobun)

The [desktop prebuild](https://github.com/circtio/circt-desktop/blob/main/scripts/prebuild.ts)
runs `bun run verify:bundle --desktop` in the web project and copies a
verified `web/dist/` to `web/desktop/src/simulator`. Set `CIRCT_WEB_ROOT`
to use another checkout of the web project. The
[web verifier](https://github.com/circtio/circt-web/blob/main/tools/verify_bundle.ts) checks
the terminal, both simulation
workers and the schematic layout and drawing workers. It verifies each
simulator binary and execution plan against the checked-in build stamp
and every generated preset against its model ID. This includes the
separate RISC-V Linux descriptor. The Game Boy check also validates
the firmware, cartridge and backend-specific checkpoint files. The hook
compares each preset’s startup files with the generated assets. Optional
RISC-V software may be absent from both directories. If any check fails,
the hook runs `bun run build:prod` once and checks the result again.
Run `bundle exec rake web:check` to diagnose a binary mismatch. The
desktop package includes the Ruby terminal.

```bash
# From workspace root
bundle exec rake desktop:install   # Install Electrobun dependencies
(cd web/desktop && bun run typecheck && bun run test)
(cd web && bun install --frozen-lockfile)
bundle exec rake web:mruby web:check  # Build the Ruby terminal and production website
(cd web && bun run verify:bundle --desktop)
bundle exec rake desktop:dev      # Build and launch desktop app in dev mode
bundle exec rake desktop:build    # Build dev package output
bundle exec rake desktop:release  # Build stable package output
bundle exec rake desktop:clean    # Remove packaged desktop artifacts
```

`desktop:dev`/`desktop:build`/`desktop:release` rely on the prebuild hook to sync the `web/dist` bundle.

## Runner Presets and Defaults

For a direct link, pass the generated runner ID in the simulator URL,
for example [RISC-V with xv6](https://circt.io/simulator/?runner=riscv).
Supported project links include `cpu`, `mos6502`, `apple2`, `gameboy`,
`riscv` and `riscv_linux`. Unknown values fall back to normal startup.
Runner IDs select a full machine. They are independent of a widget's
`preset`, which selects a specific experiment.

The [runner table](#simulation-workers) lists the available backends.
Apple II opens by default. Selecting Game Boy starts Prince of Persia on
Verilator. The generic runner is defined in `presets.ts`. The other
presets are generated in `web/app/components/runner/config/generated_presets.ts`.

All presets start with tracing disabled. To enable it on load, set
`runner.traceEnabledOnLoad` to `true` in the runner config and run
`bundle exec rake web:generate`. Legacy configs can use
`runner.defaults.traceEnabled`.

Preset generation source list is controlled by:

- `lib/rhdl/cli/tasks/web_generate_task.rb` (`RUNNER_CONFIG_PATHS`)

Current generated list includes:

- `examples/8bit/config.json`
- `examples/mos6502/config.json`
- `examples/apple2/config.json`
- `examples/gameboy/config.json`
- `examples/riscv/config.json`
- `examples/riscv/config_linux.json`

RISC-V web preset status:

- Included by default in `RUNNER_CONFIG_PATHS` and exported as:
  - `riscv` (xv6)
  - `riscv_linux` (Linux)
- `riscv` maps to UART I/O (`mode: uart`) with:
  - `./assets/fixtures/riscv/software/bin/xv6_kernel.bin`
  - `./assets/fixtures/riscv/software/bin/xv6_fs.img`
  - `./assets/pkg/ir_compiler_riscv.wasm`
  - custom xv6 kernel/disk binaries can be swapped in through runner controls, but the defaults above are the shipped preloads
- `riscv_linux` maps to UART I/O (`mode: uart`) and loads Linux assets when present:
  - `./assets/fixtures/riscv/software/bin/linux_kernel.bin`
  - `./assets/fixtures/riscv/software/bin/linux_initramfs.cpio`
  - `./assets/fixtures/riscv/software/bin/linux_virt.dtb`
  - `./assets/fixtures/riscv/software/bin/linux_bootstrap.bin`
- Note: regenerate assets from `examples/riscv/config.json` / `examples/riscv/config_linux.json` whenever preset defaults change so generated presets stay aligned.
- If RISC-V preset assets are not generated, preset selection still appears but default boot will skip/fail the required loads.

## Deploy To GitHub Pages

The [circt.io deployment](https://github.com/circtio/circt-io/actions/workflows/deploy.yml)
checks out the workspace revision in `site/workspace.rev`, verifies the
simulator and embeds, and runs the reader interactions before publishing.
The full simulator lives under `/simulator/`. The widget module, standalone
frames and workers live under `/embed/v1/`.

To publish a separate copy of the full simulator, choose **GitHub Actions** under **Settings →
Pages → Source** in the workspace repository. Manually run the
[Pages workflow](https://github.com/circtio/circt-workspace/blob/main/.github/workflows/pages.yml)
from the Actions tab. The `deploy` job reports the URL on success.

The workflow runs `bundle exec rake web:check` with the pinned CIRCT tools,
verifies the bundle and publishes the contents of `web/dist/`, including
`index.html`, `coi-serviceworker.js`, the bundled JavaScript and verified
simulators. GitHub Pages does not let the repository configure COOP/COEP
response headers directly. As a fallback, `index.html` registers
`coi-serviceworker.js` to inject COOP/COEP/CORP on same-origin responses.

## Run Tests

Start with a focused file in `web/`, such as
`bun test test/core/runtime/test_levels.test.ts`. The short level runs
all unit tests without a production build. `bun run test` remains an alias
for the same tests.

```bash
(cd web && bun install --frozen-lockfile && bun run typecheck && bun run test:short)
```

The med level adds Chromium tests for the workers, display, inputs,
panels and other ordinary flows. It omits both long xv6 shell boots.
It includes editor execution and the Ruby terminal when the mruby
assets are present.

```bash
bundle exec rake web:check
(cd web && bunx playwright install chromium && bun run test:med)
```

The full level runs all unit and browser tests including both xv6
shells. Install Emscripten and activate it in the
current shell. Build the optional Ruby terminal before packaging the
site. The full suite serves only files under `web/dist` with the isolation
headers needed by the terminal worker. A missing entry point, model or
worker fails the test even if the original source file is available.

```bash
bundle exec rake web:mruby web:check
(cd web && bunx playwright install chromium && bun run test:full)
```

On Linux with Chromium 145, the [medium run without mruby](https://github.com/skryl/rhdl/actions/runs/52219768797/job/161482695409)
passed 561 tests in 65 seconds. The [full run](https://github.com/skryl/rhdl/actions/runs/52240996414/job/161557801160)
passed 565 in 11 minutes 28 seconds. These times exclude installation
and bundling. The two xv6 boots account for most of the full run.

Both med and full require Chromium and a production bundle. Full also
checks for mruby and xv6 before running. The older `bun run test:integration`
command runs only browser scenarios and permits missing dependencies to
skip those cases. Set `RHDL_REQUIRE_CHROMIUM=1` to require Chromium for
an individual browser test. Add `RHDL_TEST_DIST_ONLY=1` to test the exact
production files, as CI does for its Chromium tests.

Useful integration suites:

- `web/test/integration/simulation_worker.test.ts`
- `web/test/integration/app_load.test.ts`
- `web/test/integration/app_flows.test.ts`
- `web/test/integration/mos6502_compiler_backend.test.ts`
- `web/test/integration/cpu8bit_default_bin_autoload.test.ts`
- `web/test/integration/cpu8bit_programs.test.ts`
- `web/test/integration/gameboy_runner.test.ts`
- `web/test/integration/memory_dump_asset_tree.test.ts`
- `web/test/integration/memory_follow_pc_highlight.test.ts`

Run only state store tests:

```bash
bun test web/test/core/state/store.test.ts
```

### Game Boy tests and benchmark

Run the [Game Boy unit tests](https://github.com/circtio/circt-web/tree/main/test/components/gameboy) and the
[browser scenarios](https://github.com/circtio/circt-web/blob/main/test/integration/gameboy_runner.test.ts) from
the workspace root. Install the web dependencies before the Playwright
Chromium headless shell. The browser tests use the production bundle.

```bash
(cd web && bun install --frozen-lockfile && bun test test/components/gameboy/)
(cd web && bunx playwright install chromium --only-shell)
bundle exec rake web:check
(cd web && bun test test/integration/gameboy_runner.test.ts)
```

The browser scenarios cover direct links and preset selection, the three
checkpoint backends, LCD pixels, button inputs, stepping, reset, cartridge
replacement and switching runners. The [simulator checks](https://github.com/circtio/circt-web/blob/main/tools/verify_simulators.ts)
also verify that the game reads Start, Right and Down and that the
resulting LCD images match the expected scenes.

With the same dependencies and Chromium installed, run the
[Game Boy benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_wasm_bench.ts).

```bash
bundle exec rake 'bench:web[gameboy]'
```

The task generates and bundles the site, starts Chromium and compares
Verilator, Arcilator and the Rust compiler on Level 1. It reports
simulator and live UI frame rates separately and checks the PC, frame
number and LCD digest at matching points. The optional second argument
sets the sample count, for example `'bench:web[gameboy,5]'`. The
[performance guide](performance.md#game-boy-in-chromium) explains how
the benchmark measures each rate.

To measure frames presented during a real control sequence, first build
the production bundle with `bundle exec rake web:check`. Then run this
from the workspace root.

```bash
(cd web && bun run bench:gameboy:live 180 24 30)
```

The arguments select measured frames, warmup frames and the minimum
acceptable FPS. Use zero for the minimum when reporting slower hosts.
The [live benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_live_bench.ts) checks each
submitted LCD image, the PC, the frame counter and the game's joypad
byte against direct replay, ordinary Verilator and Arcilator. The
independent replays take longer than the timed UI run.

The live benchmark checks that signal tracing starts and ends off and
records no changes. `RHDL_GAMEBOY_IDLE_TRACE=1` logs missed display
opportunities after playback. It leaves signal tracing off.

### Measuring tracing and other views

After the same production build, run the
[tab benchmark](https://github.com/circtio/circt-web/blob/main/bench/gameboy_tabs_bench.ts) in Chromium.

```bash
(cd web && bun run bench:gameboy:tabs)
(cd web && bun run bench:gameboy:tabs 180 24 01101001 componentTab componentGraphTab)
```

The default visits I/O, Components, Waveforms, Schematic, Memory and Editor.
Each trial restores Level 1 on the Verilator worker, warms up for 24
hardware frames and measures the next 180. The arguments set the measured
frames, warmup, tracing order and optional tab IDs. Use `01` for one pair,
`0110` for the default off/on/on/off order, or `01101001` for eight runs.

Compare `mainThreadMsPerFrame` for renderer CPU cost. Chromium reports
the time spent on the page's main thread, excluding the GPU, compositor
and workers. `workerClockMsPerFrame` measures elapsed time inside worker
clock calls. The two can overlap. `fps` counts hardware frames, including
when the LCD is hidden. Each trial checks the same clock count, program
counter, sampled trace changes and active worker. Only I/O may read or
paint the LCD. Run on an otherwise idle machine to compare timing.

## Notes

- The selected dropdown sample is loaded automatically on startup (default: `assets/fixtures/apple2/ir/apple2.json`).
- Backend selection is in the left control panel.
- The Apple II preset selects `compiler` (AOT WASM). The Game Boy preset selects `verilator`.
- `compiler` in the web UI is `ir_compiler` AOT (precompiled wasm), not runtime `rustc` compilation in-browser.
- Terminal command help is available in-app via `help` and includes runner/backend/theme/sim/watch/breakpoint/memory actions.
- Apple II / CPU runner assets are included under `assets/fixtures/`:
  - `assets/fixtures/apple2/ir/apple2.json` (metadata for the Apple II runner)
  - `assets/fixtures/apple2/ir/apple2.rhdp` (binary plan for the worker)
  - `assets/fixtures/apple2/ir/apple2_sources.json` (`RHDL` + `Verilog` sources for Apple II components)
  - `assets/fixtures/apple2/ir/apple2_schematic.json` (precomputed schematic connectivity for Apple II)
  - `assets/fixtures/cpu/ir/cpu_sources.json` (`RHDL` + `Verilog` sources for CPU components)
  - `assets/fixtures/cpu/ir/cpu_schematic.json` (precomputed schematic connectivity for CPU)
- `assets/fixtures/apple2/memory/appleiigo.rom` (12KB system ROM)
- `assets/fixtures/apple2/memory/karateka_mem.bin` + `assets/fixtures/apple2/memory/karateka_mem_meta.txt` for quick dump load
- Build/update wasm backends only:
  - `bundle exec rake web:build web:verify`
  - `bundle exec rake web:bundle`
- Regenerate web artifacts (IR + source + schematic):
  - `bundle exec rake web:generate`
- Memory tab supports:
  - arbitrary dump file load at offset (via Apple II RAM interface)
  - one-click Karateka dump load (patches reset vector and resets to dump PC)
- Clock options are labeled by execution mode:
  - `forced`: direct process clock stepping (`tick_forced`)
  - `driven`: toggle external clock (for example top-level `clk`) and propagate through combinational logic
- When tracing is enabled, the UI consumes incremental VCD chunks from `trace_take_live_vcd()` on debugger updates.
- Redux state bridge (if `redux.min.js` loads):
  - store: `window.__RHDL_REDUX_STORE__`
  - current in-memory app state: `window.__RHDL_UX_STATE__`
  - manual sync helper: `window.__RHDL_REDUX_SYNC__('manual')`

## Web App Architecture

The CIRCT simulator separates hardware execution, browser state and rendering across the page and workers.

### Runtime model

`web/app/main.ts` starts the application. The composition root in
`web/app/core/bootstrap.ts` connects the DOM, the runtime, Redux state,
controllers and event bindings. UI features live under
`web/app/components/`.

```mermaid
flowchart LR
    Page["Page · input and controls"] -->|ordered commands| Resident["Simulation worker"]
    Module["Compiled WASM module"] --> Resident
    Module --> GB["Game Boy worker"]
    Resident -->|signals, trace, screens, memory| Page
    Page -->|controls and accepted state| GB
    GB -->|hardware checkpoint and LCD| Page
    Page -->|visible panel only| Render["Display, debugger and waveforms"]
    Page -->|nodes, pins and nets| Layout["ELK layout worker"]
    Layout -->|positions and wire routes| Page
    Page -->|geometry and wire activity| Graph["Schematic drawing worker"]
    Graph --> Canvas["Schematic canvas"]
```

The [shared transport](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/simulation_worker.ts)
passes a compiled `WebAssembly.Module` to a worker, which creates a
private instance with the [worker host](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/simulation_host.ts).
The [resident worker](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/machine.ts)
owns the circuit, loaded media, mutable memory and tracing state.
[Ordered requests](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/worker_channel.ts)
link each operation to a reply from the same session. A switch destroys
the previous channel. The [page-side client](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/worker_simulator.ts)
exposes the latest accepted values for synchronous inspection.

### Adding a runner or backend

- Define the preset and regenerate its configuration and fixtures. Supply
  the exact binary path for each supported compiled backend.
- Use the simulator ABI in
  [WasmIrSimulator](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/wasm_ir_simulator.ts).
  Implement runner operations for any board-specific memory and I/O.
  Keep DOM, audio and rendering on the page. Send plain data and
  transferable buffers through the
  [machine protocol](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/machine_protocol.ts).
- Add the binary to the build and verification tasks. Verify the design
  and backend identity in the browser, then exercise reset, stepping,
  breakpoints and the runner's I/O. Add a dedicated worker transport
  only when the board needs a different execution model.

### Controllers and views

[The controller registry](https://github.com/circtio/circt-web/blob/main/app/core/controllers/registry.ts) groups
the shell, runner, component explorer, board I/O, simulation and watch
controls. [Lazy getters](https://github.com/circtio/circt-web/blob/main/app/core/controllers/registry_lazy_getters.ts)
create their controllers when first needed.
[Startup](https://github.com/circtio/circt-web/blob/main/app/core/controllers/startup.ts) initializes a preset,
then connects its bindings. This order also applies to direct links
that start a running board before the first click.

The shell in `web/index.html` hosts the panels. Lit components in
`web/app/components/*/ui/` render individual views and own their
styles. Bindings forward DOM events to the controllers. The Redux
bridge exposes snapshots for development and browser tests.

### Panel visibility and tracing

Trace capture starts disabled. Turning it on records signal changes even
when you leave **Waveforms**. Reopening the tab shows the latest
samples. The visible waveform redraws on new data, an explicit clear,
a resize or a theme change. Pausing with an unchanged trace stops those
draws. Opening **I/O** refreshes its display and debug values.

**Components** updates live signal values independently of trace capture.
The resident worker returns the current signal values in one array per
batch. With tracing off, it still supplies those values to the debugger.
Only an enabled trace records the changes over time.
**Schematic** colors active wires when tracing is enabled. **Start trace**
and **Stop trace** use the same recording as the **Trace** settings.
When Game Boy supplies several batches in one display
refresh, the panels show the latest state and the trace retains every
requested sample.

Open **Trace settings** from **Waveforms**. Under **Trace**, select
**Start**, run the board, then choose **Stop** and
**Save VCD**. Rust simulators supply a native trace. Arcilator and Verilator
expose a fixed set of board pins. Their **pins sampled per batch** mode
captures the initial values and changes at each published batch boundary.
On Game Boy the trace uses the input level that the worker actually clocked.
Discarded work cannot add samples.

Each timestamp in a sampled pin VCD counts a sample. The 1 ns timescale
lets viewers display the samples in order. It does not represent elapsed
board time. Set a smaller batch or use single steps to inspect a pulse
that might start and end between samples. **Clear** discards the current
recording. A stopped trace remains available to download.

In **Editor**, **VCD trace** displays the recording alongside the source.
**Execute in mirb** runs your current Vim buffer.
There is no need to save it first. A failed export reports an error in
the editor terminal. A new execution reads the buffer again. Long programs
and multiline Ruby strings travel to the interpreter as UTF-8 source.
This feature requires the optional [mruby build](#refreshing-binaries).

The editor and terminal drawer keep separate command sessions. Closing
either view releases its Ghostty canvas and animation loop. Reopening it
recreates the surface from the current output and prompt. Text selection
in the old canvas is transient.

The [Chromium visibility test](https://github.com/circtio/circt-web/blob/main/test/integration/renderer_visibility.test.ts)
visits every tab, counts canvas draws, schematic worker requests and table
renders, and checks that switching back restores live updates.

### Schematic Renderer

The **Schematic** tab shows the selected design hierarchy. Small diagrams
open centered. Large diagrams open around a connected block so labels
remain readable. Use **Fit** to see the whole diagram or **Reset** in
the schematic toolbar to restore the initial view.

1. Enter a signal or module name in **Find a signal or module** and
   choose **Find**. Search accepts local names and compiled signal names
   in the current diagram. Repeat a partial search to cycle through matches.
2. Select a wire or pin to highlight its route. You can also select a
   routed signal by name in **Live Signals** to center it. The readout
   displays its width and current value when available. **Center** returns
   to the selection. **Clear** removes the selection.
3. Double-click a child module or select it and choose **Open module**.
   **Up** returns to its parent. **Top** returns to the root.
4. Choose **Start trace**, then **Step** or **Run** to view activity.
   **Stop trace** restores static wire colors. **Live Signals** continues
   reporting values when tracing is off.

Drag the diagram to pan. Zoom around the pointer with a mouse wheel or
trackpad. The **+** and **−** controls zoom around the center. Touch
screens support drag and pinch. On larger screens, click or drag inside
the overview at the lower right to reposition the viewport.

| Shortcut with the schematic canvas focused | Action |
| --- | --- |
| Arrow keys | Pan the diagram |
| `+` or `-` | Zoom in or out |
| `F` | Fit the complete diagram |
| `0` | Restore the initial view |
| **Enter** | Open the selected child module |
| **Escape** | Clear the selection |

**Layout** loads [ELK.js](https://github.com/kieler/elkjs) (Eclipse Layout
Kernel) when the first diagram opens. A worker computes symbol and pin
positions and routes the wires. Selecting another diagram cancels a pending
layout. Zooming, panning and tracing reuse the existing geometry. When worker
startup is blocked, the page loads the same layout engine locally.

**Rendering** uses [@circt/visualizer](https://github.com/circtio/circt-visualizer/blob/main/src/index.ts)
in both the page and the [drawing worker](https://github.com/circtio/circt-web/blob/main/app/components/explorer/workers/schematic_render_worker.ts).
When OffscreenCanvas is available, the page transfers drawing to the
worker. The worker keeps the geometry until the layout changes.
Live updates send the viewport, palette and one byte of activity flags
per net, pin and wire. WebGL 2 draws all routed wire segments in one instanced pass
and the symbols, nets and pins in another. The Canvas 2D fallback uses
the same `RenderList` and theme palette. If the browser blocks the drawing
worker, the page draws the schematic itself. If the worker loses a canvas
after transfer, the page creates a fresh one when the tab is visible.
This keeps the active simulation in its own worker.
The [WebGL browser test](https://github.com/circtio/circt-web/blob/main/test/integration/schematic_webgl_wires.test.ts)
exercises this recovery, the zoom controls and the legend.

**Interaction** checks pins first, then nets and component symbols.
The legend distinguishes high or nonzero signals, changed values and
the selected route in both themes. Pan, zoom, navigation and layout
changes update the drawing independently of trace capture.

### Testing strategy

Unit tests under `web/test/components` and `web/test/core` cover the
message protocol, clock scheduling and state transitions. The
[worker browser suite](https://github.com/circtio/circt-web/blob/main/test/integration/simulation_worker.test.ts)
instruments the page's WASM exports. It fails if a supported worker
silently falls back, runs a different machine or clocks hardware on the
page. It also blocks replies during pause, reset and runner replacement,
injects a worker failure, and checks a downloaded VCD at a breakpoint.

After building, run the same startup, worker and renderer checks used in CI.
The CPU, MOS 6502 and RISC-V tests require a successful load at the expected
address. A missing program fails the production tests.

```bash
cd web
RHDL_REQUIRE_CHROMIUM=1 RHDL_TEST_DIST_ONLY=1 bun test \
  test/integration/cpu8bit_default_bin_autoload.test.ts \
  test/integration/mos6502_compiler_backend.test.ts \
  test/integration/riscv_runner_load_flow.test.ts \
  test/integration/simulation_worker.test.ts \
  test/integration/gameboy_runner.test.ts \
  test/integration/renderer_visibility.test.ts \
  test/integration/schematic_zoom_pan.test.ts \
  test/integration/schematic_webgl_wires.test.ts
```

The [full browser suite](#run-tests) additionally exercises saved memory,
guest programs, source annotations and xv6 terminal input. Hardware
boot tests can take several minutes.

### Static Assets

- `assets/pkg`: wasm artifacts.
- `assets/fixtures`: generated IR/source/schematic fixtures and sample binary assets.
- `bundle exec rake web:build`: wasm build pipeline entrypoint.
- `bundle exec rake web:bundle`: Bun bundle entrypoint for `web/dist/`.
- `bundle exec rake web:generate`: web asset generation entrypoint (builds wasm first when missing).
